#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "iOS Packet Tunnel setup must be run on macOS with Xcode installed." >&2
  exit 1
fi

# Flutter/Xcode builds are also kept off undersized application hosts.
"$ROOT/tool/check_build_resources.sh"

flutter pub get
# Flutter generates its plugin Swift package during the first iOS build.
flutter build ios --no-codesign
# This creates PacketTunnel, app-group entitlements, and links SingBoxTunnel.
dart run sing_box:setup_ios \
  --project ios/Runner.xcodeproj \
  --target PacketTunnel \
  --app-group group.com.aexva.client
flutter build ios --no-codesign
