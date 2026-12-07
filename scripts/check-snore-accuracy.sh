#!/bin/sh
# Compares the snores ClipSnores finds with the ones a person marked.
#
# Usage: sh scripts/check-snore-accuracy.sh <folder outside this repo>
#
#   <folder>/tune/    clips to adjust SnoreSegmenter's thresholds with
#   <folder>/check/   clips never used for that; the result that counts
#
# Put a person's clips in one of the two, never both. Each clip (a.m4a) has
# labels with the same name (a.txt), as Audacity exports them:
#   start <tab> end <tab> name
# Mark every snore. Add one label named "event", from 0 to the last snore's
# end: the clip runs about 10 s longer.
#
# Passes when check/ reaches F1 0.90 with starts within 0.5 s.
# Env: DESTINATION (as in run-tests.sh)
set -euo pipefail
CLIPS=$(cd "${1:?usage: sh scripts/check-snore-accuracy.sh <folder>}" && pwd)
cd "$(dirname "$0")/.."
DESTINATION=${DESTINATION:-"platform=iOS Simulator,id=BD630AD5-5A05-4663-8F1B-A17283EBCBF5"}

TEST_RUNNER_SNORE_CLIPS="$CLIPS" xcodebuild test -scheme SleepGuardShared-Package -destination "$DESTINATION" \
  -derivedDataPath .build/xcode-derived-data -only-testing:SleepAudioKitTests/SnoreAccuracyTests \
  | grep -E "SNORE-ACCURACY|error:|✘|Test run with"
