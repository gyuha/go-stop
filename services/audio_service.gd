class_name AudioService
extends Node
## BGM·효과음 볼륨. 버스 Master / BGM / SFX (docs/04-architecture.md 6절).

const BUSES := ["BGM", "SFX"]

var volumes: Dictionary = {"BGM": 0.2, "SFX": 0.9}
var _bgm_player: AudioStreamPlayer
var _bgm_track: String = ""


func _init() -> void:
	for b in BUSES:
		if AudioServer.get_bus_index(b) == -1:
			# Godot 웹(샘플 재생)에서 AudioServer.add_bus()는 내부적으로 JS Bus.addAt(-1) -> move(id, -1)를
			# 호출해 새 버스를 0번에 끼워 넣어 Master가 destination에서 끊기는 버그가 있다.
			# bus_count 증가(set_bus_count -> JS Bus.setCount)는 Bus.create()만 호출해 [Master, BGM, SFX] 순서를 지킨다.
			AudioServer.bus_count += 1
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, b)
			AudioServer.set_bus_send(idx, "Master")


func set_volume(bus: String, value: float) -> void:
	var v := clampf(value, 0.0, 1.0)
	volumes[bus] = v
	var idx := AudioServer.get_bus_index(bus)
	if idx != -1:
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, 0.0001)))
		AudioServer.set_bus_mute(idx, v <= 0.001)


func get_volume(bus: String) -> float:
	return float(volumes.get(bus, 1.0))


func apply_settings(wallet: WalletService) -> void:
	set_volume("BGM", float(wallet.get_setting("bgm")))
	set_volume("SFX", float(wallet.get_setting("sfx")))


## 화면별 BGM 을 반복 재생한다. 이미 같은 곡이 나오고 있으면 이어서 둔다.
func play_bgm(track: String = "game") -> void:
	var path := "res://assets/audio/bgm_%s.mp3" % track
	# 헤드리스(CI·테스트)에서는 재생 중 종료하면 재생 객체가 누수로 보고되므로 재생하지 않는다.
	if not is_inside_tree() or DisplayServer.get_name() == "headless" or not ResourceLoader.exists(path):
		return
	if _bgm_player == null:
		_bgm_player = AudioStreamPlayer.new()
		_bgm_player.bus = "BGM"
		# 웹 샘플 재생은 스트림의 loop 를 무시해 곡이 한 번 끝나면 멈춘다. 끝나면 같은 곡을 다시 튼다(데스크톱은 loop 라 finished 가 오지 않는다).
		_bgm_player.finished.connect(func() -> void:
			if _bgm_player.stream != null:
				_bgm_player.play())
		add_child(_bgm_player)
	if _bgm_track == track and _bgm_player.playing:
		return
	var stream := load(path) as AudioStreamMP3
	stream.loop = true
	_bgm_player.stream = stream
	_bgm_track = track
	_bgm_player.play()


## 새 OGG 효과음과 기존 MP3 효과음을 같은 SFX 버스로 재생한다.
static func sfx_path(sound_name: String) -> String:
	for extension in ["ogg", "mp3"]:
		var path := "res://assets/audio/%s.%s" % [sound_name, extension]
		if ResourceLoader.exists(path):
			return path
	return ""


func play_sfx(sound_name: String) -> void:
	var path := sfx_path(sound_name)
	if not is_inside_tree() or not ResourceLoader.exists(path):
		return
	var p := AudioStreamPlayer.new()
	p.stream = load(path)
	p.bus = "SFX"
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
