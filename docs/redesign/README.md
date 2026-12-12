# OmniBot redesign — documentation index

This folder is the engineering log for the full redesign described in the
project master prompt. Every phase records what changed, what was verified and
what is still blocked, so nothing is claimed without evidence.

| Document | Contents |
| --- | --- |
| [00-audit.md](00-audit.md) | Architecture map, module boundaries, baseline measurements, dependency report, risks |
| [01-feature-inventory.md](01-feature-inventory.md) | Feature-by-feature inventory with implementation files, status, tests and redesign work |
| [02-chinese-cleanup.md](02-chinese-cleanup.md) | Chinese-text audit, translated files, documented exceptions, scan guard |
| [03-design-system.md](03-design-system.md) | Sampled brand palette, contrast measurements, typography, spacing, motion, logo usage |
| [04-changelog.md](04-changelog.md) | Phase-by-phase change log with exact files |
| [05-testing-baseline.md](05-testing-baseline.md) | Commands, environments, results, what could not be run and why |
| [06-security-permissions.md](06-security-permissions.md) | Permission inventory, MCP exposure audit, secret handling |
| [07-performance.md](07-performance.md) | Measured baselines and optimisations, with honest gaps |
| [08-release.md](08-release.md) | Pull request, required checks, merge commit, APK workflow result |
| [09-skills-and-mcp.md](09-skills-and-mcp.md) | Automation skills and MCP servers inspected, installed and verified |

The brand source artwork and generation script live in
[`docs/design/brand/`](../design/brand/) and
[`scripts/build-brand-assets.sh`](../../scripts/build-brand-assets.sh).
