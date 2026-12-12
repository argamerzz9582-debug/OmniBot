# Performance report

## Method

Profile first, optimise second. In this environment only the WebChat bundle can
be measured directly (Node + Vite). Flutter frame timings, shader compilation
and startup cost cannot be measured without a device, so they are listed as
open work rather than estimated.

## WebChat — measured

| Metric | Before | After | Note |
| --- | --- | --- | --- |
| CSS | 39.90 kB / 8.30 kB gzip | 42.03 kB / 8.75 kB gzip | +2.1 kB for the brand layer, semantic tokens and reduced-motion rules |
| JS | 264.39 kB / 83.31 kB gzip | 265.18 kB / 83.60 kB gzip | +0.8 kB from the login/empty-state changes |
| HTML | 0.68 kB | 0.85 kB | favicon + theme-color + English language |
| Brand mark asset | — | 18.98 kB (128 px source, 512 px source 167 kB not shipped to JS) | decoded once, cached by the browser |
| Build time | 1.81 s | 1.70 s | unchanged toolchain |
| `na-avatar.png` | 1,361.54 kB | unchanged | assistant persona art; resizing needs a design decision |

No React re-render work was introduced: the redesign is CSS/token level plus
two small static elements. Streaming still updates through the existing
reconciliation path (`messageReconciliation.ts`), which is covered by 6 node
tests.

Improvements that are safe and visible:

- The composer focus ring is a single box-shadow transition, not a blurred
  layer.
- Reduced-motion collapses every animation, which also removes continuous
  shimmer/rotation cost for those users.
- The login page no longer renders an always-present empty error paragraph
  with layout shift risk (the element stays for `role="alert"`, but only the
  message changes height once).

## Flutter / Android — not measured (blocked)

Recorded as open work, with the instrumentation to use when hardware is
available:

1. `flutter run --profile` + DevTools timeline for scroll and streaming chat.
2. Shader compilation jank: first-run timing of `liquid_glass.frag` via
   `--trace-skia`/Impeller metrics.
3. Startup: existing `[FlutterStartup]` debug timings are already emitted in
   `app_bootstrap.dart`; capture them on a mid-range device.
4. Memory: long conversation (500+ items) with images and tool output.
5. Battery: the design adds no polling and no continuous animation on idle
   surfaces; the only new animation runs while a turn is in flight and stops on
   completion or reduced motion.

## Design-level performance guardrails applied

- No new animation/premium-effect packages (no Rive runtime, no
  `flutter_animate`), so no extra frame scheduling owners.
- `OmniBrandMark` decodes at the displayed size (`cacheWidth`).
- Status ring is wrapped in `RepaintBoundary` and is repainted only by its own
  ticker.
- Glass shader untouched, so its existing quality modes remain the only
  control surface.
- WebChat reduced-motion removes all animations; no additional rAF loops were
  added.
