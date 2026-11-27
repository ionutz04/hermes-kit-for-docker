#!/usr/bin/env bash
# Runs inside the container during `kit sync` / `kit install filesystem`.
# Available: KIT_CONNECTOR, KIT_CONNECTOR_DIR, and every value from connectors/.env.
set -euo pipefail
mkdir -p /home/agent/workspace/data
