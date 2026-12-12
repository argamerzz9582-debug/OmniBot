# Testing and verification

This file is the evidence log. Nothing here is claimed unless it was executed.

## Environment

| Tool | Available in this workspace | Notes |
| --- | --- | --- |
| Node.js 22.22.3 | yes | used for WebChat and scripts |
| pnpm 10.28.0 (via npx) | yes | `--frozen-lockfile` install succeeded |
| ImageMagick 6 | yes | brand asset generation |
| Python 3 | yes | helper scripts (no PIL) |
| Flutter / Dart SDK | **no** | Flutter tests and analyze run only in CI |
| JDK / Android SDK / adb | **no** | Gradle tests, lint and APK build run only in CI |
| Chromium / Playwright browsers | **no** | browser download CDN is not reachable from this sandbox |
| Physical Android device | **no** | device-level verification is blocked |

Because of the missing toolchains, every Dart/Kotlin change is pushed as a
small commit and validated by the PR workflow before the next phase starts.

## Results in this workspace

| Check | Result |
| --- | --- |
| `cd webchat && npm test` | 15 passed / 0 failed (before and after the redesign) |
| `cd webchat && npm run typecheck` | clean |
| `cd webchat && npm run build` | succeeded; CSS 42.03 kB (gzip 8.74), JS 265.18 kB (gzip 83.60), brand mark 18.98 kB |
| `node --test scripts/resolve-release-version.test.mjs scripts/build-local-release.test.mjs` | 7 passed |
| `node scripts/check-chinese-text.mjs` | 0 unapproved files |
| `bash scripts/build-brand-assets.sh` | regenerates every icon/splash/WebChat asset |

## Flutter / Android coverage that CI runs

The PR workflow (`.github/workflows/ci.yml`) executes:

- `flutter pub get --enforce-lockfile`
- `flutter test` (1,954 existing test cases, plus the new
  `test/widgets/omni_brand_motion_test.dart`)
- `flutter analyze --no-fatal-warnings --no-fatal-infos`
- `:app:testDevelopStandardDebugUnitTest`, plus `baselib`, `assists`,
  `androidgui`, `uikit`, `omniflow-android`, `core:main`,
  `core:terminal-emulator`, `core:terminal-view` unit tests
- `:app:lintDevelopStandardDebug`
- `:app:assembleDevelopStandardDebug`

Results of the current run are recorded in [08-release.md](08-release.md).

## What is not verified

- Frame timings, shader compilation and battery behaviour on hardware.
- Liquid glass rendering on a real GPU.
- Permission prompts, overlays, notifications, Bluetooth, microphone, camera,
  Shizuku and terminal flows on a device.
- Playwright browser regression for WebChat: the spec was written
  (`webchat/tests/e2e/` is intentionally absent because no browser binary can
  be installed here) and must be run where Playwright browsers are available.
- Any claim about low-memory recovery, background execution or OTA install.

These gaps are listed again in the final report and are not implied to pass.
