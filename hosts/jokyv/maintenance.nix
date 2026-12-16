{
  config,
  inputs,
  lib,
  pkgs,
  primaryUser ? "jokyv",
  ...
}:

let
  repoDir = "/home/${primaryUser}/nixos-config";
  reportFailure = [ "maintenance-failed@%N.service" ];
  prefetchSystem = pkgs.writeShellScriptBin "prefetch-system-closure" ''
    ${pkgs.coreutils}/bin/mkdir -p "/home/${primaryUser}/.cache"
    exec ${pkgs.util-linux}/bin/flock "/home/${primaryUser}/.cache/nix-prefetch.lock" \
      ${pkgs.nixVersions.stable}/bin/nix build \
      --max-jobs 1 --cores 4 \
      --accept-flake-config \
      --extra-experimental-features "nix-command flakes" \
      --no-link \
      ${repoDir}#nixosConfigurations.${config.networking.hostName}.config.system.build.toplevel
  '';
in
{
  # ---------------------------------------------
  # System Automation
  # ---------------------------------------------

  # check by running 'systemctl list-timers'

  nix = {
    # auto optimisation
    optimise = {
      automatic = true;
      dates = "Sun 11:00";
      persistent = true;
      randomizedDelaySec = "45min";
    };

    # Garbage Collection
    gc = {
      automatic = true;
      dates = "Sun 11:00";
      options = "--delete-older-than 7d";
      persistent = true;
      randomizedDelaySec = "45min";
    };

    # Nix Configuration
    settings = {
      auto-optimise-store = true;
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      trusted-users = [
        "root"
        "jokyv"
      ];
      warn-dirty = false;

      # Binary caches for faster builds
      substituters = [
        "https://cache.nixos.org/"
        "https://nix-community.cachix.org"
        "https://noctalia.cachix.org"
      ];
      trusted-public-keys = [
        "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
      ];
    };

    # Enable nix-direnv for development environments
    package = pkgs.nixVersions.stable;
  };

  systemd = {
    services.nixos-upgrade = lib.mkIf config.system.autoUpgrade.enable {
      onFailure = reportFailure;
    };
    services.nix-gc.onFailure = reportFailure;
    services.nix-optimise.onFailure = reportFailure;
    services."btrfs-scrub@" = lib.mkIf config.services.btrfs.autoScrub.enable {
      onFailure = reportFailure;
    };
    services.fstrim.onFailure = reportFailure;
    services.clamav-freshclam.onFailure = reportFailure;
    services.vulnix-audit.onFailure = reportFailure;

    services.prefetch-system-closure = {
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      onFailure = reportFailure;
      serviceConfig = {
        Type = "oneshot";
        User = primaryUser;
        ExecStart = "${prefetchSystem}/bin/prefetch-system-closure";
      };
    };

    services."maintenance-failed@" = {
      description = "Report failure of %i.service";
      scriptArgs = "%i.service";
      serviceConfig = {
        Type = "oneshot";
        User = primaryUser;
      };
      script = ''
        export DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$(${pkgs.coreutils}/bin/id -u)/bus"
        ${pkgs.libnotify}/bin/notify-send --urgency=critical "$1 failed" "Check: journalctl -u $1" ||
          echo "<3>$1 failed. Check: journalctl -u $1" >&2
      '';
    };

    timers.prefetch-system-closure = {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnBootSec = "5m";
        OnUnitActiveSec = "6h";
        Persistent = true;
        RandomizedDelaySec = "15m";
      };
    };

    paths.prefetch-system-closure = {
      wantedBy = [ "paths.target" ];
      pathConfig = {
        PathChanged = "${repoDir}/flake.lock";
        Unit = "prefetch-system-closure.service";
      };
    };
  };

  # Automatic system updates
  system.autoUpgrade = {
    enable = true;
    dates = "Sat 11:00";
    allowReboot = false;
    # Refresh only nixpkgs for the deployed snapshot. The store is read-only;
    # leave channel updates and changes to the checkout's flake.lock out of this job.
    flake = inputs.self.outPath;
    upgrade = false;
    flags = [
      "--override-input"
      "nixpkgs"
      (import ../../flake.nix).inputs.nixpkgs.url
      "--no-write-lock-file"
      "-L"
    ];
    randomizedDelaySec = "45min";
    persistent = true;
  };
}
