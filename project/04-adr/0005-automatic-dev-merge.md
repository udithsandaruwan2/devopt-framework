# 0005 — Automatic merge to dev, one command to production

Status: accepted
Date: 2026-12-11
Deciders: human
Amends: 0001

## Context

Waiting for a PR on every feature stalls solo agent-driven work, and `main` lagged production until a phase ended.

## Decision

Agents merge a finished, green feature into `dev/<track>` with `promote.sh <track> dev --apply`. When the human says to go to production, `promote.sh <track> prod --apply` merges `dev` → `prod` → `main`.

## Alternatives

- Keep PR review into `dev/*`: safer, slower. Still available on request or by branch protection.
- Merge `dev` straight to `main`: loses the per-track production lines.

## Consequences

+ No manual merge steps; `main` follows production.
- `dev/*` receives unreviewed work. Human review happens before saying "go to production".

## Revisit if

Broken `dev/*` builds become common.
