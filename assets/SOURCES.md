# assets/ 출처

`old/matgo-client/Assets/Resources/` 에서 **복사**한 파일입니다(`old/`는 읽기 전용, 수정하지 않음).
소유자가 기존 아트에 권리 문제가 없음을 확인했습니다(2026-10-02, docs/README D8).

**작업 전 `find old -type f | wc -l` 기준값: 1792** (`old/.gdignore` 제외. 이 값이 작업 후에도 같아야 한다)

| 폴더 | 원본 | 수 | 비고 |
|---|---|---|---|
| `cards/01~51.png` | `Game/Card/` | 51 | 102×158px. `image` 필드 = 파일 번호(1~50), 49·50 = 보너스, 51 = 폭탄 더미. 52는 51과 같아 제외 |
| `cards/back.png` | `Game/Ingame/back.png` | 1 | 뒷면 |
| `banners/*.png` | `Game/effect-02/` | 54 | 이벤트 배너. `hit*`·`smog*`·`speech*`·`retry`·`levelup`은 제외. `_other` = 상대 시점. 옛 고/스톱 글씨(`1go`~`9go`, `_other` 포함, `stop`, `stop_other`) 20장은 새 붓글씨 이펙트(`go_effect/`, `stop_effect/`)로 대체되어 제거(74 → 54) |
| `audio/snd_*.mp3` | `Sound/Common/Sounds/` | 7 | 효과음(쓰지 않는 `snd_btn_select`·`snd_popup`은 정리함) |
| `audio/snd_go.ogg` | 사용자 지정 로컬 음원(2026-10-05) | 1 | GO 확정 효과음. 44.1kHz mono Vorbis, 약 1.89초. SFX 볼륨/음소거와 단일 재생 채널을 따름 |
| `audio/snd_stop.ogg` | 사용자 제공 기존 로컬 음원(2026-10-05 확인) | 1 | 직접 STOP 확정 효과음. 44.1kHz stereo Vorbis, 약 0.67초. 새 음원 생성/GO 음원 재사용 없이 기존 파일 연결, SFX 설정을 따름 |
| `stop_effect/stop_character_seu.png`, `stop_character_top.png`, `manifest.json` | 새 production 패키지 Library `libfile_64119e88a8a88191944c873c536db5cb` | 2 | GO와 같은 ‘호쾌한 붓맛’, 1024×1024 RGBA, 공통 하단 y928. 스 `libfile_66a41710b300819185d9813f0561ead5`, 톱 `libfile_141a60b9ca7c8191a2fc55720cfeacb5`. manifest `libfile_b7eaad4f3a888191ac472bc6697e6597` 기준. 원본 해시·알파 확인, 추가 먹물/파티클 없음 |
| `go_effect/go_digit_1.png`~`go_digit_7.png`, `go_character.png`, `manifest.json` | 선택 시안 ‘호쾌한 붓맛’을 기준으로 새로 생성한 production 패키지 Library `libfile_13e1b01aa25c8191bb10649522d992b6` | 8 | 1024×1024 RGBA. 참조 Library `libfile_b23ade1302788191bd11c4e5756e52d9`는 스타일 확인에만 사용. 미리보기 `libfile_b43fcd5f8cec81918a3ce21269bbcda7`. 원본 PNG 해시 확인, manifest alpha bounds/기준선으로 독립 글자 표시. 추가 먹물/파티클 없음 |
| `avatars/<id>.png`, `avatars/characters.json` | 사용자 제공(새 캐릭터 15명) | 15+1 | 1254×1254 투명 PNG 원본과 명단. **옛 NPC 얼굴 00~11.png 는 삭제함.** 코드는 원본을 읽지 않는다 |
| `avatars/ui/<id>.png`, `<id>_s.png` | 위 원본에서 `tools/make_avatar_ui.py` 로 생성 | 30 | 알파 영역으로 잘라 정사각 투명 캔버스(아래 맞춤)에 512·256px 로 줄임. 모바일 메모리용 |
| `avatars/results/<id>/player_win|player_lose.png`, `results/manifest.json`, `results/ui/<id>_player_win|player_lose.png` | 사용자 제공 결과 화면용 캐릭터 포즈(15명×2, 1254px). `ui/`는 `tools/make_avatar_ui.py`로 알파 영역을 잘라 512px로 줄인 30장 | 30 | 코드는 `ui/` 그림만 읽는다. 내가 이기면 player_win(상대 패배 포즈), 지면 player_lose(상대 승리 포즈), 나가리는 소개 그림. `results/provenance/`는 제작 기록이며 런타임 아님 |
| `title_screen/menu_v2/*`, `title_screen/ui/<id>.png` | 사용자 제공 타이틀 팩(`layout.json`·배경·로고·버튼·캐릭터 5장). `ui/`는 `tools/make_title_ui.py`로 배치 크기에 맞춰 줄인 복사본 | 10 | 코드는 `layout.json`의 배치를 읽고 `ui/` 그림만 쓴다. 로고의 "우리동네 맞고"는 작업용 임시 제목(D9 게임명 미확정) |
| `records_screen/*`, `records_screen/ui/<id>.png` | 사용자 제공 전적 화면 팩(`layout.json`·배경·패널·제목·버튼). `ui/`는 `tools/make_title_ui.py assets/records_screen assets/records_screen/ui`로 줄인 복사본 | 5+4 | 코드는 `layout.json`의 배치를 읽고 `ui/` 그림만 쓴다. 미리보기·참고 이미지는 삭제함 |
| `stage_select/*`, `stage_select/ui/*.png` | 사용자 제공 상대 선택 화면 팩(`layout.json`·배경·카드 틀·상세 패널·버튼·초상 사본). `ui/`는 `tools/make_stage_ui.py`로 줄인 4장 | 4 | 코드는 `layout.json`의 배치값을 따르고 `ui/` 그림과 `avatars/ui/` 초상만 쓴다. 캐릭터 사본·미리보기·참고 이미지는 삭제함(원본은 `avatars/`) |
| `result_screen/*`, `result_screen/ui/*.png` | 사용자 제공 결과 화면 팩(`layout.json`·배경·정산 패널·확인/로비 버튼·상대 그림 사본). `ui/`는 `tools/make_result_ui.py`로 줄인 4장(패널은 나인패치 여백 65/58) | 4 | 코드는 `layout.json`의 배치값을 따르고 `ui/` 그림과 `avatars/ui/` 초상만 쓴다. 원본·zip·`preview*`·`characters/`는 런타임이 아님 |
| `fonts/TmoneyRoundWindExtraBold.otf` | `font/` | 1 | **한글 글리프가 필요해 임시로 사용.** Godot 기본 글꼴은 한글이 없다. 티머니 둥근바람의 상업 배포 조건은 **출시 전 확인 필요**(권리 확인 대상이 아닌 별도 폰트 라이선스). 확인되면 Pretendard/Noto Sans KR(OFL)로 교체해도 됨 |

