# 0006 — Third-party token tools are opt-in

Status: accepted
Date: 2026-12-11
Deciders: human

## Context

rtk, Serena, and Headroom can cut tokens, but they carry different licenses, edit agent settings, or sit in model traffic.

## Decision

`scripts/tools-setup.sh` installs one tool at a time, dry-run by default. It prints the agent wiring commands instead of running them. Bootstrap installs none of them.

## Alternatives

- Install by default: more savings out of the box, but third-party code and settings changes nobody asked for.
- Document only: no repeatable install.

## Consequences

+ No new dependency unless chosen.
− Savings need a manual step and measurement.

## Revisit if

Measured savings justify making one default.
