extends SceneTree
# godot --headless --script res://tests/comfort_flow.gd
var checks := 0
var failures := 0
var game
var manager
var catalog


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)


func _initialize() -> void:
	_run.call_deferred()


func _place(kind: int, cell: int) -> Sprite2D:
	var desk = game.create_furniture(catalog.furniture_list[kind])
	desk.global_position = game.anchor_position(game.grid.get_child(cell))
	game.object = desk
	game._place_placement([game.grid.get_child(cell)])
	return desk


func _run() -> void:
	create_timer(12.0).timeout.connect(func(): quit(1))
	manager = root.get_node("WorkerManager")
	catalog = root.get_node("CatalogManager")
	change_scene_to_file("res://Sceny/Test.tscn")
	await scene_changed
	game = current_scene
	game.set_process(false)
	var book = game.book
	var service = game.conditions
	book.add_bonus(2000)
	var desk = _place(0, 28)
	_check(game.calculate_comfort(desk) == 40, "Ciemno poza trzema kolumnami przy oknach")
	var neighbor = _place(0, 27)
	var diagonal = _place(0, 19)
	for item in [desk, neighbor, diagonal]:
		var person = manager.candidates[0]
		person.personality = WorkerData.Personality.FOCUS
		manager.hire_worker(person)
		game.selected_object = item
		game.assign_employee(person)
	game._process(0.01)
	_check(desk.dirt == 0.0 and service.report(game, desk).pcs == 0, "Dojście bez brudu i ciepła")
	for frame in 480:
		game.walks.advance(0.025)
	service.tick(game, 0.0)
	var r: Dictionary = service.report(game, desk)
	_check(r.noise == 5 and r.pcs == 3 and r.degrees == 24 and r.heat == 4, "Hałas z boku i ciepło po przekątnej")
	_check(desk.assigned_worker.komfort == 31, "Suma kar za ciemność, hałas i temperaturę")
	game.toggle_desk_break(neighbor)
	r = service.report(game, desk)
	_check(r.noise == 0 and r.heat == 0 and r.total == 40, "Na przerwie komputer nie grzeje")
	game._process(20.0)
	_check(neighbor.dirt == 0 and is_equal_approx(desk.dirt, 5.0), "Brud tylko za czas pracy")
	_check(service.report(game, desk).dirt == 1, "Próg kary za brud")
	book.projected_net()
	_check(is_equal_approx(desk.dirt, 5.0), "Prognoza nie brudzi")
	game.toggle_desk_break(neighbor)
	for frame in 480:
		game.walks.advance(0.025)
	var lamp = _place(4, 10)
	_check(service.report(game, desk).light == 0, "Lampa sięga dwa pola")
	game.move_furniture(lamp)
	lamp.global_position = game.anchor_position(game.grid.get_child(0))
	_check(service.report(game, desk).lamp, "Podgląd nie zmienia oświetlenia")
	game._place_placement([game.grid.get_child(0)])
	_check(service.report(game, desk).light == 10, "Przeniesienie lampy poza zasięg")
	var cooler := _place(5, 49)
	_check(service.report(game, desk).cooled and service.report(game, desk).degrees == 22, "Chłodzenie do trzech pól")
	game.move_furniture(cooler)
	cooler.global_position = game.anchor_position(game.grid.get_child(8))
	game._place_placement([game.grid.get_child(8)])
	_check(service.report(game, desk).heat == 4, "Cztery pola poza zasięgiem klimatyzacji")
	game.move_furniture(cooler)
	cooler.global_position = game.anchor_position(game.grid.get_child(49))
	game._place_placement([game.grid.get_child(49)])
	var window := _place(0, 58)
	_check(service.report(game, window).daylight and not service.report(game, window).lamp, "Okno wystarcza w trzeciej kolumnie")
	game.remove_furniture(window)
	_place(1, 21)
	_check(service.report(game, desk).crowd == 0, "Trzy meble bez kary")
	_place(1, 35)
	_check(service.report(game, desk).crowd == 3, "Tłok od czwartego mebla")
	var overlay = game.desk_overlay
	overlay._select(desk)
	overlay.conditions_tab.pressed.emit()
	_check(overlay.conditions.visible and overlay.factors.size() == 5, "Panel pięciu czynników")
	var balance: int = book.balance
	overlay.clean_button.pressed.emit()
	overlay.clean_button.pressed.emit()
	_check(desk.dirt == 0 and book.balance == balance - 20, "Jednorazowe sprzątanie bez podwójnej opłaty")
	var wages: int = manager.get_total_daily_salary()
	var accrued: float = book.accrued_wages
	desk.dirt = 50
	diagonal.dirt = 12
	game.workers.cleaning.hire.pressed.emit()
	_check(manager.cleaner_hired and manager.free_workers == 0 and manager.employees.size() == 3, "Sprzątaczka bez stanowiska")
	_check(manager.get_total_daily_salary() == wages + 60 and service.target == desk, "Pensja i priorytet brudnego biurka")
	game.toolbar.dialog.show()
	game._process(2.0)
	_check(desk.dirt == 50 and book.accrued_wages == accrued, "Pauza zatrzymuje brud, sprzątanie i wypłaty")
	game.toolbar.dialog.hide()
	for i in 100:
		game._process(0.1)
	_check(desk.dirt < 5.0 and desk.assigned_worker.work_seconds >= 29.99, "Sprzątanie bez przerywania pracy")
	_check(is_equal_approx(book.accrued_wages - accrued, (wages + 60) / 6.0), "Proporcjonalna pensja")
	var folder := OS.get_environment("TEMP")
	if folder.is_empty():
		folder = "user://"
	var file := folder.path_join("comfort_flow_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()])
	game.storage.path = file
	desk.dirt = 57.5
	_check(game.storage.save_office(game) == OK, "Zapis")
	game.workers.cleaning.hire.pressed.emit()
	_check(not manager.cleaner_hired and not service.cleaner, "Zwolnienie sprzątaczki")
	_check(game.storage.load_office(game) == OK, "Wczytanie")
	desk = game.placed_furniture[0]
	_check(desk.dirt == 57.5 and manager.cleaner_hired and service.target == desk, "Odtworzenie brudu i zatrudnienia")
	_check(service.report(game, desk).cooled and not service.report(game, desk).lamp, "Sprzęt po wczytaniu")
	var data: Dictionary = game.storage.snapshot(game)
	data.furniture[0].dirt = 101
	_check(game.storage._prepare(game, data).is_empty(), "Odrzucenie złego poziomu brudu")
	data.erase("cleaner")
	for entry in data.furniture:
		entry.erase("dirt")
	var output := FileAccess.open(file, FileAccess.WRITE)
	output.store_string(JSON.stringify(data))
	output.close()
	_check(game.storage.load_office(game) == OK and not manager.cleaner_hired and game.placed_furniture[0].dirt == 0.0, "Zapis sprzed aktualizacji")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	print("comfort_flow: %d / %d OK" % [checks - failures, checks])
	quit(1 if failures else 0)