## STOP 붓획 균형 수정 (2026-10-05)

- 기존 STOP production Library ZIP `libfile_64119e88a8a88191944c873c536db5cb`, 스 `libfile_66a41710b300819185d9813f0561ead5`, manifest `libfile_b7eaad4f3a888191ac472bc6697e6597`, preview `libfile_1fa673cb6e50819186a418e8230eef2d`의 최신 Library version 1을 사용했다(패키지 내부 manifest version 2).
- 스의 ㅅ/ㅡ 획을 가늘게 다시 그린 production PNG로 교체했다. 전체 축소나 비균등 스트레칭으로 두께를 보정하지 않는다. 원본 높이·기준선·아이보리 붓결·붉은 그림자를 유지한다.
- 톱 `libfile_141a60b9ca7c8191a2fc55720cfeacb5`와 GO1~9/고 PNG는 SHA256이 동일하다. STOP 사운드·연출 시간도 유지한다.
- 갱신 manifest의 `optical_spacing`에 따라 잉크 사이 간격 56 source px, 원본 캔버스 원점 간격 923 source px를 같은 배율로 적용한다. 검토용 preview는 production 리소스로 사용하지 않는다.
- 이후 사용자가 ‘스가 톱보다 커 보인다’고 피드백하여 로컬 표시 설정을 보정했다. 승인된 PNG의 픽셀은 유지하고 스만 균등 0.90 배율, 톱 1.0으로 표시한다. 공통 잉크 기준선을 보존하고 단어를 보이는 잉크 중심으로 정렬하며, 최종 간격은 48 source px(캔버스 원점 간격 815.2 source px)이다. 이 표시 설정은 앞선 동일높이 목표보다 우선한다.

