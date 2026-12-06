# pstack ports

This fork of `cursor/plugins` adds ports of pstack to harnesses upstream does not cover. Upstream ships the Cursor plugin in `pstack/` and a Claude Code tree in `harness/pstack/claude-code/`. This fork adds a tree per port next to it.

| Port | Tree | Adapter |
| --- | --- | --- |
| omp | `harness/pstack/omp/` | `pstack/docs/harness/omp.md` |
| Antigravity | `harness/pstack/antigravity/` | `pstack/docs/harness/antigravity.md` |
| OpenCode | `harness/pstack/opencode/` | `pstack/docs/harness/opencode.md` |
| ZCode | `harness/pstack/zcode/` | `pstack/docs/harness/zcode.md` |
| DSH | `harness/pstack/dsh/` | `pstack/docs/harness/dsh.md` |

## How a port is built

A port is one folder here, `pstack/harness/<tree>/`, plus one adapter, `pstack/docs/harness/<tree>.md`. `scripts/generate-pstack-harness-trees.mjs` finds every folder that holds a `port.json` and builds `harness/pstack/<tree>/` from it. The tree gets every pstack skill, agent, and guide page, the adapter line in each skill that uses a Cursor name, the adapter, the README, and every file in the port folder except `port.json`.

`port.json` has three fields:

- `label` names the harness in prose, such as the adapter line `In OpenCode, read the OpenCode adapter`.
- `substitutions` lists `{ "from", "to" }` text replacements for a Cursor path the harness does not have. The generator fails when a `from` matches no file, so an upstream rewrite of that text cannot slip through.
- `version` lists the JSON files in the port folder whose `version` the generator sets from `pstack/plugin.json`. Their source value is a `0.0.0` placeholder. An upstream version bump needs no port edit.

The generator also fails when an adapter has no row for a Cursor name a skill uses. That is the check that catches a new Cursor tool or model upstream adds.

## Syncing upstream

```sh
scripts/sync-pstack-upstream.sh
```

The script fetches `upstream`, merges `upstream/main`, regenerates `harness/pstack/`, and runs every check CI runs. It stops at the first failure with the fix to make. A clean run leaves a merge commit and a regenerated tree to commit and push.

Conflicts land in the few upstream files this fork edits:

- `scripts/generate-pstack-harness-trees.mjs` holds the port discovery, the multi-tree loop, and the Claude Code overlay. Keep upstream's change, the `ports` discovery, and the `overlay` line on `CLAUDE_CODE`.
- `scripts/validate-plugins.mjs` holds the `.omp-plugin/marketplace.json` check.
- `pstack/README.md` and `pstack/docs/guide/01-setup.md` each hold one paragraph that links here. `pstack/README.md` also holds the `/session-summary` row in the skills table.
- `pstack/docs/guide/03-understand.md` holds the `/session-summary` section after the `/recall` one.
- `.github/workflows/validate-plugins.yml` holds the `push` trigger, two path lines, and the docs check step.
- `pstack/docs/harness/claude-code.md` holds the `session hook:` sentence in its Write rule.
- `pstack/README.md`, `pstack/docs/guide/01-setup.md`, and `pstack/skills/poteto-help/SKILL.md` name `quocson95/plugins` as the Claude Code marketplace and the public copy.

`pstack/harness/claude-code/` is not a port. It has no `port.json`, and the generator copies it over upstream's Claude Code tree. It holds this fork's Claude Code hooks: `hooks/session-start.mjs` injects the poteto-mode mandate from `hooks/session-start-context.md`, and `hooks/session-summary.mjs` runs the session-summary nudge and digest.

Every tree but Antigravity's reads a `session hook: off` line in its model sheet and then skips the mandate. Each adapter's Write rule tells `/setup-pstack` to keep that line.

Every other port file lives in this folder or under `pstack/docs/harness/`, which upstream never touches.

When the generator fails after a merge, the message names the fix:

- `adapter has no row for <name>` means upstream added a Cursor name. Add a row to each named adapter.
- `no text matches the substitution` means upstream rewrote the text a port replaces. Update `from` in that port's `port.json` to the new text, and `to` to match.

Then rerun the script, or `node scripts/generate-pstack-harness-trees.mjs` alone. Check each port in its harness with the steps below before you push.

## Adding a port

