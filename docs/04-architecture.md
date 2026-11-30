# 04. 아키텍처 설계

## 설계 목표

| 목표 | 이유 | 수단 |
|---|---|---|
| **규칙과 화면 분리** | 기존 클라이언트는 규칙 일부가 UI에 새어 있어 버그가 났음. AI 롤아웃과 테스트는 렌더링 없이 돌아가야 함 | `core/`는 Node·씬에 의존하지 않는 순수 GDScript(`RefCounted`) |
| **결정론** | 버그 재현, 리플레이, 이어하기, 테스트 | 시드 기반 RNG, 액션 로그 |
| **사람과 NPC를 같은 경로로 처리** | 규칙 엔진이 플레이어 종류를 몰라야 단순해짐 | `PlayerController` 인터페이스 |
| **연출은 이벤트 재생** | 기존 `PlayCard[]` 재생 방식의 장점은 살리고 프로토콜 문제는 없앰 | 엔진이 `GameEvent[]`를 반환하고, 뷰가 순서대로 재생 |

구현은 Godot 4.7(GDScript)로 합니다([02-engine-selection.md](02-engine-selection.md)). 계층 구조 자체는 엔진에 의존하지 않으므로, 재검토로 엔진이 바뀌더라도 그대로 씁니다.

---

## 1. 계층 구조

의존 방향은 위에서 아래로만 흐릅니다. `core`는 아무것도 의존하지 않습니다.

```mermaid
flowchart TB
    subgraph Presentation[표현 계층 - 씬/노드]
        META[meta/<br/>타이틀 · 로비 · 결과 · 설정]
        GAME[game/<br/>MatchScreen · BoardView · CardView · Popups]
    end
    subgraph Application[응용 계층]
        MC[MatchController<br/>턴 루프 오케스트레이션]
        AI[ai/<br/>NpcController L1~L4]
        HC[HumanController<br/>UI 입력 → Action]
    end
    subgraph Domain[도메인 계층 - 순수 로직]
        CORE[core/<br/>RuleEngine · GameState · Scoring · Settlement · Observation]
    end
    subgraph Services[서비스 - App 노드가 소유]
        SAVE[SaveService]
        WALLET[WalletService]
        AUDIO[AudioService]
        ROUTER[App.go 화면 전환]
    end
    DATA[(data/<br/>cards.json · rooms.json · rules.json)]

    META --> ROUTER
    META --> WALLET
    GAME --> MC
    MC --> CORE
    MC --> AI
    MC --> HC
    AI --> CORE
    MC --> SAVE
    MC --> WALLET
    CORE --> DATA
    WALLET --> SAVE

    classDef domain fill:#c8e6c9,stroke:#1b5e20,color:#000
    classDef app fill:#bbdefb,stroke:#0d47a1,color:#000
    classDef pres fill:#ffe0b2,stroke:#e65100,color:#000
    classDef svc fill:#e1bee7,stroke:#4a148c,color:#000
    class CORE domain
    class MC,AI,HC app
    class META,GAME pres
    class SAVE,WALLET,AUDIO,ROUTER svc
```

---

## 2. 디렉터리 구조 (Godot)

```text
res://
├── core/                 # 순수 로직. Node/씬 참조 금지
│   ├── card.gd           # Card(id, month, type, tag)
│   ├── card_db.gd        # data/cards.json 로더
│   ├── rng.gd            # 시드 RNG + Fisher–Yates 셔플
│   ├── rule_config.gd
│   ├── game_state.gd     # 손패, 바닥(그룹), 더미, 획득패, 뻑 기록, 고 횟수…
│   ├── action.gd         # PlayCard / SelectFloor / ChooseKookjin / GoStop / DeclareShake
│   ├── game_event.gd     # Deal / Move / Special / StealPee / Score / Decision / End
│   ├── rule_engine.gd    # apply(state, action) -> Array[GameEvent]
│   ├── scoring.gd        # 점수 계산 (03 문서 4절)
│   ├── settlement.gd     # 배수·박·정산 (03 문서 5절)
│   └── observation.gd    # 플레이어 시점 관찰(비공개 정보 제외)
├── ai/
│   ├── npc_controller.gd
│   ├── heuristic.gd
│   └── mc_search.gd
├── game/                 # 게임 화면
│   ├── match_screen.tscn
│   ├── match_controller.gd
│   ├── human_controller.gd
│   ├── views/            # board_view, card_view, hand_view, captured_view, score_view
│   ├── fx/               # 이벤트 배너, 파티클
│   └── popups/           # select_floor, shake, kookjin, go_stop, result
├── meta/                 # title, lobby, stats, result, bankrupt_popup
├── services/             # 서비스. meta/app.gd 의 App 노드가 소유해 화면에 주입
├── data/                 # cards.json, rooms.json, rules.json
├── assets/               # cards/, fx/, ui/, audio/, fonts/
└── tests/                # 단위·시나리오·시뮬레이션 테스트
```

