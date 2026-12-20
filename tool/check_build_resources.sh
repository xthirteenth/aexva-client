#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ "${AEXVA_SKIP_RESOURCE_GUARD:-0}" == "1" ]]; then
  echo "WARNING: AEXVA build resource guard explicitly bypassed."
  exit 0
fi

MIN_RAM_GB="${AEXVA_MIN_RAM_GB:-6}"
MIN_DISK_GB="${AEXVA_MIN_DISK_GB:-10}"

if [[ "$(uname -s)" == "Darwin" ]]; then
  total_bytes="$(sysctl -n hw.memsize)"
  total_kb="$((total_bytes / 1024))"
else
  total_kb="$(awk '/MemTotal:/ {print $2}' /proc/meminfo)"
fi
free_kb="$(df -Pk "$ROOT" | awk 'NR == 2 {print $4}')"
min_ram_kb="$((MIN_RAM_GB * 1024 * 1024))"
min_disk_kb="$((MIN_DISK_GB * 1024 * 1024))"

printf 'Build host RAM: %.1f GiB (minimum %.1f GiB)\n' \
  "$(awk -v n="$total_kb" 'BEGIN {print n / 1048576}')" "$MIN_RAM_GB"
printf 'Build host free disk: %.1f GiB (minimum %.1f GiB)\n' \
  "$(awk -v n="$free_kb" 'BEGIN {print n / 1048576}')" "$MIN_DISK_GB"

if (( total_kb < min_ram_kb || free_kb < min_disk_kb )); then
  echo "Refusing native build: host does not meet the safe resource minimum." >&2
  echo "Use a dedicated build runner or increase AEXVA_MIN_RAM_GB / AEXVA_MIN_DISK_GB only after checking capacity." >&2
  exit 78
fi
