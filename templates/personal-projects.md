# Personal project conventions

These conventions supplement repository-specific instructions when adopted by a personal project.

## Planning and documentation

- Keep project plans in `.project-plans/`, using `yyyy-mm-dd_descriptive-kebab-case.md` filenames. Preserve the original creation date.
- Use `research/` and `archive/` subdirectories where appropriate.
- Maintain a living roadmap and avoid duplicate tracking documents.
- When using CONTEXT.md, keep it focused on the domain glossary and shared terminology.
- Record architectural decision records when a decision is difficult to reverse, surprising without context, and represents a meaningful trade-off.
- Promote durable, reproducible research into tracked documentation. Keep private planning material and sensitive artifacts out of public repositories.

## Engineering

- Prefer descriptive naming, meaningful public-behavior tests, small cohesive modules, and proportionate abstractions.
- Preserve useful development diagnostics and observability.
- Make small, independently meaningful Conventional Commits.
- Follow the repository's established merge strategy.
- Before developing reusable CLI tools, consult the applicable conventions in `~/code/scripts/docs/` when available.
- Keep project-specific tooling in its project. Propose extraction into shared tooling only when demonstrated reuse warrants it.

## Collaboration

- The owner determines product direction and approves material scope changes.
- The agent executes approved engineering work autonomously within the established boundaries.
- Keep issues, acceptance criteria, pull requests, and validation evidence synchronized.
