---
project: "{{PROJECT_NAME}}"
phase: 0-intake
phase_name: "Intake"
status: not-started
updated: "{{DATE}}"
owner: "{{OWNER}}"
gates:
  G0: pending
  G1: pending
  G2: pending
  G3: pending
  G4: pending
  G5: pending
  G6: pending
next_action: "Run project-kickoff: fill project/00-brief.md."
---

# Project state

> Single source of truth for **where we are**. Agents read this first. Keep it under one screen.

## Current focus

Phase 0 intake. No product code until G4 is approved.

## Gate log

| Gate | Status | Date | Approved by | Notes |
|---|---|---|---|---|
| G0 Brief | pending | | | |
| G1 Discovery | pending | | | |
| G2 Product | pending | | | |
| G3 Architecture | pending | | | |
| G4 Plan / build | pending | | | |
| G5 Merge | pending | | | |
| G6 Release | pending | | | |

## Blockers

- none

## Recent decisions

| Date | Decision | ADR |
|---|---|---|
| — | — | — |

## Next action

See `next_action` in the frontmatter. Update both together when the action changes.

## Links

- Brief: `00-brief.md`
- PRD: `02-prd.md`
- Catalog: `02-product-catalog.md`
- Plan: `05-plan.md`
- Specs: `06-specs/`
- Handoffs: `handoffs/`

## Rules for updating this file

- Update at every phase change, gate approval, blocker, and handoff.
- Keep the body short; detail belongs in the artifact.
- The YAML frontmatter is machine-readable; keep keys stable.
- Never mark a gate `approved` without human approval.
