extends Node

# Jedna instancja na scenę. Zmiany suwaków nie dotykają Master ani muzyki.
const SETTINGS := "user://sct_audio.cfg"
const MAX_VOICES := 4
# Druga wartość to korekta w dB. Próbki mają różną głośność wejściową.
const CLIPS := {
	&"open": [preload("res://SFX/MI_SFX 49.wav"), -17.0],
	&"close": [preload("res://SFX/MI_SFX 04.wav"), -15.0],
	&"click": [preload("res://SFX/MI_SFX 24.wav"), -16.0],
	&"blocked": [preload("res://SFX/MI_SFX 39.wav"), -18.0],
	&"place": [preload("res://SFX/MI_SFX 18.wav"), -10.0],
	&"key": [preload("res://SFX/typewriter-key-single.wav"), -3.0],
	&"paper": [preload("res://SFX/paper-single-sheet.wav"), -4.0],
	&"stamp": [preload("res://SFX/rubber-stamp.wav"), -5.0],
	&"save": [preload("res://SFX/typewriter-carriage-return.wav"), -7.0],
	&"dial": [preload("res://SFX/phone-dial-sfx.wav"), -16.0],
	&"vibrate": [preload("res://SFX/phone-vibration-fx.wav"), -7.0],
	&"money": [preload("res://SFX/freesound_community-money-collect-1-101476.mp3"), -17.0],
}

# Serwer bez ekranu nie potrzebuje miksera. Test dźwięku uruchamia go jawnie.
var playback_enabled := DisplayServer.get_name() != "headless"
var settings_path := SETTINGS
var effects_volume := 80
var office_volume := 70
var _voices: Array[AudioStreamPlayer] = []


func _ready() -> void:
	var config := ConfigFile.new()
	if config.load(settings_path) == OK:
		effects_volume = _level(config, "effects", effects_volume)
		office_volume = _level(config, "office", office_volume)
	name = "Sfx"
	for i in MAX_VOICES:
		var voice := AudioStreamPlayer.new()
		voice.name = "Voice%d" % (i + 1)
		add_child(voice)
		_voices.append(voice)


func _level(config: ConfigFile, key: String, fallback: int) -> int:
	var value = config.get_value("audio", key, fallback)
	return clampi(value, 0, 100) if value is int else fallback


func save_settings() -> Error:
	var config := ConfigFile.new()
	config.set_value("audio", "effects", effects_volume)
	config.set_value("audio", "office", office_volume)
	return config.save(settings_path)


func set_effects_volume(percent: int) -> void:
	var previous := effects_volume
	effects_volume = clampi(percent, 0, 100)
	for voice in _voices:
		if effects_volume == 0:
			voice.stop()
		elif voice.playing and previous > 0:
			voice.volume_linear *= float(effects_volume) / previous


func play(cue: StringName) -> void:
	if not playback_enabled or effects_volume == 0:
		return
	var clip: Array = CLIPS[cue]
	# Powtórzenie nie nakłada dwóch kopii. Przy pełnej puli zastępujemy najstarszy dźwięk.
	var voice := _voices.front() as AudioStreamPlayer
	for player in _voices:
		if player.stream == clip[0]:
			voice = player
			break
		if not player.playing:
			voice = player
	_voices.erase(voice)
	_voices.append(voice)
	voice.stop()
	voice.stream = clip[0]
	voice.volume_db = clip[1] + linear_to_db(effects_volume / 100.0)
	voice.play()
