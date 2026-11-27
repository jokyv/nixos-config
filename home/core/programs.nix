{
  lib,
  desktopSession ? "niri",
  ...
}:

{
  imports = [
    ../programs/brave.nix
    ../programs/firefox.nix
    ../programs/herdr-desktop.nix
    ../programs/stylix.nix
    ../programs/effects.nix
    ../programs/starship.nix
    ../programs/git.nix
  ]
  ++ lib.optional (desktopSession == "niri") ../desktops/niri.nix
  ++ lib.optional (desktopSession == "gnome") ../desktops/gnome.nix;
}
