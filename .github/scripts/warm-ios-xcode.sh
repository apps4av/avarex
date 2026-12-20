#!/usr/bin/env bash
# Flutter gives `xcodebuild -showBuildSettings` one minute and a single retry.
# On the xcode-27 runner that query can take longer while Xcode, CocoaPods,
# and Swift packages settle. A timeout then surfaces as
# "No Xcode build settings have been found" / "Unable to start the app".
# Resolve the booted simulator and finish the same query here with a longer
# wait so the later `flutter test` call hits a warm Xcode.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"

UDID="$(
  xcrun simctl list devices booted |
    sed -n 's/.*iPhone 17 (\([A-F0-9-]*\)).*/\1/p' |
    head -n 1
)"
if [[ -z "$UDID" ]]; then
  echo "No booted iPhone 17 simulator found" >&2
  xcrun simctl list devices booted >&2
  exit 1
fi
echo "SIMULATOR_UDID=$UDID" >> "${GITHUB_ENV:-/dev/null}"
export SIMULATOR_UDID="$UDID"
echo "Using simulator $UDID"

if [[ -f ios/Podfile ]]; then
  echo "Installing CocoaPods"
  (cd ios && pod install)
fi

BUILD_DIR="$ROOT/build/ios"
mkdir -p "$BUILD_DIR/SourcePackages"

run_with_limit() {
  local seconds="$1"
  shift
  "$@" &
  local pid=$!
  local elapsed=0
  while kill -0 "$pid" 2>/dev/null; do
    if (( elapsed >= seconds )); then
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

warm_once() {
  echo "Resolving Swift packages"
  run_with_limit 600 \
    xcrun xcodebuild \
      -resolvePackageDependencies \
      -project ios/Runner.xcodeproj \
      -scheme Runner \
      -clonedSourcePackagesDirPath "$BUILD_DIR/SourcePackages"

  echo "Querying Xcode build settings"
  run_with_limit 600 \
    xcrun xcodebuild \
      -clonedSourcePackagesDirPath "$BUILD_DIR/SourcePackages" \
      -skipPackagePluginValidation \
      -skipPackageSignatureValidation \
      -project ios/Runner.xcodeproj \
      -scheme Runner \
      -configuration Debug \
      -sdk iphonesimulator \
      -destination "id=$UDID" \
      -showBuildSettings \
      BUILD_DIR="$BUILD_DIR"
}

for attempt in 1 2 3; do
  echo "Warming Xcode, attempt $attempt"
  if warm_once; then
    echo "Xcode build settings are ready"
    exit 0
  fi
  echo "Xcode warm-up failed; stopping leftover xcodebuild processes"
  killall xcodebuild 2>/dev/null || true
  sleep 5
done

echo "xcodebuild -showBuildSettings did not finish after retries" >&2
exit 1
