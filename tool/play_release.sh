#!/usr/bin/env bash
set -euo pipefail

# Public certificate of VNEdit's upload key, independent of Play App Signing.
expected=F2:AC:E4:9E:E0:1F:80:12:50:68:96:62:BB:FE:7E:BA:F2:3F:14:EF:49:94:83:3C:C6:4A:74:20:43:AA:63:43
aab=build/app/outputs/bundle/release/app-release.aab

fail() {
  echo "$1" >&2
  exit 1
}

check_certificate() {
  local actual
  actual="$(openssl x509 -noout -fingerprint -sha256)"
  [[ "${actual#*=}" == "$expected" ]] || fail 'Unexpected upload certificate. Check vnedit_upload.'
}

version_code() {
  local base count number
  base="$(sed -nE 's/^version:[[:space:]]*[^+]+\+([0-9]+)[[:space:]]*$/\1/p' pubspec.yaml)"
  count="${PROJECT_BUILD_NUMBER:-}"
  [[ "$base" =~ ^[1-9][0-9]{0,9}$ && "$count" =~ ^[1-9][0-9]{0,9}$ ]] ||
    fail 'Expected a numeric pubspec build number and positive PROJECT_BUILD_NUMBER.'
  number=$((base + count))
  ((number > 4 && number <= 2100000000)) || fail 'Android version code out of range.'
  echo "$number"
}

preflight() {
  [[ "${CM_TAG:-}" =~ ^vnedit-internal-[0-9]+-[0-9]+$ ]] ||
    fail 'Start the release from Mobile checks on main.'
  [[ "${CM_COMMIT:-}" == "$(git rev-parse HEAD)" ]] || fail 'Codemagic checkout does not match CM_COMMIT.'
  [[ -f "${CM_KEYSTORE_PATH:-}" && -n "${CM_KEYSTORE_PASSWORD:-}" &&
     -n "${CM_KEY_PASSWORD:-}" && "${CM_KEY_ALIAS:-}" == upload ]] ||
    fail 'Configure the vnedit_upload signing identity in Codemagic.'
  [[ -n "${GOOGLE_PLAY_SERVICE_ACCOUNT_CREDENTIALS:-}" ]] ||
    fail 'Set GOOGLE_PLAY_SERVICE_ACCOUNT_CREDENTIALS in vnedit_google_play.'
  keytool -exportcert -rfc -keystore "$CM_KEYSTORE_PATH" -alias "$CM_KEY_ALIAS" \
    -storepass:env CM_KEYSTORE_PASSWORD | check_certificate
  version_code >/dev/null
}

verify_bundle() {
  [[ -s "$aab" ]] || fail 'Release bundle is missing.'
  jarsigner -verify "$aab" >/dev/null
  keytool -printcert -rfc -jarfile "$aab" | check_certificate
  echo 'Verified VNEdit upload certificate and AAB signature.'
}

case "${1:-}" in
  preflight) preflight ;;
  build)
    preflight
    number="$(version_code)"
    echo "Building VNEdit Android version code $number"
    flutter build appbundle --release --no-pub --build-number="$number"
    verify_bundle
    ;;
  verify) verify_bundle ;;
  version-code) version_code ;;
  *) fail 'Usage: bash tool/play_release.sh preflight|build|verify|version-code' ;;
esac
