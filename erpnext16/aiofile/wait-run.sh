#!/bin/bash
set -euo pipefail

timeout="${WAIT_TIMEOUT:-60}"
targets=()
while [ "$#" -gt 0 ] && [ "$1" != "--" ]; do
    targets+=("$1")
    shift
done
if [ "$#" -eq 0 ] || [ "$1" != "--" ]; then
    echo "usage: wait-run.sh PORT [PORT...] -- COMMAND [ARGS...]" >&2
    exit 2
fi
shift

for port in "${targets[@]}"; do
    wait-for-it -q -t "$timeout" "127.0.0.1:${port}"
done

exec "$@"
