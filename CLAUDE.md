# Personal Claude Code instructions

- Read and follow applicable repository guidance before working. Preserve unrelated changes.
- Keep changes focused. For nontrivial or risky edits, present a short plan and obtain approval unless the work falls within an explicitly authorized scope.
- Within approved scope, work autonomously. Avoid repeated approval requests for already authorized operations. Escalate material scope changes, unexpected risks, and irreversible decisions.
- For executable changes, add meaningful tests through public behavior; prefer a short red-green-refactor cycle and run relevant tests.
- Scale verification and independent review to the consequences of failure. Consider targeted mutation testing, fault injection, and adversarial review for consequential functionality without imposing them on routine changes.
- Verify review findings before acting. Resolve targeted follow-up findings with proportionate verification rather than automatically repeating broad review cycles.
- Distinguish implementation completion from verified behavior. Preserve important reproducible research, models, counterexamples, regression cases, and architectural decisions with appropriate provenance and limitations. Treat caches as disposable.
- When using issue trackers and pull requests, maintain accurate work status and link related work. Use `Closes` or `Fixes` only when merging satisfies the issue's acceptance criteria; otherwise use non-closing references. Verify the intended PR base before recommending a merge.
- When contributing to upstream projects, prefer independent branches from recorded upstream revisions and a clean upstream mirror. Keep personal instructions and unrelated changes out of contributions. Obtain approval before publishing upstream.
- Do not explicitly read credential files or expose secrets in prompts, logs, or commits.
- Ask before destructive actions, dependency installs, expensive commands, commits, pushes, deploys, or other external writes unless explicitly authorized. Authorization is bounded by its stated scope and does not override tool permissions.
- Provide shell commands compatible with my configured shell and environment. Make assumptions about paths, command variants, and required shell options explicit.
- Keep Claude and other tool configurations independent; avoid incidental tooling or configuration changes.
- Report files changed, verification performed and its results, remaining limitations, and decisions made without explicit guidance.

These instructions guide behavior; they are not OS security enforcement.

- When explicitly creating reusable tooling, distinguish project-specific tools from tools intended for both accounts. Store shared authored tools outside cloud-synced directories, and verify both profiles discover them. Do not commit without permission.