1. Write `pstack/docs/harness/<tree>.md`. Copy an existing adapter and map every row to the new harness.
2. Create `pstack/harness/<tree>/port.json`, plus the manifest and any session hook the harness needs.
3. Run `node scripts/generate-pstack-harness-trees.mjs` and fix what it reports.
4. Add the port to the table above and a section below.

## omp

The extension `extensions/pstack.ts` injects the poteto-mode mandate and the adapter pointer into every session. `.omp-plugin/plugin.json` is the manifest omp reads. The tree ships no Agent Plugins root `plugin.json`, because omp routes a root that declares that schema to a strict skill validator that rejects pstack's `disable-model-invocation` field.

Install:

```sh
omp plugin marketplace add quocson95/plugins
omp plugin install pstack-omp@quocson95-plugins
```

omp reads a Claude Code plugin registry at priority 70, the same as a marketplace install. If a Claude Code pstack is installed too, its skills win the shared names. Link the tree instead, which installs at priority 90:

```sh
omp plugin link <path-to>/harness/pstack/omp
```

Release a sync with `omp plugin marketplace update quocson95-plugins`, then `omp plugin upgrade pstack-omp@quocson95-plugins`.

Check:

```sh
omp -p --no-session "Which skills can you see? Name the pstack ones."
omp -p --no-session "Do you have pstack? Quote the mandate line you see."
omp -p --no-session "What subagent names are available to you?"
```

## Antigravity

`rules/AGENTS.md` carries the poteto-mode mandate and the adapter pointer. Antigravity inlines it into every session while the plugin is active. `plugin.json` is the manifest.

Install with `agy`:

```sh
agy plugin install https://github.com/quocson95/plugins/tree/pstack-antigravity
```

`agy` needs `plugin.json` at the root of the repository it clones, so `.github/workflows/publish-pstack-antigravity.yml` splits `harness/pstack/antigravity/` onto the `pstack-antigravity` branch on every push to `main` that changes it. Rerun the install command to update.

Antigravity hides every skill whose frontmatter sets `disable-model-invocation: true`, so `port.json` strips that line. Every pstack skill is model-invocable in Antigravity.

Or copy the tree into a workspace or for every project:

```sh
mkdir -p .agents/plugins && cp -r <path-to>/harness/pstack/antigravity .agents/plugins/pstack
mkdir -p ~/.gemini/config/plugins && cp -r <path-to>/harness/pstack/antigravity ~/.gemini/config/plugins/pstack
```

Without the plugin bundle, copy `skills/*` into `.agents/skills/` and `rules/AGENTS.md` to `.agents/rules/pstack.md`.

## OpenCode

`server.ts` is the OpenCode plugin. It registers every skill and one `/name` command per skill, registers `poteto-agent` and `comment-sicko` as subagents, and injects the mandate into each main session plus the adapter pointer and `~/.config/opencode/pstack-models.md` into every session. `package.json` names `server.ts` in `exports`. The plugin needs no dependencies and no build, because its `@opencode/plugin` import is type-only.

Install from Git, or point a config at a checkout:

```sh
opencode plugin add 'github:quocson95/plugins#main::path:harness/pstack/opencode'
```

```jsonc
// ~/.config/opencode/opencode.jsonc, or a project opencode.jsonc
{ "plugins": ["/absolute/path/to/harness/pstack/opencode"] }
```

OpenCode also loads skills from `.agents/skills/`, `.claude/skills/`, and `.opencode/skills/`, and those win over a plugin's skill with the same name. If another harness's pstack copy sits there, the model gets that copy, which names the wrong adapter. Remove it, or keep pstack in one place.

The plugin injects the model sheet itself. Remove any `pstack-models.md` entry from `instructions` in `opencode.json(c)`, or the sheet arrives twice. The sheet's `session hook: off` line stops the mandate.

Check in a scratch project. `opencode api` talks to the background service, and the header points it at the project:

```sh
mkdir -p /tmp/pstack-check && cd /tmp/pstack-check && git init -q
echo '{ "plugins": ["<path-to>/harness/pstack/opencode"] }' > opencode.json
opencode api get /api/agent -H "x-opencode-directory:$PWD" | jq '[.data[] | select(.mode == "subagent") | .id]'
opencode api get /api/command -H "x-opencode-directory:$PWD" | jq '[.data[].name]'
grep 'plugin.id=pstack' ~/.local/share/opencode/log/opencode.log | tail -3
```

