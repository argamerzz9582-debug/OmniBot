#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "Usage: $0 /path/to/release.apk" >&2
  exit 2
fi

apk_path="$1"
expected_package="${EXPECTED_APPLICATION_ID:-cn.com.omnimind.bot}"
expected_cert="${EXPECTED_CERT_SHA256:-}"
expected_cert="$(printf '%s' "$expected_cert" | tr -d ':[:space:]' | tr '[:upper:]' '[:lower:]')"

if [[ ! -s "$apk_path" ]]; then
  echo "Release APK is missing or empty: $apk_path" >&2
  exit 1
fi
if [[ -z "$expected_cert" ]]; then
  echo "EXPECTED_CERT_SHA256 is required to verify the release signing certificate." >&2
  exit 1
fi
for tool in sha256sum unzip apkanalyzer apksigner; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "Required APK verification tool is unavailable: $tool" >&2
    exit 1
  fi
done

checksum_file="${apk_path}.sha256"
if [[ ! -s "$checksum_file" ]]; then
  echo "APK checksum file is missing or empty: $checksum_file" >&2
  exit 1
fi
(cd "$(dirname "$apk_path")" && sha256sum --check "$(basename "$checksum_file")")
unzip -tqq "$apk_path"

package_id="$(apkanalyzer manifest application-id "$apk_path")"
if [[ "$package_id" != "$expected_package" ]]; then
  echo "Unexpected application ID: expected $expected_package, got $package_id" >&2
  exit 1
fi

debuggable="$(apkanalyzer manifest debuggable "$apk_path" | tr '[:upper:]' '[:lower:]' | tr -d '[:space:]')"
if [[ "$debuggable" != "false" ]]; then
  echo "Release APK must have debuggable=false; got: ${debuggable:-empty}" >&2
  exit 1
fi
if [[ -n "${EXPECTED_VERSION_NAME:-}" ]]; then
  actual_version_name="$(apkanalyzer manifest version-name "$apk_path")"
  if [[ "$actual_version_name" != "$EXPECTED_VERSION_NAME" ]]; then
    echo "APK versionName mismatch: expected $EXPECTED_VERSION_NAME, got $actual_version_name" >&2
    exit 1
  fi
fi
if [[ -n "${EXPECTED_VERSION_CODE:-}" ]]; then
  actual_version_code="$(apkanalyzer manifest version-code "$apk_path")"
  if [[ "$actual_version_code" != "$EXPECTED_VERSION_CODE" ]]; then
    echo "APK versionCode mismatch: expected $EXPECTED_VERSION_CODE, got $actual_version_code" >&2
    exit 1
  fi
fi

signature_report="$(mktemp)"
trap 'rm -f "$signature_report"' EXIT
apksigner verify --verbose --print-certs "$apk_path" >"$signature_report"
apk_cert="$(sed -nE 's/.*Signer #[0-9]+ certificate SHA-256 digest: ([[:xdigit:]:]+).*/\1/p' "$signature_report" | head -n 1 | tr -d ':' | tr '[:upper:]' '[:lower:]')"
if [[ -z "$apk_cert" || "$apk_cert" != "$expected_cert" ]]; then
  echo "APK signer certificate does not match the configured release keystore." >&2
  exit 1
fi

entries="$(unzip -Z1 "$apk_path")"
for required_entry in \
  'lib/arm64-v8a/libapp.so' \
  'assets/flutter_assets/FontManifest.json' \
  'assets/webchat/index.html'; do
  if ! grep -Fxq "$required_entry" <<<"$entries"; then
    echo "Required production asset is missing from APK: $required_entry" >&2
    exit 1
  fi
done
if ! grep -Eq '^assets/webchat/assets/[^/]+\.(js|css)$' <<<"$entries"; then
  echo "Compiled WebChat JavaScript/CSS assets are missing from APK." >&2
  exit 1
fi

printf 'APK validation passed: package=%s signer_sha256=%s size_bytes=%s\n' \
  "$package_id" "$apk_cert" "$(wc -c < "$apk_path" | tr -d '[:space:]')"
