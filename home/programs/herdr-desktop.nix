{ config, ... }:

{
  xdg.configFile."herdr-app/settings.json".text = builtins.toJSON {
    zoom = 1.2;
    sounds.enabled = false;
    font = config.stylix.fonts.monospace.name;
    font_size = 16.0;
    minimum_contrast = 1.0;
  };
}
