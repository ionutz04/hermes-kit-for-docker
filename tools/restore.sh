#!/usr/bin/env bash
# Repo -> container state. Run via `./kit restore` (executes inside the container; ./kit
# restarts the container afterwards). Existing files are backed up to ~/.hermes/backups/kit/.
set -euo pipefail
REPO="${KIT_REPO:-$HOME/workspace}"
H="$HOME/.hermes"; C="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"; M="$HOME/.config/himalaya"
ST="$REPO/state"; S="$REPO/secrets"
[ -d "$ST" ] || [ -d "$S" ] || { echo "nothing to restore: no state/ or secrets/ in $REPO"; exit 1; }
B="$H/backups/kit/restore-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$B"
put()    { if [ -e "$1" ]; then mkdir -p "$(dirname "$2")"; [ -e "$2" ] && cp -a "$2" "$B/" ; cp -a "$1" "$2"; echo "  restored $2"; fi; }
putdir() { if [ -d "$1" ]; then mkdir -p "$2"; rsync -a "$1/" "$2/"; echo "  restored $2/"; fi; }

put    "$ST/hermes/config.yaml"    "$H/config.yaml"
put    "$ST/hermes/SOUL.md"        "$H/SOUL.md"
put    "$ST/hermes/kit-state.json" "$H/kit-state.json"
for d in memories skills hooks plugins scripts cron; do putdir "$ST/hermes/$d" "$H/$d"; done
put    "$ST/himalaya/config.toml"  "$M/config.toml"
put    "$ST/claude/settings.json"  "$C/settings.json"
putdir "$ST/claude/agents"         "$C/agents"
putdir "$ST/claude/commands"       "$C/commands"

if [ -d "$S" ]; then
  put    "$S/hermes/.env"              "$H/.env"
  put    "$S/hermes/auth.json"         "$H/auth.json"
  putdir "$S/hermes/mcp-tokens"        "$H/mcp-tokens"
  putdir "$S/hermes/whatsapp/session"  "$H/whatsapp/session"
  putdir "$S/hermes/platforms"         "$H/platforms"
  putdir "$S/hermes/pairing"           "$H/pairing"
  putdir "$S/himalaya"                 "$M"
  put    "$S/claude/.credentials.json" "$C/.credentials.json"
  put    "$S/claude/.claude.json"      "$C/.claude.json"
  if [ -d "$S/ssh" ]; then putdir "$S/ssh" "$HOME/.ssh"; chmod 700 "$HOME/.ssh"; chmod 600 "$HOME"/.ssh/id_* "$HOME/.ssh/config" 2>/dev/null || true; fi
  chmod 600 "$M"/*.pass "$H/.env" "$H/auth.json" 2>/dev/null || true
else
  echo "No secrets/: log in again (./kit hermes setup, platform pairing, ./kit login <oauth connector>)."
fi
echo "Restore done (previous files in $B)."
