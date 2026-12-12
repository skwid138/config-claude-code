# Claude Code account switching

This repository keeps the authored Claude Code configuration and the small account-switching entrypoint. Plain `claude` remains the default account using `~/.claude`. The explicit `claude-personal` alias starts Claude with `~/.claude-personal`; it does not change the default account or create that profile automatically. The launcher refuses a missing or symlinked personal profile root.

The checkout is expected at `$HOME/.claude`. The personal profile is local, outside Git, and must be prepared before using the alias.

## Shared and separate data

| Shared from `~/.claude` into `~/.claude-personal` | Kept account-specific |
| --- | --- |
| `CLAUDE.md`, `settings.json`, `templates/` | Credentials, including the config-directory-specific macOS Keychain entry |
| `projects/` (transcripts and auto memory), `history.jsonl` | `.claude.json`, personal MCP servers and trust decisions |
| `file-history/`, `paste-cache/` | Installed plugins and plugin data, policy caches, and session-liveness state |
| — | Synced skills and plugins remain account-managed; this setup does not copy or disable them |

The full existing `settings.json` stays shared as-is. Templates are linked, but this does not add or claim an automatic template-loading workflow. Account A and B have their own login and `.claude.json` state. Some diagnostic data, including Remote Control child logs, may still be written under `~/.claude`.

Git tracks the authored source files listed in `.gitignore`; it does not track the personal profile, credentials, login state, or runtime history. A source checkout or commit is not a backup of login or runtime data.

## Prepare the personal profile

On a new machine, run this block only after confirming that `~/.claude` is the intended default config. The block checks all seven shared sources and both forms of an existing destination before it creates anything. All checks and setup run in one failure-gated subshell. If any check fails, the profile is not created; if a link step fails later, stop and inspect the partial state instead of rerunning the block blindly. The commands use plain `mkdir` and `ln -s`, never force-replace an existing path.

```sh
(
  set -e
  umask 077

  test -f "$HOME/.claude/CLAUDE.md"
  test -f "$HOME/.claude/settings.json"
  test -d "$HOME/.claude/templates"
  test -d "$HOME/.claude/projects"
  test -f "$HOME/.claude/history.jsonl"
  test -d "$HOME/.claude/file-history"
  test -d "$HOME/.claude/paste-cache"
  test ! -e "$HOME/.claude-personal"
  test ! -L "$HOME/.claude-personal"

  mkdir -m 700 "$HOME/.claude-personal"
  ln -s "$HOME/.claude/CLAUDE.md" "$HOME/.claude-personal/CLAUDE.md"
  ln -s "$HOME/.claude/settings.json" "$HOME/.claude-personal/settings.json"
  ln -s "$HOME/.claude/templates" "$HOME/.claude-personal/templates"
  ln -s "$HOME/.claude/projects" "$HOME/.claude-personal/projects"
  ln -s "$HOME/.claude/history.jsonl" "$HOME/.claude-personal/history.jsonl"
  ln -s "$HOME/.claude/file-history" "$HOME/.claude-personal/file-history"
  ln -s "$HOME/.claude/paste-cache" "$HOME/.claude-personal/paste-cache"
)
```

The zsh alias is in `shell/account-switching.zsh`. The private dotfiles `.zshrc` should source it only when readable:

```zsh
if [[ -r "$HOME/.claude/shell/account-switching.zsh" ]]; then
  source "$HOME/.claude/shell/account-switching.zsh"
fi
```

The missing-file guard keeps shell startup working before the config checkout is present. Keep the alias definition in this repository, not inline in `.zshrc`.

## Log in and verify

1. Start `claude` and use `/status` to confirm the existing default account, subscription login method, and Anthropic provider.
2. Start `claude-personal`. For its first login, choose the intended Claude.ai subscription account in the browser, not Claude Console/API billing or a third-party provider.
3. Before sending any prompt in either session, use `/status` to confirm the expected account, subscription login method, and provider. Stop if it shows an unexpected profile, gateway, provider, or login method. Then recheck plain `claude` to confirm Account A is unchanged.

The launcher rejects inherited shell credential/profile/WIF/secure-storage selectors when defined, including empty values, and explicit inherited `ANTHROPIC_BASE_URL` or `ANTHROPIC_CUSTOM_HEADERS` overrides. It also rejects enabled alternative-provider selectors and undocumented non-empty values. It prints variable names, not values, and never unsets variables. Review any named variable before retrying. Ordinary AWS or Google SDK credentials do not select a Claude provider by themselves when the corresponding Claude provider selector is disabled. The launcher checks the inherited shell environment before Claude Code reads settings or managed policy, so those sources are outside this guard. These checks are safeguards, not a billing guarantee or a substitute for `/status`.

## Shared-history limits

Because `projects/` and `history.jsonl` are shared, both accounts can see shared transcripts, prompt history, and auto memory. Avoid concurrent resumptions or writes to the same session. Auto-memory updates can be last-write-wins, and retention or cleanup in either account can affect shared runtime data. The local baseline archive covers only five authored config files; it is not a backup of this shared history.

If the accounts later need different preferences, decide which specific authored file should diverge and replace only that shared link deliberately. Do not silently split or rewrite the current settings. Claude Code and OpenCode configuration remain independent.

## Tests

From the repository root, run the focused checks:

```sh
bats tests/account-switching.bats
shellcheck bin/claude-personal
sh -n bin/claude-personal
zsh -n shell/account-switching.zsh
```

The tests use temporary homes and a fake Claude executable. They do not authenticate, access real credentials, or send model requests.

## Rollback

Remove only the guarded source hook, the exact `.gitignore` exceptions, and the appended shared-tooling instruction. Move `~/.claude-personal` itself and the new source files into a new owner-only holding directory under `~/.local/state/claude-account-switching/_to_delete/`; moving the profile directory preserves its symlinks without moving their targets. Do not use `rm`, forced links, or broad Git restore/reset commands on the live default config. Structural rollback does not undo writes made through B to shared history or memory. Do not run logout or Keychain cleanup automatically.

For details on Claude Code's config-directory and authentication behavior, see the [authentication](https://code.claude.com/docs/en/authentication#log-in-with-multiple-accounts), [directory](https://code.claude.com/docs/en/claude-directory), and [environment variable](https://code.claude.com/docs/en/env-vars) documentation.
