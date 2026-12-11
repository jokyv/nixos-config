{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

let
  lig = lib.getExe config.programs.lig.package;
  upstreamLig = inputs.lig.packages.${pkgs.stdenv.hostPlatform.system}.default;
  upstreamHasGit = builtins.any (
    pkg:
    lib.elem (lib.getName pkg) [
      "git"
      "git-minimal"
    ]
  ) ((upstreamLig.nativeCheckInputs or [ ]) ++ (upstreamLig.nativeBuildInputs or [ ]));
in
{
  programs.lig = {
    enable = true;
    # TODO: Remove this override once upstream provides Git for its git-add tests.
    package =
      if upstreamHasGit then
        lib.warn "Lig now provides Git for its tests; remove the package override in home/programs/lig.nix." upstreamLig
      else
        upstreamLig.overrideAttrs (old: {
          nativeCheckInputs = (old.nativeCheckInputs or [ ]) ++ [ pkgs.git ];
        });
    enableBashIntegration = false;
    settings.keys = {
      history = [
        "ctrl-r"
        "up"
      ];
      prev = [
        "shift-tab"
        "ctrl-p"
      ];
    };
  };

  # The upstream Bash post-hook uses mkAfter, before Starship and zoxide.
  # Lig must append its prompt marker after both integrations are installed.
  programs.bash = {
    bashrcExtra = lib.mkBefore ''
      eval "$(${lig} init bash pre)"
    '';
    initExtra = lib.mkOrder 2100 ''
      eval "$(${lig} init bash post)"
    '';
  };
}
