#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENGINE="$ROOT/third_party/mbox"
OUT="$ROOT/build/mbox/android"
PLUGIN="$ROOT/third_party/flutter-sing-box"

# Never compile the native core on a small application/production host.
"$ROOT/tool/check_build_resources.sh"
EXPECTED_MBOX_REV="4a94ac692ebd54899b768ba744418851fb164092"
EXPECTED_PLUGIN_REV="e45cec214a968b405d837ef35cc7ebbaa0b169fc"

actual_mbox_rev="$(git -C "$ENGINE" rev-parse HEAD)"
actual_plugin_rev="$(git -C "$PLUGIN" rev-parse HEAD)"
[[ "$actual_mbox_rev" == "$EXPECTED_MBOX_REV" ]] || {
  echo "Unexpected mbox revision: $actual_mbox_rev" >&2
  exit 1
}
[[ "$actual_plugin_rev" == "$EXPECTED_PLUGIN_REV" ]] || {
  echo "Unexpected sing_box plugin revision: $actual_plugin_rev" >&2
  exit 1
}

: "${ANDROID_HOME:?Set ANDROID_HOME to an installed Android SDK}"
if [[ -z "${ANDROID_NDK_HOME:-}" ]]; then
  ANDROID_NDK_HOME="$(find "$ANDROID_HOME/ndk" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort -V | tail -n 1)"
fi
: "${ANDROID_NDK_HOME:?Install the Android NDK and set ANDROID_NDK_HOME}"
export ANDROID_NDK_HOME

cd "$ENGINE"
go run ./cmd/internal/build_libbox -target android
mkdir -p "$OUT" "$PLUGIN/android/libs"
install -m 0644 libbox.aar "$OUT/libbox.aar"
install -m 0644 libbox-legacy.aar "$OUT/libbox-legacy.aar"
install -m 0644 "$OUT/libbox.aar" "$PLUGIN/android/libs/libbox.aar"
printf 'Built mbox AARs in %s\n' "$OUT"
printf 'The pinned Flutter plugin will resolve the local AAR at android/libs/libbox.aar.\n'