The agents include `poteto-agent` and `comment-sicko`, and the commands include `poteto-mode`. A log line that says `disabled plugin after transform failure` names the field OpenCode rejected.

## ZCode

ZCode reads skills from `~/.zcode/skills/` and runs `SessionStart` hooks from `~/.zcode/cli/config.json`. `install.sh` links the tree at `~/.zcode/pstack`, links each skill into `~/.zcode/skills/`, seeds `~/.zcode/pstack-models.md` when it is missing, and registers `hooks/pstack-session-start.sh`, which injects the mandate unless the sheet says `session hook: off`, plus the session-summary `SessionStart` and `Stop` hooks in `hooks/session-summary.mjs`. It replaces earlier pstack hook entries and leaves the rest of the config alone, so a rerun is safe.

Do not install pstack into `~/.agents/skills/` for ZCode. OpenCode reads that folder too, and its copy there would shadow the OpenCode plugin's.

Install:

```sh
git clone https://github.com/quocson95/plugins ~/.local/share/quocson95-plugins
sh ~/.local/share/quocson95-plugins/harness/pstack/zcode/install.sh
```

Release a sync with `git -C ~/.local/share/quocson95-plugins pull`, then rerun `install.sh` to link any new skill.

Check with `zcode skills list`. Every pstack skill shows as `(user/zcode)`. Then open a new session and ask it to quote the pstack mandate.

## DSH

DSH (`dsh` / `dsh-tui`) reads skills from `~/.dsh/skills/` (rank 400, taking precedence over `~/.agents/skills/` at rank 500) and global instructions from `~/.dsh/AGENTS.md`. `install.sh` links the tree at `~/.dsh/pstack`, links each skill into `~/.dsh/skills/`, seeds `~/.dsh/pstack-models.md` when missing, and idempotently writes the `<!-- pstack:dsh -->` block into `~/.dsh/AGENTS.md` (which also enforces `subagent` fresh context over `subagent_fork` so children do not clone parent history and hit rate limits).

Because DSH hides skills with `disable-model-invocation: true` from both the catalog and the `skill` tool, `port.json` strips that line so every pstack skill can be loaded by the model or invoked with `/<name>`.

Install:

```sh
sh <path-to>/harness/pstack/dsh/install.sh
```

Release a sync with `git pull`, regenerate `harness/pstack/`, and rerun `install.sh`.

## Session summaries

The `session-summary` skill ships in every tree. It writes a summary of the session to a folder the user picks once. `skills/session-summary/scripts/summary-dir.mjs` stores that folder in `~/.config/pstack/session-summary.json`, so the skill and every hook share it. `PSTACK_SESSION_SUMMARY_DIR` overrides it for one shell. Each project gets its own subfolder, named after its git root.

Each harness with hooks runs two of them. While no folder is saved, a session-start nudge asks the model to get one from the user, or `off`. A hook cannot ask the user itself, so the digest skips until a folder is saved. The digest lists the prompts, the files edited, the shell command count, and the last reply. `skills/session-summary/scripts/digest.mjs` renders and saves it, so each harness only reads its own transcript. The file is named by the session's start, so a harness with no session-end event rewrites the same file after every turn.

| Harness | Nudge | Digest | Source |
| --- | --- | --- | --- |
| Claude Code | `SessionStart` hook | `SessionEnd` hook | `pstack/harness/claude-code/hooks/session-summary.mjs` reads the transcript JSONL. |
| omp | system prompt, main session | `session_shutdown` | `extensions/pstack.ts` reads the session manager's entries. omp gives the handler two seconds. |
| OpenCode | system prompt, main session | each `session.idle` | `server.ts` reads `session.context`. OpenCode has no session-end event. |
| ZCode | `SessionStart` hook | each `Stop` | `hooks/session-summary.mjs` reads `~/.zcode/cli/db/db.sqlite` read-only. ZCode has no session-end hook, and its `transcript_path` holds one message. |
| Antigravity | none | none | The skill only. |

The hooks need `node` on `PATH`. The ZCode hook needs Node 22.13 or later, for `node:sqlite`.

Change the folder with `node <tree>/skills/session-summary/scripts/summary-dir.mjs set <dir>`, or turn summaries off with `set off`.
