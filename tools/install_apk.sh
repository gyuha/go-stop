#!/usr/bin/env bash
# debug APK 를 빌드해 연결된 Android 기기(USB·무선 디버깅 모두)에 설치하고 실행한다.
#   bash tools/install_apk.sh               빌드 + 설치 + 실행
#   bash tools/install_apk.sh --no-build    build/matgo-debug.apk 를 그대로 설치
#   bash tools/install_apk.sh --reinstall   서명이 달라 설치가 거부될 때 기존 앱(저장 데이터 포함)을 지우고 설치
# 기기가 여러 대면 ANDROID_SERIAL=<시리얼> 로 고른다. adb 가 PATH 에 없으면 ADB=/path/to/adb.
cd "$(dirname "$0")/.." || exit 1
PKG="com.gyuha.matgo"
APK="build/matgo-debug.apk"
ADB="${ADB:-$(command -v adb || echo /opt/homebrew/share/android-commandlinetools/platform-tools/adb)}"
BUILD=1
REINSTALL=0
for a in "$@"; do
	case "$a" in
		--no-build) BUILD=0 ;;
		--reinstall) REINSTALL=1 ;;
		*) echo "알 수 없는 옵션: $a" >&2; exit 2 ;;
	esac
done
[ -x "$ADB" ] || { echo "adb 를 찾지 못했다. ADB=/path/to/adb 로 지정하라." >&2; exit 1; }
[ "$BUILD" -eq 1 ] && { task apk || exit 1; }
[ -f "$APK" ] || { echo "$APK 가 없다. --no-build 없이 실행하라." >&2; exit 1; }
# 빌드가 adb 서버를 다시 띄우면 무선 디버깅 기기는 몇 초 뒤에 다시 잡히므로 기다린다.
for _ in $(seq 1 20); do
	DEVICES=$("$ADB" devices | awk 'NR>1 && $2=="device" {print $1}')
	COUNT=$(printf '%s\n' "$DEVICES" | grep -c .)
	[ "$COUNT" -gt 0 ] && break
	sleep 1
done
if [ "$COUNT" -eq 0 ]; then
	echo "연결된 기기가 없다. (adb devices 확인; 무선이면 adb pair/connect)" >&2; exit 1
elif [ "$COUNT" -gt 1 ] && [ -z "$ANDROID_SERIAL" ]; then
	echo "기기가 $COUNT 대다. ANDROID_SERIAL=<시리얼> 로 고르라:" >&2; echo "$DEVICES" >&2; exit 1
fi
[ "$REINSTALL" -eq 1 ] && "$ADB" uninstall "$PKG"
"$ADB" install -r "$APK" || { echo "설치 실패. 서명 충돌이면 --reinstall 로 다시 하라." >&2; exit 1; }
"$ADB" shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null
echo "설치·실행 완료: $PKG"
