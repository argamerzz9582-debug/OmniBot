# Phase 0 — repository audit and baseline

Audit performed on branch `arena/7485322b-omnibot` (base `b857fae`, rebased
onto `main` at `fd102a4` before any edit). Every number below was produced by a
command in this workspace, not estimated.

## 1. Repository shape

OmnibotApp is a hybrid Android product: a Kotlin host application, an embedded
Flutter module rendered inside it, and a React/TypeScript WebChat served from
the device over the local network.

```
app/            Kotlin host: activities, services, agent runtime, MCP, plugins,
                terminal bridge, notifications, permissions, OTA, launcher art
ui/             Flutter module (Riverpod, GoRouter, liquid-glass shaders)
baselib/        storage, network, auth, i18n helpers (AppLocaleManager)
assists/        state machine, task orchestration, ACP plumbing
uikit/          native Android UI components
ReTerminal/     embedded terminal runtime (own theme tokens kept in sync)
omniflow-android/ scheduled automation runtime
webchat/        React 19 + Vite WebChat console
workers/        app-update worker, models.dev sync
scripts/        release versioning, local release build, brand asset build,
                Chinese-text guard
.github/        ci.yml (PR gate), release.yml (manual signed APK release)
```

Sizes at audit time: 3,023 tracked files, 419 Dart files under `ui/lib`,
338 Kotlin files under `app/src/main`, 221 Dart test files, 253 Kotlin unit
test files, 6 WebChat test files.

## 2. Boundary map (who owns what)

| Boundary | Owner | Contract |
| --- | --- | --- |
| Flutter UI ↔ Kotlin host | `MethodChannel`/`EventChannel` services under `ui/lib/services/`, handlers in `app/src/main/java/cn/com/omnimind/bot/` | Typed payload maps; `AssistsMessageService`, `special_permission` channels |
| Chat surface ↔ agent runtime | `ui/lib/features/home/pages/chat/` (page + mixins) reads events from `eventListenerProvider` | ACP events are mapped to Conversation → Session → Turn → Item; the chat page never parses provider payloads directly |
| Runtime | `app/.../agent/runtime/` — `AgentOrchestrator`, `LocalAcpRuntime`, `AgentRuntimeMcp`, `AcpSessionUpdateMapper` | One reducer owns event application; retries bounded |
| MCP | `app/.../mcp/` — server manager, routes, tool definitions/executors, remote client | Host/origin validation, session expiry, DNS-rebinding protection |
| Plugins | `app/.../plugin/` — host, contracts, provider registry, runtime, sandbox, official plugins | Sandboxed execution, permission surface per plugin |
| Skills | `app/.../agent/skill/`, `skills/` bundle | Discovery, metadata, execution separated from settings |
| Terminal | `ReTerminal/` + `chat_page_terminal_env.dart` | Token/colour sync documented in AGENTS.md |
| WebChat | `webchat/` (React 19, Vite 7) | Talks to the device bridge over its existing session/token auth |

### Non-negotiable invariants found in code

- A single ACP reducer (`AcpSessionUpdateMapper` + chat event listener) applies
  events; history is the source of truth and merging is idempotent.
- One `AgentRunHeader` per turn, keyed by `taskId`; a turn cannot grow a second
  header while streaming.
- Retries are bounded and do not replay a turn after visible output.
- `MainNavigationPage` keeps four tab surfaces alive; routes are pushed on the
  root navigator. No second navigation or animation owner may be added.
- `OmniThemePalette` is the single theme extension; `ReTerminal` colours are
  kept aligned manually (`ReTerminal/core/main/.../Color.kt`).

## 3. Baseline measurements (before redesign edits)

| Check | Command | Result |
| --- | --- | --- |
| WebChat unit tests | `cd webchat && npm test` | 15 passed, 0 failed |
| WebChat typecheck | `npm run typecheck` | clean |
| WebChat production build | `npm run build` | 1.81 s; HTML 0.68 kB (gzip 0.37), CSS 39.90 kB (gzip 8.30), JS 264.39 kB (gzip 83.31), avatar PNG 1,361.54 kB |
| Release script tests | `node --test scripts/resolve-release-version.test.mjs scripts/build-local-release.test.mjs` | 7 passed |
| Flutter analyze/test | not runnable in this container (no Flutter SDK) | delegated to CI (`flutter test`, `flutter analyze`) |
| Android unit tests/lint/assemble | not runnable in this container (no JDK/Android SDK) | delegated to CI |
| Physical device verification | no adb/device | blocked — documented in [05-testing-baseline.md](05-testing-baseline.md) |
| Chinese text | `node scripts/check-chinese-text.mjs --report` | 885 files contain Han characters; classified in Phase 1 |

The last green branch CI run before this work (`release.yml`, run id
48972998106) built and signed a standard APK successfully, which is the
functional baseline for the Android build.

## 4. Dependency compatibility report

| Dependency | Version | Decision |
| --- | --- | --- |
| Flutter SDK (CI pinned) | 3.50.1 | unchanged |
| Dart SDK | ^3.13.0 | unchanged |
| flutter_riverpod | ^3.4.2 | unchanged |
| go_router | existing pin | unchanged — single navigation owner |
| lucide_icons_flutter | existing pin | unchanged — icon family already consistent |
| liquid glass shader | in-repo `ui/shaders/liquid_glass.frag` | reused, not replaced |
| React / React DOM | 19.2.4 | unchanged |
| Vite | 7.1.7 | unchanged |
| TypeScript | 5.9.2 | unchanged |
| lucide-react | 1.25.0 | unchanged |

Candidate animation packages were evaluated and **not** added:

- `rive` — no Rive runtime asset exists, and generating one requires the Rive
  editor. Adding the package alone would ship dead weight; the animated mark is
  implemented with `CustomPainter` + the existing ticker instead.
- `flutter_animate` / `animations` — the repository already owns route
  transitions (`OmniPageRoute`, `OmniPage`) and the glass engine. A second
  animation system would duplicate responsibilities that AGENTS.md forbids.
  Micro-interactions are implemented in `ui/lib/widgets/omni_motion.dart`
  without new dependencies.
- Thinking-orb packages — no maintained package maps to the real ACP states;
  a small painted status ring is used instead and is driven only by states the
  runtime actually reports.

## 5. Known risks carried into the redesign

1. **No local Flutter/JDK toolchain.** Dart and Kotlin edits can only be
   verified by CI. Changes are therefore small, isolated and each phase is
   pushed for CI before the next one.
2. **Legacy Chinese volume.** 885 files contain Han characters, most as
   bilingual UI fallbacks and comments. See the phased plan and exceptions in
   [02-chinese-cleanup.md](02-chinese-cleanup.md).
3. **Launcher icon variants.** Six user-selectable icon variants persist in
   storage (`AppIconVariant`). Only the default (brand) variant and the default
   splash are re-authored; variant art is preserved for compatibility.
4. **MCP local server exposure.** The device MCP server binds a socket; the
   redesign must not weaken its loopback/origin/DNS protections. Audited in
   [06-security-permissions.md](06-security-permissions.md).
5. **WebChat avatar weight.** `na-avatar.png` is 1.36 MB and is the largest
   single WebChat asset. It is intentionally untouched (assistant persona art),
   and the new brand mark ships at 19 kB.
