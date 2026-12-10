# 14 — Optional token tools

Graphify is built in. These three are opt-in: nothing installs them unless you run `--apply`.

```bash
./scripts/tools-setup.sh status
./scripts/tools-setup.sh rtk            # dry-run: shows what would run
./scripts/tools-setup.sh rtk --apply    # install the CLI, then follow the printed wiring steps
```

| Tool | What it reduces | License | Watch for |
|---|---|---|---|
| [rtk](https://github.com/rtk-ai/rtk) | Command output (git, tests, logs) | Apache-2.0 for `rtk-oss`; other builds include BUSL-1.1 parts | Hook rewrites shell commands only, not built-in file reads |
| [Serena](https://github.com/oraios/serena) | Whole-file reads, via symbol lookup | GPL-3.0-or-later | MCP tool definitions add context to every session |
| [Headroom](https://github.com/headroomlabs-ai/headroom) | Tool output and logs, before the model sees them | Apache-2.0 | A proxy in your model traffic; usage beacon on by default |

## Order to try

1. **rtk** — smallest footprint.
2. **Serena** — only for large codebases, where reading whole files dominates.
3. **Headroom** — only after you have reviewed it, since it sees everything.

Add one at a time. Savings figures from these projects are their own claims.

## Keep or remove

Record tokens per merged task in `project/08-metrics.md` for a week without the tool and a week with it. Remove it if the number does not drop or rework rises.
