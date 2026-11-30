extends RefCounted
## 효과음 연결 테스트용 대역. 소리 파일이 없어도 "불렀다"를 센다.

## match_screen._sfx 에 넣어 두는 재생기 대역(AudioStreamPlayer 대신 play/stop 만 받는다).
class PlayerStub:
	extends RefCounted
	var plays := 0

	func play() -> void:
		plays += 1

	func stop() -> void:
		pass


## App.audio 대신 두는 오디오 서비스: play_sfx 호출을 기록한다.
class AudioSpy:
	extends AudioService
	var sfx_calls: Array[String] = []

	func play_sfx(sound_name: String) -> void:
		sfx_calls.append(sound_name)
