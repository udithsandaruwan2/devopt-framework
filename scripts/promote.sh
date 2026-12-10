#!/usr/bin/env bash
# Move work along a git track. Default is dry-run.
# Usage:
#   ./scripts/promote.sh <frontend|backend> dev  [--apply] [--push]
#   ./scripts/promote.sh <frontend|backend> prod [--apply] [--push]
#   ./scripts/promote.sh phase [--apply] [--push]
#
# dev   = merge the current feature branch → dev/<track> (run when a feature is done)
# prod  = merge dev/<track> → prod/<track> → main
# phase = merge both prod tracks → main
#
# Agents may --apply dev once checks pass. Never --apply prod or phase unless
# the human said "go to production" or "set to production".

set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck disable=SC1091
. "$ROOT/scripts/lib.sh"

APPLY=0
PUSH=0
TRACK=""
DEST=""

for arg in "$@"; do
  case "$arg" in
    --apply) APPLY=1 ;;
    --push)  PUSH=1 ;;
    -h|--help)
      sed -n '2,15p' "$0"
      exit 0
      ;;
    --*) die "unknown flag: $arg" ;;
    *)
      if [ -z "$TRACK" ]; then
        TRACK="$arg"
      elif [ -z "$DEST" ]; then
        DEST="$arg"
      else
        die "unexpected argument: $arg"
      fi
      ;;
  esac
done

[ -n "$TRACK" ] || die "usage: promote.sh <frontend|backend|phase> [dev|prod] [--apply] [--push]"

if [ "${GIT_MODEL:-promotion}" != "promotion" ]; then
  die "GIT_MODEL=${GIT_MODEL:-} (promotion required). Trunk-based repos merge feature PRs to main instead."
fi

cd "$ROOT"

require_clean() {
  if [ -n "$(git status --porcelain)" ]; then
    die "working tree is dirty; commit or stash first"
  fi
}

resolve() {
  case "$1" in
    frontend)
      SRC="${BRANCH_DEV_FRONTEND:-dev/frontend}"
      DST="${BRANCH_PROD_FRONTEND:-prod/frontend}"
      ;;
    backend)
      SRC="${BRANCH_DEV_BACKEND:-dev/backend}"
      DST="${BRANCH_PROD_BACKEND:-prod/backend}"
      ;;
    *) die "track must be frontend or backend (got $1)" ;;
  esac
}

plan_merge() {
  local src="$1" dst="$2"
  say "plan: merge $src → $dst"
  git fetch origin --quiet 2>/dev/null || true
  if git rev-parse --verify "$src" >/dev/null 2>&1 && git rev-parse --verify "$dst" >/dev/null 2>&1; then
    git log --oneline "$dst..$src" 2>/dev/null | sed 's/^/  /' || true
    local count
    count="$(git rev-list --count "$dst..$src" 2>/dev/null || printf '0')"
    say "commits to promote: $count"
  else
    say "note: missing branches are created from ${BRANCH_MAIN:-main} on --apply"
  fi
}

START="$(git branch --show-current 2>/dev/null)"
# Never leave the caller sitting on a long-lived branch.
return_to_start() {
  [ -n "$START" ] && [ "$(git branch --show-current)" != "$START" ] && git switch -q "$START"
}

do_merge() {
  local src="$1" dst="$2" msg="$3"
  git rev-parse --verify "$src" >/dev/null 2>&1 || die "missing branch $src"
  trap return_to_start EXIT
  git switch "$dst" || die "cannot switch to $dst (checked out in another worktree?)"
  if git rev-parse --verify "origin/$dst" >/dev/null 2>&1; then
    git merge --ff-only "origin/$dst" || die "$dst has diverged from origin/$dst; reconcile first"
  fi
  if ! git merge --no-ff "$src" -m "$msg"; then
    git merge --abort 2>/dev/null || true
    die "could not merge $src into $dst; nothing was changed on $dst"
  fi
  if [ "$PUSH" = "1" ]; then
    git push origin "$dst" || die "push of $dst failed"
  else
    say "merged locally. Push: git push origin $dst"
  fi
}

# Create a long-lived branch from main the first time it is needed.
ensure_branch() {
  git rev-parse --verify "$1" >/dev/null 2>&1 && return 0
  if git rev-parse --verify "origin/$1" >/dev/null 2>&1; then
    git branch "$1" "origin/$1" || die "cannot create $1"
  else
    git branch "$1" "${BRANCH_MAIN:-main}" || die "cannot create $1"
  fi
  say "created $1"
}

if [ "$TRACK" = "phase" ]; then
  MAIN="${BRANCH_MAIN:-main}"
  PF="${BRANCH_PROD_FRONTEND:-prod/frontend}"
  PB="${BRANCH_PROD_BACKEND:-prod/backend}"
  say "phase promote: $PF + $PB → $MAIN"
  plan_merge "$PF" "$MAIN"
  plan_merge "$PB" "$MAIN"
  if [ "$APPLY" != "1" ]; then
    say "dry-run. Re-run with --apply after human approval."
    exit 0
  fi
  require_clean
  ensure_branch "$PF"; ensure_branch "$PB"
  do_merge "$PF" "$MAIN" "chore(promote): $PF → $MAIN (phase)"
  do_merge "$PB" "$MAIN" "chore(promote): $PB → $MAIN (phase)"
  say "phase promote complete"
  exit 0
fi

case "$TRACK" in
  frontend|backend) ;;
  *) die "track must be frontend, backend, or phase" ;;
esac

[ -n "$DEST" ] || die "missing destination (dev|prod)"

resolve "$TRACK"

case "$DEST" in
  prod)
    MAIN="${BRANCH_MAIN:-main}"
    say "promote $TRACK: $SRC → $DST → $MAIN"
    plan_merge "$SRC" "$DST"
    if [ "$APPLY" != "1" ]; then
      say "dry-run. Re-run with --apply only if the human said go to production."
      exit 0
    fi
    require_clean
    ensure_branch "$DST"
    do_merge "$SRC" "$DST" "chore(promote): $SRC → $DST"
    do_merge "$DST" "$MAIN" "chore(promote): $DST → $MAIN"
    ;;
  dev)
    FEATURE="$(git branch --show-current)"
    case "$FEATURE" in
      feat/"$TRACK"/*|fix/"$TRACK"/*|refactor/"$TRACK"/*|docs/*|chore/*) ;;
      *) die "switch to a $TRACK feature branch first (on: ${FEATURE:-detached HEAD})" ;;
    esac
    say "finish $FEATURE → $SRC"
    if [ "$APPLY" != "1" ]; then
      git log --oneline "$SRC..$FEATURE" 2>/dev/null | sed 's/^/  /' || true
      say "dry-run. Re-run with --apply once checks pass."
      exit 0
    fi
    require_clean
    ensure_branch "$SRC"
    do_merge "$FEATURE" "$SRC" "chore(merge): $FEATURE → $SRC"
    ;;
  *)
    die "destination must be dev or prod (or use: promote.sh phase)"
    ;;
esac
