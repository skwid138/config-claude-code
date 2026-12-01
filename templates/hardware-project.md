# Hardware and embedded project conventions

These conventions supplement the repository's instructions when adopted by a hardware or embedded project.

## Safety and authorization

- Prefer reversible software, firmware, and removable hardware changes.
- Physical writes, flashing, erasure, electrical modifications, and destructive experiments require explicit, operation-specific authorization.
- Approval for one stage does not authorize subsequent stages, destructive retries, or rollback.
- Run documented preflight safeguards before an approved destructive operation. Never bypass or weaken them.
- Stop when an unexpected condition invalidates a safety assumption or materially changes the risk.
- Establish a verified recovery path before modifying persistent device state.
- Treat irreversible hardware security changes, eFuse programming, and disabling recovery interfaces as non-goals unless the project explicitly establishes otherwise.
- Verify electrical, radio, power, and hardware compatibility constraints before relevant physical operations.

## Evidence and validation

- Distinguish implemented, automatically validated, and physically validated behavior.
- Identify material claims as source-verified, measured, inferred, unresolved, or requiring physical validation.
- Record relevant hardware revisions, firmware versions, toolchain versions, upstream commits, and reproducible test procedures.
- Never claim successful physical validation based solely on a build, simulation, or host test.
- Preserve important failure evidence before attempting recovery or repair.

## Engineering

- Design hardware access behind appropriately narrow interfaces.
- Prefer host-side testing and deterministic fault injection for persistence, recovery, and transaction logic where practical.
- Preserve significant counterexamples as regression tests.
- Keep ordinary CI lightweight; reserve expensive randomized or exhaustive experiments for appropriate validation runs.
- Measure firmware size, RAM usage, and other consequential resource constraints against established baselines.
- Preserve meaningful logging, assertions, diagnostics, and explicit runtime safety checks.
- Prefer pinned, reproducible toolchains and offline-capable builds.

## Privacy and recovery

- Keep device identities, private keys, credentials, raw flash images, and sensitive inventories outside public repositories.
- Use synthetic fixtures for tests.
- Verify backup integrity and device correspondence before restoration.
- Do not overwrite the only verified recovery copy.
