#!/usr/bin/env bash
# Build the release twice, once per language, install each on the emulator,
# launch it, and keep a screenshot and the logcat. Called by the emulator
# runner's single-line script, because that runner flattens a multi-line
# script into one line and a shell loop does not survive that.
set -euo pipefail

VERSION_NAME="${VERSION_NAME:-1.0.0}"
VERSION_CODE="${VERSION_CODE:-1}"
PKG="com.roidnet.airfryerrecipes"

mkdir -p proof
for LANG_CODE in en ar; do
  echo "=== $LANG_CODE"
  flutter pub get
  # Universal, because the emulator is x86_64 and the phones are arm64: a
  # single-ABI build would either not install or prove the wrong binary.
  flutter build apk --release \
    --build-name="$VERSION_NAME" \
    --build-number="$VERSION_CODE" \
    --dart-define=APP_LANG="$LANG_CODE" \
    -PallowDebugSigning=true
  cp build/app/outputs/flutter-apk/app-release.apk "proof/airfryerrecipes-$LANG_CODE.apk"
  sha256sum "proof/airfryerrecipes-$LANG_CODE.apk"

  adb wait-for-device
  adb install -r "proof/airfryerrecipes-$LANG_CODE.apk"
  adb shell am force-stop "$PKG"
  adb logcat -c
  adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1
  sleep 25
  adb shell screencap -p "/sdcard/home-$LANG_CODE.png"
  adb pull "/sdcard/home-$LANG_CODE.png" "proof/home-$LANG_CODE.png"
  adb logcat -d > "proof/logcat-$LANG_CODE.txt"

  # Read the state before judging it: a check that prints nothing and exits 1
  # says nothing about which of the two conditions failed.
  PID=$(adb shell pidof "$PKG" 2>/dev/null | tr -d '\r' || true)
  # The pid is the proof that matters: the process is alive 25 seconds after
  # launch. The window line is printed as a second signal, but it is not a
  # gate, because its shape differs between API levels and a gate that cannot
  # find its own line fails a build that worked.
  FOCUS=$(adb shell dumpsys window 2>/dev/null | grep -m1 mCurrentFocus || true)
  echo "pid=${PID:-none}"
  echo "focus=${FOCUS:-none}"
  if [ -z "$PID" ]; then echo "the app is not running after launch"; exit 1; fi
  case "$FOCUS" in
    *airfryerrecipes*) echo "the app has the focused window" ;;
    *) echo "note: focus line did not name the app; the pid and the screenshot are the proof" ;;
  esac
  adb uninstall "$PKG"
done
