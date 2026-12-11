#!/bin/sh
# Compares BreathingPauseFinder with the breathing events experts marked in
# sleep-lab recordings (PSG-Audio: Korompili et al., Sci Data 8, 197, 2021;
# CC BY 4.0, from the partial mirror on Hugging Face).
#
# Usage: sh scripts/check-breathing-pauses.sh <folder outside this repo> tune|check
#
#   tune    16 patients to adjust the finder's settings with
#   check   48 others; the result that counts. Looking at it while changing
#           settings makes it worthless.
#
# Streams 40 minutes per patient (about 500 MB each) and keeps only levels, so
# the folder stays small. A patient already there isn't fetched again.
#
# Passes when at least 70% of pauses lie in marked events and pauses per hour
# heard rise with marked events per hour of sleep (rank correlation 0.6).
set -eu
FOLDER=$(cd "${1:?usage: sh scripts/check-breathing-pauses.sh <folder> tune|check}" && pwd)
GROUP=${2:?tune or check}
cd "$(dirname "$0")/.."
BUILD=$FOLDER/build
mkdir -p "$BUILD"
CORE=Sources/SleepCore
swiftc -O -o "$BUILD/levels" "$CORE/Audio/Biquad.swift" "$CORE/Breathing/BreathingLevelMeter.swift" scripts/breathing-check/levels/main.swift
swiftc -O -o "$BUILD/evaluate" "$CORE/Breathing/NightBreathing.swift" "$CORE/Breathing/BreathingPauseFinder.swift" scripts/breathing-check/evaluate/main.swift
python3 -I scripts/breathing-check/fetch.py "$FOLDER" "$GROUP" "$BUILD/levels"
"$BUILD/evaluate" "$FOLDER" "$GROUP"
