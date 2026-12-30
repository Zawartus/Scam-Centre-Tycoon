extends SceneTree
# godot --headless --script res://tests/release_flow.gd
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(label)


func _pad(button: JoyButton) -> void:
	for press in [true,false]:
		var key := InputEventJoypadButton.new()
		key.button_index = button
		key.pressed = press
		root.push_input(key,true)


func _run() -> void:
	create_timer(16.0).timeout.connect(func(): quit(1))
	change_scene_to_file("res://Sceny/start.tscn")
	await scene_changed
	var game = current_scene
	var staff = root.get_node("WorkerManager")
	var m = game.console
	var book = game.book
	var run = book.campaign
	var path := "user://release_test_%d.json" % OS.get_process_id()
	game.storage.path = path
	await process_frame
	await process_frame
	_check(m.visible and m.section=="start" and book.elapsed==0,"Start z zatrzymanym zegarem")
	m.open("settings")
	m.prefs.change("language",1)
	_check(m.tr("Nowa gra")=="New game" and m.tr("Haker")=="Hacker","Angielski")
	m.prefs.change("language",0)
	_check(m.tr("Nowa gra")=="Nowa gra","Powrót do polskiego")
	m._back()
	await process_frame
	await process_frame
	var start = m.content.get_child(0).get_child(1).get_child(1)
	m.controls.pointer = start.get_global_rect().get_center()
	_pad(JOY_BUTTON_A)
	_check(m.section=="new","Pad wybiera Nową grę")
	if m.section!="new":
		m.open("new")
	var fields = m.content.find_children("*","LineEdit",true,false)
	m.controls._type_name(fields[0])
	m.controls.draft.clear()
	m.controls._space()
	m.controls._erase()
	m.controls.draft.text = "Test & Co"
	_pad(JOY_BUTTON_START)
	_check(fields[0].text=="Test & Co" and not is_instance_valid(m.controls.keyboard),"Nazwa padem")
	fields[1].text = "Avery"
	m._begin(fields,true)
	_check(book.company.title=="Test & Co" and book.company.owner=="Avery" and run.tutorial,"Nazwy")
	_pad(JOY_BUTTON_START)
	game._process(0.5)
	_check(m.visible and m.section=="pause" and book.elapsed==0,"Pauza padem")
	_pad(JOY_BUTTON_B)
	_check(not m.visible,"Powrót padem")
	book.add_bonus(16000)
	var data: Dictionary = game.storage.snapshot(game)
	data.erase("campaign")
	_check(not game.storage._prepare(game,data).is_empty(),"Starszy zapis bez poczty")
	book.advance(book.DAY_SECONDS)
	_check(book.heat==4 and run.inbox.size()==1,"Pierwsza poczta")
	for i in 31:
		run.deliver()
	run.deliver()
	_check(run.inbox.size()==32 and run.valid(run.snapshot()),"Talia bez powtórzeń")
	var bad = run.snapshot()
	bad.deck.append(bad.inbox[0])
	_check(not run.valid(bad),"Walidacja talii")
	m.open("mail")
	m.open_risk()
	_check(m.section=="risk","Panel wpływów")
	m.hide()
	book.heat = 68
	_check(run.pay(book,0) and book.heat==56 and not run.pay(book,0),"Darowizna raz dziennie")
	_check(run.pay(book,1) and not run.pay(book,1),"Pralnia")
	var cash: int = book.balance
	run.tick(book,30)
	_check(book.heat==53 and book.balance==cash-25,"Cykl pralni")
	_check(run.pay(book,2) and book.heat==13,"Policja")
	_check(run.pay(book,3) and book.heat==5 and run.tax_days==3,"Skarbówka")
	run.daily(book)
	_check(book.heat==5 and run.tax_days==2,"Wstrzymanie wzrostu")
	cash = book.balance
	_check(run.reply(book,1,0) and book.balance==cash+380 and book.heat==13 and not run.reply(book,1,1),"Jednorazowa decyzja")
	_check(game.storage.save_office(game)==OK,"Zapis e-maili")
	run.inbox.clear()
	run.laundry = false
	_check(game.storage.load_office(game)==OK and run.laundry and run.inbox.size()==31 and 1 not in run.inbox and run.resolved==1,"Wczytanie decyzji")
	m._award()
	_check(3 in m.prefs.badges,"Odznaka za darowiznę")
	m.prefs.record(book)
	m.prefs.record(book)
	_check(m.prefs.scores.filter(func(row): return row[0]==run.run_id).size()==1,"Ranking bez duplikatów")
	var worker = staff.candidates[0]
	staff.workplace_capacity = 1
	staff.hire_worker(worker)
	worker.hapiness = 10
	worker.report_bias = 100
	var heat: int = book.heat
	# Both decisions on every letter must apply the advertised effects exactly once.
	var initial: Dictionary = run.snapshot()
	var funds: int = book.balance
	var mood: float = worker.hapiness
	var bonuses: int = book.bonuses
	var purchases: int = book.purchases
	for id in run.LETTERS.size():
		var letter = run.LETTERS[id]
		for choice in 2:
			var slot: int = 2+4*choice
			run.inbox = [id]
			book.heat = 30
			book.balance = funds
			worker.hapiness = 50
			var applied: bool = run.reply(book,id,choice)
			_check(applied and run.inbox.is_empty() and book.balance == funds+letter[slot+1]
				and book.heat == 30+letter[slot+2] and worker.hapiness == 50+letter[slot+3]
				and not run.reply(book,id,1-choice),"Mail %d, decyzja %d" % [id,choice])
	run.restore(initial)
	book.balance = funds
	book.heat = heat
	book.bonuses = bonuses
	book.purchases = purchases
	worker.hapiness = mood
	run.daily(book)
	_check(run.reports==1 and book.heat==heat+7,"Morale i zgłoszenie")
	staff.fire_worker(worker)
	_check(m.visible and m.section=="departure" and is_instance_valid(m.cinematic),"Scenka zwolnienia")
	await process_frame
	m._back()
	_check(not m.visible,"Pominięcie scenki")
	for i in 3:
		book.balance = -10000
		book.advance(book.DAY_SECONDS)
		m._process(0.0)
		_check(m.visible==(i==2),"Trzeci dzień długu %d" % i)
	_check(m.section=="gang" and run.ending=="gang","Zakończenie z gangiem")
	m._load()
	_check(not m.visible and run.ending.is_empty() and run.debt_days==0,"Powrót do zapisu")
	book.heat = 99
	_check(run.reply(book,0,1) and book.blocked() and game.toolbar.mail.visible,"Ultimatum po mailu")
	book.pay_bribe()
	m._restart("Blue Moon","Sky",false)
	await scene_changed
	_check(current_scene.book.company.title=="Blue Moon" and current_scene.book.company.owner=="Sky" and not current_scene.console.visible,"Nowa firma po restarcie")
	_check(current_scene.book.day==1 and current_scene.book.campaign.inbox.is_empty() and current_scene.book.heat==0,"Reset dnia, poczty i policji")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("release_flow: %d / %d OK" % [checks-failures,checks])
	quit(1 if failures else 0)
