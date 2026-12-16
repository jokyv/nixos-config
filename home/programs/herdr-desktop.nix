{ config, pkgs, ... }:

{
  # Herdr owns main.json. Derive a separate layout from the installed version's Main.
  xdg.configFile."herdr-app/layouts/main-status.json".source =
    pkgs.runCommand "herdr-main-status.json" { nativeBuildInputs = [ pkgs.jq ]; }
      ''
        jq '.title = "Main + Status" |
            (.children[] | select(.id == "work") | .children) += [{
              id: "status",
              type: "block",
              size: {px: 28},
              content: {mod: "workspace-status"}
            }]' ${pkgs.herdr-desktop.src}/defaults/layouts/main.json > "$out"
      '';

  xdg.configFile."herdr-app/settings.json".text = builtins.toJSON {
    telemetry = false;
    layouts = rec {
      main.pane_gaps = "4";
      main-status = main;
    };
    appearance = "dark";
    theme = "graphite";
    zoom = 1.2;
    sounds.enabled = false;
    font = config.stylix.fonts.monospace.name;
    font_size = 16.0;
    minimum_contrast = 1.0;
  };
}
