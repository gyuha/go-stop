# 01. 기존 소스 분석 (`old/`)

`old/`에는 2020년에 만든 **온라인 2인 대전용** 맞고가 있습니다. 서버와 클라이언트 두 저장소입니다. 새 게임은 **오프라인 솔로(사람 vs NPC)** 이므로 구조가 근본적으로 다릅니다. 이 문서는 무엇을 가져가고 무엇을 버릴지 판단하는 근거를 정리합니다.

## 요약

| 구분 | 내용 | 새 게임에서의 가치 |
|---|---|---|
| 서버 (`old/matgo-server`) | TypeScript, Colyseus 0.13 실시간 룸 서버. **게임 규칙이 전부 서버에 있음** | 규칙의 **참조 구현**으로만 가치. 코드 자체는 Colyseus·DB·비동기 메시지에 묶여 있고 버그가 있어 그대로 쓸 수 없음 |
| 클라이언트 (`old/matgo-client`) | Unity 2019.4.1f1. 서버가 보낸 카드 이동 목록을 재생하는 "표시 전용" 클라이언트. 규칙 로직 없음 | 코드 재사용 가치 낮음. **이미지·사운드 자산**과 **팝업/이벤트 목록**은 참고 가치 큼 |
| NPC AI | 없음. 서버의 시간 초과 자동치기만 있음 | 새로 작성 |

결론: **규칙 엔진, NPC AI, 게임 화면 코드는 어떤 엔진을 고르든 새로 작성합니다.** `[높음]` 그래서 "기존 Unity 프로젝트가 있으니 Unity를 써야 한다"는 논리는 약합니다([02-engine-selection.md](02-engine-selection.md) 참고).

---

## 1. 서버 구조

서버는 메시지 기반 상태 머신입니다. 클라이언트 메시지(`put`, `select`, `goStop` 등)를 받으면 매니저들이 상태를 바꾸고, 그 결과를 `PlayCard[]`(카드별 `from → to`, `action`) 목록으로 방송합니다.

| 파일 | 역할 | 줄 수 |
|---|---|---|
| `src/matgo/MatgoRoom.ts` | Colyseus 룸, 메시지 라우팅, 인증 | 229 |
| `src/matgo/MatgoState.ts` | 동기화 스키마(턴, 바닥, 플레이어, 나가리, 잭팟) | 145 |
| `src/matgo/entity/Card.ts` | 카드 타입·태그 정의 | 92 |
| `src/matgo/entity/PlayerStatus.ts` | **점수·배수·박 계산** | 301 |
| `src/matgo/manager/play/StartCard.ts` | 셔플·분배, 시작 보너스, 총통 | 208 |
| `src/matgo/manager/play/FloorManager.ts` | **턴 처리 핵심**: 매칭, 뻑·쪽·따닥·폭탄·싹쓸이, 피 가져오기 | 749 |
| `src/matgo/manager/play/TurnManager.ts` | 선 결정, 턴 전환 | 233 |
| `src/matgo/manager/PlayManager.ts` | 고/스톱, 정산, 판 종료 | 302 |
| `src/matgo/manager/AutoPlayManager.ts` | 시간 초과 자동치기(타이머) | 264 |
| `src/data/defaultMatgoCards.json` | 카드 50장 + 뒷면 + 폭탄 정의 | 417 |
| `config.yml` | 방 7단계(점당 10 ~ 10,000), 시간 설정, 잭팟 비율 | – |

메시지가 오가는 흐름은 다음과 같습니다.

```
클라이언트 put → MatgoRoom.onMessage → PlayManager.onPlayMessage
   → FloorManager.putCard → flipBackCard → takeCards
   → broadcast(take, PlayCard[]) → 클라이언트가 이동 목록 재생
   → 클라이언트 turnEnd → TurnManager.setNextPlayer
```

### 1.1 그대로 가져갈 것

- **카드 데이터**: `defaultMatgoCards.json`의 id·월·타입·태그 체계([03-game-rules.md](03-game-rules.md) 1절).
- **턴 판정 알고리즘의 골격**: 바닥 매칭 0/1/2/3장 분기, 뒤집기 후 뻑·쪽·따닥 판정, 피 가져오기 순서.
- **이벤트 모델**: `CardMove`(손/바닥/더미/상대) × `CardAction`(쪽·뻑·따닥·폭탄·싹쓸이…) 열거형. 새 엔진의 `GameEvent` 설계 출발점입니다.
- **방 등급 테이블**: `config.yml`의 7단계 점당·최소 입장금·등급명(하수/중수/고수/신).