---

## 3. 핵심 인터페이스

### 3.1 규칙 엔진

```gdscript
class_name RuleEngine extends RefCounted

## 현재 누가 어떤 결정을 해야 하는지 (손패 내기 / 바닥 선택 / 국진 / 고스톱)
func pending_decision(state: GameState) -> PendingDecision

## 액션 하나를 적용하고, 발생한 이벤트를 순서대로 반환한다.
## 잘못된 액션은 상태를 바꾸지 않고 에러를 반환한다(사람 UI 버그 방어).
func apply(state: GameState, action: Action) -> ApplyResult  # { events: Array[GameEvent], error }

## 플레이어 시점의 관찰. 상대 손패·더미 순서는 포함하지 않는다.
func observe(state: GameState, seat: int) -> Observation

## 해당 플레이어가 지금 둘 수 있는 합법 수 목록 (UI 하이라이트·AI 후보 생성 공용)
func legal_actions(state: GameState) -> Array[Action]
```

### 3.2 이벤트

기존 `CardMove`/`CardAction` 열거형을 정리해서 씁니다.

| 이벤트 | 필드 | 뷰 동작 |
|---|---|---|
| `Deal` | 손패·바닥 배치 | 분배 애니메이션 |
| `Move` | card, from(손/바닥/더미/획득패), to, seat | 카드 이동 트윈 |
| `Flip` | card | 더미 뒤집기 |
| `Special` | kind(쪽·뻑·첫뻑·따닥·뻑먹기·자뻑·폭탄·흔들기·싹쓸이·총통), seat | 배너 + 효과음 |
| `StealPee` | cards, from_seat → to_seat | 상대 피 이동 |
| `Score` | seat, score, breakdown(광·열·띠·피·단·고도리) | 점수판·뱃지 갱신 |
| `Decision` | seat, kind, options | 사람이면 팝업, NPC면 생각 연출 |
| `Go` | seat, go_count | 고 배너 |
| `End` | result(승자, 점수, 배수 내역, 지불액, 나가리 여부) | 결과 화면 |

### 3.3 턴 루프

`MatchController`는 아래 루프만 돌립니다. 규칙은 전혀 모릅니다.

```gdscript
while not state.is_over():
    var pending := engine.pending_decision(state)
    var controller: PlayerController = controllers[pending.seat]
    var action: Action = await controller.decide(engine.observe(state, pending.seat), pending)
    var result := engine.apply(state, action)
    if result.error:
        continue                      # 사람 입력 오류 → 다시 묻기
    save.append_action(action)        # 이어하기용 로그
    await presenter.play(result.events)
wallet.settle(state.result)
```

아래는 루프 한 바퀴의 시퀀스입니다.

```mermaid
sequenceDiagram
    participant MC as MatchController
    participant RE as RuleEngine
    participant PC as PlayerController<br/>(Human/NPC)
    participant V as Presenter(Views)
    participant S as SaveService

    MC->>RE: pending_decision(state)
    RE-->>MC: {seat, kind, options}
    MC->>RE: observe(state, seat)
    MC->>PC: decide(observation, pending)
    PC-->>MC: Action
    MC->>RE: apply(state, action)
    RE-->>MC: events[]
    MC->>S: append_action(action)
    MC->>V: play(events)
    V-->>MC: 연출 완료
```

---

## 4. 결정론과 이어하기

