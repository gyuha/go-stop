# 맞고 앱 분석 (GA4 / Firebase)

- Google Analytics 계정: **우리동네 맞고** (`410607150`)
- 앱 수집 속성: **우리동네 맞고 (앱)** (`557248497`), 한국 시간대, KRW, 게임 업종
- 웹 수집 속성: **우리동네 맞고** (`557266584`)
  - 웹 스트림: `https://go-stop.gyuha.com`, 스트림 ID `16463779180`, 측정 ID `G-J8TB7LXTHH`
- Firebase 프로젝트: **Matgo** (`matgo-fc171`, Spark 무료 요금제)
- Android 앱: `com.gyuha.matgo`, 스트림 ID `16039500371`

## 구현

- **Web (`go-stop.gyuha.com`)**: `web/shell.html`에 Google 태그(`gtag.js`, `G-J8TB7LXTHH`)를 포함하고(로컬 `127.0.0.1`/`localhost` 테스트에서는 전송 비활성화), `services/analytics_service.gd`가 `OS.has_feature("web")` 환경에서 `JavaScriptBridge`로 `window.gtag('event', ...)`를 호출해 게임 내 이벤트(`screen_view`, `match_start`, `match_end`, `match_forfeit`, `reward_earned`)를 전송한다.
- **Android**: Godotx Firebase 3.1.0 (MIT)의 Core/Analytics Android 모듈만 사용한다. `services/analytics_service.gd`가 Firebase Core → Analytics 순서로 초기화하고 초기 이벤트를 버퍼링한다. 에디터/데스크톱 테스트에서는 no-op이다. `meta/app.gd`는 `screen_view`, `match_start`, `match_end`, `match_forfeit`, `reward_earned`를 기록한다. 개인 식별자, 카드 내용, 원시 잔액은 보내지 않는다.

`google-services.json`은 Firebase의 공개 앱 구성 파일로 프로젝트 루트에 두고, Android Gradle export 시 플러그인이 `android/build/`로 복사한다. API 키는 인증 비밀키가 아니다. 출시 전 Firebase API 키 제한 및 보안 규칙을 별도로 점검한다.

1. Godot 4.7.2에서 **Project > Install Android Build Template** 실행.
2. `bash tools/configure_firebase_android.sh`로 Google Services Gradle 플러그인 설정. 템플릿을 다시 설치하면 재실행.
3. Android export preset의 Gradle 빌드와 Firebase Core/Analytics 활성화를 확인.
4. 디버그 APK를 실제 기기에 설치하고 `adb shell setprop debug.firebase.analytics.app com.gyuha.matgo`로 Firebase 디버그 모드를 켠 뒤 앱을 재시작한다. Firebase Analytics > DebugView에서 `screen_view`, `match_start`, `match_end` 수신을 확인한다. 검증 후 `adb shell setprop debug.firebase.analytics.app .none.`으로 끈다. SDK 로그는 `adb shell setprop log.tag.FA VERBOSE` 및 `adb shell setprop log.tag.FA-SVC VERBOSE` 후 `adb logcat -v time -s FA FA-SVC`로 확인한다. GA4 실시간 개요는 즉시 반영되지 않을 수 있다.

Android 첫 출시가 한국 대상이라 현재는 Analytics 자동 수집을 켰다(`firebase/privacy_safe_defaults=false`). 출시 전에 개인정보처리방침, Play Console 데이터 보안 양식에 Firebase Analytics 수집 사실을 반영하고, 해외 출시 시 UMP/동의 흐름과 수집 기본값을 재검토한다. iOS 스트림/플러그인은 iOS 내보내기를 시작할 때 별도 구성한다.

플러그인: https://github.com/godot-x/firebase/releases/tag/3.1.0
