#!/usr/bin/env bash
# CocoaPods clones some pods from GitHub, including BoringSSL-GRPC from
# google/boringssl. On the xcode-27 runner that clone can die with
# "RPC failed; curl 56 Recv failure: Connection reset by peer", and Flutter
# then reports "Unable to start the app on the device." Retry the install
# so a dropped clone does not fail the integration test before the app starts.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

if [[ ! -f ios/Podfile ]]; then
  echo "ios/Podfile is missing" >&2
  exit 1
fi

run_with_limit() {
  local seconds="$1"
  shift
  "$@" &
  local pid=$!
  local elapsed=0
  while kill -0 "$pid" 2>/dev/null; do
    if [ "$elapsed" -ge "$seconds" ]; then
      echo "Command timed out after ${seconds}s: $*" >&2
      kill "$pid" 2>/dev/null || true
      sleep 2
      kill -9 "$pid" 2>/dev/null || true
      wait "$pid" 2>/dev/null || true
      return 124
    fi
    sleep 1
    elapsed=$((elapsed + 1))
  done
  wait "$pid"
}

for attempt in 1 2 3; do
  echo "pod install attempt $attempt"
  if run_with_limit 2400 bash -lc 'cd ios && pod install'; then
    echo "CocoaPods install finished"
    exit 0
  fi
  echo "pod install failed on attempt $attempt"
  sleep 20
done

echo "pod install did not finish after retries" >&2
exit 1
