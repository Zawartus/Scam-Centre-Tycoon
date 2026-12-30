extends SceneTree
# Z katalogu projektu: godot --headless --script res://tests/worker_flow.gd
# Test działa w osobnym procesie. Błędy testu zwracają kod wyjścia 1.

var game
var manager
var failures := 0
var checks := 0
var updates := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)


func _place(data: FurnitureData, index: int) -> Sprite2D:
	# Sygnał grida przyjmuje współrzędne lokalne. Pierwszy klik to podgląd.
	root.get_node("CatalogManager").select_furniture(data)
	var cell: Control = game.grid.get_child(index)
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = cell.get_rect().get_center()
	game.grid.gui_input.emit(event)
	game.grid.gui_input.emit(event)
	return game.placed_furniture.back()


func _test_growth() -> void:
	for specialty in WorkerData.SPECIALTIES.size():
		var worker := WorkerData.new()
		worker.specialty = specialty
		for i in WorkerData.STEPS_PER_LEVEL - 1:
			worker.practice(5.0)
		worker.practice(0.0)
		_check(worker.level() == 1 and worker.work_steps == WorkerData.STEPS_PER_LEVEL - 1, "Przerwa nie daje awansu")
		worker.practice(5.0)
		var values := Vector2i(worker.praca_pod_presja, worker.sila_perswazji)
		_check(worker.level() == 2 and values == [Vector2i(52, 50), Vector2i(50, 52), Vector2i(51, 51)][specialty], "Awans zgodny ze specjalizacją")
		worker.praca_pod_presja = 100
		worker.sila_perswazji = 100
		for i in WorkerData.STEPS_PER_LEVEL:
			worker.practice(5.0)
		_check(worker.praca_pod_presja == 100 and worker.sila_perswazji == 100, "Górna granica umiejętności")


func _run() -> void:
	create_timer(10.0).timeout.connect(_timeout)
	_test_growth()
	manager = root.get_node("WorkerManager")
	change_scene_to_file("res://Sceny/Test.tscn")
	await scene_changed
	game = current_scene
	# Symulacja działa w czasie rzeczywistym. W teście przesuwamy zegar ręcznie.
	game.set_process(false)
	_check_encounters()
	game._set_views(true, false)
	await process_frame
	await process_frame

	var offers = manager.candidates.duplicate()
	_check(offers.size() == 3, "Początkowa liczba ofert")
	var first = offers[0]
	var second = offers[1]
	# Losowe cechy nie mogą zmieniać oczekiwanego komfortu i zużycia energii.
	first.personality = WorkerData.Personality.FOCUS
	second.personality = WorkerData.Personality.FOCUS
	manager.hire_worker(first)
	_check(manager.employees.is_empty() and manager.candidates[0] == first, "Brak biurka")

	var plant = load("res://Sceny/Catalog/Furnitures/plant_1.tres")
	var desk = load("res://Sceny/Catalog/Furnitures/basic_desk.tres")
	var decoration := _place(plant, 8)
	var left = _place(desk, 17)
	_check(manager.free_workers == 1, "Dekoracja i biurko dają jedno miejsce")
	manager.hire_worker(first)
	manager.hire_worker(second)
	_check(manager.employees.size() == 1 and manager.free_workers == 0, "Limit przyjęć")
	_check(manager.candidates.size() == 3 and manager.candidates[1] == second, "Pozostałe oferty")
	var replacement = manager.candidates[0]
	_check(replacement.employee_id != first.employee_id, "Unikalne ID nowej osoby")
	_check(replacement.salary == first.salary and replacement.job == first.job, "Warunki oferty")

	var right = _place(desk, 48)
	manager.hire_worker(second)
	game.selected_object = left
	game.assign_employee(first)
	game.selected_object = right
	game.assign_employee(first)
	_check(not right.has_worker(), "Blokada podwójnego przypisania")
	game.assign_employee(second)
	_check(first.workplace_id != second.workplace_id, "Różne numery stanowisk")
	game.remove_furniture(left)
	_check(game.placed_furniture.has(left), "Ochrona zajętego biurka")
	_check(first.komfort == 60 and second.komfort == 50, "Zasięg pierwszej rośliny")
	_place(plant, 9)
	_check(first.komfort == 70, "Sumowanie komfortu")
	_check_office_progress()
	game._set_views(false, true)
	await process_frame

	var card = game.workers.worker_list.get_child(0)
	var offer_card = game.workers.candidate_list.get_child(0)
	_check(offer_card.contract.text.contains("$%d / dzień" % manager.candidates[0].salary), "Stawka przed podpisaniem umowy")
	_check(card.contract.text.contains("$%d / dzień" % first.salary), "Stawka zatrudnionego pracownika")
	game._process(0.1)
	_check(first.travelling and first.work_seconds == 0.0, "Dojście do biurka nie nalicza pracy")
	game._set_views(false, false)
	for frame in 480:
		game.walks.advance(0.025)
	game._process(0.1)
	_check(first.working() and second.working(), "Pracownicy dotarli do stanowisk")
	game._set_views(false, true)
	first.hapiness = 50
	first.energy = 100
	second.energy = 100
	manager.worker_stats_changed.connect(func(): updates += 1)
	game._process(5.0)
	_check(updates == 1 and is_equal_approx(first.hapiness, 51.0) and is_equal_approx(first.energy, 98.0), "Pięć sekund pracy")
	_check(card == game.workers.worker_list.get_child(0) and card.h_bar.value == 51, "Karta bez przebudowy")
	game._set_views(false, false)
	game.toggle_desk_break(left)
	_check(first.on_break and left.assigned_worker == first and first.workplace_id == left.workplace_id, "Przerwa rezerwuje biurko")
	_check(right.assigned_worker == second and manager.free_workers == 0, "Przerwa nie zwalnia miejsca")
	var paused: float = first.work_seconds
	game._process(5.0)
	_check(first.komfort == 70 and first.energy == 100 and is_equal_approx(second.energy, 96.0), "Odpoczynek i praca")
	_check(first.on_break and first.work_seconds == paused, "Pełna energia nie kończy przerwy")
	game.remove_furniture(decoration)
	_check(first.komfort == 60 and first.energy == 100, "Usunięcie dekoracji bez upływu czasu")
	game.toggle_desk_break(left)
	for frame in 480:
		game.walks.advance(0.025)
	game._process(10.0)
	_check(first.working() and first.work_seconds > paused and left.assigned_worker == first, "Powrót do tego samego biurka")
	game._set_auto_breaks(first, false)
	first.energy = 0.0
	var worked: float = first.work_seconds
	game._process(60.0)
	_check(first.working() and is_equal_approx(first.work_seconds - worked, 60.0) and first.energy == 0.0,
		"Wyłączone przerwy automatyczne przy zerowej energii i zmianie dnia")
	manager.fire_worker(first)
	_check(first.workplace_id == -1 and not left.has_worker(), "Automatyczne odpięcie")
	_check(manager.free_workers == 1 and not manager.candidates.has(first), "Zwolnienie pracownika")
	await process_frame
	print("worker_flow: %d / %d OK" % [checks - failures, checks])
	quit(1 if failures else 0)


