{ ... }:

{
  imports = [
    ./core/defaults.nix
    ./core/env.nix
    ./core/sops.nix
    ./core/desktop.nix
    ./core/packages.nix
    ./core/programs.nix
    ./programs/bash.nix
    ./profiles/cli-base.nix
    ./profiles/gaming
  ];
}
