{
  config,
  pkgs,
  lib,
  ...
}:

let
  niriConfig = pkgs.writeText "noctalia-niri.kdl" ''
    binds {
        Alt+Tab { spawn "noctalia" "msg" "window-switcher" "hold"; }
        Mod+A cooldown-ms=500 { spawn "noctalia" "msg" "panel-toggle" "control-center"; }
        Mod+F7 { spawn "noctalia" "msg" "volume-down"; }
        Mod+F8 { spawn "noctalia" "msg" "volume-up"; }
        Mod+F9 { spawn "noctalia" "msg" "volume-mute"; }
        Mod+Shift+Escape cooldown-ms=500 { spawn "noctalia" "msg" "panel-toggle" "session"; }
        Mod+Shift+Space cooldown-ms=500 { spawn "noctalia" "msg" "panel-toggle" "launcher" "clipboard"; }
        Mod+Shift+Y { spawn "noctalia" "msg" "screenshot-region"; }
        Mod+Space cooldown-ms=500 { spawn "noctalia" "msg" "panel-toggle" "launcher"; }
        Mod+W cooldown-ms=500 { spawn "noctalia" "msg" "wallpaper-random"; }
    }
    spawn-at-startup "${pkgs.bash}/bin/bash" "-c" "${pkgs.systemd}/bin/systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP NIRI_SOCKET && ${pkgs.systemd}/bin/systemctl --user start noctalia.service"
  '';
in
lib.mkIf config.programs.noctalia.enable {
  wayland.windowManager.niri.extraConfig = lib.mkAfter ''
    include "${niriConfig}"
  '';

  # Keep retrying after compositor suspend disconnects Noctalia cleanly.
  # niri imports Wayland session variables before this service starts.
  systemd.user.services.noctalia = {
    Unit = {
      Description = "Noctalia desktop shell";
      ConditionEnvironment = "XDG_CURRENT_DESKTOP=niri";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      # Noctalia package wrapper process is named ".noctalia-wrap", not
      # "noctalia"; match executable path so stale shell instances cannot
      # prevent systemd from starting its managed instance.
      ExecStartPre = "${pkgs.bash}/bin/bash -c '${pkgs.procps}/bin/pkill -f \"/bin/noctalia$\" || true'";
      ExecStart = "${config.programs.noctalia.package}/bin/noctalia";
      Restart = "always";
      RestartSec = 2;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
