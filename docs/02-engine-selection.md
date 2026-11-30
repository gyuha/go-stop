# 02. 무료 게임 엔진 선정

## 결론

**Godot 4.7.x (GDScript) + Compatibility 렌더러로 확정했습니다**(README D1). `[중간]`
차점은 **Unity 6 (Personal)** 입니다. 두 엔진의 점수 차이는 작고(84 대 81), 결과는 가중치에 민감합니다. 그래서 4절에 이 결정을 다시 여는 **재검토 조건**을 적었습니다.

기준 시점은 2026-10-02입니다.

| 엔진 | 최신 안정판(확인 시점) | 라이선스 |
|---|---|---|
| Godot | 4.7.2 (2026-08-18) | MIT, 완전 무료 |
| Unity 6 Personal | – | 무료. 매출+투자 연 $200k 이하 조건. 스플래시 선택 사항 |
| Cocos Creator | 3.8.8 (2025-12-16) | 무료(엔진 라이선스 세부 조항 확인 필요 `[낮음]`) |
| Defold | – | 무료(Defold License, 소스 공개) |
| Phaser + Capacitor | – | MIT |

---

## 1. 이 게임에 필요한 엔진 요구사항

엔진을 고르기 전에 이 게임이 엔진에 무엇을 요구하는지 정리했습니다.

| 요구사항 | 근거 | 엔진 영향 |
|---|---|---|
| 2D 카드 애니메이션과 팝업 UI가 전부 | 맞고는 3D·물리가 없음 | 2D/UI 생산성이 최우선 |
| 서버 없음, 오프라인 | 솔로 플레이 | 네트워크 기능 불필요 |
| 보상형 광고 1종 + 동의(UMP) | 파산 시에만 광고 | **AdMob 연동 품질**이 유일한 네이티브 의존성 |
| Android + iOS | 모바일 출시 | 두 플랫폼 내보내기 성숙도 |
| 규칙 엔진의 헤드리스 테스트·시뮬레이션 | [09-testing-and-qa.md](09-testing-and-qa.md) | 렌더링 없이 로직 실행 가능해야 함 |
| 저사양 기기 | 맞고 주 이용층의 기기 분포 | 빌드 크기, 2D 성능 |
| 기존 코드 재사용 | [01-legacy-analysis.md](01-legacy-analysis.md) 결론: 게임 코드 재사용 가치 낮음 | Unity 가산점 작음 |

---

## 2. 후보 비교

| 기준 (가중치) | Godot 4.7 | Unity 6 | Cocos Creator 3.8 | Defold | Phaser + Capacitor |
|---|---|---|---|---|---|
| 라이선스 리스크·비용 (20) | 5 — MIT, 조건 없음 | 3 — 무료지만 비공개 소스. 2023년 Runtime Fee 사태(2024년 철회) 이력 | 4 | 5 | 5 |
| 2D·UI 생산성 (20) | 5 — Control 노드, 내장 Tween, AnimationPlayer, 시그널 | 4 — UGUI는 성숙하지만 에디터가 무거움 | 4 | 3 — GUI 도구가 약함 | 3 — 에디터 없음 |
| 모바일 빌드 성숙도 (15) | 4 — Android 안정. iOS는 Xcode 프로젝트 내보내기 | 5 | 4 | 4 | 3 — WebView 기반 |
| AdMob 보상형 + UMP (15) | 3 — 서드파티(Poing Studios) 플러그인. 활발히 유지됨(2026-09 갱신) | 5 — **구글 공식** Unity 플러그인 | 4 — 공식 확장 | 5 — Defold 재단 공식 확장 | 3 — 커뮤니티 플러그인 |
| 언어 진입장벽 (10) | 4 — GDScript(파이썬 계열, 정적 타입 지원) | 3 — C# | 5 — TypeScript(기존 서버 언어) | 2 — Lua | 5 — TypeScript |
| 커뮤니티·자료 (10) | 4 | 5 | 2 — 중국어 중심 | 2 | 4 |
| 빌드 크기·저사양 성능 (5) | 4 | 3 | 4 | 5 | 3 |
| 기존 자산 재사용 (5) | 3 — PNG/MP3만 | 4 — 애니메이션·프리팹을 참고용으로 열어볼 수 있음 | 3 | 3 | 3 |
| **가중 합계 (100점 환산)** | **84** | **81** | **77** | **75** | **74** |

