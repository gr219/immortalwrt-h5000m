#!/usr/bin/env bash
# Usage: fetch.sh <url> <sha256> <output>
set -euo pipefail
curl -fsSL --retry 5 --retry-all-errors -o "$3" "$1"
echo "$2  $3" | sha256sum -c -
