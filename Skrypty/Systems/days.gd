extends Node
# Autoload: Days

signal day_started(dzien)
signal day_ended(dzien)
signal replacing_state
signal restored

# sekundy, 900 = 15 minut. Setter pilnuje, zeby nigdy nie bylo 0 (dzielenie, clampf)
@export_range(0.1, 86400.0, 0.1) var dlugosc_dnia: float = 900.0:
	set(v):
		dlugosc_dnia = maxf(v, 0.1)
@export var auto_koniec_dnia: bool = true  # dzien konczy sie sam, end_day() (przycisk) tez dziala

var dzien: int = 1
var czas: float = 0.0
var predkosc: float = 1.0
var pauza: bool = false

var _ending_day: bool = false  # nie pozwala wywolac end_day() z handlera day_ended
var _started := false
var mail := preload("res://Skrypty/Systems/Mail/mail_manager.gd").new()
var police := preload("res://Skrypty/Systems/police.gd").new()
var events := preload("res://Skrypty/Systems/events.gd").new()
@onready var meter = get_node("/root/Suspicion")
var _windows := {}
var _was_paused := false


func hold(window: Node) -> void:
	if _windows.has(window):
		return
	if _windows.is_empty():
		_was_paused = get_tree().paused
	_windows[window] = true
	get_tree().paused = true
	window.tree_exiting.connect(release.bind(window), CONNECT_ONE_SHOT)
	if window is CanvasLayer:
		replacing_state.connect(window.queue_free, CONNECT_ONE_SHOT)


func release(window: Node) -> void:
	if not _windows.erase(window):
		return
	if window.tree_exiting.is_connected(release.bind(window)):
		window.tree_exiting.disconnect(release.bind(window))
	if _windows.is_empty():
		get_tree().paused = _was_paused


func _ready() -> void:
	day_started.connect(police.schedule)
	day_started.connect(_schedule_events)
	get_node("/root/Suspicion").value_changed.connect(_observe_risk)
	mail.name = "Mail"
	police.mail = mail
	add_child(mail)
	get_tree().scene_changed.connect(_attach_hud)
	_attach_hud.call_deferred()
	# Scena musi zdazyc podlaczyc sygnaly. Wczytanie gry moze uprzedzic start.
	_start_once.call_deferred()


func _schedule_events(number: int) -> void:
	events.schedule(number, get_node("/root/Levels").level, meter.wartosc)


func _observe_risk(value, _change, source) -> void:
	if source != "wczytanie":
		police.observe(dzien, value)


func _attach_hud() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var toolbar := scene.get_node_or_null("HUD/Toolbar")
	if toolbar and toolbar.has_method("request_save") and "stats" in toolbar and not toolbar.has_node("DayHUD"):
		var hud := preload("res://Skrypty/Systems/day_hud.gd").new()
		hud.name = "DayHUD"
		toolbar.add_child(hud)
		mail.seed()


func _start_once() -> void:
	if not _started:
		_started = true
		day_started.emit(dzien)


func _process(delta: float) -> void:
	if police.active:
		if police.remaining() <= 0 and not police.decide(3, meter).is_empty() and police.finish_after:
			end_day()
		return
	if pauza or not auto_koniec_dnia or meter.zlapany or events.active:
		return

	czas += delta * predkosc
	if czas >= dlugosc_dnia:
		end_day()
	else:
		if not police.check(dzien, get_progress(), meter, false):
			events.check(get_progress(), false)


func end_day() -> void:
	if _ending_day or meter.zlapany or events.active:
		return
	_ending_day = true
	_start_once()
	if police.check(dzien, get_progress(), meter, true) or events.check(get_progress(), true):
		_ending_day = false
		return

	# suspicion musi byc przed day_ended, zeby listenery widzialy juz nowa wartosc
	meter.process_day_end(dzien)
	day_ended.emit(dzien)
	if meter.zlapany:
		_ending_day = false
		return

	dzien += 1
	czas = 0.0
	mail.start_day(dzien)
	mail.morning(get_node("/root/Levels").level, police)
	day_started.emit(dzien)

	_ending_day = false


func set_speed(x: float) -> void:
	predkosc = maxf(x, 0.0)


func set_paused(p: bool) -> void:
	pauza = p


