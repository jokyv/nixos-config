{
  self,
  inputs,
  nixpkgs,
  pkgs,
  system,
}:

let
  # Run the service's actual command with a build-local file in place of the SOPS secret.
  notesService =
    (import ../home/programs/git-sync-notes.nix {
      inherit pkgs;
      inherit (pkgs) lib;
      config.sops.secrets.notes_path.path = "./vault-location";
    }).systemd.user.services.git-sync-notes;

  # Build Disko scripts for a fictitious disk, without executing them.
  installerCheck =
    filesystem: useLuks:
    let
      defaults = import ../install/jokyv.nix;
      settings = defaults // {
        disk = defaults.disk // {
          inherit filesystem useLuks;
          device = "/dev/disk/by-id/installer-test";
        };
        ext4 = {
          filesystemLabel = "test-root";
          mountOptions = [
            "noatime"
            "errors=remount-ro"
          ];
        };
      };
      installer = self.nixosConfigurations.jokyv-install.extendModules {
        specialArgs.installConfig = settings;
      };
      inherit (installer) config;
      root = config.fileSystems."/";
      partition = config.disko.devices.disk.main.content.partitions.root.content;
      content = if useLuks then partition.content else partition;
    in
    assert root.fsType == filesystem;
    assert (root.device == "/dev/mapper/${settings.disk.luks.name}") == useLuks;
    assert builtins.hasAttr settings.disk.luks.name config.boot.initrd.luks.devices == useLuks;
    assert
      content.extraArgs == [
        "-L"
        settings.${filesystem}.filesystemLabel
      ];
    assert
      filesystem == "ext4"
      -> builtins.all (opt: builtins.elem opt root.options) settings.ext4.mountOptions;
    assert filesystem == "btrfs" -> builtins.elem "subvol=@" root.options;
    assert config.services.btrfs.autoScrub.enable == (filesystem == "btrfs");
    assert (config.systemd.services ? "btrfs-scrub@") == (filesystem == "btrfs");
    config.system.build.diskoScript;
