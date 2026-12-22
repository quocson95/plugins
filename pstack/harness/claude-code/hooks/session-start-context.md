You have pstack.

Read `{{skills}}/poteto-mode/SKILL.md` and follow it when a task meets any of these:

- it touches more than one file, or changes a signature other files call
- it involves a design or architecture choice
- it is a bug whose cause is not yet known, or a performance issue

It routes to the right pstack skill from there. For smaller tasks, such as a contained change to one file with an obvious test, a question, or a one-line edit, work directly and verify on the real artifact.

When the intent is already specific, read that skill instead, at `{{skills}}/<name>/SKILL.md`: `tdd`, `architect`, `how`, `why`, `arena`, `interrogate`. The `Skill` tool cannot load these skills.

User instructions (AGENTS.md, CLAUDE.md, direct requests) take precedence. Other session-start mandates still apply. Their skill checks run as before, and when a task meets the criteria above they route implementation through poteto-mode.