- **셔플**: Godot의 `Array.shuffle()`은 전역 RNG를 씁니다. `seed()`로 고정할 수는 있지만, 다른 코드가 `randi()`를 한 번만 불러도 순서가 바뀝니다. 그래서 `RandomNumberGenerator` 인스턴스 + 직접 구현한 Fisher–Yates를 씁니다. `[높음]`
- **NPC 난수**: 게임 시드에서 파생한 별도 RNG를 씁니다. 그래야 AI 수가 바뀌어도 패 분배가 바뀌지 않습니다.
- **스냅숏 형식**:

  ```json
  { "version": 1, "rules_version": 1, "room": "lv3", "seed": 123456789,
    "dealer": 0, "nagari_streak": 0, "actions": [ {"t":"play","card":17}, {"t":"select","card":21} ] }
  ```

- **복원**: 시드로 분배를 재현한 뒤 액션을 순서대로 재적용합니다. 연출은 생략합니다.
- **저장 시점**: 액션을 하나 적용할 때마다, 그리고 `NOTIFICATION_APPLICATION_PAUSED`를 받을 때 저장합니다.
- **효과**: 앱을 강제 종료해도 판이 그대로 이어집니다. 질 것 같은 판을 앱 종료로 피하는 우회가 사라집니다. 이것은 파산·충전 루프의 공정성과도 직결됩니다.
- **중도 포기**: 로비로 나가면 기권입니다. 기권은 패배로 처리하고 `max(상대 현재 점수, 7) × 점당`을 지불합니다. 이 값은 기본값이며 [06-economy-and-ads.md](06-economy-and-ads.md)에서 조정합니다.

---

## 5. 앱 상태 흐름

판이 끝날 때마다 지갑을 확인하고, 파산이면 충전 흐름으로 보냅니다.

```mermaid
stateDiagram-v2
    [*] --> Boot
    Boot --> Consent: 첫 실행 / 동의 필요 지역
    Consent --> Title
    Boot --> Title
    Title --> Resume: 진행 중 스냅숏 존재
    Resume --> Match
    Title --> Lobby
    Lobby --> Match: 방 선택(입장금 충족)
    Match --> Result: 스톱 / 나가리 / 총통
    Result --> Match: 다시하기(입장금 충족)
    Result --> Lobby
    Result --> Bankrupt: 보유금이 최저 입장금 미만
    Lobby --> Bankrupt: 보유금이 최저 입장금 미만
    Bankrupt --> Lobby: 충전 받기(바로 지급)
    Bankrupt --> Lobby: 대체 지원금(충전 불가 시)

    classDef ad fill:#ffcdd2,stroke:#b71c1c,color:#000
    classDef play fill:#c8e6c9,stroke:#1b5e20,color:#000
    class Bankrupt ad
    class Match,Result play
```

---

## 6. 서비스 (App 노드가 소유)

서비스는 autoload 가 아니라 메인 씬 `meta/app.tscn` 의 `App` 노드가 만들어 소유하고, 화면에는 `app` 속성으로 주입한다. 테스트가 저장 경로·시계를 갈아 끼우기 쉽고(`App.configure`), 화면 스크립트와 `App` 사이의 순환 참조는 화면 씬을 `preload` 하지 않고 런타임에 `load` 해서 끊는다.

| 서비스 | 책임 | 비고 |
|---|---|---|
| `App.go()` | 화면 전환 | 별도 `SceneRouter` 없이 `App` 이 맡는다. 로딩 화면은 아직 없음 |
| `SaveService` | `user://profile.json`(지갑·통계·설정), `user://match.json`(진행 중 스냅숏) | 원자적 저장: 임시 파일에 쓴 뒤 이름 변경 |
| `WalletService` | 잔액, 정산, 파산 판정, 충전 | 잔액 변경은 이 서비스를 통해서만 |
| `AudioService` | BGM·효과음·볼륨 | 버스: Master / BGM / SFX |

---

## 7. 화면·해상도

- **기준 해상도**: **세로 720×1280**입니다(README D2 확정). 근거는 [07-ui-ux-and-assets.md](07-ui-ux-and-assets.md) 2.1절에 있습니다.
- **스트레치 설정**: `canvas_items` + `expand`. 다양한 비율에서 보드가 늘어나지 않고 여백이 확장됩니다.
- **안전 영역**: `DisplayServer.get_display_safe_area()`로 노치·홈 인디케이터를 피합니다. 기존 `SafeAreaController`와 같은 역할입니다.
- **카드 크기**: 손패 카드는 물리 크기 기준 최소 9mm 폭을 확보합니다(오터치 방지). `[중간]`
