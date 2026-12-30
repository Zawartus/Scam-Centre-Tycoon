extends SceneTree
# Zdarzenia z interfejsu przechodzą przez prawdziwą scenę. Bez zapisu na dysk.
var game
var manager
var ui
var bar
var overlay
var catalog
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)


func _click(point: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame
		await process_frame


func _hit(button: Control) -> void:
	await _click(button.get_global_transform_with_canvas() * (button.size / 2))


func _cell(index: int) -> void:
	await _hit(game.grid.get_child(index))


func _open(desk: Sprite2D) -> void:
	await _click(desk.get_global_transform_with_canvas() * desk.get_rect().get_center())
	_check(overlay.selected == desk and overlay.card.is_visible_in_tree(), "LPM otwiera kliknięte stanowisko")


func _task_button(text: String) -> Button:
	for node in bar.cases.page.get_children():
		if node is Button and node.text == text:
			return node
	return null


func _run() -> void:
	root.size = root.content_scale_size
	create_timer(20.0).timeout.connect(func():
		push_error("Przekroczony czas testu łączenia widoków")
		quit(1))
	manager = root.get_node("WorkerManager")
	catalog = root.get_node("CatalogManager")
	game = load("res://Sceny/Test.tscn").instantiate()
	game.sfx.playback_enabled = false
	root.add_child(game)
	current_scene = game
	game.set_process(false)
	game.book.add_bonus(2500)
	ui = game.workers
	bar = game.toolbar
	overlay = game.desk_overlay
	await process_frame
	await process_frame
	await _hit(bar.stats)
	_check(ui.build_button.is_visible_in_tree(), "Brak etatów daje skrót do budowy")
	await _hit(ui.build_button)
	_check(game.catalog.visible and catalog.selected_furniture == catalog.furniture_list[0], "Skrót wybiera biurko bez zakupu")
	var before: int = game.book.balance
	for cell in [20, 42]:
		await _cell(cell)
		await _cell(cell)
	_check(game.placed_furniture.size() == 2 and manager.free_workers == 2, "Dwa puste biurka")
	_check(before - game.book.balance == 2 * catalog.furniture_list[0].price, "Płatność tylko po zatwierdzeniu")
	await _hit(bar.links[0])
	var first = game.placed_furniture[0]
	var second = game.placed_furniture[1]
	await _open(second)
	await _hit(overlay.action)
	_check(ui.hiring_for == second.workplace_id and ui.visible, "Rekrutacja do konkretnego stanowiska")
	await _hit(ui.drag_handle.get_node("Close"))
	_check(ui.hiring_for == -1, "Anulowanie rekrutacji usuwa wskazanie")
	var waiting: WorkerData = manager.candidates[0]
	manager.hire_worker(waiting)
	_check(not second.has_worker() and not waiting.has_workplace(), "Zwykła rekrutacja nie pamięta poprzedniego celu")
	await _open(second)
	_check(overlay.roster.get_child_count() == 1, "Lista wolnych osób przy biurku")
	await _hit(overlay.roster.get_child(0))
	_check(second.assigned_worker == waiting and not first.has_worker(), "Przydział z panelu pustego biurka")
	overlay.clear()
	await _open(first)
	await _hit(overlay.action)
	var hired: WorkerData = manager.candidates[1]
	hired.personality = WorkerData.Personality.FOCUS
	await _hit(ui.candidate_list.get_node("../Scroll/Roster").get_child(1))
	await _hit(ui.candidate_list.get_child(1).hire_button)
	_check(first.assigned_worker == hired and manager.free_workers == 0, "Wybrany kandydat trafia do wskazanego biurka")
	_check(overlay.selected == first and not ui.visible, "Powrót do właściwego biurka po podpisie")
	for i in 480:
		game.walks.advance(0.025)
	_check(hired.working() and waiting.working(), "Po przydziale obie osoby usiadły")
	await _hit(overlay.profile)
	_check(ui.current_employee() == hired and ui.station_button.visible, "Teczka drugiej osoby na liście")
	await _hit(ui.station_button)
	_check(overlay.selected == first, "Powrót z teczki do biurka drugiej osoby")
	await _hit(overlay.shop_tab)
	await _hit(overlay.upgrades[1].buy)
	_check(first.gear.pc_level == 2 and hired.station == first.gear and waiting.station.pc_level == 1, "Ulepszenie tylko wybranego PC")
	await _hit(overlay.conditions_tab)
	await _hit(overlay.talents)
	var base: float = hired.komfort
	await _hit(bar.talents.get_node("Skill5"))
	await _hit(bar.talents.get_node("Close"))
	_check(overlay.selected == first and overlay.conditions.visible and hired.komfort == base + 3, "Ergonomia i powrót do tych samych warunków")
	await _hit(overlay.recommendation)
	_check(game.catalog.visible and game.advised_desk == first.workplace_id and catalog.selected_furniture.furniture_id == 5, "Za ciemno, wybrano lampę")
	var info: Label = game.catalog.column.get_node("Info")
	var balance: int = game.book.balance
	await _cell(19)
	_check(info.text.contains("w zasięgu") and game.book.balance == balance, "Podgląd zasięgu przy wskazanym biurku bez kosztu")
	await _cell(19)
	_check(game.advised_desk == -1 and hired.komfort == base + 13, "Lampa usuwa karę i zamyka podpowiedź")
	await _hit(bar.links[0])
	await _open(first)
	await _tasks(hired, waiting)
	print("office_links: %d / %d OK" % [checks - failures, checks])
	game.free()
	await process_frame
	await process_frame
	quit(1 if failures else 0)


func _tasks(worker: WorkerData, other: WorkerData) -> void:
	# Rozmowy sprawdza worker_flow. Tutaj odblokowany scenariusz służy do sprawdzenia przydziałów.
	var scenario = game.book.cases.cloud
	var scams = root.get_node("ScamManager")
	scams.unlocked[scenario.id] = true
	await _hit(overlay.action)
	_check(bar.cases.assignee == worker and bar.cases.visible, "Panel zadania zachowuje pracownika")
	await _hit(_task_button("Przypisz"))
	_check(worker.scam_id == String(scenario.id) and other.scam_id.is_empty(), "Przypisano tylko wybraną osobę")
	_check(overlay.selected == game.get_worker_workplace(worker) and not bar.cases.visible, "Powrót do biurka po przydziale")
	game.update_worker_stats(1.0)
	_check(bar.training.value == 2, "Po sekundzie pracy dwóch osób pasek talentów pokazuje dwie sekundy")
	var progress := worker.job_seconds
	await _hit(overlay.profile)
	await _hit(ui.worker_list.get_child(ui.selection[1]).contract)
	_check(bar.cases.visible and bar.cases.assignee == worker, "Zadanie z teczki ma właściwą osobę")
	await _hit(_task_button("Odepnij"))
	_check(bar.cases.section == "confirm" and progress > 0.0, "Przed utratą postępu wyświetla się ostrzeżenie")
	_check(game.simulation_paused(), "Zegar zatrzymuje się na czas potwierdzenia zmiany")
	await _hit(_task_button("Wróć"))
	_check(worker.job_seconds == progress and not worker.scam_id.is_empty(), "Powrót zachowuje rozpoczętą rozmowę")
	await _hit(_task_button("Odepnij"))
	await _hit(_task_button("Potwierdź zmianę"))
	_check(worker.scam_id.is_empty() and worker.job_seconds == 0.0 and ui.current_employee() == worker, "Odpięcie z powrotem do teczki")
	await _hit(ui.drag_handle.get_node("Close"))
	await _hit(bar.cases_button)
	_check(bar.cases.assignee == null and _task_button("Zarządzaj") != null, "Ogólny panel bez poprzedniego wyboru")
	await _hit(bar.cases.back)
	_check(not game.simulation_paused(), "Po zamknięciu panelu biuro wraca do pracy")
