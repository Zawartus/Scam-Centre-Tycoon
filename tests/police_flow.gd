extends SceneTree
# godot --headless --script res://tests/police_flow.gd

var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)


func _finish_call(book, worker: WorkerData, fail: bool) -> void:
	# Wybierz deterministycznie wynik po bezpiecznej stronie progów 2% i 36%.
	var sample := RandomNumberGenerator.new()
	sample.seed = 1234
	while true:
		var state := sample.state
		var draw := sample.randf()
		if (draw < 0.01 if fail else draw > 0.5):
			book.rng.state = state
			break
	worker.job_seconds = book.cases.cloud.duration_seconds - 0.01
	worker.job_income = 20
	book.advance(0.02)


func _run() -> void:
	create_timer(12.0).timeout.connect(func(): quit(1))
	var workers = root.get_node("WorkerManager")
	var scams = root.get_node("ScamManager")
	var catalog = root.get_node("CatalogManager")
	change_scene_to_file("res://Sceny/Test.tscn")
	await scene_changed
	var game = current_scene
	game.set_process(false)
	var book = game.book
	_check(book.balance == 750, "Budżet początkowy")
	# W tym scenariuszu firma musi móc zapłacić dokładnie jedną łapówkę.
	book.add_bonus(100)
	var mail = game.toolbar.mail
	var folder := OS.get_environment("TEMP")
	if folder.is_empty():
		folder = "user://"
	var path := folder.path_join("police_flow_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()])
	game.storage.path = path
	var desk = game.create_furniture(catalog.furniture_list[0])
	desk.global_position = game.anchor_position(game.grid.get_child(20))
	game.object = desk
	game._place_placement([game.grid.get_child(20)])
	var worker: WorkerData = workers.candidates[0]
	workers.hire_worker(worker)
	game.selected_object = desk
	game.assign_employee(worker)
	for frame in 480:
		game.walks.advance(0.025)
	scams.unlocked[&"cloud"] = true
	scams.assign(worker, "cloud")
	worker.hapiness = 60.0
	worker.energy = 100.0
	worker.praca_pod_presja = 80
	var normal: float = book.mistake_chance(worker)
	worker.energy = 0
	_check(book.mistake_chance(worker) > normal, "Zmęczenie zwiększa ryzyko")
	worker.energy = 100
	var state: int = book.rng.state
	book.projected_net()
	_check(book.rng.state == state and book.heat == 0, "Prognoza nie losuje wpadek")
	_finish_call(book, worker, false)
	_check(worker.completed == 1 and worker.last_payout > 0 and book.heat == 0, "Sukces nie zwiększa paska")
	var cash: int = book.balance
	_finish_call(book, worker, true)
	_check(worker.mistakes == 1 and worker.last_payout == 0 and book.balance == cash, "Wpadka bez wypłaty")
	_check(roundi(worker.hapiness) == 45 and book.heat >= 8 and book.heat <= 16, "Morale i losowy wzrost zainteresowania")
	_check(game.storage.save_office(game) == OK, "Zapis przed wiadomością")
	book.heat = 99
	_finish_call(book, worker, true)
	_check(book.heat == 100 and mail.visible and book.balance == cash, "Mail bez automatycznego potrącenia")
	var elapsed: float = book.elapsed
	game._process(2.0)
	book.advance(65.0)
	_check(book.elapsed == elapsed and book.heat == 100, "Czas czeka na decyzję")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	game.toolbar._input(esc)
	_check(mail.visible and book.blocked(), "Esc nie pomija decyzji")
	mail.accept.pressed.emit()
	_check(not mail.visible and book.balance == cash - book.BRIBE and book.heat == book.HEAT_RESET, "Zapłata i wznowienie")
	_check(not book.pay_bribe() and book.fines == book.BRIBE, "Brak podwójnej zapłaty")
	book.heat = 99
	book.elapsed = 59.98
	_finish_call(book, worker, true)
	_check(book.heat == 100 and mail.visible and mail.accept.disabled and not book.pay_bribe(), "Brak środków i próg o północy")
	mail.decline.pressed.emit()
	_check(book.jailed and not mail.accept.disabled and not book.pay_bribe(), "Więzienie i dostępny poprzedni zapis")
	mail.accept.pressed.emit()
	_check(not book.blocked() and not mail.visible and book.balance == cash and workers.employees[0].mistakes == 1, "Wczytanie po wyroku")
	book.heat = 99
	var panel = game.toolbar.cases
	scams.unlocked.clear()
	panel.open()
	panel._select(book.cases.cloud)
	panel._choose(0)
	panel.encounter.advance()
	panel._choose(2)
	_check(mail.visible and not mail.accept.disabled, "Zgłoszenie gracza też otwiera wiadomość")
	mail.decline.pressed.emit()
	mail.decline.pressed.emit()
	await scene_changed
	_check(scams.economy.heat == 0 and not scams.economy.blocked() and scams.economy.balance == scams.economy.START, "Nowa gra resetuje finanse")
	_check(workers.employees.is_empty() and workers.candidates.size() == 3 and current_scene.placed_furniture.is_empty(), "Nowa gra resetuje zespół i biuro")
	_check(FileAccess.file_exists(path), "Nowa gra nie nadpisuje zapisu")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("police_flow: %d / %d OK" % [checks - failures, checks])
	quit(1 if failures else 0)
