#!/usr/bin/env bash
# Produces a real ANR: runs the anr scenario (which blocks the main thread for
# 30 s), taps the screen so Android notices the app is not responding, then
# chooses "Close app" in the ANR dialog. Android records the exit as an ANR,
# and the agent reports it on the next launch.
set -euo pipefail

PKG=com.cubeapm.cubeshop.flutter

adb shell am start -a android.intent.action.VIEW -d "cubeshop-flutter://scenario/anr" "$PKG" >/dev/null
# Give the app a moment to start blocking its main thread.
sleep 3

# Send a key press the blocked app cannot take. Android shows the ANR dialog
# when the app has not taken it within 5 s. --async keeps `input` from waiting
# for the app, which would also hold back the keys sent to the dialog below.
adb shell input keyevent --async KEYCODE_DPAD_DOWN

dialog_focused() {
  adb shell dumpsys window | grep -q 'mCurrentFocus=.*Application Not Responding'
}

echo "Waiting for the ANR dialog..."
for _ in $(seq 1 20); do
  sleep 1
  dialog_focused || continue
  # The dialog has focus; its first option is "Close app". It can ignore keys
  # for a moment after it appears, so try a few times.
  for _ in 1 2 3 4; do
    sleep 3
    if ! adb shell pidof "$PKG" >/dev/null; then
      break
    fi
    dialog_focused || continue
    # Up moves the focus to the first option and stays there when repeated.
    adb shell input keyevent KEYCODE_DPAD_UP KEYCODE_DPAD_UP KEYCODE_ENTER
  done
  sleep 3
  if adb shell pidof "$PKG" >/dev/null; then
    echo "The app is still running; choose Close app in the dialog yourself." >&2
    exit 1
  fi
  echo "Closed the app from the ANR dialog. Launch it again (make run-android) to send the report."
  exit 0
done
echo "No ANR dialog appeared." >&2
exit 1
