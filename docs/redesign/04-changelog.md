# Change log

Small, reviewable commits; each entry names the exact files that changed and
what was verified before moving on.

## Phase 0 — audit and baseline

- Added `docs/redesign/00-audit.md`, `01-feature-inventory.md`,
  `02-chinese-cleanup.md`, `03-design-system.md`, `05-testing-baseline.md`,
  `06-security-permissions.md`, `07-performance.md`, `08-release.md`,
  `09-skills-and-mcp.md`.
- No source changes. Baseline commands and results recorded.

## Phase 1 — Chinese text cleanup

- `node scripts/check-chinese-text.mjs` added with
  `scripts/chinese-text-allowlist.json` (documented exceptions) and
  `scripts/chinese-text-baseline.json` (reviewed snapshot of 885 legacy files).
- Translated in this pass:
  - `webchat/styles.css` — all 41 Chinese comment lines.
  - `webchat/src/components/ChatPanel.tsx`, `ComposerIcons.tsx` — comments.
  - `webchat/tests/messageReconciliation.test.ts` — fixtures now English.
  - `webchat/index.html` — `lang="zh-CN"` → `lang="en"`.
  - `ui/lib/theme/app_colors.dart` — comments.
  - `ui/lib/features/home/pages/chat/widgets/agent_run_header.dart` — doc comment.
- Remaining Chinese is classified in [02-chinese-cleanup.md](02-chinese-cleanup.md).

## Phase 2 — brand identity and design system

- `scripts/build-brand-assets.sh` (new): keys the plate out of the approved
  reference and generates every derivative from one master.
- `docs/design/brand/` (new): reference screenshot, cropped artwork, transparent
  1024 master.
- Android: `app/src/main/res/mipmap-*` (legacy/round), `drawable-nodpi/launcher_logo.png`,
  `drawable-*/splash_logo_brand.png`, `mipmap-anydpi-v26/ic_launcher*.xml`,
  `values/colors.xml`, `values/omni_brand_colors.xml`,
  `drawable/splash_background.xml`, `drawable/splash_background_dark.xml`,
  `values/themes.xml`, `values-v31/themes.xml`.
- Flutter: `ui/lib/theme/omni_theme_palette.dart` (brand/semantic tokens),
  `app_theme.dart` (component themes), `app_colors.dart` (brand aliases),
  `ui/lib/services/app_background_service.dart` (bubble/attachment tones),
  `ui/assets/common/brand/omnibot_o.webp`, `ui/assets/common/app_icon_sparkle.png`,
  `ui/assets/common/omnibot_launcher.png`.
- Widgets: `ui/lib/widgets/omni_brand_mark.dart`, `omni_motion.dart` (new).
- Integrations: `chat_empty_greeting.dart` (mark), `agent_run_header.dart`
  (status ring).

## Phase 3 — motion

- `OmniFadeSlideIn`, `OmniPressable`, `OmniStatusOrb` added; all honour
  `MediaQuery.disableAnimations`.
- No animation package added; route transitions remain with `OmniPageRoute`.

## Phase 4/5 — shell, chat, composer

- Theme-level: dock/rail selection lens, composer surface, message bubbles,
  inputs, sheets and buttons all inherit the brand tokens.
- Chat empty state and run header changed structurally (mark, status ring).
- Composer/glass engine untouched to avoid regressing the existing liquid-glass
  pipeline.

## Phase 6 — MCP management

- `ui/lib/features/home/pages/mcp/remote_mcp_servers_page.dart`:
  - bearer token is masked by default with an explicit show/hide control;
  - endpoint validation (scheme + host) with inline, actionable errors;
  - error toast copy no longer names a field that is not on screen.
- No change to MCP transport, auth, storage or server binding.

## Phase 8 — WebChat

- `webchat/styles.css`, `src/components/LoginView.tsx`,
  `src/components/ChatPanel.tsx`, `index.html`, `vite.config.ts`,
  `src/assets/omnibot-*`, `public/favicon.png`.
- Dev-preview host allowlist is environment-driven
  (`VITE_ALLOWED_HOSTS`), production output unaffected.

## Verification after each phase

- WebChat: `npm test` (15/15), `npm run typecheck`, `npm run build`.
- Chinese guard: `node scripts/check-chinese-text.mjs`.
- Flutter/Android: pushed for PR CI; results in [08-release.md](08-release.md).
