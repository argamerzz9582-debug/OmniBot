# Security and permission audit

No permission was added, removed or made more permissive in this redesign.
No signing, OTA or credential-storage code was modified. This document records
what exists so reviewers can judge it, plus the two findings that need an
explicit product decision.

## 1. Permission inventory (`app/src/main/AndroidManifest.xml`)

47 `uses-permission` entries were counted. Grouped by capability:

| Group | Permissions | Feature that needs it |
| --- | --- | --- |
| Network | `INTERNET`, `ACCESS_NETWORK_STATE`, `ACCESS_WIFI_STATE`, `CHANGE_NETWORK_STATE`, `CHANGE_WIFI_STATE`, `ACCESS_LOCAL_NETWORK` | providers, WebChat, MCP, LAN discovery |
| Bluetooth | `BLUETOOTH`, `BLUETOOTH_ADMIN` (≤ API 30), `BLUETOOTH_CONNECT`, `BLUETOOTH_SCAN` | local device pairing features |
| Media / capture | `CAMERA`, `RECORD_AUDIO`, `READ_MEDIA_IMAGES`, `READ_MEDIA_AUDIO`, `READ_MEDIA_VIDEO`, `READ_MEDIA_VISUAL_USER_SELECTED` | QR scan, voice input, attachments |
| Storage | `READ/WRITE_EXTERNAL_STORAGE`, `MANAGE_EXTERNAL_STORAGE` | workspace file access by user choice |
| Background | `FOREGROUND_SERVICE` (+ `REMOTE_MESSAGING`, `DATA_SYNC`, `MEDIA_PLAYBACK`), `WAKE_LOCK`, `RECEIVE_BOOT_COMPLETED`, `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`, `BACKGROUND_ACTIVITY_STARTS` | long-running agent tasks, scheduled automation, notifications |
| Notifications / alarms | `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`, `SET_ALARM`, `VIBRATE`, `VIBRATE_ALWAYS` | task status, reminders |
| Overlay / system UI | `SYSTEM_ALERT_WINDOW`, `WRITE_SETTINGS` | floating pet overlay, automation actions |
| Personal data | `READ/WRITE_CALENDAR`, `READ/WRITE_CONTACTS`, `READ_SMS`, `READ_CALL_LOG`, `ACCESS_FINE/COARSE/BACKGROUND_LOCATION` | assistant tools that the user explicitly grants |
| Packages / install | `QUERY_ALL_PACKAGES`, `PACKAGE_USAGE_STATS`, `REQUEST_INSTALL_PACKAGES` | app automation, usage stats, in-app APK updates |

Store-policy observations (not changed here, require approval to alter):

- `READ_SMS`, `READ_CALL_LOG`, `MANAGE_EXTERNAL_STORAGE`, `QUERY_ALL_PACKAGES`
  and `REQUEST_INSTALL_PACKAGES` are restricted/high-scrutiny permissions for
  Google Play. The app is distributed through GitHub releases and a signing
  workflow, so this is not a Play submission blocker today, but it must be
  disclosed if that changes.
- Runtime permission prompts and denial paths are implemented in
  `permission_guide` and `special_permission` services; the redesign kept the
  same UI flow and copy structure, so denial handling is unchanged.

## 2. MCP server exposure

`app/.../mcp/McpServerManager.kt`:

- Embedded Ktor CIO server listens on `0.0.0.0` so the WebChat console and LAN
  clients can reach the device; **every** `/mcp` and `/webchat/api` route first
  calls `requireWebChatAuth`, which compares a bearer token in constant time
  (`timingSafeEquals`) against a token stored in an encrypted vault (migrated
  from legacy plaintext MMKV).
- Host header validation (`isAllowedMcpRequestAuthority`) rejects unknown
  authorities, rejects `Origin: null`, and only accepts origins whose host is
  in the device's allowed host list.
- DNS-rebinding protection is enabled (`enableDnsRebindingProtection = true`)
  with an explicit `allowedOrigins` list.
- Session/file tokens are scoped (`McpFileInbox.isTokenValid`) and file
  downloads accept either the file token or the bearer token.
- Loopback-only clients (local ACP harnesses) are still served when the LAN
  server is disabled, by design.

**Finding S1 (needs product approval, not changed):** binding to all interfaces
means the authenticated surface is reachable from the LAN whenever the server is
enabled. Token entropy and constant-time comparison are good, but an opt-in
"LAN access" toggle would reduce exposure. Changing the bind address or defaults
alters behaviour for existing WebChat users, so it is out of scope for a visual
redesign.

**Finding S2 (no action needed):** the port probe helper also binds `0.0.0.0`
briefly to test availability. It opens and immediately closes a `ServerSocket`
without serving requests.

## 3. Secrets

- WebChat requires the device token; it is entered in a password field, never
  placed in the URL, and the app stores it in `localStorage` under the existing
  key (unchanged).
- Provider API keys are stored host-side; the Flutter UI only receives masked
  values. The redesign did not touch provider storage.
- New design assets contain no metadata beyond ImageMagick's stripped profile;
  screenshots and fixtures contain no credentials.
- `docs/redesign` examples contain no tokens. The Chinese-text baseline lists
  file paths only.

## 4. Client-side hardening added in this pass

- WebChat login announces errors via `role="alert"`, marks `aria-invalid`, and
  keeps the token field as `type="password"` with `autocomplete="current-password"`.
- WebChat no longer claims a Chinese document language (`lang="zh-CN"` →
  `lang="en"`), which fixes screen-reader pronunciation for the English UI.
- Reduced-motion is a hard CSS guarantee, not a hint.
- Focus rings use a brand colour with sufficient contrast on both themes.

## 5. Remaining security work (not claimed as done)

- Physical-device verification of overlay/notification/permission flows is
  blocked in this environment.
- A LAN-exposure toggle (S1) needs approval because it changes existing
  connectivity behaviour.
- No penetration test was performed; the audit above is static code review.