## 알려진 사항
- Godot은 저장소 루트 전체를 프로젝트로 보므로 `old/.gdignore`를 두어 `old/` 임포트를 막았다. 없으면 `old/` 안에 `.import` 파일 수백 개가 생긴다.
- 카드 이미지는 해상도가 낮다(docs/07 3.1절: 업스케일 시험 후 필요하면 재제작).

## UI 자산 (이번 UI 재구성에서 새로 생성, 2026-10-02)

`ui/` 폴더 중 아래 5개는 **codex-image(Codex CLI의 내장 `image_gen`, 모델 gpt-image-2, ChatGPT OAuth)로 직접 생성**했다.
참고 스크린샷의 그림·상징·글꼴은 복사하지 않았다. 프롬프트에는 자산 묘사만 넣었고(저장소 내용·비밀값 없음),
저장소 밖의 빈 폴더(`/tmp/codex_gen`)에서 실행해 프로젝트 상태가 전달되지 않게 했다. 글자는 그림에 넣지 않는다(`Label` 로 그린다).

| 파일 | 생성 도구 | 프롬프트 요약 | 생성 크기 | 후처리 |
|---|---|---|---|---|
| `ui/bg_felt.webp` | codex-image / gpt-image-2 | 세로 청록 펠트 바탕, 고운 직물결, 가운데가 살짝 밝은 비네팅, 카드·글자·로고·테두리 없음 | 1024×1536 | 높이 1280으로 줄이고 가운데 720폭으로 잘라 720×1280 |
| `ui/btn_green.webp` | 같음 | 글자 없는 둥근 직사각 광택 초록 버튼, 위쪽 하이라이트·아래 어두운 그라데이션, 투명 배경 모드 | 1254×1254 | 투명 영역 잘라내고 320×96으로 축소, 9-slice 경계 `data/ui_slices.json` |
| `ui/btn_red.webp` | 같음 | 위와 같고 색만 선명한 빨강 | 1254×1254 | 320×94, 9-slice |
| `ui/icon_bell.webp` | 같음 | 만화풍 금색 종 아이콘(흔들기 횟수 표시용), 굵은 갈색 외곽선, 투명 배경 | 1024×1024 | 128px 안으로 축소 |
| `ui/icon_bomb.webp` | codex-image / gpt-image-2 | 폭탄 아이콘 | 1254×1254 | 128px 안으로 축소 |
| `ui/icon_puff.webp` | 같음 | 만화풍 회색 연기 구름 아이콘(뻑 횟수 표시용, 동그란 세 덩어리), 투명 배경 | 1254×1254 | 128px 안으로 축소 |

- 투명도는 실제 알파로 확인했다(투명 비율 63~79%, 네 모서리 알파 0).
- 생성 도구가 요청한 크기와 다른 1254×1254를 돌려준 경우가 있어 후처리에서 줄였다.
- 원본(생성 직후 PNG)은 저장소에 두지 않는다. 필요하면 같은 프롬프트로 다시 생성한다.


## 선택 시안 v4

- `stage_select/reference/selected.png`: 사용자가 선택한 Library 원본 `libfile_a8791369617481919776f45ff6244190`, 941×1672. 실행 장식과 텍스트를 분리한 설계 기준.
- `fonts/Fredoka.ttf`: Google Fonts 공식 `ofl/fredoka/Fredoka[wdth,wght].ttf`, wght=700 사용. `fonts/Fredoka-OFL.txt`에 원본 SIL OFL 1.1 보존. 숫자만 새 폰트, 한글은 프로젝트 기존 폰트 fallback.
- `stage_select/ui/scroll_teal.png`: imagegen 원본 Library `libfile_a27c608c044881918f9f16399b435323`, 1419×1108, crop [13,6,1406,1082] → 960×750.
- `stage_select/ui/wallet_paper.png`: imagegen 원본 Library `libfile_dba60be965ac819181301bc1803b10e0`, 1995×788, crop [0,184,1995,603] → 960×230.
- `stage_select/ui/detail_paper.png`: imagegen 원본 Library `libfile_a47c38768d6c8191886ed604c908329d`, 1570×1002, crop [6,30,1564,956] → 940×600.
- 세 패널은 승인된 crop와 Lanczos resize만 적용했다. 알파와 금테 색을 임계값으로 정규화하거나 변경하지 않았다. 텍스트·캐릭터가 없는 blankpanel이며 원본은 reference/에 보존했다.

