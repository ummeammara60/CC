#!/usr/bin/env bash
set -euo pipefail
file=${1:-/var/www/cc/status.json}
jq -r '.instances[] | "\(.name)  \(.status)"' "$file"
jq -e 'all(.instances[]; .status=="PASS")' "$file" >/dev/null
