class_name App
extends Control
## 앱 루트: 서비스를 소유하고 화면을 전환한다(docs/04-architecture.md 5·6절).
## 서비스는 autoload 가 아니라 이 노드가 소유해 화면에 주입한다(테스트에서 저장 경로·시계를 갈아 끼우기 쉽다).

## 화면 스크립트가 `var app: App` 으로 이 클래스를 다시 참조하므로 preload 하면 순환이 된다. 런타임에 load 한다.
const SCREEN_PATHS := {
	"title": "res://meta/title.tscn",
	"lobby": "res://meta/lobby.tscn",
	"match": "res://game/match_screen.tscn",
	"result": "res://meta/result.tscn",
	"stats": "res://meta/stats.tscn",
}
## 화면별 BGM. 판 중에는 고(Go) 가 나온 뒤 "go" 곡으로 바뀐다(match_screen).
const BGM_TRACKS := {"title": "title", "lobby": "lobby", "stats": "lobby", "result": "result"}
const BANKRUPT_PATH := "res://meta/bankrupt_popup.tscn"
const RECHARGE_PATH := "res://meta/recharge_popup.tscn"

var save: SaveService
var wallet: WalletService
var audio: AudioService
var analytics: AnalyticsService
var engine := RuleEngine.new()
var current: Control = null
var current_name: String = ""
var room: Dictionary = {}
var game_no: int = 0  # 방에 들어온 뒤 몇 번째 판인지(로비로 나가면 0 으로 돌아간다)
var state: GameState = null
var bankrupt_popup: PopupBase = null
var recharge_popup: PopupBase = null  # 로비의 "＋ 충전" 팝업
## 테스트 전용: 설정하면 시작하는 판의 좌석 종류·속도를 덮어쓴다.
var test_seat_kinds: Array = []
var test_speed: float = -1.0
## 테스트 전용: 0 이상이면 판의 시드를 고정한다(무작위 시드는 가끔 시작하자마자 총통으로 끝난다).
var test_seed: int = -1
## false 면 _ready 에서 자동으로 부팅하지 않는다(테스트가 서비스를 먼저 구성하려고 쓴다).
var autostart: bool = true
## 화면 전환 와이프(카드 뒷면 띠). 실제 앱 시작(autostart)에서만 _ready 가 켠다. 테스트는 꺼 둔 채 즉시 전환하고, 켜려면 직접 true 로 둔다.
## (와이프 중에는 가림막이 입력을 막아서, 켜 둔 채 곧바로 터치를 보내는 테스트가 깨진다.)
var wipe_enabled := false
var wipe: ScreenWipe

var _poll := 0.0
var _recharge_quote: Dictionary = {}  # 팝업에 보여 준 견적(받기를 누르면 이 금액을 지급한다)


func configure(save_service: SaveService, clock: Callable = Callable()) -> void:
	save = save_service
	wallet = WalletService.new(save, clock)
	if audio == null:
		audio = AudioService.new()
		add_child(audio)
	apply_settings()


## 멱등.
func boot() -> void:
	if wallet == null:
		var s := SaveService.new()
		# 개발·CI 에서 실제 사용자 저장소를 건드리지 않도록 저장 폴더를 바꿀 수 있다.
		var custom := OS.get_environment("MATGO_SAVE_ROOT")
		if custom != "":
			DirAccess.make_dir_recursive_absolute(custom)
			s.root = custom.path_join("")
		configure(s)
	if current == null:
		go("title")


func _ready() -> void:
	if wipe == null:
		wipe = ScreenWipe.new()
	if autostart:
		wipe_enabled = true
	analytics = AnalyticsService.new()
	add_child(analytics)
	if autostart:
		boot()


func apply_settings() -> void:
	audio.apply_settings(wallet)
	var requested: Variant = wallet.get_setting("card_skin")
	var actual := CardSkinService.activate(requested)
	if actual != requested:
		wallet.set_setting("card_skin", actual)
	CardSkinService.refresh_tree(self)
	var t := Theme.new()
	t.default_font_size = 22  # 글자 크기는 하나로 고정(큰 글씨 설정은 없앴다)
	theme = t


# ---------------------------------------------------------------- 화면 전환

func _show(screen_name: String) -> Control:
	if current != null:
		current.queue_free()
	current = (load(SCREEN_PATHS[screen_name]) as PackedScene).instantiate()
	current.set("app", self)
	add_child(current)
	if bankrupt_popup != null:
		move_child(bankrupt_popup, -1)
	current_name = screen_name
	print("screen: %s" % screen_name)  # 웹 스모크(tools/web_smoke.py)가 화면 전환을 읽는다
	if analytics != null:
		analytics.log_event("screen_view", {"screen_name": screen_name, "screen_class": "App"})
	if screen_name != "match":
		audio.play_bgm(BGM_TRACKS.get(screen_name, "lobby"))
	if current.has_method("build_ui"):
		current.call("build_ui")
	return current


