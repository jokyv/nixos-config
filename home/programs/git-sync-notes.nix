{
  config,
  pkgs,
  lib,
  ...
}:

let
  vaultPathFile = config.sops.secrets.notes_path.path;

  git-sync-notes-script = pkgs.writeShellApplication {
    name = "git-sync-notes";
    runtimeInputs = with pkgs; [
      coreutils
      git
      git-crypt
      libnotify
      openssh
    ];
    inheritPath = false;
    text = syncNotes;
  };

  syncNotes = ''
    log() {
      echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" >&2
    }

    if ! VAULT=$(tr -d '\n' < "${vaultPathFile}") || [ -z "$VAULT" ]; then
      log "ERROR: SOPS secret notes_path is missing, unreadable, or empty"
      exit 1
    fi

    # If VAULT is not absolute, prepend $HOME
    case "$VAULT" in
      /*) : ;;
      *) VAULT="$HOME/$VAULT" ;;
    esac

    if [ ! -d "$VAULT/.git" ]; then
      log "ERROR: Vault directory '$VAULT' is not a git repository"
      exit 1
    fi

    cd "$VAULT"

    branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "main")
    log "Current branch: $branch"

    # Fetch with retry logic
    fetch_attempts=3
    fetch_success=0
    for i in $(seq 1 $fetch_attempts); do
      if git fetch origin "$branch"; then
        fetch_success=1
        break
      fi
      log "Git fetch failed (attempt $i/$fetch_attempts), retrying in 2 seconds..."
      sleep 2
    done

    if [ $fetch_success -ne 1 ]; then
      log "ERROR: Git fetch failed after $fetch_attempts attempts"
      exit 1
    fi

    needs_commit=0
    needs_pull=0
    needs_push=0

    [ -n "$(git status --porcelain)" ] && needs_commit=1
    [ "$(git rev-list --count "HEAD..origin/$branch" 2>/dev/null || echo 0)" -gt 0 ] && needs_pull=1
    [ "$(git rev-list --count "origin/$branch"..HEAD 2>/dev/null || echo 0)" -gt 0 ] && needs_push=1

    log "Status: commit=$needs_commit pull=$needs_pull push=$needs_push"

    if [ $needs_commit -eq 0 ] && [ $needs_pull -eq 0 ] && [ $needs_push -eq 0 ]; then
      log "Already synchronized – nothing to do"
      notify-send -u low "Git sync" "Already synchronized – nothing to do" 2>/dev/null || true
      exit 0
    fi

    if [ $needs_commit -eq 1 ]; then
      git add -A
      if git diff-index --cached --quiet HEAD --; then
        log "No changes to commit after staging"
        needs_commit=0
      else
        git commit -m "Auto-backup: $(date)"
        log "Committed changes"
        # After committing, we now have unpushed commits
        needs_push=1
      fi
    fi

    if [ $needs_pull -eq 1 ]; then
      log "Pulling changes from origin/$branch..."
      if ! git rebase "origin/$branch"; then
        log "ERROR: Rebase failed"
        exit 1
      fi
    fi

    if [ $needs_push -eq 1 ]; then
      log "Pushing to origin/$branch..."
      if ! git push origin "$branch"; then
        log "ERROR: Push failed"
        exit 1
      fi
    fi

    actions=()
    [ $needs_commit -eq 1 ] && actions+=("committed")
    [ $needs_pull -eq 1 ] && actions+=("pulled")
    [ $needs_push -eq 1 ] && actions+=("pushed")
    action_str=$(IFS=", "; echo "$${actions[*]}")
    log "Sync completed: $action_str"
    notify-send -u normal "Git sync successful" "notes: $action_str" 2>/dev/null || true
  '';
in
{
  home.packages = with pkgs; [
    git-sync-notes-script
    libnotify
    git
  ];

  systemd.user.services.git-sync-notes = {
    Unit = {
      Description = "Auto-commit and push Obsidian vault changes to GitHub";
      After = [
        "network-online.target"
        "sops-nix.service"
      ];
      Wants = [ "network-online.target" ];
    };
    Service = {
      Type = "oneshot";
      Environment = [ "GIT_TERMINAL_PROMPT=0" ];
      ExecStart = "${git-sync-notes-script}/bin/git-sync-notes";
    };
  };

  systemd.user.timers.git-sync-notes = {
    Install = {
      WantedBy = [ "timers.target" ];
    };
    Timer = {
      OnCalendar = "hourly";
      Persistent = true;
    };
  };
}
