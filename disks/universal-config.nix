{ lib, installConfig, ... }:

let
  cfg = installConfig;

  device = cfg.disk.device;

  btrfsSubvolumes = lib.mapAttrs' (
    mountpoint: value:
    lib.nameValuePair (if mountpoint == "/" then "@" else "@${lib.removePrefix "/" mountpoint}") {
      inherit mountpoint;
      mountOptions =
        (value.options or [ ]) ++ lib.optionals (value ? compression) [ "compress=${value.compression}" ];
    }
  ) cfg.btrfs.subvolumes;

  rootContent =
    if cfg.disk.filesystem == "btrfs" then
      {
        type = "btrfs";
        extraArgs = [
          "-L"
          cfg.btrfs.filesystemLabel
        ];
        subvolumes = btrfsSubvolumes;
      }
    else if cfg.disk.filesystem == "ext4" then
      {
        type = "filesystem";
        format = "ext4";
        mountpoint = "/";
        extraArgs = [
          "-L"
          cfg.ext4.filesystemLabel
        ];
        inherit (cfg.ext4) mountOptions;
      }
    else
      throw "Unsupported disk.filesystem '${cfg.disk.filesystem}': expected btrfs or ext4";

  partitions = {
    ESP = {
      size = cfg.disk.efiSize;
      type = "EF00";
      content = {
        type = "filesystem";
        format = "vfat";
        mountpoint = "/boot";
        mountOptions = [ "umask=0077" ];
      };
    };

    root = {
      size = "100%";
      content =
        if cfg.disk.useLuks then
          {
            type = "luks";
            name = cfg.disk.luks.name;
            content = rootContent;
          }
        else
          rootContent;
    };
  }
  // lib.optionalAttrs (cfg.disk.swapSize != null) {
    swap = {
      size = cfg.disk.swapSize;
      content = {
        type = "swap";
        randomEncryption = cfg.disk.encryptSwap or false;
      };
    };
  };
in
{
  disko.devices = {
    disk = {
      main = {
        inherit device;
        type = "disk";
        content = {
          type = "gpt";
          inherit partitions;
        };
      };
    };

    nodev = lib.optionalAttrs cfg.tmpfs.enable {
      "/tmp" = {
        fsType = "tmpfs";
        mountOptions = [
          "defaults"
          "size=${cfg.tmpfs.size}"
          "mode=${cfg.tmpfs.mode}"
        ];
      };
    };
  };
}
