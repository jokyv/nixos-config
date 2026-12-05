{ inputs, pkgs, ... }:

{
  imports = [
    ../programs/foot.nix
    ../programs/kitty.nix
    ../programs/niri.nix
    ../programs/noctalia
    ../programs/wlsunset.nix
    inputs.luciole.homeModules.default
  ];

  programs.luciole.enable = true;

  xdg.configFile."niri-mimeapps.list".text = ''
    [Default Applications]
    inode/directory=dev.noctalia.luciole.desktop;
  '';

  home.packages = with pkgs; [
    cliphist
    grim
    slurp
    swappy
    wl-clipboard
    wtype
  ];

  home.sessionVariables = {
    TERMINAL = "foot";
    NIXOS_OZONE_WL = "1";
    MOZ_ENABLE_WAYLAND = "1";
    ELECTRON_OZONE_PLATFORM = "wayland";
    OZONE_PLATFORM = "wayland";
  };

  # Keep the compatibility setting for the Hyprland module loaded by dependencies.
  wayland.windowManager.hyprland.configType = "hyprlang";
}
