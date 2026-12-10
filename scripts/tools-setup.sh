#!/usr/bin/env bash
# Opt-in setup for third-party token reducers. Nothing runs without --apply.
# Usage: ./scripts/tools-setup.sh status
#        ./scripts/tools-setup.sh <rtk|serena|headroom> [--apply]
#
# Installs the CLI only. Wiring it into an agent edits agent settings, so the
# commands are printed for you to run. Details: docs/14-token-tools.md

set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck disable=SC1091
. "$ROOT/scripts/lib.sh"

APPLY=0
TOOL=""

for arg in "$@"; do
  case "$arg" in
    --apply) APPLY=1 ;;
    -h|--help) sed -n '2,7p' "$0"; exit 0 ;;
    -*) die "unknown flag: $arg" ;;
    *) [ -z "$TOOL" ] || die "one tool at a time"; TOOL="$arg" ;;
  esac
done

has() { command -v "$1" >/dev/null 2>&1; }

# Print the install command, and run it only with --apply.
install_with() {
  say "install: $*"
  if [ "$APPLY" != "1" ]; then
    say "dry-run. Re-run with --apply to install."
    return 0
  fi
  "$@" || die "install failed"
}

need() { has "$1" || die "$1 is required: $2"; }

case "$TOOL" in
  status|"")
    for t in graphify rtk serena headroom; do
      if has "$t"; then say "installed      $t"; else say "not installed  $t"; fi
    done
    ;;
  rtk)
    if has rtk; then
      say "rtk already installed ($(command -v rtk))"
    elif [ "$APPLY" = "1" ] || has brew; then
      # rtk-oss is the Apache-2.0-only build.
      need brew "see https://github.com/rtk-ai/rtk for other install methods"
      install_with brew install rtk-ai/tap/rtk-oss
    else
      say "install: brew install rtk-ai/tap/rtk-oss"
      say "No Homebrew found. Other methods: https://github.com/rtk-ai/rtk"
    fi
    say ""
    say "Then wire your agent (edits your global agent settings):"
    say "  rtk init -g                    # Claude Code"
    say "  rtk init --codex               # Codex"
    say "  rtk init --global --agent cursor"
    say "Do not run plain 'rtk init' here: it writes into CLAUDE.md, which is AGENTS.md."
    say "Undo: rtk init -g --uninstall"
    ;;
  serena)
    if has serena; then
      say "serena already installed ($(command -v serena))"
    else
      [ "$APPLY" != "1" ] || need uv "https://docs.astral.sh/uv/"
      install_with uv tool install -p 3.13 serena-agent
    fi
    say ""
    say "Then wire your agent:"
    say "  serena init"
    say "  claude mcp add serena -- serena start-mcp-server --context claude-code --project \"\$(pwd)\""
    say "  serena setup codex             # Codex"
    say "License: GPL-3.0-or-later. Undo: claude mcp remove serena; uv tool uninstall serena-agent"
    ;;
  headroom)
    if has headroom; then
      say "headroom already installed ($(command -v headroom))"
    else
      [ "$APPLY" != "1" ] || need uv "https://docs.astral.sh/uv/"
      install_with uv tool install --python 3.13 "headroom-ai[all]"
    fi
    say ""
    say "Headroom is a proxy: every prompt and file the agent sends goes through it."
    say "Its anonymous usage beacon is on by default; turn it off with HEADROOM_BEACON=off."
    say "  HEADROOM_BEACON=off headroom wrap claude     # or codex, cursor, opencode"
    say "Undo: headroom unwrap claude"
    ;;
  *) die "unknown tool '$TOOL' (use rtk, serena, headroom, or status)" ;;
esac
