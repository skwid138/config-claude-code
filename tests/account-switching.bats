#!/usr/bin/env bats
bats_require_minimum_version 1.5.0

setup_fake_home() {
  TEST_HOME="${1:-$BATS_TEST_TMPDIR/home}"
  mkdir -p "$TEST_HOME/.local/bin" "$TEST_HOME/.claude-personal" "$TEST_HOME/rogue-bin"

  cat > "$TEST_HOME/.local/bin/claude" <<'SH'
#!/bin/sh
printf 'BINARY=%s\n' "$0"
printf 'CONFIG=%s\n' "${CLAUDE_CONFIG_DIR-unset}"
printf 'ARGC=%s\n' "$#"
if [ "${AWS_PROFILE+x}" = x ]; then
  printf 'AWS_PROFILE_PRESENT=yes\n'
fi
if [ "${GOOGLE_APPLICATION_CREDENTIALS+x}" = x ]; then
  printf 'GOOGLE_APPLICATION_CREDENTIALS_PRESENT=yes\n'
fi
for arg do
  printf '<%s>\n' "$arg"
done
exit "${FAKE_EXIT:-0}"
SH
  chmod +x "$TEST_HOME/.local/bin/claude"

  cat > "$TEST_HOME/rogue-bin/claude" <<'SH'
#!/bin/sh
printf 'ROGUE_PATH_CLAUDE\n'
exit 99
SH
  chmod +x "$TEST_HOME/rogue-bin/claude"
}

extract_profile_setup_recipe() {
  awk '
    /^## Prepare the personal profile$/ { in_section = 1; next }
    in_section && /^## / { exit }
    in_section && /^```sh[[:space:]]*$/ { in_shell = 1; if (found) print ""; found = 1; next }
    in_section && in_shell && /^```[[:space:]]*$/ { in_shell = 0; print ""; next }
    in_section && in_shell { print }
  ' "$BATS_TEST_DIRNAME/../README.md"
}

