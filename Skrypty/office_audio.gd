extends "res://Skrypty/sfx.gd"

const ROOM := preload("res://SFX/freesound_community-office-ambience-24734.mp3")
const TYPING := preload("res://SFX/freesound_community-keyboard-typing-in-office-30638.mp3")
var game
var room: AudioStreamPlayer
var typing: AudioStreamPlayer
var _room_target := 0.0
var _typing_target := 0.0


func setup(office) -> void:
	game = office
	room = _loop(ROOM)
	room.name = "Room"
	typing = _loop(TYPING)
	typing.name = "Typing"
	WorkerManager.employees_changed.connect(refresh)
	WorkerManager.worker_stats_changed.connect(refresh)
	game.walks.seating_changed.connect(refresh)
	game.workers.visibility_changed.connect(refresh)
	WorkerManager.worker_hired.connect(func(_worker): play(&"stamp"))
	WorkerManager.worker_fired.connect(func(_worker): play(&"paper"))
	game.workers.profile_selected.connect(play.bind(&"paper"))
	game.catalog.category_changed.connect(play.bind(&"click"))
	refresh()


func _loop(source: AudioStreamMP3) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	var stream := source.duplicate() as AudioStreamMP3
	stream.loop = true
	player.stream = stream
	player.volume_linear = 0.0
	add_child(player)
	return player


func set_office_volume(percent: int) -> void:
	office_volume = clampi(percent, 0, 100)
	refresh()


func refresh() -> void:
	# Przydział jest zapisany już podczas marszu. Klawiaturę słychać dopiero na krześle.
	var seated := 0
	for worker in WorkerManager.employees:
		if worker.is_working() and not game.walks.actors.has(worker):
			seated += 1
	var level := office_volume / 100.0 if playback_enabled else 0.0
	if game.workers.visible:
		level *= 0.32
	_room_target = level * 0.65 if not WorkerManager.employees.is_empty() else 0.0
	_typing_target = level * minf(1.5, 0.85 + 0.15 * seated) if seated > 0 else 0.0
	set_process(_room_target > 0.0 or _typing_target > 0.0 or room.playing or typing.playing)


func _process(delta: float) -> void:
	# Dwie wspólne pętle dla całego biura. Brak pracy podczas stałego poziomu dźwięku.
	var room_done := _fade(room, _room_target, delta, 0.0)
	var typing_done := _fade(typing, _typing_target, delta, 13.0)
	set_process(not (room_done and typing_done))


func _fade(player: AudioStreamPlayer, target: float, delta: float, offset: float) -> bool:
	if target > 0.0 and not player.playing:
		# W nagraniu klawiatur pierwsze 13 sekund to głównie szum pokoju.
		player.play(offset)
	var level := move_toward(player.volume_linear, target, delta * 2.5)
	player.volume_linear = level
	if level == 0.0:
		player.stop()
	return level == target
