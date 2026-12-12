# Chinese text cleanup

## Method

1. `rg -l '\p{Han}'` over the repository (excluding `.git`, build output and
   dependencies) found **885 files** containing at least one Han character.
2. Files were classified by intent rather than blindly replaced:
   - **Bilingual UI copy** — the codebase pattern is
     `english ? 'English' : '中文'` or `LegacyTextLocalizer.isEnglish`. The
     English branch is the default; the Chinese branch is the zh locale. Removing
     it would delete the Chinese locale, which is a feature.
   - **Localization bundle** — `ui/lib/l10n/app_zh.arb` and its generated
     classes, plus `values-zh` Android resources.
   - **Localized documentation** — `README.zh-CN.md`, `*.zh-CN.md`.
   - **Comments and doc comments** — safe to translate, no runtime effect.
   - **Test fixtures** — safe to translate when the strings are arbitrary.
   - **Protocol/model names and third-party payloads** — must not be touched.
3. `scripts/check-chinese-text.mjs` enforces the outcome: Han counts per file
   are compared to a reviewed baseline; new files or growth outside the
   allowlist fail the check. `--report` lists every file, `--update` refreshes
   the baseline (review before committing).

## Translated in this change

| File | Change |
| --- | --- |
| `webchat/styles.css` | 41 comment lines → English, including design-token headers |
| `webchat/src/components/ChatPanel.tsx` | 4 comments |
| `webchat/src/components/ComposerIcons.tsx` | 3 comments |
| `webchat/tests/messageReconciliation.test.ts` | 15 fixture strings → English |
| `webchat/index.html` | document language `zh-CN` → `en` |
| `ui/lib/theme/app_colors.dart` | all comments rewritten in English |
| `ui/lib/features/home/pages/chat/widgets/agent_run_header.dart` | doc comment |
| New docs and scripts | English only |

WebChat now contains **zero** Han characters outside the guard's allowlist.

## Documented exceptions

| Path | Why it stays |
| --- | --- |
| `ui/lib/l10n/app_zh.arb`, `ui/lib/l10n/generated/**` | Chinese locale bundle; deleting it removes a supported language |
| `app/src/main/res/values-zh/**` | Android zh strings |
| `README.zh-CN.md`, `**/*.zh-CN.md` | Chinese documentation |
| Inline bilingual UI literals in Dart/Kotlin | The English branch is what an English user sees; the Chinese branch is the zh locale |
| Third-party model/provider names, protocol payload literals | Compatibility-sensitive values that must not be renamed |

## Known gap (honest)

The full repository still contains Chinese comments in roughly 800 legacy
files (top areas: `ui/lib` 7,265 matching lines, `app/src` 3,439,
`ui/test` 2,481). Translating all of them is a mechanical, high-volume task
that was not completed in this pass. The guard prevents new Chinese from
sneaking in and any file this change touched is clean. The remaining work is
tracked as a staged cleanup rather than claimed as done.

## Verification

```text
$ node scripts/check-chinese-text.mjs
Files with Han characters: 885 (allowlisted: 11)
Top areas by matching lines:
   7265  ui/lib
   3439  app/src
   2481  ui/test
   1512  docs/testing
    750  baselib/src
    479  docs/reference
No unapproved Chinese text detected.
```