profile_setup_sh_fence_count() {
  awk '
    /^## Prepare the personal profile$/ { in_section = 1; next }
    in_section && /^## / { exit }
    in_section && /^```sh[[:space:]]*$/ { count++ }
    END { print count + 0 }
  ' "$BATS_TEST_DIRNAME/../README.md"
}

profile_mode() {
  local path="$1"
  if stat -c '%a' "$path" >/dev/null 2>&1; then
    stat -c '%a' "$path"
  else
    stat -f '%Lp' "$path"
  fi
}

make_default_config_fixture() {
  local home="$1" exception="${2:-}" condition="${3:-}" path expected
  mkdir -p "$home/.claude"

  for path in CLAUDE.md settings.json templates projects history.jsonl file-history paste-cache; do
    case "$path" in
      CLAUDE.md|settings.json|history.jsonl) expected='file' ;;
      *) expected='directory' ;;
    esac

    if [ "$path" = "$exception" ] && [ "$condition" = missing ]; then
      continue
    fi

    if [ "$path" = "$exception" ] && [ "$condition" = wrong-type ]; then
      if [ "$expected" = file ]; then
        mkdir "$home/.claude/$path"
      else
        : > "$home/.claude/$path"
      fi
    elif [ "$expected" = file ]; then
      : > "$home/.claude/$path"
    else
      mkdir "$home/.claude/$path"
    fi
  done
}

@test "personal launcher selects the absolute Claude binary and preserves arguments and exit status" {
  setup_fake_home

  run env -i \
    "HOME=$TEST_HOME" \
    "PATH=$TEST_HOME/rogue-bin:/usr/bin:/bin" \
    "FAKE_EXIT=37" \
    "$BATS_TEST_DIRNAME/../bin/claude-personal" \
    --label "two words" "" --tail

  [ "$status" -eq 37 ]
  [[ "$output" == *"BINARY=$TEST_HOME/.local/bin/claude"* ]]
  [[ "$output" == *"CONFIG=$TEST_HOME/.claude-personal"* ]]
  [[ "$output" == *"ARGC=4"* ]]
  [[ "$output" == *$'<--label>\n<two words>\n<>\n<--tail>'* ]]
  [[ "$output" != *"ROGUE_PATH_CLAUDE"* ]]
}

@test "personal launcher does not fall back to a PATH Claude when the stable binary is unavailable" {
  setup_fake_home
  chmod -x "$TEST_HOME/.local/bin/claude"

  run -127 --separate-stderr env -i \
    "HOME=$TEST_HOME" \
    "PATH=$TEST_HOME/rogue-bin:/usr/bin:/bin" \
    "$BATS_TEST_DIRNAME/../bin/claude-personal" \
    --probe

  [ "$status" -eq 127 ]
  [[ "$stderr" == *"expected Claude executable is not available"* ]]
  [[ "$output$stderr" != *"ROGUE_PATH_CLAUDE"* ]]
}

@test "personal launcher refuses to start before the profile directory is set up" {
  setup_fake_home
  rmdir "$TEST_HOME/.claude-personal"

  run --separate-stderr env -i \
    "HOME=$TEST_HOME" \
    "PATH=$TEST_HOME/rogue-bin:/usr/bin:/bin" \
    "$BATS_TEST_DIRNAME/../bin/claude-personal" \
    --probe

  [ "$status" -eq 2 ]
  [[ "$stderr" == *"profile directory is not set up"* ]]
  [[ "$output$stderr" != *"BINARY="* ]]
}

@test "personal launcher refuses a symlinked profile root" {
  setup_fake_home
  rmdir "$TEST_HOME/.claude-personal"
  mkdir "$TEST_HOME/alternate-profile"
  ln -s "$TEST_HOME/alternate-profile" "$TEST_HOME/.claude-personal"

  run --separate-stderr env -i \
    "HOME=$TEST_HOME" \
    "PATH=$TEST_HOME/rogue-bin:/usr/bin:/bin" \
    "$BATS_TEST_DIRNAME/../bin/claude-personal" \
    --probe

  [ "$status" -eq 2 ]
  [[ "$stderr" == *"profile directory must not be a symlink"* ]]
  [[ "$output$stderr" != *"BINARY="* ]]
}

@test "personal launcher requires an absolute HOME for its absolute Claude executable" {
  cd "$BATS_TEST_TMPDIR"

  run --separate-stderr env -i \
    "HOME=relative-home" \
    "PATH=/usr/bin:/bin" \
    "$BATS_TEST_DIRNAME/../bin/claude-personal" \
    --probe

  [ "$status" -eq 2 ]
  [[ "$stderr" == *"HOME must be an absolute path"* ]]
  [[ "$output$stderr" != *"BINARY="* ]]
}

@test "personal launcher rejects credential and routing selectors even when empty without leaking values" {
  setup_fake_home
  local sentinel="FAKE_SECRET_SENTINEL_FOR_TESTS"
  local name value

  for name in \
    ANTHROPIC_API_KEY \
    ANTHROPIC_AUTH_TOKEN \
    CLAUDE_CODE_OAUTH_TOKEN \
    ANTHROPIC_PROFILE \
    ANTHROPIC_CONFIG_DIR \
    ANTHROPIC_FEDERATION_RULE_ID \
    ANTHROPIC_ORGANIZATION_ID \
    ANTHROPIC_IDENTITY_TOKEN_FILE \
    ANTHROPIC_IDENTITY_TOKEN \
    CLAUDE_SECURESTORAGE_CONFIG_DIR \
    ANTHROPIC_BASE_URL \
    ANTHROPIC_CUSTOM_HEADERS; do
    for value in "" "$sentinel"; do
      run --separate-stderr env -i \
        "HOME=$TEST_HOME" \
        "PATH=$TEST_HOME/rogue-bin:/usr/bin:/bin" \
        "$name=$value" \
        "$BATS_TEST_DIRNAME/../bin/claude-personal" \
        --probe

      [ "$status" -eq 2 ]
      [[ "$stderr" == *"$name"* ]]
      [[ "$output$stderr" != *"$sentinel"* ]]
      [[ "$output$stderr" != *"BINARY="* ]]
    done
  done
}

@test "provider flags use documented boolean semantics and keep SDK credentials available when disabled" {
  setup_fake_home
  local name value sentinel="FAKE_PROVIDER_SENTINEL_FOR_TESTS"

  for name in \
    CLAUDE_CODE_USE_BEDROCK \
    CLAUDE_CODE_USE_VERTEX \
    CLAUDE_CODE_USE_FOUNDRY \
    CLAUDE_CODE_USE_ANTHROPIC_AWS \
    CLAUDE_CODE_USE_ANTHROPIC_GOOGLE_CLOUD \
    CLAUDE_CODE_USE_MANTLE; do
    for value in 1 true yes on TRUE Yes On; do
      run --separate-stderr env -i \
        "HOME=$TEST_HOME" \
        "PATH=$TEST_HOME/rogue-bin:/usr/bin:/bin" \
        "$name=$value" \
        "$BATS_TEST_DIRNAME/../bin/claude-personal" \
        --probe

      [ "$status" -eq 2 ]
      [[ "$stderr" == *"$name"* ]]
      [[ "$output$stderr" != *"BINARY="* ]]
    done

    for value in "" 0 false no off FALSE No Off; do
      run --separate-stderr env -i \
        "HOME=$TEST_HOME" \
        "PATH=$TEST_HOME/rogue-bin:/usr/bin:/bin" \
        "$name=$value" \
        "AWS_PROFILE=FAKE_AWS_PROFILE" \
        "GOOGLE_APPLICATION_CREDENTIALS=FAKE_GOOGLE_CREDENTIALS" \
        "$BATS_TEST_DIRNAME/../bin/claude-personal" \
        --probe

      if [ "$status" -ne 0 ]; then
        printf 'disabled provider %s=%s returned %s: %s\n' "$name" "$value" "$status" "$stderr" >&2
      fi
      [ "$status" -eq 0 ]
      [[ "$output" == *"BINARY=$TEST_HOME/.local/bin/claude"* ]]
      [[ "$output" == *"AWS_PROFILE_PRESENT=yes"* ]]
      [[ "$output" == *"GOOGLE_APPLICATION_CREDENTIALS_PRESENT=yes"* ]]
    done

    run --separate-stderr env -i \
      "HOME=$TEST_HOME" \
      "PATH=$TEST_HOME/rogue-bin:/usr/bin:/bin" \
      "$name=$sentinel" \
      "$BATS_TEST_DIRNAME/../bin/claude-personal" \
      --probe

    [ "$status" -eq 2 ]
    [[ "$stderr" == *"$name"* ]]
    [[ "$output$stderr" != *"$sentinel"* ]]
    [[ "$output$stderr" != *"BINARY="* ]]
  done
}

@test "guarded interactive zsh hook loads the alias without changing its parent environment" {
  command -v zsh >/dev/null 2>&1 || skip "zsh is required"
  local zsh_bin
  zsh_bin="$(command -v zsh)"
  setup_fake_home "$BATS_TEST_TMPDIR/home with spaces"
  mkdir -p "$TEST_HOME/zsh" "$TEST_HOME/.claude/bin"

  cat > "$TEST_HOME/zsh/.zshrc" <<'ZSH'
if [[ -r "$HOME/.claude/shell/account-switching.zsh" ]]; then
  source "$HOME/.claude/shell/account-switching.zsh"
fi
ZSH

  run env -i \
    "HOME=$TEST_HOME" \
    "ZDOTDIR=$TEST_HOME/zsh" \
    "PATH=$TEST_HOME/rogue-bin:/usr/bin:/bin" \
    "$zsh_bin" -f -i -c "source \"\$ZDOTDIR/.zshrc\"; printf \"MISSING_HOOK_STARTUP_OK\\n\""

  [ "$status" -eq 0 ]
  [[ "$output" == *"MISSING_HOOK_STARTUP_OK"* ]]

  if [ -f "$BATS_TEST_DIRNAME/../shell/account-switching.zsh" ]; then
    mkdir -p "$TEST_HOME/.claude/shell"
    cp "$BATS_TEST_DIRNAME/../shell/account-switching.zsh" "$TEST_HOME/.claude/shell/account-switching.zsh"
  fi
  cp "$BATS_TEST_DIRNAME/../bin/claude-personal" "$TEST_HOME/.claude/bin/claude-personal"
  chmod +x "$TEST_HOME/.claude/bin/claude-personal"

  run --separate-stderr env -i \
    "HOME=$TEST_HOME" \
    "ZDOTDIR=$TEST_HOME/zsh" \
    "PATH=$TEST_HOME/rogue-bin:/usr/bin:/bin" \
    "CLAUDE_CONFIG_DIR=parent-unchanged-sentinel" \
    "$zsh_bin" -f -i -c "source \"\$ZDOTDIR/.zshrc\"; eval \"claude-personal --probe\"; printf \"PARENT_CONFIG=%s\\n\" \"\$CLAUDE_CONFIG_DIR\""

  [ "$status" -eq 0 ]
  [[ "$output" == *"BINARY=$TEST_HOME/.local/bin/claude"* ]]
  [[ "$output" == *"CONFIG=$TEST_HOME/.claude-personal"* ]]
  [[ "$output" == *"PARENT_CONFIG=parent-unchanged-sentinel"* ]]
  [[ "$output$stderr" != *"ROGUE_PATH_CLAUDE"* ]]
}

@test "root ignore rules allow only the approved account-switching source paths" {
  local repo="$BATS_TEST_DIRNAME/.."
  local path

  for path in \
    .gitignore \
    CLAUDE.md \
    settings.json \
    README.md \
    bin/claude-personal \
    shell/account-switching.zsh \
    tests/account-switching.bats \
    templates/hardware-project.md \
    templates/personal-projects.md; do
    run git -C "$repo" check-ignore --no-index -- "$path"
    [ "$status" -eq 1 ]
  done

  for path in \
    .credentials.json \
    .claude.json \
    projects/example/session.jsonl \
    skills/example/SKILL.md \
    .project-plans/private.md; do
    run git -C "$repo" check-ignore --no-index -- "$path"
    [ "$status" -eq 0 ]
  done
}

@test "README profile setup preserves existing profile directories, files, and broken symlinks" {
  local recipe profile_dir test_home
  recipe="$(extract_profile_setup_recipe)"

  test_home="$BATS_TEST_TMPDIR/existing-profile-dir"
  make_default_config_fixture "$test_home"
  profile_dir="$test_home/.claude-personal"
  mkdir -m 700 "$profile_dir"
  printf 'preserve this directory entry\n' > "$profile_dir/sentinel"
  run --separate-stderr env -i "HOME=$test_home" "PATH=/usr/bin:/bin" /bin/sh -c "$recipe"
  [ "$status" -ne 0 ]
  [ "$(cat "$profile_dir/sentinel")" = "preserve this directory entry" ]

  test_home="$BATS_TEST_TMPDIR/existing-profile-file"
  make_default_config_fixture "$test_home"
  profile_dir="$test_home/.claude-personal"
  printf 'preserve this file\n' > "$profile_dir"
  run --separate-stderr env -i "HOME=$test_home" "PATH=/usr/bin:/bin" /bin/sh -c "$recipe"
  [ "$status" -ne 0 ]
  [ -f "$profile_dir" ]
  [ "$(cat "$profile_dir")" = "preserve this file" ]

  test_home="$BATS_TEST_TMPDIR/broken-profile-link"
  make_default_config_fixture "$test_home"
  profile_dir="$test_home/.claude-personal"
  ln -s "$test_home/missing-target" "$profile_dir"
  run --separate-stderr env -i "HOME=$test_home" "PATH=/usr/bin:/bin" /bin/sh -c "$recipe"
  [ "$status" -ne 0 ]
  [ -L "$profile_dir" ]
  [ "$(readlink "$profile_dir")" = "$test_home/missing-target" ]
}

@test "README profile setup fails before creating a profile when a shared source is missing" {
  local test_home="$BATS_TEST_TMPDIR/missing-projects"
  local recipe
  make_default_config_fixture "$test_home" projects missing
  recipe="$(extract_profile_setup_recipe)"

  run --separate-stderr env -i \
    "HOME=$test_home" \
    "PATH=/usr/bin:/bin" \
    /bin/sh -c "$recipe"

  if [ "$status" -eq 0 ] && [ -L "$test_home/.claude-personal/projects" ] && [ ! -e "$test_home/.claude-personal/projects" ]; then
    printf 'README setup recipe returned success and created a dangling projects link\n' >&2
  fi
  [ "$status" -ne 0 ]
  [ ! -e "$test_home/.claude-personal" ]
  [ ! -L "$test_home/.claude-personal" ]
}

@test "README profile setup gates every shared source path and type before creating anything" {
  local recipe test_home condition path
  recipe="$(extract_profile_setup_recipe)"
  [ "$(profile_setup_sh_fence_count)" -eq 1 ]

  for path in CLAUDE.md settings.json templates projects history.jsonl file-history paste-cache; do
    for condition in missing wrong-type; do
      test_home="$BATS_TEST_TMPDIR/source-$condition-$path"
      make_default_config_fixture "$test_home" "$path" "$condition"

      run --separate-stderr env -i \
        "HOME=$test_home" \
        "PATH=/usr/bin:/bin" \
        /bin/sh -c "$recipe"

      [ "$status" -ne 0 ]
      [ ! -e "$test_home/.claude-personal" ]
      [ ! -L "$test_home/.claude-personal" ]
    done
  done
}

@test "README profile setup creates exactly the seven approved links for a complete fake config" {
  local recipe test_home path entry_count
  recipe="$(extract_profile_setup_recipe)"
  [ "$(profile_setup_sh_fence_count)" -eq 1 ]
  test_home="$BATS_TEST_TMPDIR/complete-default-config"
  make_default_config_fixture "$test_home"

  run --separate-stderr env -i \
    "HOME=$test_home" \
    "PATH=/usr/bin:/bin" \
    /bin/sh -c "$recipe"

  [ "$status" -eq 0 ]
  [ -d "$test_home/.claude-personal" ]
  [ ! -L "$test_home/.claude-personal" ]
  [ "$(profile_mode "$test_home/.claude-personal")" = 700 ]
  entry_count="$(
    shopt -s dotglob nullglob
    entries=("$test_home/.claude-personal"/*)
    printf '%s\n' "${#entries[@]}"
  )"
  [ "$entry_count" -eq 7 ]
  for path in CLAUDE.md settings.json templates projects history.jsonl file-history paste-cache; do
    [ -L "$test_home/.claude-personal/$path" ]
    [ "$(readlink "$test_home/.claude-personal/$path")" = "$test_home/.claude/$path" ]
  done
}
