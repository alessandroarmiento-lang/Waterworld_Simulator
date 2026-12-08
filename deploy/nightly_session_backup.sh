#!/usr/bin/env bash
# Mac only: 00:00 local (LaunchAgent) — backup_session in every project checkout under $HOME (implicit session close).
set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
  exit 0
fi

export PATH="${HOME}/bin:/usr/local/bin:/opt/homebrew/bin:/usr/bin:/bin:${PATH:-}"

LOG_DIR="${HOME}/Library/Logs"
mkdir -p "$LOG_DIR" 2>/dev/null || true
LOG="${LOG_DIR}/nightly-session-backup.log"
ts() { date '+%Y-%m-%d %H:%M:%S'; }
log() { echo "$(ts)  $*" | tee -a "$LOG" >&2; }

log "START nightly scan"

CHAT_SYNC="$(dirname "$0")/chat_archive_sync.sh"
if [[ -x "$CHAT_SYNC" ]]; then
  log "CHAT_ARCHIVE sync"
  "$CHAT_SYNC" >>"$LOG" 2>&1 || log "WARN chat archive sync failed"
fi

HOME_DIR="${HOME}"
ran=0
skipped=0

while IFS= read -r gitdir; do
  root="$(dirname "$gitdir")"
  pending_sync="${root}/deploy/nightly_pending_sync.sh"
  if [[ -x "$pending_sync" ]]; then
    log "PENDING_SYNC ${root}"
    "$pending_sync" >>"$LOG" 2>&1 || log "WARN pending_sync failed ${root}"
  fi
  script="${root}/deploy/nightly_repo_close.sh"
  if [[ ! -x "$script" ]]; then
    script="${root}/deploy/backup_session.sh"
  fi
  if [[ ! -x "$script" ]]; then
    continue
  fi
  log "RUN ${root}"
  if "$script" >>"$LOG" 2>&1; then
    ran=$((ran + 1))
  else
    log "WARN failed ${root}"
    skipped=$((skipped + 1))
  fi
done < <(
  find "$HOME_DIR" -maxdepth 4 -type d -name .git 2>/dev/null \
    | while read -r d; do
        rel="${d#$HOME_DIR/}"
        [[ "$rel" == Library/* ]] && continue
        [[ "$rel" == .Trash/* ]] && continue
        [[ "$rel" == */node_modules/* ]] && continue
        [[ "$rel" == */.cache/* ]] && continue
        echo "$d"
      done
)

log "DONE nightly ran=${ran} warn=${skipped}"
exit 0