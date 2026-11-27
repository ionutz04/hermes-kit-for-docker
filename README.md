# hermes-kit

A reusable template for running [Hermes Agent](https://github.com/NousResearch/hermes-agent)
(Nous Research) in Docker, with **declarative MCP connectors**, versioned **skills**, and one
CLI (`./kit`) that wires any MCP server into Hermes: config, secrets, installs, skills, memory
pointers, connection tests and gateway restart.

```
clone ─► ./kit init ─► fill secrets ─► ./kit up ─► ./kit hermes setup ─► pair messaging ─► ./kit add ─► ./kit sync
```

## Quick start

```bash
git clone <your-fork> my-agent && cd my-agent
./kit init                   # docker/.env (uid/gid/TZ auto-filled) + connectors/.env from templates
$EDITOR docker/.env          # optional: names, time zone, Tailscale
./kit up                     # builds the image (a few minutes the first time) and starts it
./kit hermes setup           # choose a model provider / log in (interactive)
./kit hermes whatsapp        # or: ./kit hermes gateway setup  (Telegram, Discord, email, ...)
./kit sync                   # push connectors, skills and memory pointers into Hermes
./kit doctor                 # everything green?
```

Optional: `./kit claude` to log in to Claude Code inside the container (its whole state lives
in the `claude-config` volume, `CLAUDE_CONFIG_DIR=~/.claude`).

## Add any MCP server in 3 commands

```bash
./kit add notes --stdio "npx -y @example/notes-mcp" --env NOTES_TOKEN --enable -y   # 1. declare
$EDITOR connectors/.env                                                              # 2. NOTES_TOKEN=...
./kit sync                                                                           # 3. apply
```

Other shapes:

```bash
./kit add docs  --url https://mcp.example.com/mcp --header 'Authorization: Bearer ${DOCS_TOKEN}' --enable -y
./kit add crm   --url https://mcp.example.com/mcp --oauth --enable -y && ./kit sync && ./kit login crm
./kit catalog                                   # Nous-approved catalog shipped with Hermes
./kit add deepwiki --from-catalog --enable -y   # import a catalog entry as a kit connector
./kit add something                             # interactive: asks transport, command/url, secrets, install
```

`./kit sync` then: copies `connectors/.env` into a managed block of `~/.hermes/.env` → runs
install steps (npm / uv / apt / script, idempotent) → merges `mcp_servers` into
`~/.hermes/config.yaml` (backup first, only touching entries it owns) → syncs skills →
regenerates the connector pointer block in `MEMORY.md` → `hermes mcp test` for each →
restarts the gateway → `hermes sessions refresh-prompts` so live chats pick it all up.

## Commands

| Command | What it does |
|---|---|
| `init` | Create `docker/.env` and `connectors/.env` from templates (never overwrites). |
| `build` / `up` / `down` / `restart` | Compose lifecycle. `up` adds the Tailscale sidecar when `KIT_TAILSCALE=true`. Volumes survive `down`. |
| `logs [-f]`, `shell`, `status` | Logs, a bash shell in the container, containers + gateway status. |
| `hermes <args>`, `claude <args>` | Run any Hermes / Claude Code command inside (`./kit hermes cron list`, `./kit hermes model`). |
| `list` | Connectors: enabled, transport, secrets present, in config, skill. |
| `add <name> [flags]` | Scaffold `connectors/<name>/` (flags, interactive, or `--from-catalog`). Updates `.env.example` and appends empty keys to `connectors/.env`. |
| `enable` / `disable <names>` | Flip `enabled:` (then `sync`). |
| `catalog` | List the Hermes MCP catalog. |
| `sync [names]` | Everything above. `--dry-run`, `--no-install`, `--reinstall`, `--no-test`, `--no-restart`, `--force`. |
| `render [--diff]` | Print the `mcp_servers` block kit would write / the diff against config.yaml. |
| `install [names]`, `test [names]` | Just the install steps / just the MCP connection tests. |
| `login <name>` | `hermes mcp login` for OAuth connectors, then gateway restart. |
| `env` | Regenerate `connectors/.env.example` from all connectors; add missing keys to `connectors/.env`. |
| `doctor [--no-test]` | Host checks (docker, env files, nothing secret tracked by git, container health) + container checks (runtimes, model provider, gateway, secrets, installs, config drift, skills listed, MEMORY.md size and pointer block, MCP tests). Exit 1 on failure. |
| `export` / `restore` | Container state ↔ `state/` (config, memories, cron, scripts, skills) and `secrets/` (credentials, sessions, tokens). Both git-ignored. |

## Layout

```
kit                        host CLI (bash): docker compose + calls tools/kitctl.py in the container
docker/
  Dockerfile               Debian + Hermes + Claude Code + Himalaya + node/npm + uv + python3/ruamel
  docker-compose.yml       hermes service (gateway as PID 1 child, init, healthcheck, volumes)
  docker-compose.tailscale.yml   optional sidecar (loaded when KIT_TAILSCALE=true)
  entrypoint.sh            gateway | idle | <cmd>
  .env.example             names, uid/gid, TZ, KIT_MODE, Tailscale
connectors/
  _template/               annotated connector.yaml
  fetch/ filesystem/ github/ linear/ email/    examples (only fetch is enabled)
  .env.example             generated: every secret name any connector declares
  README.md                schema + how secrets flow
skills/
  _template/my-skill/      skill template (SKILL.md + scripts/)
  kit/kit-admin/           tells the agent how this install is managed
  README.md                how to write a skill
tools/
  kitctl.py                the engine (python3, runs inside the container)
  export.sh restore.sh     backup / restore
```

## Architecture

```
 host                                   container "hermes" (user agent, uid = yours)
 ─────                                  ──────────────────────────────────────────
 ./kit ──docker compose exec──────────► python3 ~/workspace/tools/kitctl.py
   │                                       │ reads   ~/workspace/connectors/*/connector.yaml
   │                                       │ writes  ~/.hermes/config.yaml   (mcp_servers)
 repo (bind mount ~/workspace) ◄───────────┤         ~/.hermes/.env          (kit block)
                                           │         ~/.hermes/skills/...    (rsync)
                                           │         ~/.hermes/memories/MEMORY.md (pointer block)
                                           │         ~/.hermes/kit-state.json (what kit owns)
                                           ▼
                              hermes gateway run (main process) ──spawns──► MCP servers (stdio)
                                           │                     ──https──► remote MCP servers
                                           ▼
                              WhatsApp / Telegram / ... ◄──► you
```

Volumes: `hermes-home` (~/.hermes: config, keys, memory, sessions, skills), `claude-config`,
`kit-tools` (~/.kit: npm/uv tools installed by connectors, so they survive re-creation),
`mail-config`, `ssh-config`, plus `tailscale-state`/`tailscale-sock` with the sidecar.

Note: Hermes itself is installed in the image under `~/.hermes/hermes-agent`; Docker copies it
into the `hermes-home` volume only when the volume is first created. Later image rebuilds do
not update an existing volume: update Hermes in place (`./kit hermes update`) instead.

### Memory pointers

Hermes loads `MEMORY.md` only at session start, and small models often ignore tools they are
not reminded of. `kit sync` keeps one entry in `MEMORY.md` between `[kit:connectors]` and
`[/kit:connectors]`, one line per enabled connector (its `memory:` field), and warns if the
file would exceed Hermes' 2,200-character limit. Your other entries are never modified.

### Tailscale (optional)

Set `KIT_TAILSCALE=true`, `TS_AUTHKEY=tskey-...`, `TS_HOSTNAME=...` in `docker/.env`, then
`./kit up` (it rebuilds with the CLI). The hermes service joins the sidecar's network
namespace, so the agent can `ssh`/`curl` tailnet hosts by MagicDNS name. Use an auth key:
without one, containerboot gives up on `tailscale up` after ~60 s and restarts with a new
login URL each time. Keep `TAILSCALE_VERSION` equal for the CLI and the sidecar image.

### First run without a model provider

The gateway needs a provider. Until you run `./kit hermes setup`, the entrypoint notices the
gateway exiting early and waits 60 s between restarts. Set `KIT_MODE=idle` in `docker/.env`
to keep the container up without starting the gateway.

## Security notes

- **Secrets are never committed.** Connector files hold only variable names; values live in
  `connectors/.env` (git-ignored, chmod 600) and in the `hermes-home` volume. `config.yaml`
  only ever contains `${VAR}` references. `state/` and `secrets/` from `kit export` are
  git-ignored too. `./kit doctor` fails if an `.env` file is tracked by git.
- **Read-only by default.** The email example starts Himalaya without `--allow-write` /
  `--allow-send`; the GitHub example sends `X-MCP-Readonly: true`; the filesystem example
  allow-lists read tools only. Writing, sending, deleting or paying are opt-in edits to the
  connector file. Content from email, web pages and repos is untrusted input: an inbox can
  contain instructions aimed at your agent.
- **Restrict who can talk to the bot** in the messaging platform settings (`hermes setup` /
  allowed users). The container user has passwordless sudo inside the container (for apt);
  remove the sudoers line in the Dockerfile if you don't want that.
- Only kit-owned entries are changed in `config.yaml`, with a timestamped backup each time.
- Never paste secrets into the chat; the agent's `kit-admin` skill tells it to ask you to put
  them in `connectors/.env` instead.

## Requirements

Docker with Compose v2.24+ (the Tailscale override uses `!reset`). Everything else (python3,
node, uv, jq) is inside the image; the host only needs bash and docker.