### 1.2 버리는 것

- Colyseus, Express, GraphQL, TypeORM(MySQL), Redis, JWT 인증, 구글 시트 프리셋 로더.
- **잭팟**(상금 50% 적립): 솔로 게임에서는 의미가 없고 사행성 요소만 남습니다.
- 접속·재접속·중복 로그인·IP 기록, `LogManager`(DB 게임 로그).

### 1.3 발견한 규칙 버그 (새 엔진에서 고칠 것)

자세한 내용과 정답 규칙은 [03-game-rules.md](03-game-rules.md)에 있습니다.

| # | 위치 | 문제 | 신뢰 |
|---|---|---|---|
| B1 | `PlayerStatus.ts:250` | 5광이 15점이 아니라 5점 | `[높음]` |
| B2 | `PlayerStatus.ts:267` | 고 배수 `(고−2)²` → 3고 ×1, 5고 ×9 | `[높음]` |
| B3 | `PlayerStatus.ts:271` | 흔들기 배수 `흔들기×2` → 3회 ×6 | `[높음]` |
| B4 | `PlayerStatus.ts:224` | 피박: 승자 피 10장 경계 누락, 패자 쌍피 미환산 | `[높음]` |
| B5 | `PlayerStatus.ts:288` | 나가리 다음 판 상금이 0원(배수 증가여야 함) | `[높음]` |
| B6 | `PlayerStatus.ts:18,136` | `maxScore`를 갱신하지 않음 → 고 이후 매 턴 고/스톱 팝업 | `[높음]` |
| B7 | `TurnManager.ts:177` | 선 결정 시 카드 객체를 `<`로 비교 → 항상 두 번째 플레이어가 선 | `[높음]` |
| B8 | `StartCard.ts:150,175` | 총통 보유자와 상관없이 현재 턴 플레이어가 승리 | `[높음]` |
| B9 | `FloorManager.ts:674` | 나가리 판정이 "바닥 0장 & 더미 0장"이라 사실상 발동 안 함 | `[중간]` |
| B10 | `PlayManager.ts:249` | 나가리 처리가 주석 처리됨 | `[높음]` |
| B11 | `FloorManager.putCard` | 흔들기 요청 시 손패 3장 보유 여부를 검증하지 않음 | `[높음]` (오프라인에서는 UI가 막으면 됨) |

이 버그들의 공통 원인은 **규칙 테스트가 하나도 없다**는 것입니다. `jest`가 설정돼 있지만 `*.test.ts` 파일이 없습니다. 새 엔진은 규칙 테스트를 먼저 작성합니다([09-testing-and-qa.md](09-testing-and-qa.md)).

---

## 2. 클라이언트 구조

### 2.1 씬 흐름

`Scene_Basic`이 계속 상주하면서 네트워크·UI·사운드 매니저를 들고 있습니다. 나머지 씬은 `Scene_Loading`을 거쳐 additive로 교체됩니다.

```
Basic(상주) → Loading → Login(HTTP 로그인) → Lobby(방 목록·금고·설정) → Game
                                   ↑ PlayerPrefs 자동 로그인
```

### 2.2 네트워크 결합도

- `GameManager.cs`(1,338줄)는 서버의 `PlayCard[]`를 받아 순서대로 애니메이션하는 **재생기**입니다(`CardMoveAction`, 240~414행).
- 결합은 양방향입니다.
  - 약 15곳에서 `NetworkManager.Instance`를 직접 호출합니다.
  - 반대로 `NetworkManager`가 팝업을 직접 엽니다.
  - 서버는 클라이언트의 핸드셰이크(`StartBonus`, `CompleteTurn`)를 기다립니다.
- 흔들기·폭탄 판정 같은 **규칙 일부가 클라이언트로 새어 있습니다**(`CheckingCard` 849~880행, `targets.Count == 3`으로 폭탄 추론).
- `NetworkManager`를 `IGameSession` 인터페이스로 감싸고 로컬 엔진이 같은 이벤트를 내보내게 하는 방법도 이론상 가능합니다. 그러나 프로토콜이 순서 의존적이고 임시방편(국진을 `CHANGE_PEE`로 처리하는 등)이 많습니다. 게다가 알려진 버그가 많아 득보다 실이 큽니다. `[중간]`

### 2.3 클라이언트 버그(참고)

