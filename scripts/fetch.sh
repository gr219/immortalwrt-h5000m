#!/usr/bin/env bash
# Usage: fetch.sh <url> <sha256> <output>
# A transfer below 500 KB/s for 30 seconds is dropped and resumed on a new
# connection, because a stalled server would otherwise hold the build for hours.
set -euo pipefail
stall=${FETCH_STALL_SECONDS:-30}
tries=8
rm -f "$3"
for try in $(seq "$tries"); do
  rc=0
  curl -fsSL --connect-timeout 20 --speed-limit 512000 --speed-time "$stall" -C - -o "$3" "$1" || rc=$?
  [ "$rc" = 0 ] && break
  echo "fetch.sh: try $try of $tries failed (curl $rc) after $(stat -c %s "$3" 2>/dev/null || echo 0) bytes: $1" >&2
  [ "$try" -lt "$tries" ] || exit "$rc"
  # The server cannot resume, so start over.
  [ "$rc" != 33 ] || rm -f "$3"
  sleep 3
done
echo "$2  $3" | sha256sum -c -
