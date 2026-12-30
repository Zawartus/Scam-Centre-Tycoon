extends Node

const FILE := "user://tycoon_profile.cfg"
const CAPS := [0,60,90,120,144,165,240]
var testing := OS.get_cmdline_args().has("--script") and Array(OS.get_cmdline_args()).any(func(arg): return "tests/" in arg)
var options := {"master":75,"office":35,"effects":65,"language":0,"screen":0,"sync":1,"cap":0}
var badges: Array = []
var scores: Array = []
var ambience := AudioStreamPlayer.new()
var effect := AudioStreamPlayer.new()
var english := preload("res://Skrypty/english.gd").new()


func setup() -> void:
	var config := ConfigFile.new()
	if not testing and config.load(FILE) == OK:
		for key in options:
			var value = config.get_value("settings",key,options[key])
			var maximum: int = {"screen":2,"sync":3,"cap":6,"language":1}.get(key,100)
			if value is int and value >= 0 and value <= maximum:
				options[key] = value
		var saved = config.get_value("records","badges",[])
		if saved is Array:
			badges = saved
		var entries = config.get_value("records","scores",[])
		if entries is Array:
			for row in entries:
				if row is Array and row.size()==4 and row[0] is String and row[1] is String and row[2] is int and row[3] is int:
					scores.append(row)
	english.locale = "en"
	add_child(ambience)
	add_child(effect)
	ambience.stream = preload("res://SFX/freesound_community-office-ambience-24734.mp3")
	ambience.finished.connect(ambience.play)
	var wave := AudioStreamWAV.new()
	var bytes := PackedByteArray()
	for i in 1600:
		var phase := i / 22050.0
		bytes.append(roundi(45.0 * sin(TAU*phase*(790.0-1300.0*phase))*exp(-phase*51.0)) & 255)
	wave.format = AudioStreamWAV.FORMAT_8_BITS
	wave.mix_rate = 22050
	wave.data = bytes
	effect.stream = wave
	_apply(true)
	ambience.play()


func _exit_tree() -> void:
	TranslationServer.remove_translation(english)


func change(key: String, value: int) -> void:
	options[key] = value
	_apply(key in ["screen","sync","cap"])
	_save()


func _apply(display: bool) -> void:
	var lang := "en" if options.language else "pl"
	if lang == "en":
		TranslationServer.add_translation(english)
	else:
		TranslationServer.remove_translation(english)
	if TranslationServer.get_locale() != lang:
		TranslationServer.set_locale(lang)
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(0.00001,options.master/100.0)))
	ambience.volume_db = linear_to_db(maxf(0.00001,options.office/100.0))
	effect.volume_db = linear_to_db(maxf(0.00001,options.effects/100.0))
	if display and DisplayServer.get_name() != "headless":
		var modes := [Window.MODE_WINDOWED,Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]
		if get_window().mode != modes[options.screen]:
			get_window().mode = modes[options.screen]
		DisplayServer.window_set_vsync_mode(options.sync)
		Engine.max_fps = CAPS[options.cap]


func click() -> void:
	if is_inside_tree() and effect.stream:
		effect.play()


func unlock(i: int) -> void:
	if i not in badges:
		badges.append(i)
		click()
		_save()


func record(book) -> void:
	var run = book.campaign
	var score: int = run.score(book)
	if book.day == 1 and not run.calls and not book.jailed and not run.ending:
		return
	for i in scores.size():
		if scores[i][0] == run.run_id:
			if scores[i][3] >= score:
				return
			scores.remove_at(i)
			break
	scores.append([run.run_id,book.company.title,book.day,score])
	scores.sort_custom(func(a,b): return a[3] > b[3])
	if scores.size() > 10:
		scores.resize(10)
	_save()


func _save() -> void:
	if testing:
		return
	var config := ConfigFile.new()
	for key in options:
		config.set_value("settings",key,options[key])
	config.set_value("records","badges",badges)
	config.set_value("records","scores",scores)
	if config.save(FILE) != OK:
		push_warning("Nie udało się zapisać ustawień i wyników.")
