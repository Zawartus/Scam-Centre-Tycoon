extends SceneTree
# godot --headless --path . --script res://tests/worker_personality.gd

const Look = preload("res://Skrypty/Workers/worker_look.gd")
const Art = preload("res://Skrypty/Workers/walk_art.gd")
const Portrait = preload("res://Skrypty/Workers/portrait.gd")
const Actor = preload("res://Skrypty/Workers/walking_worker.gd")
const ART = preload("res://Assety/Workers/worker_art.tres")
const Type = WorkerData.Temperament

var game
var manager
var walks
var desks: Array[Sprite2D] = []
var failures := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	create_timer(15).timeout.connect(func(): quit(2))
	root.size = root.content_scale_size
	manager = root.get_node("WorkerManager")
	game = load("res://Sceny/Test.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.set_process(false)
	walks = game.walks
	walks.set_process(false)
	_art()
	_setup_office()
	_first_break()
	_interrupt()
	_save()
	await process_frame
	print("worker_personality: %d / %d OK" % [checks-failures, checks])
	quit(1 if failures else 0)


func _art() -> void:
	var worker := WorkerData.new()
	var walking := {}
	var seated := {}
	for i in Look.PROFILES.size():
		if i == Look.HENRY:
			worker.employee_id = 1
			worker.employee_name = WorkerData.FIRST_PROFILE.name
			worker.portrait_slot = -1
		else:
			worker.portrait_slot = i
		var style := Look.profile(worker)
		_check(style == i, "Numer profilu %d" % i)
		var walk := Art.frame(&"walk_front", 5, style)
		var sitting := Portrait.new().seated(worker)
		walking[hash(walk.get_image().get_data())] = true
		seated[hash(sitting.get_image().get_data())] = true
		_check(walk == Art.frame(&"walk_front", 5, style), "Wspólna pamięć dla profilu %d" % i)
		var valid := true
		for clip in [&"talk", &"listen"]:
			var poses := {}
			for frame in Art.COUNTS[clip]:
				var texture := Art.frame(clip, frame, style)
				valid = valid and texture.get_size() == Vector2(48, 64)
				poses[hash(texture.get_image().get_data())] = true
			valid = valid and poses.size() >= 3
		_check(valid, "Animowane mówienie i słuchanie %d" % i)
	_check(walking.size() == 17 and seated.size() == 17, "Każdy profil ma własną sylwetkę i pozę przy biurku")
	worker.employee_name = "Jan"
	worker.portrait_slot = 3
	_check(Look.profile(worker) == 3, "Dawne ID 1 nie zmienia się w Henryka")
	var settings = ART
	var old_strip = settings.talk
	var strip := ImageTexture.create_from_image(Image.create_empty(768, 64, false, Image.FORMAT_RGBA8))
	settings.talk = strip
	var frame := Art.frame(&"talk", 7, 2)
	_check(frame is AtlasTexture and frame.atlas == strip and frame.region == Rect2(336,0,48,64), "Ręczna animacja ma pierwszeństwo")
	settings.talk = old_strip
	_check(Art.frame(&"talk", 7, 2) != frame, "Po usunięciu paska wraca wygląd automatyczny")


func _place(kind: int, cell: int, flipped := false) -> Sprite2D:
	var catalog = root.get_node("CatalogManager")
	var item = game.create_furniture(catalog.furniture_list[kind])
	var field: Control = game.grid.get_child(cell)
	item.occupied_cells = [field]
	item.global_position = game.anchor_position(field)
	game.set_facing(item, flipped)
	field.full = true
	if kind == 0:
		item.workplace_id = game.next_workplace_id
		game.next_workplace_id += 1
		desks.append(item)
	game.placed_furniture.append(item)
	return item


func _advance(seconds: float) -> void:
	for i in roundi(seconds * 40):
		walks.advance(0.025)


func _setup_office() -> void:
	for i in [9,11,13,26,28,30]:
		_place(0, i, i in [11,28,30])
	_place(3, 44)
	_place(1, 40)
	_place(1, 23)
	_place(2, 15, true)
	_place(1, 7)
	game._sync_workplace_capacity()
	game._layout_changed()
	for item in desks:
		var worker: WorkerData = manager.candidates[0]
		worker.personality = WorkerData.Personality.FOCUS
		var profile := Look.profile(worker)
		manager.hire_worker(worker)
		_check(walks.actors[worker].profile == profile, "Ta sama osoba po zatrudnieniu")
		game.assign_employee(worker, item)
	_advance(20)
	_check(walks.actors.is_empty(), "Wszyscy usiedli")
	var a = desks[0].get_node("SeatedWorker")
	var b = desks[3].get_node("SeatedWorker")
	var c = desks[5].get_node("SeatedWorker")
	_check(a.frames[0] != b.frames[0], "Biurka nie współdzielą pierwszej postaci")
	_check(b.typing_interval < a.typing_interval and a.typing_interval < c.typing_interval, "Różne tempo pisania bez zmian XP")
	var card = game.workers.worker_list.get_child(4)
	_check(card.trait_badge.text == "Gaduła" and not card.trait_badge.tooltip_text.is_empty(), "Cecha na karcie")


func _first_break() -> void:
	for i in range(3, 6):
		manager.employees[i].energy = 22
	game.update_worker_stats()
	_advance(4.5)
	var drinker: WorkerData = manager.employees[3]
	var social: WorkerData = manager.employees[4]
	var calm: WorkerData = manager.employees[5]
	var a: Actor = walks.actors[social]
	var b: Actor = walks.actors[calm]
	_check(a.profile == Look.profile(social) and b.profile == Look.profile(calm), "Wygląd pozostaje po wstaniu")
	_check(not walks.actors[drinker].chatting and walks.actors[drinker].coffee, "Rozmowa omija osobę pijącą kawę")
	_check(walks._partners.get(social) == calm and walks._partners.get(calm) == social, "Rozmowa pary w kolejce")
	_check(a.body.flip_h != b.body.flip_h and a._clip == &"talk" and b._clip == &"listen", "Odwrócenie i pierwsza wypowiedź")
	var old := a.chat_time
	game._set_views(false, true)
	walks._process(0.5)
	_check(a.chat_time == old, "Otwarta teczka zatrzymuje dialog")
	game._set_views(false, false)
	_advance(1.8)
	_check(a._clip == &"listen" and b._clip == &"talk", "Zamiana rozmówców")
	_advance(2)
	_check(walks._partners.is_empty() and not a.chatting and not b.chatting, "Naturalne zakończenie rozmowy")
	_check(not a.can_chat() and not b.can_chat(), "Przerwa przed kolejną rozmową")
	_check(social.coffee_place == 2 and calm.coffee_place == 3, "Bez utraty kolejności")
	_check(is_equal_approx(social.energy, 20) and calm.work_steps == 1, "Rozmowa nie wykonuje kroku statystyk")


func _interrupt() -> void:
	var drinker: WorkerData = manager.employees[3]
	var social: WorkerData = manager.employees[4]
	var calm: WorkerData = manager.employees[5]
	var a: Actor = walks.actors[social]
	var b: Actor = walks.actors[calm]
	a._chat_wait = 0.0
	b._chat_wait = 0.0
	_check(not b.wants_to_chat() and b.can_chat(), "Spokojna osoba słucha, ale nie zaczyna")
	_advance(0.35)
	_check(a.chatting and b.chatting, "Następna rozmowa")
	game._set_auto_breaks(drinker, false)
	_check(not a.chatting and not b.chatting and walks._partners.is_empty(), "Awans w kolejce przerywa rozmowę")
	_check(a.coffee and social.coffee_place == 1, "Pierwszeństwo obsługi")
	game._set_auto_breaks(social, false)
	_advance(15)
	_check(not walks.actors.has(social) and desks[4].get_node("SeatedWorker").visible, "Powrót do własnego biurka")
	game._set_auto_breaks(calm, false)
	_advance(12)
	for person in [drinker, social, calm]:
		game._set_auto_breaks(person, true)
		person.energy = 22
	game.update_worker_stats()
	_advance(4.5)
	_check(walks._partners.size() == 2, "Ponowna rozmowa przed powrotem")
	game._set_auto_breaks(social, false)
	_check(walks._partners.is_empty() and not walks.actors[calm].chatting and walks.actors[social].desk == desks[4],
		"Polecenie powrotu kończy rozmowę bez zmiany przydziału")
	game._set_auto_breaks(calm, false)
	game._set_auto_breaks(drinker, false)
	_advance(12)
	for person in [drinker, social, calm]:
		game._set_auto_breaks(person, true)
		person.energy = 22
	game.update_worker_stats()
	_advance(4.5)
	_check(walks._partners.size() == 2, "Rozmowa przed zwolnieniem")
	manager.fire_worker(calm)
	_check(walks._partners.is_empty() and not walks.actors.has(calm) and not walks.actors[social].chatting, "Zwolnienie usuwa obie strony rozmowy")


func _save() -> void:
	var person: WorkerData = manager.employees[0]
	person.temperament = Type.CALM
	var data: Dictionary = game.storage.snapshot(game)
	var plan: Dictionary = game.storage._prepare(game, data)
	_check(not plan.is_empty() and plan.team[0].temperament == Type.CALM, "Przywrócenie własnego temperamentu")
	_check(Look.profile(plan.team[0]) == Look.HENRY and Look.profile(plan.team[1]) == Look.profile(manager.employees[1]), "Te same profile po odczycie")
	for invalid in [-1, 3, 1.5, "1", true]:
		data.employees[0].temperament = invalid
		_check(game.storage._prepare(game, data).is_empty(), "Odrzucony nieprawidłowy temperament")
	for record in data.employees + data.candidates:
		record.erase("temperament")
	plan = game.storage._prepare(game, data)
	_check(not plan.is_empty() and plan.team[0].temperament == Type.SOCIAL, "Starszy zapis bez cechy")
