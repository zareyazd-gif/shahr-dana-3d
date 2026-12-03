#!/usr/bin/env bash
# Retry transient repository/network failures only. Never retry code or test failures.
set -euo pipefail
log="$1"
shift
for attempt in 1 2 3; do
    set +e
    "$@" 2>&1 | tee "$log"
    status=${PIPESTATUS[0]}
    set -e
    if [ "$status" -eq 0 ]; then exit 0; fi
    if [ "$attempt" -eq 3 ] || ! grep -Eiq 'Received status code (429|502|503|504)|Read timed out|Connection timed out|Connection reset|Temporary failure in name resolution' "$log"; then
        exit "$status"
    fi
    cp "$log" "$log.attempt-$attempt"
    echo "Transient repository error; retry $((attempt+1))/3"
    sleep "$((attempt*30))"
done
