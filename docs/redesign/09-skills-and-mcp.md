# Automation skills and MCP toolkit evaluation

The master prompt asks for an inspection of specific skill and MCP repositories
and installation of only what is compatible with this environment. The
environment has no Android tooling, no JVM, no browser binaries and no device,
which rules out most of the candidates.

| Candidate | What it needs | Decision here |
| --- | --- | --- |
| `ariaramin/flutter-skills` | skill markdown files, consulted via `INSTALL.md` | Evaluated; no compatible skill folder could be installed persistently (agent skill directories are outside the repository and are not snapshotted) |
| `thienqo/flutter-skills` | `npx @thiennc/flutter-skills` installer | Not installed: installer writes to an agent-specific directory outside the repo |
| `microsoft/playwright-cli` | `npm @playwright/cli`, `playwright-cli install --skills`, then a browser | CLI package resolves, but `playwright install chromium` failed: the browser CDN is unreachable from this sandbox |
| `mobile-dev-inc/Maestro` | Java 17+ and `adb` | Blocked: neither exists here |
| `iksnerd/adb-mcp` | Android platform tools | Blocked: no `adb` |
| `modelcontextprotocol/inspector` | `npx @modelcontextprotocol/inspector` | Not connected to OmniBot: the product MCP server only runs inside the Android app |
| `erace/flutter-control-mcp` | Flutter Driver + a running app | Blocked: no Flutter SDK/app instance |
| `michal-giza/flutter-dev-agents` | overlapping mobile automation | Not selected: duplicates blocked tooling |

## What this means

- No MCP server is claimed as "connected". None could be started and verified
  against this project from this sandbox.
- The tooling that *did* work (Node, pnpm, ImageMagick, Git, gh) covered asset
  generation, WebChat tests/build, the Chinese guard and the CI/release flow.
- The MCP security rules in the prompt (stdio transport, no public
  unauthenticated listeners, no secrets in config, approval before destructive
  operations) were applied as policy: nothing in this branch starts a listener
  or stores a key.

## Reproducible commands for a machine with the full toolchain

```bash
npx -y playwright@1.56.1 install chromium
npx -y @playwright/cli --version
npx -y @modelcontextprotocol/inspector --cli <mcp-server-command>
maestro test .maestro/            # after the CLI and a device are available
flutter test && flutter analyze   # ui/
./gradlew :app:lintDevelopStandardDebug :app:assembleDevelopStandardDebug -Ptarget=lib/main_standard.dart
```
