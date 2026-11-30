extends "res://tests/test_case.gd"
## 효과음 크기 설정이 게임 화면의 효과음에도 적용된다(SFX 버스로 나간다).


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func test_SFX_match_sounds_use_sfx_bus_and_follow_volume() -> void:
	var audio := AudioService.new()  # SFX 버스를 만든다
	_tree().root.add_child(audio)
	var scr: MatchScreen = load("res://game/match_screen.tscn").instantiate()
	_tree().root.add_child(scr)
	scr.build_ui()
	scr.board.speed = 1.0
	scr._on_sfx("snd_card_up")
	var p: AudioStreamPlayer = scr._sfx["snd_card_up"]
	assert_eq(String(p.bus), "SFX", "게임 화면 효과음은 SFX 버스")
	var idx := AudioServer.get_bus_index("SFX")
	audio.set_volume("SFX", 0.0)
	assert_true(AudioServer.is_bus_mute(idx), "효과음 0 이면 SFX 버스가 음소거")
	audio.set_volume("SFX", 0.9)
	assert_false(AudioServer.is_bus_mute(idx))
	scr.queue_free()
	audio.queue_free()
	await _tree().process_frame
