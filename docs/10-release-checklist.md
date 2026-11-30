# 10. 출시 준비 체크리스트

맞고는 스토어 정책상 **시뮬레이션 도박(simulated gambling)** 장르입니다. 이 사실 하나가 연령 등급과 스토어 문구를 결정합니다. 아래 항목은 출시 최소 4주 전에 시작합니다.

1차 출시는 **한국**입니다(README D7 확정). 2.2절 해외 항목은 2차 글로벌 출시 때 적용합니다. 앱에는 광고가 없습니다(2026-11-29 AdMob 제거).

## 1. 계정·비용

| 항목 | 비용 | 비고 |
|---|---|---|
| Google Play Console | $25 (1회) | **2023-11-13 이후 만든 개인 계정은 프로덕션 출시 전 비공개 테스트가 필수입니다.** 테스터 12명 이상이 14일 연속 참여해야 하고, 앱마다 따로 적용됩니다 `[높음]` — 일정에 반영 |
| Apple Developer Program | $99/년 | Mac + Xcode 필요 |
| 개발자 웹사이트 | 무료(GitHub Pages 등) | 개인정보처리방침, 지원 연락처 |

---

## 2. 법·등급

### 2.1 한국

| 항목 | 내용 | 신뢰 |
|---|---|---|
| 등급분류 | Google Play·App Store는 자체등급분류사업자입니다. 스토어 설문으로 등급을 받으므로 게임물관리위원회에 따로 신청하지 않습니다. | `[중간]` |
| 예상 등급 | 국내 고스톱 앱의 등급은 앱과 시기마다 다릅니다. "18세 이상"을 받은 사례가 보도된 적이 있고, 더 낮은 등급 사례도 있습니다. 개별 등급분류번호는 직접 확인하지 못했습니다. **성인 등급을 전제로 기획합니다.** | `[중간]` |
| 사행성 | 현금 가치 있는 재화, 환전, 선물, 유료 머니 판매가 없으면 사행성 게임물 요건을 피할 수 있습니다. **인앱결제로 머니를 팔지 않는 것이 핵심입니다.** | `[중간]` 법률 자문 권장 |
| 개인정보 | 회원가입은 없지만 Firebase Analytics가 기기·사용 데이터를 수집하므로 개인정보처리방침을 공개해야 합니다. | `[높음]` |

### 2.2 해외 (2차 글로벌 출시 시)

| 항목 | 내용 | 신뢰 |
|---|---|---|
| PEGI (유럽) | 도박을 시뮬레이션하는 게임은 PEGI 18 | `[중간]` |
| ESRB (북미) | 유사 고스톱 앱이 Teen(Simulated Gambling) 사례 있음 | `[중간]` |
| Apple 연령 등급 | "시뮬레이션 도박" 빈도 설문에 따라 높은 등급. App Store Connect 설문 결과로 확인 | `[낮음]` |
| 분석 동의 | EEA·영국·스위스 출시 시 Firebase Analytics 수집 동의 흐름 재검토([11-analytics.md](11-analytics.md)) | `[중간]` |

---

## 3. Google Play

- [ ] 패키지 이름 확정(출시 후 변경 불가). 예: `com.<개발자>.matgo`
- [ ] **targetSdk 36**(2026-08-31부터 신규 앱·업데이트 필수), 64비트(arm64-v8a), **16KB 페이지 정렬** 확인
- [ ] AAB로 업로드, Play App Signing 사용, 업로드 키를 안전하게 백업
- [ ] 콘텐츠 등급 설문(IARC): 시뮬레이션 도박 "예"
- [ ] 타깃 연령층: 18세 이상(가족 정책 대상 아님)
- [ ] 광고 포함 선언: **아니요**
- [ ] 광고 ID 선언: Firebase Analytics가 광고 ID(`AD_ID` 권한)를 쓰는지 빌드된 매니페스트로 확인한 뒤 답한다
- [ ] 데이터 보안(Data safety) 양식: Firebase Analytics 수집 항목·용도 신고([11-analytics.md](11-analytics.md))
- [ ] 개인정보처리방침 URL(Firebase Analytics 사용 및 수집 항목 포함)
- [ ] 스토어 등록정보: 앱 이름(상표 검색 후), 아이콘, 스크린샷(세로), 짧은/긴 설명
- [ ] 비공개 테스트 트랙 → (개인 계정) 12명·14일 → 프로덕션 신청 → 단계적 출시(10% → 50% → 100%)

## 4. App Store

- [ ] 번들 ID, 서명 인증서, 프로비저닝
- [ ] 연령 등급 설문(시뮬레이션 도박)
- [ ] 앱 개인정보 보호 라벨(App Privacy)
- [ ] TestFlight 내부 테스트 → 심사 제출

## 5. 앱 내 필수 표시

- [ ] "이 게임은 실제 돈을 걸거나 딸 수 없으며, 게임 머니는 현금 가치가 없습니다." — 타이틀 화면
- [ ] 개인정보처리방침 링크, 오픈소스 라이선스 고지(Godot MIT, 폰트 OFL 등)

## 6. 출시 전 최종 점검

- [ ] 출시 빌드에 쓰지 않는 에셋이 없음(용량 점검. 예: `old/`의 93.8MB `[KR]-Charge.jpg` 같은 미사용 파일)
- [ ] 한글 폰트(티머니 둥근바람, `assets/SOURCES.md`)의 상업 배포 조건 확인, 또는 OFL 폰트로 교체
- [ ] [09-testing-and-qa.md](09-testing-and-qa.md) 기기 QA 전 항목 통과
- [ ] 크래시 수집 수단 결정(Play Console Android vitals만 쓸지, Sentry 등 SDK를 추가할지)

아래는 출시 트랙 흐름입니다.

```mermaid
flowchart LR
    A[내부 테스트] --> B[비공개 테스트<br/>12명 · 14일]
    B --> C[프로덕션 신청]
    C --> D[단계적 출시 10%]
    D -->|크래시·ANR 정상| E[50%]
    E -->|정상| F[100%]
    D -->|이상| H[중단 · 수정] --> A
    E -->|이상| H

    classDef ok fill:#c8e6c9,stroke:#1b5e20,color:#000
    classDef warn fill:#ffcdd2,stroke:#b71c1c,color:#000
    class F ok
    class H warn
```

## 7. 출처

- Google Play 타깃 API: https://support.google.com/googleplay/android-developer/answer/11926878
- Google Play 콘텐츠 등급: https://support.google.com/googleplay/android-developer/answer/9859655
- PEGI 도박 시뮬레이션 등급: https://www.gamedeveloper.com/business/gambling-in-your-game-will-now-automatically-land-it-a-pegi-18-rating
- 게임 등급분류 개요(국내): https://toss.im/apps-in-toss/blog/game_rating_classification
- 국내 모바일 고스톱 등급 보도: https://www.inews24.com/view/103285
- Google Play 개인 계정 테스트 요건: https://support.google.com/googleplay/android-developer/answer/14151465
