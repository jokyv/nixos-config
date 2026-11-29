{
  lib,
  desktopSession ? "niri",
  ...
}:

{
  imports = [
    ../cli.nix
    ../../programs/nh.nix
    ../../programs/obsidian.nix
    ../../programs/zathura.nix
    ../../programs/git-sync-notes.nix
  ];

  home.sessionVariables = lib.optionalAttrs (desktopSession == "niri") {
    OBSIDIAN_USE_WAYLAND = "1";
    DISCORD_USE_WAYLAND = "1";
  };
}
