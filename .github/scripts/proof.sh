#!/usr/bin/env bash
# Build the release twice, once per language, install each on the emulator,
# launch it, prove the first-run page, the home screen and the double-back
# guard, and keep the screenshots and the logcat. Then build one plain release
# APK, the one a person installs, and keep that too.
#
# Called by the emulator runner's single-line script, because that runner
# flattens a multi-line script into one line and a shell loop does not survive
# that.
set -euo pipefail

VERSION_NAME="${VERSION_NAME:-1.0.0}"
VERSION_CODE="${VERSION_CODE:-1}"
PKG="com.roidnet.plumberexam"

mkdir -p proof

# Screen size in pixels, so a tap lands where the button is on any emulator.
screen_size() {
  adb shell wm size | tr -d '\r' | awk -F'[: ]+' '{print $3}'
}

# tap_fraction X Y : tap at a fraction of the screen width and height.
tap_fraction() {
  local size w h
  size=$(screen_size)
  w=${size%x*}
  h=${size#*x}
  adb shell input tap "$((w * $1 / 100))" "$((h * $2 / 100))"
}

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
  cp build/app/outputs/flutter-apk/app-release.apk "proof/plumberexam-$LANG_CODE.apk"
  sha256sum "proof/plumberexam-$LANG_CODE.apk"

  adb wait-for-device
  adb install -r "proof/plumberexam-$LANG_CODE.apk"
  adb shell am force-stop "$PKG"
  adb logcat -c
  adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1
  sleep 25
  adb shell screencap -p "/sdcard/intro-$LANG_CODE.png"
  adb pull "/sdcard/intro-$LANG_CODE.png" "proof/intro-$LANG_CODE.png"

  # The first-run page: Skip is in the leading corner for Arabic and the
  # trailing corner for English, because the whole layout mirrors.
  if [ "$LANG_CODE" = "ar" ]; then
    tap_fraction 12 6
  else
    tap_fraction 88 6
  fi
  sleep 4
  # The paywall opens once after the first-run pages, and closing it opens the
  # discount. Back dismisses a sheet, so two backs reach home without guessing
  # where a button is.
  adb shell input keyevent KEYCODE_BACK
  sleep 3
  adb shell input keyevent KEYCODE_BACK
  sleep 3
  adb shell screencap -p "/sdcard/home-$LANG_CODE.png"
  adb pull "/sdcard/home-$LANG_CODE.png" "proof/home-$LANG_CODE.png"

  # The double-back guard, in two passes so the timing is honest.
  #
  # Pass one: one press on home must leave the app running and say what the
  # second press does. The screenshot is taken on its own, because screencap
  # costs a second or more and the exit window is only two.
  adb shell input keyevent KEYCODE_BACK
  adb shell screencap -p "/sdcard/back-$LANG_CODE.png"
  adb pull "/sdcard/back-$LANG_CODE.png" "proof/back-$LANG_CODE.png"
  PID_AFTER_FIRST=$(adb shell pidof "$PKG" 2>/dev/null | tr -d '\r' || true)
  echo "pid_after_first_back=${PID_AFTER_FIRST:-none}"
  if [ -z "$PID_AFTER_FIRST" ]; then echo "the app exited on one back press"; exit 1; fi

  # Pass two: the window resets, then two presses inside two seconds leave.
  sleep 3
  adb shell input keyevent KEYCODE_BACK
  sleep 1
  adb shell input keyevent KEYCODE_BACK
  sleep 3
  # The process may linger in the background after its activity finishes, so
  # the check is the resumed activity, not the pid.
  RESUMED=$(adb shell dumpsys activity activities 2>/dev/null | grep -m1 mResumedActivity || true)
  PID_AFTER_SECOND=$(adb shell pidof "$PKG" 2>/dev/null | tr -d '\r' || true)
  echo "resumed_after_second_back=${RESUMED:-none}"
  echo "pid_after_second_back=${PID_AFTER_SECOND:-none}"
  case "$RESUMED" in
    *"$PKG"*) echo "the app is still the resumed activity after two presses"; exit 1 ;;
    *) echo "the app left the foreground on the second press" ;;
  esac

  adb logcat -d > "proof/logcat-$LANG_CODE.txt"

  # Read the state before judging it: a check that prints nothing and exits 1
  # says nothing about which of the two conditions failed.
  FOCUS=$(adb shell dumpsys window 2>/dev/null | grep -m1 mCurrentFocus || true)
  echo "focus=${FOCUS:-none}"
  adb uninstall "$PKG"
done

# The builds a person installs.
#
# The universal APK is what a store would take; it is ~55 MB and the delivery
# channel to Mohammed caps a file at 50 MB. So the file he actually receives is
# the arm64 one, which is the architecture every phone he tests on uses, at
# about a fifth of the size.
echo "=== store build (universal)"
flutter build apk --release \
  --build-name="$VERSION_NAME" \
  --build-number="$VERSION_CODE" \
  -PallowDebugSigning=true
cp build/app/outputs/flutter-apk/app-release.apk \
  "proof/plumberexam-$VERSION_NAME+$VERSION_CODE.apk"
sha256sum "proof/plumberexam-$VERSION_NAME+$VERSION_CODE.apk"

echo "=== delivery build (arm64)"
flutter build apk --release \
  --target-platform android-arm64 \
  --build-name="$VERSION_NAME" \
  --build-number="$VERSION_CODE" \
  -PallowDebugSigning=true
cp build/app/outputs/flutter-apk/app-release.apk \
  "proof/plumberexam-$VERSION_NAME-arm64.apk"
sha256sum "proof/plumberexam-$VERSION_NAME-arm64.apk"
