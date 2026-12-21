#!/usr/bin/env bash
# Flutter gives `xcodebuild -showBuildSettings` one minute and a single retry.
# On the xcode-27 runner that query can take longer while Xcode settles. A
# timeout then surfaces as "No Xcode build settings have been found" /
# "Unable to start the app". Finish the same query here with a longer wait
# so the later `flutter test` call hits a warm Xcode.
#
# Image 20261216.0451 can pin the runner after an iOS 27.0 simulator boots
# (actions/runner-images#15553). This script can run before boot, using the
# iPhone 17 / iOS 27.2 destination, and again after boot with the device id.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

echo "ImageVersion=${ImageVersion:-unknown} ImageOS=${ImageOS:-unknown}"
echo "Load average: $(sysctl -n vm.loadavg 2>/dev/null || true)"
xcrun simctl list devices booted || true

UDID="$(
  xcrun simctl list devices booted |
    sed -n 's/.*iPhone 17 (\([A-F0-9-]*\)).*/\1/p' |
    head -n 1
)"
if [[ -n "$UDID" ]]; then
  DESTINATION="id=$UDID"
  echo "SIMULATOR_UDID=$UDID" >> "${GITHUB_ENV:-/dev/null}"
  export SIMULATOR_UDID="$UDID"
  echo "Using simulator $UDID"
else
  DESTINATION="platform=iOS Simulator,name=iPhone 17,OS=27.2"
  echo "No booted iPhone 17 yet; warming Xcode with $DESTINATION"
fi

BUILD_DIR="$ROOT/build/ios"
mkdir -p "$BUILD_DIR/SourcePackages"

# Run in a new process group so a timeout can stop xcodebuild and its children.
# macOS does not ship setsid.
run_with_limit() {
  local seconds="$1"
  shift
  python3 -c 'import os, sys; os.setpgrp(); os.execvp(sys.argv[1], sys.argv[1:])' "$@" &
  local pid=$!
  local elapsed=0
  while kill -0 "$pid" 2>/dev/null; do
    if [ "$elapsed" -ge "$seconds" ]; then
      echo "Command timed out after ${seconds}s: $*" >&2
      echo "Load average: $(sysctl -n vm.loadavg 2>/dev/null || true)" >&2
      kill -TERM -"$pid" 2>/dev/null || kill "$pid" 2>/dev/null || true
      sleep 2
      kill -KILL -"$pid" 2>/dev/null || kill -9 "$pid" 2>/dev/null || true
      wait "$pid" 2>/dev/null || true
      return 124
    fi
    sleep 1
    elapsed=$((elapsed + 1))
  done
  wait "$pid"
}

warm_once() {
  echo "Querying Xcode build settings for $DESTINATION"
  run_with_limit 300 \
    xcrun xcodebuild \
      -clonedSourcePackagesDirPath "$BUILD_DIR/SourcePackages" \
      -skipPackagePluginValidation \
      -skipPackageSignatureValidation \
      -project ios/Runner.xcodeproj \
      -scheme Runner \
      -configuration Debug \
      -sdk iphonesimulator \
      -destination "$DESTINATION" \
      -showBuildSettings \
      BUILD_DIR="$BUILD_DIR"
}

for attempt in 1 2; do
  echo "Warming Xcode, attempt $attempt"
  if warm_once; then
    echo "Xcode build settings are ready"
    echo "Load average: $(sysctl -n vm.loadavg 2>/dev/null || true)"
    exit 0
  fi
  echo "Xcode warm-up failed; stopping leftover xcodebuild processes"
  killall xcodebuild 2>/dev/null || true
  sleep 5
done

echo "xcodebuild -showBuildSettings did not finish after retries" >&2
exit 1
