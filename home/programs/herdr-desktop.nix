{ config, ... }:

{
  xdg.configFile."herdr-app/settings.json".text = builtins.toJSON {
    telemetry = false;
    layouts.main.pane_gaps = "4";
    appearance = "dark";
    theme = "graphite";
    zoom = 1.2;
    sounds.enabled = false;
    font = config.stylix.fonts.monospace.name;
    font_size = 16.0;
    minimum_contrast = 1.0;
  };
}
