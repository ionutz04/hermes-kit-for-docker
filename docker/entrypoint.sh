#!/usr/bin/env bash
# hermes-kit container entrypoint.
#   gateway (default)  run the Hermes messaging gateway as the main process
#   idle               keep the container up without the gateway (first-time setup, debugging)
#   <anything else>    exec it as-is (e.g. `bash`)
# KIT_MODE=idle in docker/.env forces idle mode without editing the compose file.
set -euo pipefail

mode="${1:-gateway}"
[ "${KIT_MODE:-}" = "idle" ] && mode=idle

case "$mode" in
  gateway)
    shift || true
    started=$(date +%s)
    # Not exec'd: if the gateway dies right away (typically: no model provider configured yet)
    # we pause before exiting so Docker's restart policy doesn't spin in a tight loop.
    set +e
    hermes gateway run --external-supervisor -v "$@"
    rc=$?
    set -e
    if [ $(( $(date +%s) - started )) -lt 30 ]; then
      echo "[kit] gateway exited after <30s (rc=$rc). Is a model provider configured?" >&2
      echo "[kit] run './kit hermes setup' (or set KIT_MODE=idle in docker/.env); retrying in 60s" >&2
      sleep 60
    fi
    exit "$rc"
    ;;
  idle)
    echo "[kit] idle mode: gateway not started. Use './kit shell' or './kit hermes ...'."
    exec sleep infinity
    ;;
  *)
    exec "$@"
    ;;
esac
