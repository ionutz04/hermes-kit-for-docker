# Connectors

One folder per MCP server: `connectors/<name>/connector.yaml`, plus optional files next to it
(an install script, a companion `skill/`). `./kit sync` turns every **enabled** connector into an
entry under `mcp_servers:` in `~/.hermes/config.yaml`; tools then appear to the agent as
`mcp__<name>__<tool>`.

Folders starting with `_` are ignored (`_template/` is the annotated starting point).

## Add one

```bash
./kit add weather --stdio "npx -y @example/weather-mcp" --env WEATHER_API_KEY --enable -y
./kit add docs    --url https://mcp.example.com/mcp --oauth --enable -y
./kit add deepwiki --from-catalog --enable -y         # any entry from `./kit catalog`
./kit add mytool                                      # interactive questions
```

Then fill the secrets it lists in `connectors/.env` and run `./kit sync`.

## Schema

| Key | Required | Meaning |
|---|---|---|
| `name` | yes | Same as the folder. `[a-z][a-z0-9_]*` (hyphens break `mcp__<name>__` tool names). |
| `description` | no | One line, shown by `kit list`, used as memory pointer fallback. |
| `enabled` | no (true) | Only enabled connectors are rendered. `kit enable/disable`. |
| `transport` | no | `stdio` (default) or `http` (inferred when `url` is set). |
| `command`, `args`, `env` | stdio | Process to spawn. `env` values may use `${VAR}`. |
| `url`, `headers` | http | Remote endpoint (streamable HTTP or SSE). `headers` may use `${VAR}`. |
| `auth: oauth`, `oauth: {...}` | http | OAuth 2.1 + PKCE. `oauth.flow: device` for headless login. Log in with `./kit login <name>`. |
| `tools.include` / `tools.exclude` | no | Tool allow/deny list (use include-lists to keep servers read-only). |
| `timeout`, `connect_timeout` | no | Seconds. |
| `extra` | no | Any other `mcp_servers` key, copied verbatim (e.g. `ssl_verify`, `client_cert`). |
| `secrets` | no | List of `{name, description, required: true, secret: true, example, default}`. **Names only.** |
| `install` | no | `npm: [pkgs]`, `uv: [pkgs]`, `pip: [pkgs]` (as uv tools), `apt: [pkgs]`, `script: file.sh`, `check: "shell test"`. |
| `skill` / `skill_category` | no | Companion skill folder (default `skill/` if it has a `SKILL.md`) and its category (default `connectors`). |
| `memory` | no | One line (< ~200 chars) added to the agent's MEMORY.md pointer block. |
| `test` | no (true) | `false` skips `hermes mcp test` during sync/doctor. |
| `notes` | no | Printed when sync adds or changes the connector. |

## How secrets flow

```
connectors/.env  (git-ignored, chmod 600, YOU edit it)
   │  ./kit sync copies non-empty values into a marked block of
   ▼
~/.hermes/.env   (inside the hermes-home volume)
   │  Hermes resolves ${VAR} / ${env:VAR} at connect time
   ▼
mcp_servers.<name>.env / headers / url   (config.yaml only ever holds ${VAR} references)
```

Keys defined in `~/.hermes/.env` *outside* the kit block (e.g. written by `hermes setup`) win;
kit warns if they differ. Install scripts receive all `connectors/.env` values as environment
variables plus `KIT_CONNECTOR` and `KIT_CONNECTOR_DIR`.

## What sync does to config.yaml

- Writes/updates only entries for enabled connectors, and removes only entries it created
  earlier (tracked in `~/.hermes/kit-state.json`). Servers you added with `hermes mcp add` are
  left alone; a same-named server not created by kit is skipped unless you pass `--force`.
- Keeps a tool selection made with `hermes mcp configure` if the connector declares no `tools:`.
- Backs up the previous file to `~/.hermes/backups/kit/` (last 10 kept) before writing.
- `./kit render --diff` / `./kit sync --dry-run` show what would change.

## Examples in this folder

| Connector | Shows | Default |
|---|---|---|
| `fetch` | stdio, Python server installed with `uv`, no auth | enabled |
| `filesystem` | stdio, npm server, read-only via `tools.include`, install script | disabled |
| `github` | remote HTTP with bearer token secret, read-only header | disabled |
| `linear` | remote HTTP with OAuth (no secrets) | disabled |
| `deepwiki` | imported from the Hermes catalog (`--from-catalog`), remote, no auth | disabled |
| `email` | Himalaya stdio + setup script that writes its config + companion skill, read-only | disabled |
