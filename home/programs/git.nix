{ lib, pkgs, ... }:

{
  # Git configuration
  programs.git = {
    enable = true;

    settings = {
      # User identity
      user = {
        name = "John Kyvetos";
        email = "johnkyvetos@gmail.com";
      };

      # Aliases
      alias = {
        ignore = "!gi() { local IFS=','; curl -sL \"https://www.toptal.com/developers/gitignore/api/\\$*\"; }; gi";
        l = "!f() { count=$1; if [ -z \"$count\" ]; then count=5; fi; git log --graph --pretty=format:'%Cred%h%Creset -%C(yellow)%d%Creset %s %Cgreen(%cr) %C(bold blue)<%an>%Creset' --abbrev-commit -n \"$count\"; }; f";
        graph = "!f() { count=$1; if [ -z \"$count\" ]; then count=5; fi; git log --all --graph --decorate --oneline -n \"$count\"; }; f";
      }
      // lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
        audit = "!~/scripts/bin/git_util --audit";
      };

      # Initial configuration
      init = {
        defaultBranch = "main";
      };

      # Pull/push behavior
      pull = {
        rebase = true;
      };

      push = {
        autoSetupRemote = true;
      };

      fetch = {
        prune = true;
      };

      # Core settings
      core = {
        editor = "hx";
        pager = "${pkgs.writeShellScriptBin "git-pager" ''
          exec ${pkgs.delta}/bin/delta --side-by-side
        ''}/bin/git-pager";
      };

      color = {
        ui = "auto";
      };

      interactive = {
        diffFilter = "${pkgs.writeShellScriptBin "git-diff-filter" ''
          exec ${pkgs.delta}/bin/delta --color-only --side-by-side
        ''}/bin/git-diff-filter";
      };

      "add.interactive" = {
        useBuiltin = false;
      };

      delta = {
        features = "side-by-side line-numbers decorations";
        navigate = true;
        "plus-style" = "syntax \"#003800\"";
        "minus-style" = "syntax \"#3f0001\"";
      };

      "delta \"decorations\"" = {
        "commit-decoration-style" = "bold yellow box ul";
        "file-style" = "bold yellow ul";
        "file-decoration-style" = "none";
        "hunk-header-decoration-style" = "cyan box ul";
      };

      "delta \"line-numbers\"" = {
        "line-numbers-left-style" = "cyan";
        "line-numbers-right-style" = "cyan";
        "line-numbers-minus-style" = "124";
        "line-numbers-plus-style" = "28";
      };

      merge = {
        conflictstyle = "diff3";
      };

      diff = {
        colorMoved = "default";
      };
    }
    // lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
      commit.template = "~/dot/git/templates/commit_template.txt";
      credential.helper = "store";
    };

    ignores = [
      # AI directories
      ".claude"
      ".gemini"
      "**/.gemini"

      # MacOS specific
      ".DS_Store"
      "**/.DS_Store"

      # Python
      "**pycache**"
      "**/__pycache__/**"
      "*/thumbs.db"
      "*/.vscode"
      "**/.venv"

      # Development Caches
      ".ruff_cache"
      "/.mypy_cache/"

      # LVim settings
      "**/plugin/*"
      "**/spell/en.utf-8.add.spl"

      # Rust/Cargo
      "**/debug/*"
      "**/target/*"
      "**/Cargo.lock"
      "**/*.rs.bk"
      "*.pdb"

      # Lua
      "luac.out"
      "*.src.rock"

      # Compressed Files
      "*.zip"
      "*.tar.gz"

      # Object and Compiled Files
      "*.o"
      "*.os"
      "*.ko"
      "*.obj"
      "*.elf"

      # Precompiled Headers
      "*.gch"
      "*.pch"

      # Libraries
      "*.lib"
      "*.a"
      "*.la"
      "*.lo"
      "*.def"
      "*.exp"

      # Shared Objects
      "*.dll"
      "*.so"
      "*.so.*"
      "*.dylib"

      # Executables
      "*.exe"
      "*.out"
      "*.app"
      "*.i*86"
      "*.x86_64"
      "*.hex"
    ];

    signing = {
      format = "openpgp"; # Keep legacy behavior for 24.05 stateVersion
    };
  };
}
