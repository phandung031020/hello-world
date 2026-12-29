#!/usr/bin/env bash
# Chạy trên GitHub Actions: cài APK lên máy ảo Android 14, mở app, gửi thông báo thử.
set -euo pipefail
apk=$1
app=com.phandung031020.nhachan
image="system-images;android-34;google_apis;x86_64"
sdk=$ANDROID_HOME
export PATH="$sdk/cmdline-tools/latest/bin:$sdk/platform-tools:$sdk/emulator:$PATH"
# avdmanager và emulator có thể tìm máy ảo ở hai nơi khác nhau nếu không chỉ rõ.
export ANDROID_AVD_HOME="$HOME/.android/avd"
mkdir -p smoke "$ANDROID_AVD_HOME"
trap 'status=$?; [ $status = 0 ] || tail -n 40 smoke/emulator.log; exit $status' EXIT

sudo chmod 666 /dev/kvm
(yes || true) | sdkmanager --install "$image" emulator platform-tools > /dev/null
echo no | avdmanager create avd -n smoke -k "$image" -d pixel_6 > /dev/null
emulator -avd smoke -no-window -no-audio -no-boot-anim -no-snapshot -gpu swiftshader_indirect > smoke/emulator.log 2>&1 &
timeout 300 adb wait-for-device shell 'while [ "$(getprop sys.boot_completed)" != 1 ]; do sleep 2; done'

adb install "$apk"
adb shell pm grant "$app" android.permission.POST_NOTIFICATIONS
adb logcat -c
adb shell am start -W -n "$app/.MainActivity"
sleep 15
adb exec-out screencap -p > smoke/app.png

# Tọa độ nút chuông lấy từ cây giao diện, theo nhãn trợ năng.
adb shell uiautomator dump /sdcard/ui.xml > /dev/null
adb pull /sdcard/ui.xml smoke/ui.xml > /dev/null
read -r x y < <(python3 - <<'PY'
import re, xml.etree.ElementTree as ET
for n in ET.parse("smoke/ui.xml").iter("node"):
    if "Thử thông báo" in "|".join(n.attrib.values()):
        a, b, c, d = map(int, re.findall(r"\d+", n.get("bounds")))
        print((a + c) // 2, (b + d) // 2)
        break
PY
)
adb shell input tap "$x" "$y"
sleep 4
adb shell dumpsys notification --noredact > smoke/notifications.txt
adb shell cmd statusbar expand-notifications
sleep 2
adb exec-out screencap -p > smoke/notification.png
adb logcat -d > smoke/logcat.txt

if grep -E "FATAL EXCEPTION|E/flutter|E flutter" smoke/logcat.txt; then exit 1; fi
adb shell pidof "$app"
grep -q "Thông báo đang hoạt động" smoke/notifications.txt
echo "OK"
