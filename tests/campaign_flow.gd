extends SceneTree
# godot --headless --script res://tests/campaign_flow.gd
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
	var company = book.company
	var hub = game.toolbar.company_panel
	var scams = root.get_node("ScamManager")
	_check(catalog.furniture_list.size() == 44 and book.cases.size() == 15,"Katalog kampanii")
	_check(book.DAY_SECONDS == 180.0 and book.talents.available() == 1,"Start")
	var old: Dictionary = game.storage.snapshot(game)
	old.version = 8
	old.erase("company")
	old.economy.elapsed = 45
	old.economy.talents.ranks[0] = 2
	_check(not game.storage._prepare(game,old).is_empty() and old.economy.elapsed == 135, "Migracja dnia i talentów")
	company.borrow(book)
	_check(company.loan == 2200 and book.balance == 2750,"Pożyczka")
	book.add_bonus(400000)
	var desk = _place(0,18)
	var w = manager.candidates[0]
	manager.hire_worker(w)
	game.selected_object = desk
	game.assign_employee(w)
	_place(4,4)
	_place(5,12)
	_place(8,19)
	_place(10,25)
	_place(13,10)
	_place(22,9)
	_place(25,11)
	_place(27,5)
	_place(31,13)
	_check(company.has("train") and company.has("storage") and company.has("boss"),"Funkcje wyposażenia")
	var plant = _place(1,34)
	game.remove_furniture(plant,true)
	var before: int = book.balance
	_place(1,35)
	_check(book.balance == before and company.warehouse.is_empty(),"Magazyn")
	book.grant_xp(30000)
	for i in 4:
		game.life.relocate(game)
		_check(game.grid.columns == 10 + 2*i and desk.assigned_worker == w and desk.occupied_cells[0].full,"Przeprowadzka %d" % i)
	_check(book.bribe() > 500 and book.office_level() == 25, "Skalowanie")
	var base_risk: float = book.mistake_chance(w)
	w.job = "Kierownik"
	game.life.rebuild(game)
	_check(w.supervised and book.mistake_chance(w) < base_risk, "Nadzór obniża ryzyko w dziale")
	var panel = game.toolbar.cases
	panel.open()
	for i in 3:
		panel._turn(1)
	_check(panel.list_page == 3, "Czwarta strona")
	panel.hide()
	for def in book.cases.values():
		var enc = scams.start_encounter(def)
		enc.start()
		for j in def.steps.size():
			var best := 0
			for k in 3:
				if enc.current_step.choices[k].suspicion_delta < enc.current_step.choices[best].suspicion_delta:
					best = k
			enc.choose(best)
			enc.advance()
		_check(scams.is_unlocked(def),def.display_name)
	await process_frame
	await process_frame
	_check(game.console.visible and game.console.section == "won","Wygrana po odblokowaniu rozmów")
	game.console._freeplay()
	_check(book.campaign.freeplay and not game.console.visible,"Kontynuacja po wygranej")
	w.praca_pod_presja = 20
	_check(not scams.assign(w,"planet"),"Próg umiejętności")
	w.praca_pod_presja = 100
	w.sila_perswazji = 100
	_check(scams.assign(w,"planet"),"Przydział")
	var fork = ScamEncounter.new(book.cases.planet)
	fork.start()
	for i in 3:
		if fork.current_step.choices[i].suspicion_delta == 15:
			fork.choose(i)
			fork.advance()
			break
	_check(fork.current_step != book.cases.planet.steps[1],"Alternatywna scena")
	game.toolbar._company()
	for i in 7:
		hub._show_tab(i)
		await process_frame
		_check(hub.page.get_child_count() > 0,"Panel %d" % i)
	hub._show_tab(2)
	hub._act("division")
	hub._act("train")
	_check(w.division == 1 and company.training == 1,"Kurs i dział")
	hub._group(1,true)
	w.hunger = 85
	hub.hide()
	for i in 100:
		game._process(0.1)
	_check(w.on_break and w.hunger < 65 and w.work_seconds == 0,"Dojście i posiłek")
	hub._group(1,false)
	var path := "user://campaign_%d.json" % OS.get_process_id()
	game.storage.path = path
	_check(game.storage.save_office(game) == OK,"Zapis")
	company.site = 0
	game.life.resize(game,8)
	_check(game.storage.load_office(game) == OK and game.grid.columns == 16 and manager.employees[0].division == 1,"Wczytanie dużego biura")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var bad: Dictionary = game.storage.snapshot(game)
	bad.company.site = 91
	_check(game.storage._prepare(game,bad).is_empty(),"Niepoprawna siedziba")
	company.claim(book,6)
	var after: int = book.balance
	company.claim(book,6)
	_check(after == book.balance and company.claims & 64 != 0,"Nagroda tylko raz")
	book.elapsed = 179.5
	book.advance(0.6)
	_check(book.day == 2 and company.loan == 1980,"Rozliczenie")
	print("campaign_flow: %d / %d OK" % [checks-failures,checks])
	quit(1 if failures else 0)
