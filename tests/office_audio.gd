extends SceneTree
# godot --headless --script res://tests/office_audio.gd
# Osobny mikser oraz prywatne pliki konfiguracji i zapisu.

var game
var sfx
var manager
var catalog
var path: String
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	create_timer(20.0).timeout.connect(func(): quit(2))
	root.size = root.content_scale_size
	manager = root.get_node("WorkerManager")
	catalog = root.get_node("CatalogManager")
	var folder := OS.get_environment("TEMP")
	if folder.is_empty():
		folder = "user://"
	path = folder.path_join("sct_audio_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	game = load("res://Sceny/Test.tscn").instantiate()
	sfx = game.sfx
	sfx.playback_enabled = true
	sfx.settings_path = path + ".cfg"
	game.storage.path = path + ".json"
	root.add_child(game)
	current_scene = game
	game.set_process(false)
	for candidate in manager.candidates:
		candidate.personality = WorkerData.Personality.FOCUS
	await process_frame
	_check(_silent() and not sfx.typing.playing and not sfx.room.playing, "Cichy start")
	_check(sfx.effects_volume == 80 and sfx.office_volume == 70, "Domyślna głośność")
	_check(sfx.room.stream.loop and sfx.typing.stream.loop, "Pętle długich nagrań")
	_check(not sfx.ROOM.loop and not sfx.TYPING.loop, "Zasoby źródłowe pozostały bez zmian")
	await _mixer()
	await _build()
	_profiles()
	_staff()
	_settings()
	game.free()
	_call_ui()
	# Mikser zwalnia odtwarzane próbki w osobnym wątku.
	await create_timer(0.45).timeout
	for suffix in [".cfg", ".json", ".json.tmp", ".json.bak"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
	print("office_audio: %d / %d OK" % [checks - failures, checks])
	quit(1 if failures else 0)


func _silent() -> bool:
	return sfx._voices.all(func(v): return not v.playing)


func _expect(cue: StringName) -> void:
	var last: AudioStreamPlayer = sfx._voices.back()
	_check(last.playing and last.stream == sfx.CLIPS[cue][0], "Oczekiwano efektu %s" % cue)
	for voice in sfx._voices:
		voice.stop()


func _mixer() -> void:
	for cue in sfx.CLIPS:
		var clip: AudioStream = sfx.CLIPS[cue][0]
		_check(clip.get_length() > 0.02 and clip.get_length() < 2.0, "Czas próbki " + str(cue))
	var recorder := AudioEffectRecord.new()
	var index := AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0, recorder)
	recorder.set_recording_active(true)
	sfx.play(&"open")
	await create_timer(0.4).timeout
	recorder.set_recording_active(false)
	var recording := recorder.get_recording()
	AudioServer.remove_bus_effect(0, index)
	var peak := 0
	var samples := recording.data
	for offset in range(0, samples.size(), 2):
		peak = maxi(peak, absi(samples.decode_s16(offset)))
	_check(peak > 300 and peak < 32767, "Mikser generuje sygnał bez przesterowania")
	for i in 8:
		sfx.play(&"click")
	_check(sfx._voices.filter(func(v): return v.playing and v.stream == sfx.CLIPS.click[0]).size() == 1,
		"Powtarzanie nie mnoży kopii kliknięcia")
	for cue in sfx.CLIPS:
		sfx.play(cue)
	_check(sfx._voices.size() == 4, "Stała pula odtwarzaczy")
	sfx.set_effects_volume(0)
	sfx.play(&"open")
	_check(_silent(), "Wyciszenie bieżących i nowych efektów")
	sfx.set_effects_volume(80)


func _click(index: int) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = game.grid.get_child(index).get_rect().get_center()
	game.grid.gui_input.emit(event)


func _build() -> void:
	game.toolbar.links[1].pressed.emit()
	_expect(&"open")
	await process_frame
	await process_frame
	game._set_views(true, false)
	_check(_silent(), "Powtórne ustawienie widoku")
	var category: String = catalog.furniture_list[0].category
	game.catalog.filter_category(category)
	_expect(&"click")
	game.catalog.filter_category(category)
	_check(_silent(), "Brak efektu po powtórzeniu tej samej kategorii")
	catalog.select_furniture(catalog.furniture_list[0])
	_expect(&"click")
	_click(17)
	_check(_silent(), "Pierwsze kliknięcie tylko podgląda mebel")
	var motion := InputEventMouseMotion.new()
	motion.position = game.grid.get_child(20).get_rect().get_center()
	game.grid.gui_input.emit(motion)
	_check(_silent(), "Ruch podglądu nie odtwarza dźwięków")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_R
	key.keycode = KEY_R
	key.pressed = true
	game._unhandled_input(key)
	_expect(&"key")
	_click(17)
	_expect(&"place")
	_click(17)
	_click(17)
	_expect(&"blocked")
	_check(game.placed_furniture.size() == 1, "Brak drugiego mebla na zajętym polu")
	game._set_views(false, false)
	_expect(&"close")


func _profiles() -> void:
	game.toolbar.links[2].pressed.emit()
	_expect(&"paper")
	var roster = game.workers.candidate_list.get_node("../Scroll/Roster")
	roster.get_child(1).pressed.emit()
	_expect(&"paper")
	roster.get_child(1).pressed.emit()
	game.workers.refresh_lists()
	_check(_silent(), "Ciche odświeżenie i ponowny wybór aktywnej karty")
	game.workers.tabs.current_tab = 1
	_expect(&"paper")
	game._set_views(false, false)
	_expect(&"close")


func _staff() -> void:
	var person: WorkerData = manager.candidates[0]
	var desk = game.placed_furniture[0]
	manager.hire_worker(person)
	_expect(&"stamp")
	manager.hire_worker(manager.candidates[0])
	_check(_silent(), "Odmowa zatrudnienia bez pieczątki")
	sfx._process(1.0)
	_check(sfx.room.playing and not sfx.typing.playing, "Zespół bez obsadzonych stanowisk")
	game._begin_assignment(person)
	_expect(&"open")
	game._choose_desk(null)
	_expect(&"blocked")
	game._choose_desk(desk)
	_expect(&"key")
	sfx._process(1.0)
	_check(not sfx.typing.playing, "Cisza klawiatury podczas marszu")
	var quiet: float = sfx.room.volume_linear
	game._set_views(false, false)
	_expect(&"close")
	for i in 480:
		game.walks.advance(0.025)
	sfx._process(1.0)
	_check(sfx.room.volume_linear > quiet, "Wyjście z kadr przywraca tło")
	_check(sfx.typing.playing and not game.walks.actors.has(person), "Pisanie po zajęciu krzesła")
	_check(not game.assign_employee(person, desk) and _silent(), "Odmowa powtórnego przydziału")
	person.energy = 22
	game.update_worker_stats()
	sfx._process(1.0)
	_check(not sfx.typing.playing and sfx.room.playing and _silent(), "Przerwa bez dodatkowego efektu")
	game._set_auto_breaks(person, false)
	_expect(&"click")
	for i in 480:
		game.walks.advance(0.025)
	sfx._process(1.0)
	_check(sfx.typing.playing, "Powrót z przerwy")
	game.unassign_employee(desk)
	_expect(&"close")
	sfx._process(1.0)
	_check(not sfx.typing.playing, "Ręczna przerwa")
	game.toolbar.request_save()
	_expect(&"save")
	manager.fire_worker(person)
	_expect(&"paper")
	sfx._process(1.0)
	_check(not sfx.room.playing and not sfx.typing.playing, "Puste biuro")
	game._set_views(true, false)
	_expect(&"open")
	_check(game.storage.load_office(game) == OK and _silent(), "Wczytanie bez dźwięków budowy i zatrudnienia")
	game.toolbar.request_load()
	_expect(&"click")
	game.toolbar.dialog.get_ok_button().pressed.emit()
	_expect(&"paper")
	_check(manager.employees.size() == 1, "Odtworzono zapisany zespół")
	game.set_process(false)


func _settings() -> void:
	var bar = game.toolbar
	bar.gear.pressed.emit()
	_expect(&"open")
	bar.effects_slider.value = 0
	bar.effects_slider.drag_ended.emit(true)
	_check(_silent(), "Wyciszony suwak nie odtwarza próbki")
	bar.office_slider.value = 42
	sfx._process(1.0)
	_check(sfx.room.playing and sfx.effects_volume == 0, "Niezależna regulacja tła")
	bar.office_slider.value = 0
	sfx._process(1.0)
	_check(not sfx.room.playing and _silent(), "Oba suwaki na zero")
	bar.effects_slider.value = 65
	bar.effects_slider.drag_ended.emit(true)
	_expect(&"open")
	bar.controls.hide()
	_expect(&"close")
	_check(FileAccess.file_exists(sfx.settings_path), "Konfiguracja przy zamykaniu okna")


func _call_ui() -> void:
	var scene = load("res://Sceny/scam_test.tscn").instantiate()
	sfx = scene.get_node("ScamEncounterUI").sfx
	sfx.settings_path = path + ".cfg"
	sfx.playback_enabled = true
	root.add_child(scene)
	_check(sfx.effects_volume == 65 and sfx.office_volume == 0, "Druga scena czyta zapisane poziomy")
	_expect(&"dial")
	scene.ui._on_choice_made(ScamChoice.new())
	_expect(&"click")
	scene.ui._on_finished(false, 0, 0)
	_check(_silent(), "Bez wypłaty nie ma brzęku monet")
	scene.ui._on_finished(false, 100, 0)
	_expect(&"money")
	scene.ui._on_finished(true, 0, 100)
	_expect(&"vibrate")
	scene.free()
