{ pkgs, ... }:

let
  reportFailure = [ "maintenance-failed@%N.service" ];
in
{
  imports = [
    ./policy.nix
    ./packages.nix
    ./programs.nix
    ./secrets.nix
  ];

  systemd.user.services = {
    prefetch-home-closure.Unit.OnFailure = reportFailure;
    nh-clean.Unit.OnFailure = reportFailure;
    git-sync-notes.Unit.OnFailure = reportFailure;

    "maintenance-failed@" = {
      Unit.Description = "Report failure of %i.service";
      Service = {
        Type = "oneshot";
        ExecStart = ''-${pkgs.libnotify}/bin/notify-send --urgency=critical "%i.service failed" "Check: journalctl --user -u %i.service"'';
      };
    };
  };
}