`GameManager.cs:248` NullReference, 모달 액션 큐 절반만 실행(375~379행), 단·고도리 뱃지가 else-if 체인이라 하나만 표시, 홍단 표시 안 됨, 상대 뱃지 위치 하드코딩, 자동치기 사실상 동작 안 함, 고 횟수를 UI 텍스트에서 다시 파싱하는 문제 등이 있습니다.

### 2.4 재사용 판정

| 분류 | 항목 |
|---|---|
| **아이디어만 재사용** | 이동 목록 재생 방식의 연출 파이프라인, 팝업 목록(선 뽑기, 2장 중 선택, 흔들기, 국진, 고/스톱, 결과), `SafeAreaController` 개념 |
| **자산 재사용** (권리 문제 없음, README D8) | 이벤트 배너 PNG 89장(`effect-02`, 현재 미사용이지만 거의 완전한 세트), 이펙트 프레임(`effect-01`), 아바타 36장, 사운드 10개. 폰트는 배포사 라이선스를 따르므로 별도 판단([07-ui-ux-and-assets.md](07-ui-ux-and-assets.md) 3절) |
| **폐기** | NetworkManager, matgoSchema, `Plugins/*`(Colyseus, GameDevWare, FossilDelta, WebSocket), Login, 금고(SafeUI), `UIParticleRenderer` 등 미사용 코드 |

### 2.5 자산 상태

| 자산 | 상태 | 조치 |
|---|---|---|
| 카드 이미지 `Game/Card/01~52.png` | **102×158px**. 게임 중 최대 3.5배 확대되어 현대 기기에서 흐릿함 | 약 2.5배(256×396) **업스케일 시험**. 기기에서 흐리면 같은 도안으로 재제작([07-ui-ux-and-assets.md](07-ui-ux-and-assets.md) 3.1절) |
| 보드 `main_board.jpg` | 1280×720, 슬롯·"점" 박스가 이미지에 박혀 있음 | 레이아웃을 바꾸면 재제작 |
| `Lobby/Safe/[KR]-Charge.jpg` | **93.8MB**, 참조 없음. 빌드에 포함됨 | 삭제 |
| `effect-01/1go.zip` 등 | Resources 안의 zip이 빌드에 포함됨 | 삭제 |
| 이펙트 프레임 | 143프레임 중 54프레임만 사용 | 필요한 것만 선별 |
| 사운드 | BGM 1곡(45초), 효과음 9개. 음성 없음 | BGM·효과음 보강 필요 |

### 2.6 프로젝트 설정 문제

- Android **ARMv7 전용**(arm64 없음): 현재 Google Play 요구사항(64비트, 16KB 페이지)을 충족하지 못합니다.
- 번들 ID가 비어 있고, iOS 설정이 없습니다.
- 정의 심볼이 없으면 URL 상수가 없어 빌드가 깨집니다.

---

## 3. 보안·라이선스 이슈

| 항목 | 내용 | 권장 조치 |
|---|---|---|
| 구글 서비스 계정 키 | `old/matgo-server/src/data/googleSheet-api.json`에 실제 `private_key` 존재 | 이 키가 들어 있는 원격 저장소(`github.com/gyuha/matgo-server`)가 한 번이라도 공개됐거나 공유됐다면 **GCP 콘솔에서 키 폐기** |
| `.env` | `DB_PASS`, `JWT_SECRET` 등 존재 | 해당 서버가 아직 살아 있다면 비밀값 교체 |
| 평문 비밀번호 | 클라이언트가 로그인 id/pw를 `PlayerPrefs`에 평문 저장 | 새 게임은 로그인이 없으므로 해당 없음 |
| `old/` 커밋 여부 | 루트 `.gitignore`가 `old`를 제외하고 있음(확인함) | 유지. `old/`는 새 저장소에 커밋하지 않음 |
| 아트 권리 | 프로젝트 소유자가 권리 문제 없음을 확인함(2026-10-02, README D8) | 재사용. 재사용 여부는 품질로만 판단([07-ui-ux-and-assets.md](07-ui-ux-and-assets.md) 3절) |
| 코드 출처 | `GameDevWare.Serialization`(Asset Store EULA), `UIParticleRenderer`(Asset Store 패키지), `SoundManager`(출처 불명) | 새 엔진으로 가면 자연히 제거됨 |
| 상표 | `config.yml`의 게임명 "드래곤맞고", 회사명 `manlab` | 새 게임 이름을 새로 정하고 상표를 검색 |
