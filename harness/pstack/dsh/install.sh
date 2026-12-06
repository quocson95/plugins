#!/bin/sh
# Installs this tree into DSH: links it at ~/.dsh/pstack, links each skill into ~/.dsh/skills,
# seeds ~/.dsh/pstack-models.md if missing, and updates the pstack block in ~/.dsh/AGENTS.md.
# Safe to rerun.
set -eu

tree=$(cd "$(dirname "$0")" && pwd)
root="${DSH_HOME:-$HOME/.dsh}"
mkdir -p "$root/skills"

ln -sfn "$tree" "$root/pstack"
for dir in "$tree"/skills/*/; do
  name=$(basename "$dir")
  target="$root/skills/$name"
  if [ -e "$target" ] && [ ! -L "$target" ]; then
    echo "skip $name: $target is a real directory" >&2
    continue
  fi
  ln -sfn "${dir%/}" "$target"
done

if [ ! -f "$root/pstack-models.md" ]; then
  printf '%s\n' "# pstack DSH model overrides (use list_subagent_models for valid routes)" "swarm workers: inherit-parent" > "$root/pstack-models.md"
fi

python3 - "$root/AGENTS.md" <<'PY'
import os, re, sys

agents_path = sys.argv[1]
existing = open(agents_path, "r", encoding="utf-8").read() if os.path.exists(agents_path) else ""

block = """<!-- pstack:dsh -->
## Subagents and Context Hygiene (dsh)
- Always prefer `subagent` (fresh, isolated context) over `subagent_fork` for exploration, reading large files/logs, running tests, diffs, reviews, and parallel tasks.
- Never use `subagent_fork` for parallel workers or routine tasks: it clones the entire parent conversation into every child and pins children to the parent model, rapidly burning API rate limits. Reserve `subagent_fork` only for a rare single follow-up that truly requires unspoken parent history.
- Keep `subagent` prompts self-contained with exact paths/line ranges, and instruct each subagent to return a terse summary rather than raw tool output or file dumps.
- For bulk exploration, log inspection, test execution, and routine edits via `subagent`, select a lighter allowed route via `list_subagent_models` (for example `router9/cx/gpt-6.1-terra` or `tokenrouter/deepseek/deepseek-v4.1-flash-1017-free`) when high reasoning on the primary model is unnecessary.

## pstack in DSH
- Invoke `poteto-mode` (or `principle-guard-the-context-window`, `how`, `why`, `architect`, `interrogate`) when a task touches multiple files, changes shared signatures, involves architecture choices, or investigates an unknown bug or perf issue.
- pstack skills use Cursor names (`Task`, `AskQuestion`, todolist, Cursor model slugs). Read `~/.dsh/pstack/docs/harness/dsh.md` once per session for the DSH mapping before following a pstack skill, and read `~/.dsh/pstack-models.md` for role model choices.
<!-- /pstack:dsh -->"""

pattern = re.compile(r"<!-- pstack:dsh -->.*?<!-- /pstack:dsh -->", re.DOTALL)
if pattern.search(existing):
    updated = pattern.sub(block, existing)
else:
    # Remove any unbracketed legacy block we wrote earlier if present.
    legacy = re.compile(r"\n*## Subagents and Context Hygiene \(dsh\).*", re.DOTALL)
    cleaned = legacy.sub("", existing).rstrip()
    updated = (cleaned + "\n\n" + block + "\n") if cleaned else (block + "\n")

with open(agents_path, "w", encoding="utf-8") as f:
    f.write(updated)
PY

echo "pstack linked into $root. Start a new DSH session to load it."
