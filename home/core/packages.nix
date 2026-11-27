{ pkgs, ... }:

{
  home.packages = with pkgs; [
    font-awesome
    herdr-desktop
    noto-fonts
    noto-fonts-color-emoji
    xdg-utils
  ];
}
