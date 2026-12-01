#!/usr/bin/env bash
# Install LaunchAgent: every day at 02:00 local time, backup dirty project repos under $HOME.
set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "Mac only." >&2
  exit 1
fi

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
RUNNER="${ROOT}/deploy/nightly_session_backup.sh"
if [[ ! -x "$RUNNER" ]]; then
  chmod +x "$RUNNER"
fi

LABEL="com.alessandroarmiento.nightly-session-backup"
PLIST="${HOME}/Library/LaunchAgents/${LABEL}.plist"
mkdir -p "${HOME}/Library/LaunchAgents"

cat >"$PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>${LABEL}</string>
  <key>ProgramArguments</key>
  <array>
    <string>/bin/bash</string>
    <string>-lc</string>
    <string>${RUNNER}</string>
  </array>
  <key>StartCalendarInterval</key>
  <dict>
    <key>Hour</key>
    <integer>2</integer>
    <key>Minute</key>
    <integer>0</integer>
  </dict>
  <key>StandardOutPath</key>
  <string>${HOME}/Library/Logs/nightly-session-backup.launchd.log</string>
  <key>StandardErrorPath</key>
  <string>${HOME}/Library/Logs/nightly-session-backup.launchd.log</string>
</dict>
</plist>
PLIST

launchctl bootout "gui/$(id -u)/${LABEL}" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PLIST"
echo "Installed ${PLIST} (daily 02:00 local time)."
echo "One-shot test: ${RUNNER}"