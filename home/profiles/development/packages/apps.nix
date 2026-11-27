{
  desktopSession ? "niri",
  lib,
  pkgs,
  pkgs-stable,
  ...
}:

{
  home.packages =
    with pkgs;
    [
      # GUI Applications
      alacritty
      discord
      keymapp
      nautilus
      psst # A spotify client

      # GNOME apps retained on both Linux development profiles.
      evolution
      gnome-calendar
      gnome-maps
      gnome-clocks
      gnome-contacts
      gnome-calculator
    ]
    ++ lib.optional (desktopSession == "gnome") pkgs.evince
    ++ (with pkgs-stable; [
      libreoffice-qt-fresh
    ]);
}