## 판마다 일어나는 전환(판 시작·결과·다시하기)은 짧게, 나머지는 조금 길게. 게임 속도 "빠름"이면 0.6배.
const WIPE_FAST_ROUTES := [["lobby", "match"], ["match", "result"], ["result", "match"], ["result", "lobby"]]
const WIPE_FAST_SEC := 0.45
const WIPE_SLOW_SEC := 0.6


func wipe_duration(from_name: String, to_name: String) -> float:
	var base := WIPE_FAST_SEC if [from_name, to_name] in WIPE_FAST_ROUTES else WIPE_SLOW_SEC
	return base * (wallet.speed_factor() if wallet != null else 1.0)


## 와이프를 돌려도 되는 상황인가: 켜져 있고, 속도 0(테스트·즉시)이 아니고, 이전 화면이 있을 때.
func _wipe_wanted() -> bool:
	return wipe_enabled and test_speed != 0.0 and current != null and wipe != null and is_inside_tree()


func go(screen_name: String, params: Dictionary = {}) -> Control:
	var from_name := current_name
	var wiping := _wipe_wanted()
	var snapshot: Texture2D = _snapshot_current() if wiping else null  # 헤드리스처럼 화면을 못 잡으면 null — 스냅샷 없이도 띠는 돈다
	var s := _show(screen_name)
	if s.has_method("setup"):
		s.call("setup", params)
	if wiping:
		var group := ScreenWipe.group_for(from_name, screen_name)
		if wipe.get_parent() != self:
			add_child(wipe)
		# 카드 그룹은 화면 위에 덮고, 슬라이드는 새 화면 뒤에서 이전 화면을 보여 주므로 맨 앞(뒤쪽)에 둔다.
		move_child(wipe, 0 if group == ScreenWipe.SLIDE else -1)
		if not wipe.start(wipe_duration(from_name, screen_name), snapshot, group, s):
			wipe.active = false
	return s


## 지우기 직전의 화면을 이미지 한 장으로 잡아 둔다(가림막이 덮이는 동안 이전 화면처럼 보이게).
func _snapshot_current() -> Texture2D:
	var vp := get_viewport()
	if vp == null:
		return null
	var image := vp.get_texture().get_image()
	if image == null or image.is_empty():
		return null
	return ImageTexture.create_from_image(image)


# ---------------------------------------------------------------- 판 시작·종료

func start_match(r: Dictionary) -> void:
	room = r
	game_no += 1
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var kinds: Array = test_seat_kinds
	if kinds.is_empty():
		kinds = ["human", "npc:%d" % Rooms.ai_level(r)]
	_launch_match({
		"seed": test_seed if test_seed >= 0 else rng.randi(), "dealer": int(wallet.profile["dealer"]),
		"nagari_streak": int(wallet.profile["nagari_streak"]),
		"seat_kinds": kinds, "names": ["나", str(r["name"])],
	})


func _launch_match(params: Dictionary) -> void:
	params["room"] = room
	if not room.is_empty():
		wallet.remember_match(str(room.get("id", "")))  # 실제 플레이 상대만 기록(로비 선택과 분리)
	params["game_no"] = maxi(game_no, 1)
	params["my_balance"] = wallet.balance
	params["speed"] = test_speed if test_speed >= 0.0 else wallet.speed_factor()
	params["tap_mode"] = wallet.get_setting("tap_mode")
	params["floor_shake"] = wallet.get_setting("floor_shake")
	params["vibration"] = wallet.get_setting("vibration")
	params["show_result"] = false
	params["save_hook"] = _save_hook
	if not params.has("seat_kinds") and not params.has("controllers"):
		params["seat_kinds"] = test_seat_kinds if not test_seat_kinds.is_empty() else ["human", "npc:2"]
	var screen: MatchScreen = _show("match")
	# 전 NPC·즉시 모드에서는 setup 안에서 판이 끝날 수 있어, 신호를 먼저 연결한다.
	screen.match_finished.connect(_on_match_finished)
	screen.leave_requested.connect(_on_leave)
	if analytics != null:
		analytics.log_event("match_start", {"room_id": str(room.get("id", "unknown")), "resumed": 1 if params.has("state") else 0})
	screen.setup(params)
	state = screen.state
	audio.play_bgm("go" if state.go_count[0] + state.go_count[1] > 0 else "game")


func _save_hook(s: GameState) -> void:
	save.write_text("match.json", Snapshot.to_json(s, str(room.get("id", "lv1"))))


func has_resume() -> bool:
	var t: Variant = save.read_text("match.json")
	if t == null:
		return false
	var s := Snapshot.restore_json(t, engine)
	return s != null and not s.finished


