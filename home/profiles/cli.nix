{ pkgs, ... }:

{
  imports = [
    ./cli-base.nix
    ./development/packages/dev.nix
    ./development/packages/languages.nix
    ./development/packages/security.nix
    ../programs/bash.nix
    ../programs/bat.nix
    ../programs/direnv.nix
    ../programs/fastfetch.nix
    ../programs/herdr.nix
    ../programs/lig.nix
    ../programs/ruff.nix
    ../programs/ty.nix
    ../programs/yazi.nix
  ];

  home.packages = with pkgs; [
    cowsay
    delta
    dysk
    eza
    newsraft
    tabiew
    unimatrix
  ];
}