- `stage_select/ui/recharge_button_coin.png`: imagegen blank red/gold source `libfile_623c78245508819185d2514f7415bef9`, crop [25,105,2122,525] →1260×312. Native NinePatch preserves end ornamentation; center alone changes width.
- `stage_select/ui/multiplier_coin.png`: imagegen blank gold coin source `libfile_b72d0bac6d188191a1beeda3612d1b46`, crop [30,66,1193,1092] →360×330. Aspect preserved; dynamic ×N Label. No alpha/color threshold normalization.

### GO 8·9 확장

`assets/go_effect/go_digit_8.png`, `go_digit_9.png`은 동일한 ‘호쾌한 붓맛’ production 확장 자산이다. 각 1024×1024 RGBA, 잉크 높이 832px, 공통 기준선 y=928. 기존 1~7과 `go_character.png`의 바이트 및 SHA256은 그대로 보존했다.

- production ZIP: `libfile_2ae811dde7d881919a28488c8f28932c` (`MatgoBrushGo-8-9-extension.zip`)
- 숫자 8: `libfile_617d81a7aea08191b869a70576ef287a`
- 숫자 9: `libfile_6a2805fe7ae48191975cbe26f253e4dc`
- 검토용 이미지: `libfile_3fef182e78bc8191b4bc2eb48b7d8605` (production 이미지로 사용하지 않음)
- Library 지원 materialization으로 Mac에 받은 원본 PNG를 사용했고 원본 manifest SHA256을 검증했다. 기존 `snd_go.ogg`와 GO·STOP 연출을 재사용한다.

### 획득 조합 붓글자·원본 효과음

- `combo_effect/event_character_*.png` 12장과 `event_label_*.png` 8장은 전달된 ‘호쾌한 붓맛’ production ZIP `libfile_c5301eaf2db88191b5e9b018ab668d27`의 원본이다. Mac Library 공식 materialization으로 수신했으며 `manifest.json`의 SHA256 20/20 일치를 확인했다. 비교 미리보기 `libfile_07857fe95dc88191963171744ddcae0b`는 실행 자산으로 사용하지 않는다.
- 각 글자는 1024×1024 RGBA이며 알파·투명 여백을 보존한다. 런타임은 알파 경계 AtlasTexture와 manifest의 광학 배율로 글자 2~3개를 따로 배치·움직인다. 기존 `고`와 동일한 글자 원본이다.
- `audio/snd_combo_*.ogg` 8개는 `tools/make_combo_audio.py`에서 수학적 파형으로 새로 만든 짧은 효과음이다. 외부 샘플·녹음·TTS·유료 서비스 없이 기존 ffmpeg로 인코딩했다. 상세 출처와 재생 규칙은 `audio/COMBO_SOURCES.txt`에 기록했다.
- `audio/snd_eff_{ppuk,eat_ppuk,bonus,steal_pee,nagari,bak,chongtong}.ogg` 7개는 `tools/make_event_audio.py`에서 수학적 파형으로 새로 만든 대국 이벤트 효과음이다. 외부 샘플·녹음·TTS·유료 서비스·생성형 AI 없이 기존 ffmpeg로 인코딩했다. 상세 출처와 재현 명령은 `audio/EVENT_SOURCES.txt`에 기록했다.

## 카드 스킨 3종 (2026-10-09)

assets/cards/skins/flower_play, hanji, flower_friends: 각01–51+back52개, 총156개204×316RGBA. 승인된 대표8패를 보존하고 지원 built-in image_gen으로 각원본에 맞춘 전체개별그림을 생성했다. 누락기본fallback/대표복제없음. 원본52파일은 변경하지 않았다. 제작프롬프트·생성/수정시트·개별mapping·102×158/82×126/63×98실제크기QA는 docs/design/full-skins/<key>에 보관. runtime은 PNG만 사용하며 제작docs는 exportpreset에서 제외된다.
