# Skills

A skill is a folder with a `SKILL.md` (YAML frontmatter + Markdown instructions) and optional
`scripts/`. Hermes lists every skill's `name` + `description` in the agent's system prompt and
loads the full `SKILL.md` only when a request matches, so skills cost almost nothing until used.

Layout here: `skills/<category>/<name>/SKILL.md`. `./kit sync` copies each one to
`~/.hermes/skills/<category>/<name>/` (rsync, so deleting a file here deletes it there).
Skills you remove from the repo are removed from Hermes on the next sync (only ones kit
created; skills the agent or the hub created are never touched). Folders starting with `_`
are ignored: `_template/my-skill/` is a copy-paste starting point.

Connector-specific skills can instead live in `connectors/<name>/skill/`; they are synced
only while that connector is enabled.

## Write one in 5 minutes

1. `cp -r skills/_template/my-skill skills/<category>/<name>` (category: `devops`,
   `productivity`, `email`, anything).
2. Edit the frontmatter:
   - `name`: unique, lowercase-hyphenated, equal to the folder name.
   - `description`: **the most important line.** Say what it does and when to use it, with
     the words users actually say ("deadlines", "server temperature", "what's due"). This is
     all the agent sees before deciding to load the skill.
   - `metadata.hermes.tags`: extra keywords. `prerequisites.commands`: binaries it needs.
   - `platforms: [linux]` (the container is Linux).
3. Body: short context, then copy-pasteable commands, split into **read** (safe) and
   **actions** (state-changing; tell the agent to confirm first), then rules and limits
   (what the data cannot tell, output style).
4. Put logic in `scripts/` (bash, or python via `uv run`), not in prose. Scripts should print
   compact text and read configuration from environment variables; put the values in
   `connectors/.env` (kit copies them into `~/.hermes/.env`). Never hard-code personal URLs,
   tokens or names.
5. `./kit sync`, then check `./kit hermes skills list` (or `./kit doctor`).

## Tips

- Small models skip tools they forget exist. For something the agent must always know about,
  add a one-line `memory:` pointer in a connector, or keep MEMORY.md entries short.
- Reference scripts by absolute path in the container:
  `~/.hermes/skills/<category>/<name>/scripts/<tool>`.
- Scheduled jobs: put a script in `~/.hermes/scripts/` and use
  `./kit hermes cron create "0 9 * * *" --script <file> --no-agent --deliver <platform:chat_id> --timezone <TZ>`
  (empty stdout = nothing is sent).
- Full format reference inside the container:
  `~/.hermes/hermes-agent/website/docs/user-guide/features/skills.md`.
