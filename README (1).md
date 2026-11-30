# 맞고 (matgo)

서버 없이 NPC와 혼자 두는 모바일 맞고. Godot 4.7.2 (GDScript). 설계 문서는 [docs/](docs/README.md).

## 실행·검증

```bash
godot --headless --path . --import                                   # 처음 한 번: 에셋 임포트
bash tests/gd.sh -s res://tests/run_all.gd                           # 단위·시나리오 전체 테스트
bash tests/gd.sh -s res://tests/simulate.gd -- --games 2000 --seed 1 --policy random   # 불변식 시뮬레이션
bash tests/check_all.sh                                              # 위 전부 + NPC 서열·E2E·스모크·린트·UI 구성·렌더링 (27개)
bash tests/render_check.sh --save docs/ui-shots                      # 화면 캡처 저장 (task shots, 로컬 전용·git 제외)
```

게임을 열려면 Godot 4.7.2 에디터로 이 폴더를 열고 실행한다(메인 씬 `meta/app.tscn`).
광고는 쓰지 않는다. 게임 머니 충전(로비 "＋ 충전", 파산 팝업)은 버튼을 누르면 바로 지급된다([docs/06](docs/06-economy-and-ads.md)).
