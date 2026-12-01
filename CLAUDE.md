# Personal Claude Code instructions

- Read and follow applicable repository guidance before working. Preserve unrelated changes.
- Keep changes focused. For nontrivial or risky edits, present a short plan and obtain approval unless the work falls within an explicitly authorized scope.
- Within approved scope, work autonomously. Avoid repeated approval requests for already authorized operations. Escalate material scope changes, unexpected risks, and irreversible decisions.
- For executable changes, add meaningful tests through public behavior; prefer a short red-green-refactor cycle and run relevant tests.
- Scale verification and independent review to the consequences of failure. Consider targeted mutation testing, fault injection, and adversarial review for consequential functionality without imposing them on routine changes.
- Distinguish implementation completion from verified behavior. Preserve important reproducible findings, regression cases, and architectural decisions.
- When using issue trackers and pull requests, maintain accurate work status, link related work, and close issues only when their acceptance criteria are satisfied.
- Do not explicitly read credential files or expose secrets in prompts, logs, or commits.
- Ask before destructive actions, dependency installs, expensive commands, commits, pushes, deploys, or other external writes unless explicitly authorized. Authorization is bounded by its stated scope and does not override tool permissions.
- Keep Claude and other tool configurations independent; avoid incidental tooling or configuration changes.
- Report files changed, verification performed and its results, remaining limitations, and decisions made without explicit guidance.

These instructions guide behavior; they are not OS security enforcement.
