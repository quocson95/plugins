# pstack in DSH

pstack skills use Cursor names. In DSH (`dsh` / `dsh-tui`), read this file once per session, then map each Cursor name in a skill with the tables below. `<pstack>` means the folder that holds `skills/` and `docs/` (installed at `~/.dsh/pstack`). If a Cursor field has no row, drop it and say so. Never pass a field or value the tool schema rejects.

## Tools

| Cursor | DSH |
| --- | --- |
| `Task` | `subagent` (fresh isolated context). Never use `subagent_fork` for pstack workers or parallel subtasks: `subagent_fork` clones the entire parent conversation into every child and forces the parent's model, rapidly hitting API rate limits. |
| `AskQuestion` | `ask_user_question`. |
| Open a todolist | `todo_write`. |
| Run another pstack skill (`/name` or "the **name** skill") | Call `skill` with `name: "<name>"`, or `read` `~/.dsh/skills/<name>/SKILL.md` (`<pstack>/skills/<name>/SKILL.md`). When telling the user to type it, write `/<name>`. |
| `Grep`, `Glob` | `grep`, `glob`. |
| `Read`, `Write`, `Edit` | `read`, `write`, `edit`. |
| `Bash` | `bash`. |
| Fetch a URL / Search the web | `web_fetch` / `web_search`. |

## Subagent fields

| Cursor | DSH |
| --- | --- |
| `subagent_type: generalPurpose` | Use `subagent` with no agent-type field. |
| `poteto-agent`, `comment-sicko` | DSH has no named agent registry on `subagent`. Use `subagent`, and for `comment-sicko` paste `<pstack>/agents/comment-sicko.md` into `prompt`. For `poteto-mode` workers, keep the first line `Read ~/.dsh/skills/poteto-mode/worker.md before anything else.` plus the goal and task. |
| `readonly: true` | Use `subagent` (fresh context), add "do not edit files" to `prompt`, and check `git status` afterward. |
| `readonly: false` | Use `subagent`. |
| `environment: "cloud"` | Create a git worktree (`git worktree add`) and pass its path as `cwd` on `subagent`. Never share one worktree across parallel writing workers. |
| `environment: "local"` | Omit `cwd` (inherits workspace) or pass the workspace path. |
| `cloud_base_branch: <b>` | Tell the worker to check out or branch from `<b>` in `prompt`. |
| `run_in_background: true` | Omit. `subagent` starts asynchronously, returns its `name` at once, and DSH delivers completion notices when it finishes. End your turn instead of polling when only waiting remains. |
| `resume` | Prefer a fresh `subagent` with prior findings pasted into `prompt` (matching poteto-mode's fresh-subagents-by-default rule), or use `send_message` to steer a continuable subagent by `name`. |
| `file_attachments` | List absolute paths in `prompt` so the child reads only what it needs. |

## Models

DSH validates child routes against `list_subagent_models` and rejects Cursor slugs. Call `list_subagent_models` before passing explicit `provider` / `model` / `reasoning_effort` on `subagent`.

| Cursor | DSH |
| --- | --- |
| `claude-<family>-<version>-<effort>[-fast]`, such as `claude-opus-5-5-xhigh` | Map through `~/.dsh/pstack-models.md` to an authorized DSH `provider` + `model` + `reasoning_effort`, or omit all three to inherit the parent route. Drop `-fast`. |
| `grok-*`, `gpt-*`, or another non-Claude slug | Map through `~/.dsh/pstack-models.md` to an authorized DSH `provider` + `model`, or omit to inherit the parent route. |
| `auto` or `inherit-parent` | Omit `provider`, `model`, and `reasoning_effort` on `subagent` so the child inherits the parent route. |
| The `pstack-models.mdc` rule, `~/.cursor/rules/pstack-models.mdc` | `~/.dsh/pstack-models.md` (mirrored into `~/.dsh/AGENTS.md` when run via `install.sh` or `setup-pstack`). |
| A role value `<provider>/<model> <effort>` | Pass `provider`, `model`, and `reasoning_effort` on `subagent`. |

For routine exploration, test runs, diffs, and verification in `subagent`, prefer a lighter authorized model from `list_subagent_models` (for example `cx/gpt-6.1-terra` or `deepseek/deepseek-v4.1-flash-1017-free`) rather than burning primary-model quota.

## setup-pstack

DSH auto-loads `~/.dsh/AGENTS.md`, not `.mdc` files. Follow `setup-pstack` with these changes:

- Detect. Call `list_subagent_models` to inspect every authorized `provider` and `model` (and each model's `reasoning_effort` levels).
- Defaults. Map roles to authorized `provider/model` routes (or `inherit-parent`), keeping lighter routes for `swarm workers` and verification.
- Write. Write `~/.dsh/pstack-models.md` with no frontmatter, then the comment lines, the `# budget` line, and one line per role. Mirror the role lines inside `~/.dsh/AGENTS.md` (inside the `<!-- pstack:dsh -->` block if present) so every new DSH session receives them automatically. Never touch `~/.claude/`.

## Paths

| Cursor | DSH |
| --- | --- |
| `.cursor/skills/`, `~/.cursor/skills/` | `.dsh/skills/`, `~/.dsh/skills/` (rank 400, taking precedence over `.agents/skills/` and `~/.agents/skills/` at rank 500). |
| `~/.cursor/plugins/`, `.cursor-plugin/plugin.json` | `~/.dsh/pstack/`. `install.sh` links `~/.dsh/pstack` and symlinks every skill into `~/.dsh/skills/`. |
| `.cursor/rules/*.mdc`, always-applied rules | `~/.dsh/AGENTS.md`, `~/.agents/AGENTS.md`, or repository `AGENTS.md` / `CLAUDE.md`. DSH never reads `.mdc` files. |
| `https://github.com/cursor/plugins/blob/main/pstack/<path>` | `<pstack>/<path>` when that file exists. Read the local copy and never fetch it. Give the user the URL when they need a link. |
| Transcripts in `~/.cursor/projects/<slug>/agent-transcripts/` | `~/.dsh/sessions/--<cwd>--/<sessionId>/session.v4.jsonl.zstd` (read via `zstdcat`, never raw binary). Read only the current workspace's folder. |

## Cursor-only features

DSH has no Cursor Automations, Bugbot, Cursor cloud agents, or built-in PR tool. When a step needs one, put one line in your reply, `Skipped in DSH: <step>. <reason>.`, then go on to the next step. Do not stop, ask, or retry. When a later step needs what the skipped step made, such as a URL or a key, leave a placeholder and name it in the line.

| Cursor | DSH |
| --- | --- |
| Cursor Automations: routines, `update_state` routine calls, `api2.cursor.sh/automations` webhooks, routine wakes, and `SendToUser` secret requests | Skip with the line. |
| Bugbot | Bugbot comments on a GitHub PR are ordinary review threads, so triage them with `gh pr view`. Skip a step that starts, waits for, or configures Bugbot when the PR has no Bugbot check or comment. |
| Cursor cloud agents | `environment: "cloud"` maps to a worktree + `cwd` on `subagent`, as in Subagent fields. Skip a step that needs the cloud agent dashboard or cloud VM itself. |
| A built-in PR tool | Use the forge command that the step gives, such as `gh pr create`. That is not a skip, so write no line. |