# 0.0 - 1.0, do zegara / paska dnia
func get_progress() -> float:
	return clampf(czas / dlugosc_dnia, 0.0, 1.0)


# 1-7, w day_ended pokazuje dzien, ktory sie konczy
func get_weekday() -> int:
	return posmod(dzien - 1, 7) + 1


# np. do tygodniowych wyplat
func is_week_end() -> bool:
	return get_weekday() == 7


# nowa gra
func reset() -> void:
	replacing_state.emit()
	dzien = 1
	auto_koniec_dnia = true
	police.reset()
	events.reset()
	meter.reset()
	get_node("/root/Levels").reset()
	mail.reset()
	if get_tree().current_scene and get_tree().current_scene.has_node("HUD/Toolbar/DayHUD"):
		mail.seed()
	_started = true
	_ending_day = false
	czas = 0.0
	predkosc = 1.0
	pauza = false
	day_started.emit(dzien)


func save() -> Dictionary:
	police.schedule(dzien)
	return {
		"police": police.save(),
		"dzien": dzien,
		"czas": czas,
		"predkosc": predkosc,
	}


func _valid_clock(dane: Variant) -> bool:
	if typeof(dane) != TYPE_DICTIONARY or not dane.has("dzien"):
		return false

	for klucz in ["dzien", "czas", "predkosc"]:
		var x = dane.get(klucz, 0)
		if typeof(x) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(x)):
			return false
	return dane.dzien >= 1 and int(dane.dzien) == dane.dzien and dane.get("czas", 0) >= 0 and dane.get("predkosc", 1) >= 0


func load_data(dane: Variant, notify := true) -> void:
	if not _valid_clock(dane):
		return
	if dane.has("police"):
		if not police.load_data(dane.police, int(dane.dzien)):
			return
	else:
		police.reset()
	_started = true
	dzien = int(dane.dzien)
	czas = clampf(float(dane.get("czas", 0.0)), 0.0, dlugosc_dnia)
	predkosc = maxf(float(dane.get("predkosc", 1.0)), 0.0)
	pauza = false
	_ending_day = false
	if notify:
		day_started.emit(dzien)


# Wspolny stan systemow gracza. Zapis biura pozostaje osobny.
func save_all() -> Dictionary:
	_schedule_events(dzien)
	return {"version": 2, "events": events.save(), "days": save(), "risk": meter.save(),
		"levels": get_node("/root/Levels").save(), "mail": mail.save()}


func load_all(data: Variant) -> bool:
	if _ending_day or not data is Dictionary or (data.get("version") != 1 and data.get("version") != 2):
		return false
	var levels = get_node("/root/Levels")
	if not _valid_clock(data.get("days")) or not levels.valid_data(data.get("levels")):
		return false
	if not meter.valid_data(data.get("risk")) or not mail.valid_data(data.get("mail")):
		return false
	var number := int(data.days.dzien)
	var finished: bool = data.risk.wartosc >= 100 and data.risk.get("mozna_przegrac", true) == true
	if data.mail.day != number or not data.days.has_all(["police", "czas", "predkosc"]):
		return false
	if not data.risk.has_all(["szczyt", "modyfikatory", "mnozniki", "lacznie", "historia",
			"dzisiaj", "wartosc_na_start_dnia", "mozna_przegrac"]):
		return false
	if data.risk.get("dzien", -1) != number - 1 and not (finished and data.risk.get("dzien", -1) == number):
		return false
	var candidate := preload("res://Skrypty/Systems/police.gd").new()
	if not candidate.load_data(data.days.police, number):
		return false
	if finished and data.days.police.pending:
		return false
	if data.version == 2:
		if not events.valid(data.get("events"), number):
			return false
		if data.events.active and (finished or data.days.police.pending):
			return false
	replacing_state.emit()
	events.reset()
	if data.version == 2:
		events.restore(data.events)
	load_data(data.days, false)
	mail.load_data(data.mail, false)
	levels.load_data(data.levels, false)
	meter.load_data(data.risk)
	levels.changed.emit()
	mail.changed.emit()
	day_started.emit(dzien)
	restored.emit()
	if events.active:
		events.opened.emit()
	if police.restored_seconds >= 0:
		police.check(dzien, get_progress(), meter, false)
	return true
