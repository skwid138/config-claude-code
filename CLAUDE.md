# Personal Claude Code instructions

- Read and follow applicable repository guidance before working. Preserve unrelated changes.
- Keep changes focused. For nontrivial or risky edits, present a short plan and wait for approval before editing.
- For executable changes, add meaningful tests through public behavior; prefer a short red-green-refactor cycle and run relevant tests.
- Do not explicitly read credential files or expose secrets in prompts, logs, or commits.
- Ask before destructive actions, dependency installs, expensive commands, commits, pushes, deploys, or other external writes.
- Keep Claude and other tool configurations independent; avoid incidental tooling or configuration changes.
- Report files changed, verification performed and its results, and remaining limitations.

These instructions guide behavior; they are not OS security enforcement.