점수는 위 근거에 따른 판단입니다. `[중간]`

---

## 3. Godot을 선택한 이유

1. **"무료"의 의미가 가장 강합니다.** MIT 라이선스라 매출 상한, 스플래시, 계정 로그인, 라이선스 변경 리스크가 없습니다. Unity Personal도 이 게임 규모에서는 사실상 무료입니다. 광고만으로 연 $200k를 넘을 가능성은 매우 낮습니다([06-economy-and-ads.md](06-economy-and-ads.md)). 그래서 차이는 비용이 아니라 **정책 리스크와 소유권**입니다.
2. **기존 Unity 코드의 재사용 가치가 거의 없습니다.**
   - 규칙 엔진과 AI는 원래 서버에 있었습니다.
   - `GameManager`는 네트워크에 강하게 묶여 있고 버그가 많습니다.
   - Unity 2019.4에서 Unity 6로 가는 것은 사실상 재작성입니다.
   - 옮겨 갈 것은 PNG·MP3뿐이고, 이건 어느 엔진이든 똑같이 쓸 수 있습니다.
3. **카드 게임 구조와 잘 맞습니다.** 카드는 씬 인스턴스가 됩니다. 연출은 `Tween` + `await`으로 순차 재생할 수 있습니다. 엔진 이벤트는 시그널로 흘려보냅니다. 별도 트윈 라이브러리(DOTween 같은 것)가 필요 없습니다.
4. **에디터가 가볍고 반복 속도가 빠릅니다.** 1인 또는 소규모 개발에서 체감 차이가 큽니다.
5. **헤드리스 실행**(`godot --headless`)으로 규칙 테스트와 AI 대 AI 시뮬레이션을 CI에서 돌릴 수 있습니다.

### 3.1 Godot의 약점과 대응

| 약점 | 영향 | 대응 |
|---|---|---|
| AdMob 플러그인이 서드파티 | SDK 업데이트 지연, iOS 빌드 문제 가능성 | ① 광고 기능을 `AdService` 인터페이스 뒤에 숨깁니다. ② 보상형 1종만 쓰므로 표면적이 작습니다. ③ 최악의 경우 Godot Android 플러그인(v2)으로 직접 래핑합니다(보상형 1종이면 수백 줄 규모). |
| C# 모바일 내보내기는 아직 실험적 | iOS는 NativeAOT 제약 | **GDScript만 사용**합니다. 정적 타입(`var x: int`)을 강제하는 린트 설정을 씁니다. |
| GDScript 연산 성능 | L4 AI(몬테카를로) 계산량 | 샘플 수를 조정하고 `WorkerThreadPool`을 씁니다. 그래도 부족하면 해당 함수만 GDExtension(C++)으로 옮깁니다. |
| iOS 빌드 | Mac + Xcode 필요 | 모든 엔진에 공통입니다. |

---

## 4. 재검토 조건 (가장 강한 반론)

아래 중 **두 개 이상**이 사실로 드러나면, 0단계([08-roadmap.md](08-roadmap.md))가 끝나기 전에 Unity 6로 재검토합니다. 1단계 이후에는 전환 비용이 커지므로 재검토하지 않습니다.

- 개발자가 Unity·C#에 이미 능숙하고, GDScript를 새로 배우는 비용이 아깝습니다.
- 광고 연동 안정성을 최우선으로 봅니다. 구글이 직접 관리하는 공식 플러그인은 Unity 쪽에만 있습니다.
- 나중에 인앱결제, 원격 설정, 애널리틱스 등 SDK를 여러 개 붙일 계획입니다. SDK 공식 지원은 Unity가 압도적입니다.
- 외주 아티스트나 개발자와 협업합니다. Unity 경험자가 시장에 훨씬 많습니다.

