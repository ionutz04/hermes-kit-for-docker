---
name: kit-admin
description: "How this Hermes install is managed (hermes-kit): where MCP connectors, skills and secrets live, and how to add a new MCP server/integration or check that one works. Use when the user asks to connect a new service/tool/MCP, or why a tool is missing."
version: 1.0.0
author: hermes-kit
license: MIT
platforms: [linux]
metadata:
  hermes:
    tags: [MCP, Connectors, Integrations, Setup, Admin, hermes-kit]
prerequisites:
  commands: [python3]
---

# hermes-kit administration

This agent runs in a Docker container built from a hermes-kit repo, mounted at `~/workspace`.

- MCP servers are declared in `~/workspace/connectors/<name>/connector.yaml` and rendered into
  `~/.hermes/config.yaml` (`mcp_servers:`) by `kit sync`. Do not hand-edit kit-managed entries
  in config.yaml; edit the connector file instead.
- Secrets live in `~/workspace/connectors/.env` (git-ignored). Never print their values, never
  commit them, never ask the user to paste a secret into chat: ask them to put it in that file.
- Skills shipped with the kit live in `~/workspace/skills/<category>/<name>/`.

## Commands (run with the terminal tool)

```bash
K="python3 ~/workspace/tools/kitctl.py"
$K list                       # connectors, enabled, secrets present, in config
$K doctor                     # full health check incl. MCP connection tests
$K test <name>                # test one MCP server
$K add <name> --stdio "npx -y @scope/server" --enable -y          # local server
$K add <name> --url https://host/mcp --oauth --enable -y          # remote OAuth server
$K add <name> --from-catalog <catalog-name> --enable -y           # Nous-approved catalog
$K catalog                    # list the catalog
$K sync --no-test             # apply connectors (config, skills, memory pointers)
```

After `sync`, new MCP tools are only visible after the gateway restarts or `/reload-mcp`.
Tell the user to run `./kit sync` (or `./kit restart`) on the host, or use `/reload-mcp` in chat.
Never enable `--allow-send`-style write/send permissions without the user explicitly asking.
