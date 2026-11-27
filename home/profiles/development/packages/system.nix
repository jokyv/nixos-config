{ pkgs, ... }:

{
  home.packages = with pkgs; [
    # System Utilities
    base16-schemes
    dconf
    pwvucontrol
    trashy
  ];
}