Cocos Creator는 **TypeScript를 꼭 유지하고 싶을 때만** 고려합니다. 공식 AdMob 확장도 있습니다. 다만 한국어·영어 자료가 부족하고 3.8 이후 로드맵이 불투명합니다. `[낮음]`

---

## 5. 확정 기술 스택

| 항목 | 선택 | 비고 |
|---|---|---|
| 엔진 | Godot **4.7.x** 고정 | 개발 중에는 패치 버전(4.7.y)만 올림 |
| 언어 | GDScript (정적 타입) | C# 미사용 |
| 렌더러 | **Compatibility** (OpenGL ES 3.0) | 2D 전용, 저사양 호환성 최우선 `[중간]` |
| 테스트 | 자체 러너 `tests/run_all.gd` (GUT·GdUnit4는 쓰지 않음) | 헤드리스 CI 실행. 플러그인 설치가 필요 없고, 컴파일에 실패한 테스트 파일도 실패로 처리한다 |
| 광고 | AdMob (Poing Studios `godot-admob-plugin`) | 보상형 + UMP. 에디터 Mock 지원 |
| 저장 | `user://` 아래 JSON(`FileAccess`) | 클라우드 저장은 MVP 범위 밖 |
| 버전 관리 | Git + Git LFS(이미지·사운드) | `.godot/` 디렉터리 제외 |
| CI | GitHub Actions: 헤드리스 테스트 → Android AAB 빌드 | iOS는 macOS 러너 |
| 스토어 요구사항 | Android **targetSdk 36**(2026-08-31부터 신규·업데이트 필수), 64비트, **16KB 페이지 정렬** | Godot은 NDK r28로 올리면서 16KB에 대응했습니다(4.5 계열부터로 파악 `[중간]`). 플러그인 네이티브 라이브러리도 확인 |

아래는 이 결정에 이른 판단 흐름입니다. 재검토할 때도 같은 흐름을 씁니다.

```mermaid
flowchart TD
    A[엔진 선택] --> B{Unity·C#에 이미 능숙?}
    B -->|예| C{광고 외 SDK를<br/>여러 개 붙일 계획?}
    C -->|예| U[Unity 6 Personal]
    C -->|아니오| G
    B -->|아니오| D{TypeScript를<br/>반드시 유지?}
    D -->|예| CC[Cocos Creator 3.8]
    D -->|아니오| G[Godot 4.7 + GDScript<br/>확정]

    classDef rec fill:#c8e6c9,stroke:#1b5e20,color:#000
    classDef alt fill:#fff9c4,stroke:#f57f17,color:#000
    class G rec
    class U,CC alt
```

---

## 6. 출처

- Godot 4.7.2 릴리스 시점: https://godotlearning.com/blog/godot-4-7-2-update-guide , https://godotengine.org/download/archive/
- Godot C# 모바일 내보내기 상태: https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html
- Godot 16KB 페이지 대응(NDK r28): https://github.com/godotengine/godot/pull/106358
- Godot AdMob 플러그인: https://github.com/poingstudios/godot-admob-plugin
- Unity Personal 조건($200k, 스플래시 선택): https://unity.com/products/pricing-updates , https://unity.com/products/unity-personal
- Unity Runtime Fee 철회: https://www.gamedeveloper.com/business/unity-is-killing-its-controversial-runtime-fee
- Cocos Creator 3.8 / AdMob 확장: https://www.cocos.com/en/creator-download , https://github.com/iamhainv/cocos-admob
- Defold AdMob·UMP 확장: https://defold.com/extension-admob/ , https://github.com/defold/extension-admob/releases
- Google Play 타깃 API 36: https://support.google.com/googleplay/android-developer/answer/11926878
- Google Play 16KB 페이지 요구사항: https://android-developers.googleblog.com/2025/05/prepare-play-apps-for-devices-with-16kb-page-size.html