func resume_match() -> void:
	var t: Variant = save.read_text("match.json")
	if t == null:
		return
	var json := JSON.new()
	json.parse(t)
	var s := Snapshot.restore_json(t, engine)
	if s == null or s.finished:
		save.delete("match.json")
		return
	room = Rooms.by_id(str(json.data.get("room", "lv1")))
	if room.is_empty():
		room = Rooms.all()[0]
	state = s
	_launch_match({
		"state": s, "names": ["나", str(room["name"])],
		"seat_kinds": test_seat_kinds if not test_seat_kinds.is_empty() else ["human", "npc:%d" % Rooms.ai_level(room)],
	})


func _on_match_finished(result: Dictionary, s: GameState) -> void:
	if analytics != null:
		analytics.log_event("match_end", {"room_id": str(room.get("id", "unknown")), "outcome": "win" if int(result.get("winner", -1)) == 0 else "loss"})
	save.delete("match.json")
	var info := wallet.settle(s, 0, int(room["point"]), str(room["id"]))
	wallet.remember_next(engine.next_game_params(s))
	go("result", {"result": result, "delta": info["delta"], "all_in": info["all_in"], "balance": info["balance"], "room": room})


## 중도 포기 = 패배. 상대 현재 점수와 7점 중 큰 값을 낸다.
func _on_leave() -> void:
	if analytics != null:
		analytics.log_event("match_forfeit", {"room_id": str(room.get("id", "unknown"))})
	var s: GameState = state
	var result := Settlement.forfeit(s, 0)
	var info := wallet.settle_result(result, s.side_payments, 0, int(room["point"]), str(room["id"]), int(s.go_count[0]))
	wallet.remember_next({"dealer": 1, "nagari_streak": 0})
	save.delete("match.json")
	go("result", {"result": result, "delta": info["delta"], "all_in": info["all_in"], "balance": info["balance"], "room": room})


func again() -> void:
	if not room.is_empty() and Rooms.can_continue(wallet.balance):
		start_match(room)
	else:
		go("lobby")


# ---------------------------------------------------------------- 파산

func show_bankrupt() -> void:
	if bankrupt_popup != null:
		return
	bankrupt_popup = (load(BANKRUPT_PATH) as PackedScene).instantiate()
	add_child(bankrupt_popup)
	bankrupt_popup.chosen.connect(_on_bankrupt_choice)
	bankrupt_popup.open(wallet.bankrupt_options())


func refresh_bankrupt() -> void:
	if bankrupt_popup != null:
		bankrupt_popup.open(wallet.bankrupt_options())


func _close_bankrupt() -> void:
	if bankrupt_popup != null:
		bankrupt_popup.queue_free()
		bankrupt_popup = null
	if current != null and current.has_method("refresh"):
		current.call("refresh")


# ---------------------------------------------------------------- 충전(로비의 "＋ 충전")

func show_recharge() -> void:
	if recharge_popup != null:
		return
	recharge_popup = (load(RECHARGE_PATH) as PackedScene).instantiate()
	add_child(recharge_popup)
	recharge_popup.chosen.connect(_on_recharge_choice)
	refresh_recharge()


func refresh_recharge() -> void:
	if recharge_popup != null:
		_recharge_quote = wallet.recharge_quote(false)
		recharge_popup.open({"quote": _recharge_quote, "opponent": wallet.recharge_opponent()})


func _close_recharge() -> void:
	if recharge_popup != null:
		recharge_popup.queue_free()
		recharge_popup = null
	if current != null and current.has_method("refresh"):
		current.call("refresh")


func _on_recharge_choice(v: Variant) -> void:
	if str(v) != "claim":
		_close_recharge()
		return
	if wallet.claim_recharge(_recharge_quote):
		if analytics != null:
			analytics.log_event("reward_earned", {"source": "recharge", "multiplier": int(_recharge_quote.get("mult", 1))})
		_close_recharge()
	else:
		refresh_recharge()


func _on_bankrupt_choice(v: Variant) -> void:
	match str(v):
		"claim":
			if wallet.claim_recharge(wallet.recharge_quote(true)) and not wallet.is_bankrupt():
				if analytics != null:
					analytics.log_event("reward_earned", {"source": "bankrupt"})
				_close_bankrupt()
			else:
				refresh_bankrupt()
		"fallback_start":
			wallet.start_fallback()
			refresh_bankrupt()
		"fallback_claim":
			if wallet.claim_fallback():
				_close_bankrupt()
			else:
				refresh_bankrupt()
		_:
			_close_bankrupt()


func _process(delta: float) -> void:
	# 대체 지원금 카운트다운 표시를 갱신한다.
	if bankrupt_popup == null:
		return
	_poll += delta
	if _poll >= 1.0:
		_poll = 0.0
		refresh_bankrupt()


# 앱이 백그라운드로 가면 진행 중인 판을 저장한다.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and state != null and not state.finished and current_name == "match":
		_save_hook(state)
