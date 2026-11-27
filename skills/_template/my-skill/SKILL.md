---
name: my-skill
description: "One sentence: WHAT it does and WHEN to use it (list the words a user would say). Hermes shows this line in the skill index, so it decides whether the skill gets loaded."
version: 0.1.0
author: local
license: MIT
platforms: [linux]
metadata:
  hermes:
    tags: [Example, Keyword, Another Keyword]
prerequisites:
  commands: [curl, jq]
---

# My skill

One paragraph of context: what system this talks to, what the user calls it.

Script: `~/.hermes/skills/<category>/my-skill/scripts/my-tool` (run it with the terminal tool).

## Read (no confirmation needed)

```bash
T=~/.hermes/skills/<category>/my-skill/scripts/my-tool
$T status        # one-screen summary
$T list 7        # items for the next 7 days
```

## Actions (state-changing: confirm with the user first)

```bash
$T do-thing <id>
```

## Rules / limits

- What the data can NOT tell (so the agent doesn't over-claim).
- Output format the user prefers (short, bullet points, local time...).
