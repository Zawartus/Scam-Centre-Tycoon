extends SceneTree
# godot --headless --script res://tests/story_flow.gd
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(label)


func _run() -> void:
	create_timer(15.0).timeout.connect(func(): quit(1))
	change_scene_to_file("res://Sceny/start.tscn")
	await scene_changed
	var game = current_scene
	game.set_process(false)
	var menu = game.console
	var hud = game.toolbar.hud
	var book = game.book
	var run = book.campaign
	var story = run.story
	var scams = root.get_node("ScamManager")
	var path := "user://story_test_%d.json" % OS.get_process_id()
	game.storage.path = path
	_check(menu.at_start and menu.visible,"Menu przed startem")
	menu._choose(false)
	menu._begin(menu.content.find_children("*","LineEdit",true,false),false)
	_check(not run.freeplay and not menu.visible,"Start kampanii")
	book.day = 4
	book.elapsed = 111.375
	_check(hud.calendar()=="11 lipca 2008" and hud.minute()==891,"Data i godzina z konceptu")
	book.day = 25
	_check(hud.calendar()=="1 sierpnia 2008","Zmiana miesiąca")
	book.day = 1
	book.elapsed = 0.0
	for i in book.cases:
		_check(story.TYPES.has(String(i)) and story.TYPES[String(i)] in range(5),"Powiązanie akt "+str(i))
	hud._press(0)
	_check(game.catalog.visible,"Młotek")
	hud._press(0)
	hud._press(3)
	_check(game.workers.visible,"Zespół")
	hud._press(3)
	hud._press(4)
	_check(game.toolbar.company_panel.visible,"Firma")
	game.toolbar.company_panel.hide()
	hud._press(5)
	_check(game.toolbar.talents.visible,"Talenty")
	game.toolbar.talents.hide()
	hud._press(7)
	_check(game.toolbar.finance.visible,"Finanse")
	game.toolbar.finance.hide()
	hud._press(1)
	_check(menu.visible and menu.section=="mail","Koperta")
	menu.hide()
	hud._press(2)
	var panel = game.toolbar.cases
	_check(panel.visible,"Lista rozmów")
	panel._select(book.cases.cloud)
	var call = panel.encounter
	for answer in [1,0,2]:
		call.choose(answer)
		call.advance()
	_check(panel.section=="result" and story.losses[0]==book.balance-book.START and story.pending()==1,"Pierwsza rozmowa i straty")
	_check(scams.unlocked.has(&"cloud"),"Odblokowanie powiązanego zeznania")
	panel.file_requested.emit(0)
	_check(menu.visible and menu.section=="file","Zeznanie z wyniku")
	var balance: int = book.balance
	menu._answer(0)
	_check(story.pending()==0 and not story.answer(0,1) and book.balance==balance,"Brak podwójnej decyzji i wypłaty")
	menu.hide()
	var before: Dictionary = run.snapshot()
	before.erase("story")
	_check(run.valid(before),"Wcześniejszy format")
	run.restore(before)
	_check(story.total()==0 and story.chaos==0 and story.pending()==0,"Migracja bez dopisywania historii")
	for id in ["cloud","monday","echo","moon","air"]:
		story.record(id,500,2)
	story.record("mars",700,4)
	_check(story.total()==3200 and story.chief_case()==4 and story.pending()==5,"Główny świadek według strat")
	for i in 5:
		menu.open_file(i)
		menu._answer(i%2)
		_check(story.answers[i]==i%2,"Odpowiedź %d" % i)
	menu.hide()
	var malformed: Dictionary = game.storage.snapshot(game)
	malformed.campaign.story.losses[0]=-8
	_check(game.storage._prepare(game,malformed).is_empty(),"Niepoprawne straty")
	var points: int = run.score(book)
	book.heat = 30
	run.reduce(book,15)
	_check(points==run.score(book) and story.chaos==14,"Obniżenie zainteresowania nie usuwa chaosu")
	_check(game.storage.save_office(game)==OK,"Zapis historii")
	story.restore({})
	_check(game.storage.load_office(game)==OK and story.chaos==14 and story.total()==3200 and story.pending()==0,"Wczytanie akt")
	_check(story.verdict(46999)!=story.verdict(47000) and story.verdict(69999)!=story.verdict(70000),"Trzy warianty wyroku")
	book.grant_xp(40000)
	for id in book.cases:
		scams.unlocked[id]=true
	menu._process(0.1)
	_check(menu.section=="won" and menu.visible and not menu.verdict_shown,"Rozprawa")
	menu._verdict()
	_check(menu.verdict_shown and not run.freeplay,"Wyrok przed kontynuacją")
	menu._freeplay()
	menu._process(0.1)
	_check(run.freeplay and not menu.visible and not run.ending,"Kontynuacja po wyroku")
	menu._choose(true)
	menu._begin(menu.content.find_children("*","LineEdit",true,false),false)
	await scene_changed
	_check(current_scene.book.campaign.freeplay and current_scene.book.campaign.story.total()==0,"Osobny start freeplay")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("story_flow: %d / %d OK" % [checks-failures,checks])
	quit(1 if failures else 0)
