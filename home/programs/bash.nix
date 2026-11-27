{
  config,
  lib,
  pkgs,
  ...
}:

{
  home.sessionVariables = {
    # NIX_PATH = "nixpkgs=https://github.com/nixos/nixpkgs/archive/refs/heads/master.tar.gz";
    BUN_INSTALL = "${config.home.homeDirectory}/.bun";
  }
  // lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
    SOPS_AGE_KEY_FILE = "${config.home.homeDirectory}/.config/sops/age/secrets.key";
  }
  // lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin {
    EDITOR = "hx";
    VISUAL = "hx";
  };

  home.sessionPath = [
    "${config.home.homeDirectory}/.bun/bin"
    "${config.home.homeDirectory}/.cargo/bin"
    # "${config.home.homeDirectory}/.local/bin" # need this for `uv tools`
  ]
  ++ lib.optional pkgs.stdenv.hostPlatform.isLinux "${config.home.homeDirectory}/scripts/bin";

  programs.bash = {
    enable = true;
    enableCompletion = true;

    shellAliases = {

      # Easier Navigation
      ".." = "cd ..";
      "..." = "cd ../../";
      "...." = "cd ../../../";
      "....." = "cd ../../../../";
      ".2" = "cd ../../";
      ".3" = "cd ../../../";
      ".4" = "cd ../../../../";
      "c" = "clear";
      "ssd" = "sudo shutdown now";
      "sr" = "sudo reboot";

      # File Operations
      "mkdir" = "mkdir -pv";
      "rm" = "rm -iv";
      "mv" = "mv -iv";
      "cp" = "cp -iv";
      "ln" = "ln -i";
      # "cat" = "bat --paging=never";
      "b" = "bash";
      "e" = "exit";
      "ep" = "echo $PATH | tr : \"\\n\"";
      "cleanup" = "find . -type f -name '*.DS_Store' -ls -delete";

      # Python
      "p3" = "python3";
      "pipv" = "uv pip list | fzf";
      "d" = "deactivate";

      # Rust/Cargo
      "cn" = "cargo new";
      "ci" = "cargo install";
      "cc" = "cargo check";
      "cr" = "cargo run";
      "cb" = "cargo build";
      "cs" = "cargo search";
      "ct" = "cargo test";
      "cu" = "cargo install-update -a";
      "cl" = "cargo install-update -l";

      # eza
      "l" =
        "eza --color=always --icons=always --long --all --group-directories-first --git --no-permissions --no-filesize --no-time --no-user";
      "ll" = "eza --color=always --icons=always --long --all --group-directories-first --git";
      "lls" =
        "eza --color=always --icons=always --long --all --group-directories-first --total-size --sort=size --reverse";
      "lll" = "eza --color=always --icons=always --long -all";

      # Git
      "gpu" = "git push";
      "gpl" = "git pull";
      "ga" = "git add";
      "gall" = "git add -A";
      "gc" = "git commit";
      "gcm" = "git commit -m";
      "gl" = "git log";
      "glo" = "git log --oneline";
      "gcame" = "git commit --amend --no-edit";
      "gcheck" = "git checkout .";
      "gs" = "git status -sb";
      "gd" = "git diff -w";
    }
    // lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
      # Linux Scripts
      "sb" = "source ~/.bash_profile";
      "cdd" = "cd_with_eza";

      # Weather aliases
      "weather" = "python3 ~/scripts/bin/linux_util.py --weather";
      "weatherd" = "python3 ~/scripts/bin/linux_util.py --weather_detailed";
      "weatherc" = "python3 ~/scripts/bin/linux_util.py --weather_cities";

      # FZF Scripts
      "vv" = "python3 ~/scripts/bin/fzf_util.py --open_file";
      "fe" = "python3 ~/scripts/bin/fzf_util.py --empty_files";
      "fb" = "python3 ~/scripts/bin/fzf_util.py --big_files";
      "fs" = "python3 ~/scripts/bin/fzf_util.py --find_scripts";
      "fm" = "python3 ~/scripts/bin/fzf_util.py --move_file";
      "fc" = "python3 ~/scripts/bin/fzf_util.py --copy_file";
      "ff" = "python3 ~/scripts/bin/fzf_util.py --file_phrase";

      # Trash
      "rmd" = "trash";
      "trl" = "trash list";
      "tra" = "trash empty --all";
      "trr" = "python3 ~/scripts/bin/fzf_util.py --restore_file";
      "tre" = "python3 ~/scripts/bin/fzf_util.py --empty_trash";

      "p" = "python_execute_script.py";
      "pu" = "python_pip_update.py -S";
      "pua" = "python_pip_update.py -A";
      "pic" = "python_init_code.py";
      "a" = "source ~/uv_default/bin/activate";
      "talk" = "source ~/talk_to_ai/bin/activate";
      "ginit" = "~/scripts/bin/git_util --init_template";
      "gcw" = "~/scripts/bin/git_util --commit_workflow";
      "glg" = "~/scripts/bin/git_util --log_graph";
      "gpulla" = "~/scripts/bin/git_util --pull_all_dirs";
      "gpusha" = "~/scripts/bin/git_util --auto_commit --all";
      "gac" = "~/scripts/bin/git_util --auto_commit";
      "gsa" = "~/scripts/bin/git_util --status_all_dirs";
      "gclean" = "~/scripts/bin/git_util --clean_up";
      "gh-create" = "~/scripts/bin/git_util --create_push_gh_repo";
    };

    # Functions need to go in initExtra
    initExtra = ''

      # Non-login shells may not inherit Home Manager's session path.
      case ":$PATH:" in
        *":$HOME/.bun/bin:"*) ;;
        *) export PATH="$HOME/.bun/bin:$PATH" ;;
      esac
      export BUN_INSTALL="''${BUN_INSTALL:-$HOME/.bun}"

      # Set shell options
      set -o vi
      shopt -s cdspell
      bind 'set completion-ignore-case on'
      complete -d cd

      ${lib.optionalString pkgs.stdenv.hostPlatform.isLinux ''
        # FZF z function
        z() {
            local dir
            dir=$(fzf_go_to_path.sh)
            if [ -n "$dir" ]; then
                cd "$dir" && eza --color=always --icons=always --long --all --group-directories-first --git
            else
                echo "No directory selected."
            fi
        }
      ''}

      # Yazi function
      yy() {
        local tmp="$(mktemp -t "yazi-cwd.XXXXXX")"
        yazi "$@" --cwd-file="$tmp"
        if cwd="$(cat -- "$tmp")" && [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then
          cd -- "$cwd"
        fi
        rm -f -- "$tmp"
      }

      ${lib.optionalString pkgs.stdenv.hostPlatform.isLinux ''
        # Function to source files if they exist
        function source_if_exists {
          if test -r "$1"; then source "$1"; fi
        }

        # Source additional scripts, aliases, and exports
        source_if_exists "$HOME/scripts/bin/bash_util.sh"
        source_if_exists $HOME/nixos-config/bin/linux_scripts.sh
      ''}

      ${lib.optionalString pkgs.stdenv.hostPlatform.isLinux "source_if_exists $HOME/.bash-preexec.sh"}
      eval "$(uv generate-shell-completion bash)"

    '';
  };

}