in
{
  installer-ext4 = installerCheck "ext4" false;
  installer-ext4-luks = installerCheck "ext4" true;
  installer-btrfs = installerCheck "btrfs" false;
  installer-btrfs-luks = installerCheck "btrfs" true;

  git-sync-notes = pkgs.runCommand "git-sync-notes-check" { nativeBuildInputs = [ pkgs.git ]; } ''
    export HOME="$TMPDIR/home" GIT_ALLOW_PROTOCOL=file
    mkdir -p "$HOME"
    git config --global user.name 'Notes test'
    git config --global user.email 'notes@example.invalid'
    git init -b main peer
    git -C peer commit --allow-empty -m 'Initial vault'
    git clone --bare peer origin.git
    git clone origin.git "$HOME/vault"
    echo vault > vault-location

    # Another device pushed a note while this vault had a local edit.
    echo remote > peer/remote.md
    git -C peer add remote.md
    git -C peer commit -m 'Add remote note'
    git -C peer push "$PWD/origin.git" main
    echo local > "$HOME/vault/local.md"
    ${notesService.Service.ExecStart}

    grep -Fx remote "$HOME/vault/remote.md"
    git --git-dir=origin.git show main:local.md | grep -Fx local
    test "$(git -C "$HOME/vault" rev-parse HEAD)" = "$(git --git-dir=origin.git rev-parse main)"
    touch "$out"
  '';

  git-sync-notes-missing-secret =
    assert builtins.elem "sops-nix.service" notesService.Unit.After;
    pkgs.runCommand "git-sync-notes-missing-secret-check" { } ''
      export HOME="$TMPDIR/home" GIT_ALLOW_PROTOCOL=file
      mkdir -p "$HOME"
      expect_missing_secret() {
        if ${notesService.Service.ExecStart} 2>sync.log || ! grep -qF notes_path sync.log; then
          echo 'Expected sync to fail with a notes_path error' >&2
          exit 1
        fi
      }

      expect_missing_secret
      : > vault-location
      expect_missing_secret
      touch "$out"
    '';

  gnome-policy =
    let
      gnome = nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = { inherit inputs; };
        modules = [ ../hosts/dora/default.nix ];
      };
      config = gnome.config;
    in
    assert config.services.desktopManager.gnome.enable;
    assert config.programs.nix-ld.enable;
    assert config.users.users.jokyv.isNormalUser;
    assert builtins.elem "wheel" config.users.users.jokyv.extraGroups;
    assert config.users.users.dora.isNormalUser;
    assert !(builtins.elem "wheel" config.users.users.dora.extraGroups);
    assert config.home-manager.users.jokyv.home.username == "jokyv";
    assert config.home-manager.users.dora.home.username == "dora";
    assert config.home-manager.users.jokyv.programs.git.enable;
    assert builtins.elem "/home/jokyv/.bun/bin" config.home-manager.users.jokyv.home.sessionPath;
    assert config.home-manager.users.jokyv.programs.bash.enable;
    assert !config.home-manager.users.jokyv.programs.zsh.enable;
    assert !config.home-manager.users.dora.programs.git.enable;
    assert !(builtins.elem "/home/dora/.bun/bin" config.home-manager.users.dora.home.sessionPath);
    assert !config.services.openssh.enable;
    assert !(builtins.elem 22 config.networking.firewall.allowedTCPPorts);
    assert
      !(builtins.elem 22 (config.networking.firewall.interfaces.tailscale0.allowedTCPPorts or [ ]));
    assert !config.system.autoUpgrade.enable;
    assert !config.systemd.timers.prefetch-system-closure.enable;
    assert !config.systemd.paths.prefetch-system-closure.enable;
    assert !(builtins.hasAttr "/home/jokyv/.cache/fontconfig" config.fileSystems);
    assert !(builtins.hasAttr "/home/jokyv/.cache/mesa_shader_cache" config.fileSystems);
    pkgs.runCommand "gnome-policy-check" { } ''
      touch "$out"
    '';

  ssh-policy =
    let
      host = self.nixosConfigurations.nixos.config;
      inherit (host.services) openssh tailscale;
      inherit (host.networking) firewall;
      allowsSSH =
        rules:
        builtins.elem 22 rules.allowedTCPPorts
        || builtins.any (range: range.from <= 22 && range.to >= 22) rules.allowedTCPPortRanges;
    in
    assert openssh.enable && tailscale.enable && firewall.enable;
    assert openssh.ports == [ 22 ] && !openssh.openFirewall;
    assert openssh.settings.AuthenticationMethods == "publickey";
    assert !openssh.settings.PasswordAuthentication && !openssh.settings.KbdInteractiveAuthentication;
    assert openssh.settings.PermitRootLogin == "no";
    assert firewall.backend == "nftables";
    assert !(allowsSSH firewall);
    assert firewall.trustedInterfaces == [ "lo" ];
    assert
      builtins.attrNames (pkgs.lib.filterAttrs (_: allowsSSH) firewall.interfaces) == [
        tailscale.interfaceName
      ];
    pkgs.runCommand "ssh-policy-check" { } ''
      touch "$out"
    '';

  desktop-profiles =
    let
      niriDev = self.homeConfigurations."jokyv@nixos-niri-development".config;
      ng = self.homeConfigurations."jokyv@nixos-niri-gaming".config;
      gd = self.homeConfigurations."jokyv@nixos-gnome-development".config;
      gg = self.homeConfigurations."jokyv@nixos-gnome-gaming".config;
      packageNames = config: map pkgs.lib.getName config.home.packages;
      waylandTools = [
        "cliphist"
        "grim"
        "slurp"
        "swappy"
        "wl-clipboard"
        "wlsunset"
        "wtype"
      ];
      desktopTools =
        config: builtins.filter (name: builtins.elem name (packageNames config)) waylandTools;
      herdrDesktopSettings = config: config.xdg.configFile."herdr-app/settings.json".text;
    in
    assert herdrDesktopSettings niriDev == herdrDesktopSettings ng;
    assert herdrDesktopSettings gd == herdrDesktopSettings gg;
    assert builtins.all (config: desktopTools config == waylandTools) [
      niriDev
      ng
    ];
    assert builtins.all (config: desktopTools config == [ ]) [
      gd
      gg
    ];
    assert builtins.all
      (
        config:
        config.home.sessionVariables.TERMINAL == "foot"
        && config.programs.foot.enable
        && config.programs.kitty.enable
        && config.home.sessionVariables.OZONE_PLATFORM == "wayland"
      )
      [
        niriDev
        ng
      ];
    assert builtins.all
      (
        config:
        config.home.sessionVariables.TERMINAL == "kgx"
        && !config.programs.foot.enable
        && !config.programs.kitty.enable
        && !(config.home.sessionVariables ? OZONE_PLATFORM)
      )
      [
        gd
        gg
      ];
    assert !(gd.home.sessionVariables ? OBSIDIAN_USE_WAYLAND);
    assert !(gd.home.sessionVariables ? DISCORD_USE_WAYLAND);
    assert builtins.all (config: builtins.elem "nautilus" (packageNames config)) [
      niriDev
      gd
    ];
    assert !(builtins.elem "evince" (packageNames niriDev)) && builtins.elem "evince" (packageNames gd);
    assert niriDev.programs.zathura.enable;
    assert gd.xdg.mimeApps.defaultApplications."x-scheme-handler/https" == [ "firefox.desktop" ];
    assert niriDev.wayland.windowManager.niri.enable && ng.wayland.windowManager.niri.enable;
    assert !gd.wayland.windowManager.niri.enable && !gg.wayland.windowManager.niri.enable;
    assert niriDev.programs.noctalia.enable && ng.programs.noctalia.enable;
    assert niriDev.systemd.user.services.noctalia == ng.systemd.user.services.noctalia;
    assert !gd.programs.noctalia.enable && !gg.programs.noctalia.enable;
    assert niriDev.home.sessionVariables.WM == "niri" && ng.home.sessionVariables.WM == "niri";
    assert gd.home.sessionVariables.WM == "gnome" && gg.home.sessionVariables.WM == "gnome";
    pkgs.runCommand "desktop-profiles-check" { } ''
      touch "$out"
    '';

  portable-cli =
    let
      niri = self.homeConfigurations."jokyv@nixos-niri-development".config;
      gnome = self.homeConfigurations."jokyv@nixos-gnome-development".config;
      mac = self.homeConfigurations."jokyv@mac-hm".config;
      packageNames = config: map pkgs.lib.getName config.home.packages;
      commonCommands = [
        "bat"
        "direnv"
        "dprint"
        "gh"
        "just"
        "lig"
        "uv"
        "yazi"
      ];
      hasCommonTools =
        config: builtins.all (name: builtins.elem name (packageNames config)) commonCommands;
      hasNoHerdrCli =
        config:
        !(builtins.elem "herdr" (packageNames config)) && !(config.home.file ? ".config/herdr/config.toml");
    in
    assert builtins.all hasCommonTools [
      niri
      gnome
      mac
    ];
    assert builtins.all hasNoHerdrCli [
      niri
      gnome
      mac
    ];
    assert builtins.all
      (
        config:
        pkgs.lib.hasInfix "lig init bash pre" config.programs.bash.bashrcExtra
        &&
          builtins.match ".*starship init bash.*zoxide init bash.*lig init bash post.*" (
            builtins.unsafeDiscardStringContext config.programs.bash.initExtra
          ) != null
      )
      [
        niri
        gnome
        mac
      ];
    assert builtins.all
      (
        config:
        !(config.home.sessionVariables ? CARGO_HOME)
        && builtins.elem "${config.home.homeDirectory}/.cargo/bin" config.home.sessionPath
      )
      [
        niri
        gnome
        mac
      ];
    assert niri.xdg.configFile ? "herdr-app/settings.json";
    assert !(mac.xdg.configFile ? "herdr-app/settings.json");
    assert !(mac.home.sessionVariables ? OZONE_PLATFORM);
    assert
      !(builtins.any (name: builtins.elem name (packageNames mac)) [
        "foot"
        "herdr-desktop"
        "niri"
        "noctalia"
        "trashy"
        "wl-clipboard"
      ]);
    pkgs.runCommand "portable-cli-check" { } ''
      touch "$out"
    '';

  portable-bun =
    let
      gnome = self.homeConfigurations."jokyv@nixos-gnome".config;
      gnomeDev = self.homeConfigurations."jokyv@nixos-gnome-development".config;
      gnomeGame = self.homeConfigurations."jokyv@nixos-gnome-gaming".config;
      mac = self.homeConfigurations."jokyv@mac-hm".config;
      niri = self.homeConfigurations."jokyv@nixos-niri-development".config;
    in
    assert builtins.elem "/home/jokyv/.bun/bin" gnome.home.sessionPath;
    assert builtins.elem "/home/jokyv/.bun/bin" gnomeDev.home.sessionPath;
    assert builtins.elem "/home/jokyv/.bun/bin" gnomeGame.home.sessionPath;
    assert builtins.elem "/Users/jokyv/.bun/bin" mac.home.sessionPath;
    assert builtins.head niri.home.sessionPath == "/home/jokyv/.bun/bin";
    assert gnome.programs.bash.enable && mac.programs.bash.enable && niri.programs.bash.enable;
    assert mac.programs.bash.package != null;
    assert !gnome.programs.zsh.enable && !gnomeDev.programs.zsh.enable;
    assert !gnomeGame.programs.zsh.enable && !mac.programs.zsh.enable && !niri.programs.zsh.enable;
    pkgs.runCommand "portable-bun-check" { } ''
      testHome="$TMPDIR/home"
      mkdir -p "$testHome/.bun/bin"
      for program in bun pi omp; do
        touch "$testHome/.bun/bin/$program"
        chmod +x "$testHome/.bun/bin/$program"
      done
      env -i HOME="$testHome" PATH=${pkgs.coreutils}/bin:${pkgs.gnugrep}/bin TERM=dumb \
        ${pkgs.bash}/bin/bash --noprofile --norc -ic '
          source ${gnome.home.file.".bashrc".source}
          for program in bun pi omp; do
            test "$(command -v "$program")" = "$HOME/.bun/bin/$program" || exit 1
          done
          test "$BUN_INSTALL" = "$HOME/.bun"
        '
      env -i HOME="$testHome" PATH=${pkgs.coreutils}/bin:${pkgs.gnugrep}/bin TERM=dumb \
        ${pkgs.bash}/bin/bash --noprofile --norc -c '
          source ${gnome.home.file.".profile".source}
          case ":$PATH:" in *:/home/jokyv/.bun/bin:*) ;; *) exit 1 ;; esac
          test "$BUN_INSTALL" = /home/jokyv/.bun
        '
      env -i HOME="$testHome" PATH=${pkgs.coreutils}/bin:${pkgs.gnugrep}/bin TERM=dumb \
        __HM_SESS_VARS_SOURCED=1 ${pkgs.bash}/bin/bash --noprofile --norc -c '
          source ${gnome.home.file.".profile".source}
          for program in bun pi omp; do
            test "$(command -v "$program")" = "$HOME/.bun/bin/$program" || exit 1
          done
          test "$BUN_INSTALL" = "$HOME/.bun"
        '
      touch "$out"
    '';

  desktop-sessions =
    let
      host = self.nixosConfigurations.nixos.config;
      sessions = host.services.displayManager.sessionData.sessionNames;
      home = self.homeConfigurations."jokyv@nixos-niri-development".config;
    in
    assert host.services.displayManager.noctalia-greeter.enable;
    assert host.services.greetd.enable;
    assert host.services.displayManager.noctalia-greeter.settings.session.default == "niri";
    assert builtins.elem "niri" sessions;
    assert builtins.elem "gnome" sessions;
    assert builtins.elem "gnome-console" (map pkgs.lib.getName host.environment.systemPackages);
    assert home.systemd.user.services.noctalia.Unit.ConditionEnvironment == "XDG_CURRENT_DESKTOP=niri";
    pkgs.runCommand "desktop-sessions-check" { } ''
      touch "$out"
    '';
}