func _check_office_progress() -> void:
	var book = game.book
	_check(book.office.total() == 200 and book.office_level() == 2, "Dwa komplety wyposażenia i pracowników dają poziom 2")
	_check(not root.get_node("ScamManager").available(book.cases.monday), "Druga rozmowa wymaga 300 XP")
	var progress = book.OfficeProgress.new()
	for sets: int in [3, 6, 9]:
		progress.sync(Vector3i(sets, sets, sets))
		_check(progress.level() == 1 + roundi(2.0 * sets / 3.0), "Próg rozmowy przy %d XP" % (100 * sets))

	# Przed zmianą balansu te same dwa komplety dawały już dostęp do drugiej rozmowy.
	var old: Dictionary = JSON.parse_string(JSON.stringify(game.storage.snapshot(game)))
	old.version = 7.0
	old.unlocked = ["monday"]
	old.economy.balance = 432
	_check(not game.storage._prepare(game, old).is_empty(), "Wczytanie starego zapisu z odblokowaną rozmową")
	progress.restore(old.economy.office)
	_check(progress.total() == 300 and old.economy.balance == 432, "Zachowano stary poziom i saldo")
	_check(not game.storage._prepare(game, old).is_empty() and old.economy.office.carried == 100, "Jednorazowe przeliczenie XP")
	_check(progress.sync(Vector3i(3, 3, 3)) == 100, "Po migracji nowe zakupy dają zwykłe XP")


func _check_encounters() -> void:
	var scams = root.get_node("ScamManager")
	var panel = game.toolbar.cases
	var scenario = game.book.cases.cloud
	var heat: int = game.book.heat
	var balance: int = game.book.balance
	panel.open()
	panel._select(scenario)
	var attempt = panel.encounter
	panel._choose(0) # +45
	_check(panel.section == "encounter" and game.book.heat == heat, "Zwykły wybór czeka na Dalej")
	attempt.advance()
	panel._choose(2) # +55, razem 100
	_check(panel.section == "result" and game.book.heat == heat + game.book.HEAT_REPORT,
		"Zgłoszenie przy 100% następuje bez klikania Dalej")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	game.toolbar._input(esc)
	attempt.advance()
	attempt.choose(0)
	_check(panel.section == "list" and game.book.heat == heat + game.book.HEAT_REPORT,
		"Esc i ponowne kliknięcia nie cofają ani nie powielają zgłoszenia")
	_check(scams.available(scenario) and game.book.balance == balance, "Po porażce brak nagrody i można spróbować ponownie")
	panel.go_back()


func _timeout() -> void:
	push_error("Test worker_flow nie zakończył się w 10 s.")
	quit(1)
