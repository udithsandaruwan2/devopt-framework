#!/usr/bin/env bash
# Test bootstrap, the git flow, the sync hook, and tool setup in throwaway folders.
# Usage: ./scripts/self-test.sh

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

fail() { printf 'FAIL %s\n' "$*" >&2; exit 1; }
ok() { printf 'ok   %s\n' "$*"; }

# A no-op graphify keeps the test from installing or building anything.
mkdir -p "$TMP/stub"
printf '#!/bin/sh\nexit 0\n' > "$TMP/stub/graphify"
chmod +x "$TMP/stub/graphify"
export PATH="$TMP/stub:$PATH"
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.invalid
export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.invalid

# ------------------------------------------------------------ bootstrap
demo="$TMP/demo"
"$ROOT/scripts/bootstrap.sh" "$demo" demo --no-hooks >/dev/null
grep -qx 'project: "demo"' "$demo/project/STATE.md" || fail "STATE.md not personalized"
grep -qx 'phase: 0-intake' "$demo/project/STATE.md" || fail "new project not at phase 0"
if grep -rqE 'approved [0-9]{4}-|DevOpt \(Agent' "$demo/project"; then
  fail "framework history leaked into project/"
fi
[ -z "$(find "$demo/project/04-adr" -name '[0-9]*.md')" ] || fail "framework ADRs leaked"
[ ! -e "$demo/.github/workflows/pages.yml" ] || fail "portal workflow leaked"
"$demo/scripts/doctor.sh" >/dev/null || fail "doctor fails in new project"
ok "bootstrap starts clean"

echo 'MY BRIEF' > "$demo/project/00-brief.md"
"$ROOT/scripts/bootstrap.sh" "$demo" demo --force --no-hooks >/dev/null 2>&1
grep -qx 'MY BRIEF' "$demo/project/00-brief.md" || fail "--force overwrote project work"
ok "--force keeps project files"

# ------------------------------------------------------------ git flow
cd "$demo"
git init -qb main
git config core.hooksPath /dev/null
git add -A
git commit -qm "chore: base"

git switch -qc feat/backend/x
echo one > a.txt && git add a.txt && git commit -qm "feat: one"

./scripts/promote.sh backend dev >/dev/null
git rev-parse -q --verify dev/backend >/dev/null && fail "dry-run created a branch"
ok "dry-run changes nothing"

./scripts/promote.sh backend dev --apply >/dev/null 2>&1
[ "$(git show dev/backend:a.txt)" = one ] || fail "feature not on dev"
git cat-file -e main:a.txt 2>/dev/null && fail "dev merge reached main"
[ "$(git branch --show-current)" = feat/backend/x ] || fail "not back on feature branch"
ok "finish merges to dev only"

./scripts/promote.sh backend prod --apply >/dev/null 2>&1
[ "$(git show prod/backend:a.txt)" = one ] || fail "not on prod"
[ "$(git show main:a.txt)" = one ] || fail "not on main"
ok "production reaches prod and main"

./scripts/promote.sh phase --apply >/dev/null 2>&1 || fail "phase failed with one track"
ok "phase works with one track"

git switch -qc feat/backend/y main
echo mine > a.txt && git commit -qam "feat: mine"
git switch -q dev/backend && echo theirs > a.txt && git commit -qam "fix: theirs"
git switch -q feat/backend/y
if ./scripts/promote.sh backend dev --apply >/dev/null 2>&1; then fail "conflict reported success"; fi
[ "$(git show dev/backend:a.txt)" = theirs ] || fail "conflict changed dev"
[ -z "$(git status --porcelain)" ] || fail "conflict left a dirty tree"
[ "$(git branch --show-current)" = feat/backend/y ] || fail "conflict left wrong branch"
ok "conflict aborts cleanly"

# ------------------------------------------------------------ sync hook
git config core.hooksPath .githooks
printf '\n- sync-marker\n' >> .agents/skills/git-steward/SKILL.md
git add .agents/skills/git-steward/SKILL.md
git commit -qm "docs: skill change" >/dev/null 2>&1 || fail "commit with hooks failed"
git show --name-only --format= HEAD | grep -qx '.cursor/rules/100-skill-git-steward.mdc' ||
  fail "adapter not synced into the commit"
ok "skill edits sync to adapters on commit"

# ------------------------------------------------------------ tool setup
for t in rtk serena headroom; do
  # A dry-run must never call an installer.
  for bin in brew uv; do
    printf '#!/bin/sh\ntouch "%s/installer-ran"\n' "$TMP" > "$TMP/stub/$bin"
    chmod +x "$TMP/stub/$bin"
  done
  ./scripts/tools-setup.sh "$t" >/dev/null || fail "tools-setup $t"
done
[ ! -e "$TMP/installer-ran" ] || fail "dry-run ran an installer"
ok "tool setup dry-run installs nothing"

printf '\nSelf-test: pass\n'
