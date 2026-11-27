#!/usr/bin/env bash
# Container state -> repo. Run via `./kit export` (executes inside the container).
#   state/    non-secret config: Hermes config.yaml, SOUL.md, memories, cron, scripts, hooks,
#             plugins, locally created skills; Claude Code settings; Himalaya config
#   secrets/  credentials: ~/.hermes/.env, auth.json, platform sessions (WhatsApp...), MCP OAuth
#             tokens, Claude login, Himalaya *.pass, ~/.ssh
# BOTH folders are git-ignored by default: memories and config can contain personal data.
# If you keep your kit in a PRIVATE repo you may un-ignore state/ to version it.
set -euo pipefail
REPO="${KIT_REPO:-$HOME/workspace}"
H="$HOME/.hermes"; C="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"; M="$HOME/.config/himalaya"
ST="$REPO/state"; S="$REPO/secrets"
cp_if()   { if [ -e "$1" ]; then mkdir -p "$(dirname "$2")"; cp -a "$1" "$2"; fi; }
sync_dir(){ if [ -d "$1" ]; then mkdir -p "$2"; rsync -a --delete "${@:3}" "$1/" "$2/"; fi; }

mkdir -p "$ST"
# --- Hermes ---
cp_if "$H/config.yaml"     "$ST/hermes/config.yaml"
cp_if "$H/SOUL.md"         "$ST/hermes/SOUL.md"
cp_if "$H/kit-state.json"  "$ST/hermes/kit-state.json"
sync_dir "$H/memories"     "$ST/hermes/memories" --exclude '*.lock'
sync_dir "$H/scripts"      "$ST/hermes/scripts"
sync_dir "$H/hooks"        "$ST/hermes/hooks"
sync_dir "$H/plugins"      "$ST/hermes/plugins"
sync_dir "$H/cron"         "$ST/hermes/cron"     --exclude '*.db*' --exclude output --exclude 'ticker_*' --exclude '.*.lock'
# skills: only local ones (bundled/hub skills come back with Hermes itself)
sync_dir "$H/skills"       "$ST/hermes/skills"   --exclude .curator_state --exclude '.usage*' --exclude '.hub' --exclude '*.lock'
[ -f "$H/.env" ] && sed -E 's/^([A-Za-z0-9_]+)=.*/\1=/' "$H/.env" > "$ST/hermes/env.keys"   # key names only
# --- Claude Code / Himalaya ---
cp_if "$C/settings.json"   "$ST/claude/settings.json"
sync_dir "$C/agents"       "$ST/claude/agents"
sync_dir "$C/commands"     "$ST/claude/commands"
cp_if "$M/config.toml"     "$ST/himalaya/config.toml"

# --- Secrets ---
mkdir -p "$S"; chmod 700 "$S"
cp_if "$H/.env"                "$S/hermes/.env"
cp_if "$H/auth.json"           "$S/hermes/auth.json"
sync_dir "$H/mcp-tokens"       "$S/hermes/mcp-tokens"
sync_dir "$H/whatsapp/session" "$S/hermes/whatsapp/session"
sync_dir "$H/platforms"        "$S/hermes/platforms"
sync_dir "$H/pairing"          "$S/hermes/pairing"
for f in "$M"/*.pass; do [ -e "$f" ] && cp_if "$f" "$S/himalaya/$(basename "$f")"; done
cp_if "$C/.credentials.json"   "$S/claude/.credentials.json"
cp_if "$C/.claude.json"        "$S/claude/.claude.json"
sync_dir "$HOME/.ssh"          "$S/ssh"
chmod -R go-rwx "$S"
echo "Export done: state -> $ST, secrets -> $S (both git-ignored)"
