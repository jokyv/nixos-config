{ config, lib, ... }:

let
  lig = lib.getExe config.programs.lig.package;
in
{
  programs.lig = {
    enable = true;
    enableBashIntegration = false;
    settings.keys = {
      history = [
        "ctrl-r"
        "up"
      ];
      prev = [
        "shift-tab"
        "ctrl-p"
      ];
    };
  };

  # The upstream Bash post-hook uses mkAfter, before Starship and zoxide.
  # Lig must append its prompt marker after both integrations are installed.
  programs.bash = {
    bashrcExtra = lib.mkBefore ''
      eval "$(${lig} init bash pre)"
    '';
    initExtra = lib.mkOrder 2100 ''
      eval "$(${lig} init bash post)"
    '';
  };
}
