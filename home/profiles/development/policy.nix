{ lib, ... }:

{
  nixpkgs.config = {
    allowUnfreePredicate =
      pkg:
      builtins.elem (lib.getName pkg) [
        "obsidian"
        "discord"
        "discord-unwrapped"
        "keymapp"
      ];
  };
}
