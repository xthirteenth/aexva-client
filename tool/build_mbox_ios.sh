#!/usr/bin/env bash
set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "iOS libbox must be built on macOS with Xcode installed." >&2
  exit 1
fi

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ENGINE="$ROOT/third_party/mbox"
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

cd "$ENGINE"
go run ./cmd/internal/build_libbox -target apple -platform ios,iossimulator
FRAMEWORKS="$PLUGIN/ios/sing_box/Frameworks"
TARGET="$FRAMEWORKS/Libbox.xcframework"
STAGING="$FRAMEWORKS/Libbox.xcframework.new"
mkdir -p "$FRAMEWORKS"
rm -rf "$STAGING"
ditto Libbox.xcframework "$STAGING"
[[ -f "$STAGING/Info.plist" ]] || {
  echo "The generated mbox XCFramework is incomplete." >&2
  rm -rf "$STAGING"
  exit 1
}
rm -rf "$TARGET"
mv "$STAGING" "$TARGET"
printf 'Installed mbox XCFramework for the pinned Swift Package Manager plugin at %s\n' "$TARGET"
