# 우리동네 맞고 모바일 아이콘 v3

상태: 복순 이모·화투 중심 v3 패키지. 정감 있는 웃는 얼굴과 화투패를 강조합니다.
이전 카드 중심 시안은 `assets/app_icon_v1/`, `assets/app_icon_v1.zip`으로 별도 보존했습니다. v2 왕언니 시안은 `assets/app_icon_v2/`, `assets/app_icon-v2.zip`에 보존했습니다. 현재 최종 패키지 및 연결은 v3입니다.

| 위치 | 제공 규격 |
| --- | --- |
| master/ | 1254×1254 RGB master, 1254×1254 RGBA foreground 원본 |
| store/google-play-512.png | 512×512 sRGB RGBA PNG, <1024KB, 전체 사각 배경 |
| android/legacy-192.png | Godot launcher 192×192 RGB |
| android/legacy/mipmap-* | mdpi/hdpi/xhdpi/xxhdpi/xxxhdpi 48/72/96/144/192 px |
| android/adaptive-*-432.png | foreground RGBA / background RGB / monochrome RGBA, 각 432×432 |
| android/resources/ | adaptive density별 108/162/216/324/432 px와 API26/33 XML |
| ios/app-store-1024.png | 1024×1024 sRGB RGB, alpha 없음, 모서리 마스크 없음 |
| ios/AppIcon.appiconset/ | iPhone/iPad 전통 asset catalog 및 1024 marketing PNG, Contents.json |
| preview/ | 32/48/96/180 px, circle/squircle/themed 및 안전영역 |

## 원본과 배치

이번 작업으로 자체 생성한 이미지이며 제3자 라이선스 이미지 팩이 아닙니다.
- Master Library: `libfile_ce63366ba3988191bf06b496ba687914`.
- Foreground Library: `libfile_c313349d99288191a28faf16052ac6c9`.
- 공식 Library 도우미로 Mac에 내려받고 파일 읽기 및 실제 픽셀 검토를 완료했습니다.
- Foreground alpha >127 bbox `(39,55)–(1236,1222)` 기준 crop/resize/center. 최종 가시 bbox `(88,91)–(344,341)`는 안전영역 `(84,84)–(348,348)` 안에 있습니다.
- Android 레이어 108dp = 432px. 핵심 가시영역은 중앙 66dp = 264px, 바깥 18dp는 효과 및 마스크 공간입니다.
- Background `#007985`은 마스터의 청록 계열에 맞췄습니다. Monochrome은 인물 실루엣 안에 카드·웃는 눈·입·머리 리본 경계를 투명선으로 남겨 themed tint에 대응합니다.
- 컬러 PNG에 sRGB ICC profile 포함. iOS는 opaque RGB 사각 원본이며 OS 마스크를 굽지 않았습니다. Apple Icon Composer layered `.icon`은 생성하지 않았습니다.
- 원본 alpha >127 영역으로 crop하여, 가장자리의 미세 저알파 노이즈는 배치 기준에서 제외했습니다.
- Google Play 파일은 493,285 bytes입니다.
- PNG 총 43개: 원본 2개와 파생 41개. manifest에 크기, mode, alpha extrema, profile, byte 수, SHA-256 기록.
- 32px에서는 세부 화투 무늬와 얼굴의 미세 디테일은 줄어들지만 웃는 얼굴·리본·패 색상이 유지됩니다. Monochrome 32px는 머리 실루엣이 강하고 카드/얼굴 선은 작게 보입니다.

## 프로젝트 및 검증

- 앱 표시명 `우리동네 맞고`, bundle ID `com.gyuha.matgo` 유지.
- `project.godot` config/icon은 v3 iOS 1024 PNG, Android export 네 아이콘 경로는 v3 192/432 PNG에 연결.
- 기존 사용자 export/서명 정보 및 게임코드는 변경하지 않았습니다. 프로젝트에 적용되는 AGENTS.md는 발견되지 않았습니다.
- Godot 4.7.2 headless import 완료. PNG 규격 및 안전영역, 32/48/96/180 px 원형·squircle·단색 미리보기 확인.
- Android debug APK `/tmp/matgo-icon-check-v3.apk`에서 export 및 서명 검증, 실제 아이콘 픽셀/규격, adaptive XML 세 레이어 참조, label/package 확인.
- SDK36 export에 build-tools 35.0.1 fallback 경고, 샌드박스 adb 및 editor settings 쓰기 경고가 있었으나 import/export는 완료되었습니다.
- iOS 빌드/actool, 실제 단말 launcher, release/AAB는 미검증입니다. iOS export/서명 환경을 추가하지 않았습니다.

## 사용 및 재생성

Godot는 이미 연결한 PNG를 사용합니다. 네이티브 Android 프로젝트에서는 `android/legacy/mipmap-*`와 `android/resources/`를 병합하고 `@mipmap/ic_launcher`를 선택하세요. Xcode에서는 `ios/AppIcon.appiconset`을 Assets.xcassets에 추가하고 App Icon Set으로 선택하세요.

`tools/app_icon/package_icons.py`를 Pillow로 실행하면 v3를 재생성합니다. 이번 실행은 기존 `/Users/gyuha/workspace/capture-macro2/.venv/bin/python`의 Pillow 12.2.0을 사용했습니다. 재생성은 manifest의 수동 검토 및 빌드 기록을 초기화합니다. v2 스크립트는 `tools/app_icon/package_icons_v2.py`에 보존했습니다. v1 스크립트는 `tools/app_icon/package_icons_v1.py`에 보존되어 있으며 v1 원본 경로에 맞춰야 재사용할 수 있습니다.

## 확인한 공식 문서 (2026-10-04)

- [Android adaptive icons](https://developer.android.com/develop/ui/compose/system/icon_design_adaptive)
- [Google Play icon design specifications](https://developer.android.com/distribute/google-play/resources/icon-design-specifications)
- [Google Play preview asset requirements](https://support.google.com/googleplay/android-developer/answer/9866151)
- [Apple app icons](https://developer.apple.com/design/human-interface-guidelines/app-icons)
- [Xcode asset catalog icon configuration](https://developer.apple.com/documentation/xcode/configuring-your-app-icon)
- [Apple asset catalog App Icon format](https://developer.apple.com/library/archive/documentation/Xcode/Reference/xcode_ref-Asset_Catalog_Format/AppIconType.html)
- [Godot Android export icon fields](https://docs.godotengine.org/en/stable/classes/class_editorexportplatformandroid.html)

