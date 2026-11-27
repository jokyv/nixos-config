{ pkgs, ... }:

{
  home.packages = with pkgs; [
    bottom
    gogcli # Google APIs CLI (gmail)
    just
    pre-commit
  ];
}
