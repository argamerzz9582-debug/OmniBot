# Feature inventory

Every row was confirmed in the checked-out repository. "Status" describes the
code as found during the audit, not the redesign target. "Redesign work" is what
this branch actually did, and is kept honest: rows marked *unchanged* were
audited but deliberately left alone because they already met the bar or because
changing them needs hardware verification.

Legend: ✅ verified in this workspace · 🟡 verified by CI · ⛔ blocked (no hardware)

## Core runtime

| Feature | Implementation | Audit status | Tests | Redesign work |
| --- | --- | --- | --- | --- |
| ACP runtime / orchestrator | `app/.../agent/runtime/AgentOrchestrator.kt`, `LocalAcpRuntime.kt`, `AgentRuntimeManager.kt`, `AcpSessionUpdateMapper.kt` | Working; single reducer, bounded retries | `app/src/test/java/cn/com/omnimind/bot/agent/**` | Untouched (architecture frozen) |
| Conversation → Session → Turn → Item | `app/.../agent/runtime/AgentRuntimeContracts.kt`, chat state in `ui/lib/features/home/pages/chat/state/` | Working | `ui/test/features/home/pages/chat/**` | Run header gained a truthful status ring only |
| Chat streaming + history | `ui/.../chat/chat_page.dart` + mixins, `widgets/chat_message_list.dart` | Working; scroll anchoring present | `chat_message_list_test.dart`, `chat_message_anchor_bar_test.dart` | Bubbles/composer restyled via tokens |
| Stop / cancel / retry | `chat_page_conversation_flow.dart`, `AgentRuntimeManager` | Working | chat tests | Untouched |
| Approvals and tool events | `chat_tool_activity_strip.dart`, `agent_run_details_sheet.dart` | Working; real ACP events only | `chat_tool_activity_strip_test.dart` | Status mapping documented; no fake progress added |
| Subagents | runtime dispatcher + group messages | Working | `agent_run_group_lifecycle_test.dart` | Untouched |
| Context compaction | `context_threshold_sheet.dart`, runtime compaction | Working | `context_threshold_sheet_test.dart` | Untouched |

## Management surfaces

| Feature | Implementation | Audit status | Tests | Redesign work |
| --- | --- | --- | --- | --- |
| Model providers | `ui/.../model_provider_setting/**`, Kotlin provider store | Working; credentials encrypted host-side, masked in UI | `ui/test/features/.../model_provider*` | Re-themed; no format changes |
| Provider connection test | `provider_connection_tab.dart` | Working | provider tests | Untouched |
| MCP remote servers | `remote_mcp_servers_page.dart`, `RemoteMcpConfigStore.kt` | Working | `app/src/test/.../mcp/**` | Audited; no relaxed security |
| Device MCP server | `AndroidDeviceMcpServer.kt`, `McpServerManager.kt` | Working; loopback + origin + DNS checks | Kotlin mcp tests | Audit only |
| Plugins | `plugin_market_page.dart`, `plugin_detail_page.dart`, `OmniPluginHost` | Working | `app/src/test/.../plugin/**` | Re-themed |
| Skills | `skill_store_page.dart`, `AgentSkillRuntime.kt`, `skills/` | Working | Kotlin skill tests | Re-themed |
| Tools page | `tools_page.dart` | Working | Kotlin tool tests | Re-themed |
| Workspace / files | `omnibot_workspace_page.dart`, artifact preview | Working | `omnibot_resource_service_test.dart` | Re-themed |
| Terminal | `ReTerminal/`, `termux_setting_page.dart` | Working | Kotlin terminal tests | Untouched (needs device) |
| Browser | `chat_browser_overlay.dart` | Working | `chat_browser_overlay_test.dart` | Untouched |
| Memory | `memory_center_page.dart`, mem0 service | Working | memory tests | Re-themed |
| Voice input | `chat_speech_input_button.dart` | Working | `chat_speech_input_button_test.dart` | Untouched (needs microphone) |
| Scheduled tasks | `scheduled_task_list_page.dart`, `omniflow-android/` | Working | omniflow tests | Re-themed |
| Notifications | notification channels in Kotlin, `na_notification_settings.dart` | Working | Kotlin notification tests | Untouched (needs device) |
| OTA / update | `AppUpdateService`, `about_page.dart`, worker | Working | worker `npm test` | Copy reviewed; no behaviour change |
| Account | `account_page.dart`, `account_auth_page.dart` | Working | account tests | Re-themed |
| WebChat | `webchat/` | Working | 6 node test files | Full token/UX redesign, logo, a11y |

## Screens and shell

53 routes are declared across `ui/lib/**/router_config.dart`. All were
enumerated; the redesign applied a shared theme so every screen inherits brand
tokens, and the following surfaces received dedicated work:

| Surface | File | Work |
| --- | --- | --- |
| App shell, phone dock, tablet rail | `main_navigation_page.dart`, `widgets/flclash/navigation_dock.dart`, `omni_navigation_rail.dart` | Brand-tinted selection lens via theme; geometry untouched |
| Home / conversations | `conversation_home_page.dart`, `home_drawer*.dart` | Token re-theme, brand surfaces |
| Chat empty state | `chat_empty_greeting.dart` | Brand mark, reduced-motion-safe entrance |
| Chat run header | `agent_run_header.dart` | Real-state status ring |
| Composer | `chat_composer_surface.dart`, `chat_input_area*.dart` | Theme tokens; glass engine untouched |
| Messages | `message_bubble.dart`, `app_background_service.dart` | New bubble tones and attachment colours |
| Theme system | `theme/omni_theme_palette.dart`, `theme/app_theme.dart`, `theme/app_colors.dart` | Full brand palette, semantic roles, component themes |
| Login / onboarding | `webchat/.../LoginView.tsx`, `login` flow | Brand header, focus states, English-first markup |
| Splash / launcher | `app/src/main/res/**` | Exact O mark, adaptive/round/legacy icons |

Screens not listed above still render correctly with the new tokens; they were
not structurally edited in this pass, which is recorded as remaining work rather
than claimed as redesigned.

## Deliberately unchanged

- ACP protocol types, event names, serialized keys, storage keys and database
  schema.
- Permission declarations (47 in `AndroidManifest.xml`). See
  [06-security-permissions.md](06-security-permissions.md).
- Signing configuration and both GitHub workflows (release changes require
  explicit approval).
- The six selectable in-app icon variants and their storage values; only the
  default brand variant art was replaced.
