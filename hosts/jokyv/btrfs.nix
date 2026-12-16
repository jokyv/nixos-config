{
  config,
  lib,
  primaryUser ? "jokyv",
  ...
}:

{
  # ---------------------------------------------
  # BTRFS Filesystem Settings
  # ---------------------------------------------

  # These UID-specific cache mounts belong only to the original host.
  fileSystems = lib.mkIf (primaryUser == "jokyv") {
    "/home/jokyv/.cache/fontconfig" = {
      device = "none";
      fsType = "tmpfs";
      options = [
        "size=256M"
        "mode=0755"
        "uid=1000"
        "gid=100"
      ];
    };

    "/home/jokyv/.cache/mesa_shader_cache" = {
      device = "none";
      fsType = "tmpfs";
      options = [
        "size=256M"
        "mode=0700"
        "uid=1000"
        "gid=100"
      ];
    };
  };

  # Enable automatic BTRFS scrubbing to detect and repair data corruption
  services.btrfs.autoScrub = {
    enable = (config.fileSystems."/".fsType or null) == "btrfs";
    interval = "monthly"; # Scrub the filesystem once per month
    fileSystems = [ "/" ]; # Scrub the root filesystem
  };
}
