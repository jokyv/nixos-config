{
  lib,
  desktopSession ? "niri",
  ...
}:

{
  imports = [
    ../cli.nix
    ../../programs/herdr-desktop.nix
    ../../programs/nh.nix
    ../../programs/obsidian.nix
    ../../programs/zathura.nix
    ../../programs/git-sync-notes.nix
  ]
  ++ lib.optionals (desktopSession == "niri") [ ../../programs/noctalia/default.nix ];

  home.sessionVariables = lib.optionalAttrs (desktopSession == "niri") {
    OBSIDIAN_USE_WAYLAND = "1";
    DISCORD_USE_WAYLAND = "1";
  };
}
