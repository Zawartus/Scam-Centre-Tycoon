extends ColorRect

const UI = preload("res://Skrypty/ui_style.gd")
const Portrait = preload("res://Skrypty/Workers/portrait.gd")
const Profile = preload("res://Skrypty/game_profile.gd")
const Departure = preload("res://Skrypty/departure.gd")
const BADGES := ["Pierwszy telefon","Trzy biurka","Zgrany zespół","Pierwsza darowizna","Sto udanych rozmów","Pełna skrzynka","Własny biurowiec","Mistrz rozmów","Ostatnia rozmowa"]
const STEPS := [
	"Kup biurko. B → Biurka → Wybierz. Kliknij pole dwa razy.",
	"Zatrudnij pracownika. V → Kandydaci → Zatrudnij.",
	"W Budowie kliknij biurko prawym przyciskiem i wybierz pracownika.",
	"Otwórz C i wygraj rozmowę. Pilnuj podejrzliwości klienta.",
	"W C wybierz Zarządzaj i przypisz osobę. Kolejne rozmowy wykona sama.",
	"Kliknij biurko, daj przerwę i wznów pracę. W G znajdziesz misje, a w M pocztę."
]
var game
var book
var run
var prefs := Profile.new()
var card := Panel.new()
var content := VBoxContainer.new()
var tip := Button.new()
var section := ""
var at_start := false
var focus_mail := -1
var case_index := 0
var sandbox_choice := false
var verdict_shown := false
var guide_next := 0.0
var caption := ""
var cinematic
var controls := preload("res://Skrypty/controller.gd").new()


func setup(scene) -> void:
	game = scene
	book = scene.book
	run = book.campaign
	at_start = game.start_menu and not get_tree().has_meta("resume_new")
	get_tree().remove_meta("resume_new")
	color = Color("070f1dd9")
	mouse_force_pass_scroll_events = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game.get_node("HUD").add_child(prefs)
	prefs.setup()
	_refresh_language()
	add_child(card)
	UI.panel(card)
	card.size = Vector2(854,558)
	card.add_child(content)
	content.position = Vector2(30,22)
	content.size = Vector2(794,514)
	content.add_theme_constant_override("separation",10)
	resized.connect(_center)
	game.get_node("HUD").add_child(tip)
	tip.position = Vector2(14,122)
	tip.hide()
	UI.button(tip,UI.PANEL,UI.GOLD,14)
	tip.pressed.connect(func(): open("guide"))
	game.get_node("HUD").add_child(controls)
	controls.setup(game)
	WorkerManager.dismissed.connect(_dismissed)
	book.day_closed.connect(_day)
	book.changed.connect(_police)
	if at_start:
		open("start")
	else:
		hide()


func _center() -> void:
	var scale_factor := minf(1.0,minf(size.x/878.0,size.y/580.0))
	card.scale = Vector2.ONE * scale_factor
	card.position = (size-card.size*scale_factor)*0.5


func _day(number: int, _net: int, _pay: int) -> void:
	prefs.record(book)
	if run.debt_days and not book.blocked():
		game.toolbar.notify_player(_debt_warning(),UI.GOLD)
	elif not book.blocked():
		game.toolbar.notify_player(tr("Dzień %d    •    Nowa poczta [M]    •    Policja %d/100") % [number,book.heat],UI.GOLD)


func _debt_warning() -> String:
	return tr("Gang    •    Dni na minusie %d/3    •    Wyjdź na zero przed trzecim rozliczeniem!") % run.debt_days


func _police() -> void:
	if book.blocked():
		if book.jailed:
			prefs.record(book)
		if visible:
			hide()


func _process(delta: float) -> void:
	tip.visible = false
	if not game or visible or book.blocked() or game.furniture_menu.visible or game.toolbar.dialog.visible:
		return
	run.check_result(book)
	if run.ending:
		if game.toolbar.cases.visible and game.toolbar.cases.section == "result" and run.ending == "won":
			return
		_award()
		prefs.record(book)
		verdict_shown = false
		open(run.ending)
		return
	guide_next -= delta
	if guide_next <= 0.0:
		guide_next = 1.0
		_award()
		if run.tutorial:
			tip.text = tr(STEPS[_step()]) + "   ?"
			tip.custom_minimum_size = Vector2(0,36)
			tip.reset_size()
	tip.visible = run.tutorial and game.office_visible() and not game.desk_overlay.card.visible and not game.toolbar.notice.visible


func _step() -> int:
	if not WorkerManager.workplace_capacity:
		return 0
	if WorkerManager.employees.is_empty():
		return 1
	if game.assigned_workers.is_empty():
		return 2
	if ScamManager.unlocked.is_empty():
		return 3
	if not game.assigned_workers.any(func(w): return not w.scam_id.is_empty()):
		return 4
	return 5


func _award() -> void:
	var unlocked := [run.calls > 0, WorkerManager.workplace_capacity >= 3, book.company.comfort_time >= 60,
		run.donations > 0, run.calls >= 100, run.resolved >= 12, book.company.site >= 3,
		ScamManager.unlocked.size() == book.cases.size(), run.ending == "won"]
	for i in unlocked.size():
		if unlocked[i] and not run.earned.has(i):
			run.earned.append(i)
			prefs.unlock(i)
			game.toolbar.notify_player("Osiągnięcie    •    " + tr(BADGES[i]),UI.GOLD)


func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_back()


func _back() -> void:
	if section in ["risk","files"]:
		open("mail")
	elif section == "file":
		if run.ending:
			hide()
		else:
			open("files")
	elif section == "departure":
		_finish_departure()
	elif section in ["gang","won","start"]:
		return
	elif section in ["pause","mail","guide"] and not at_start:
		hide()
	elif section == "new" and not at_start:
		open(run.ending if run.ending else "pause")
	else:
		open("start" if at_start else "pause")


func _button(parent, title: String, width: int, cb: Callable, primary := false, height := 39) -> Button:
	var b := UI.action(parent,title,width,height)
	UI.button(b,UI.MINT if primary else UI.TILE,UI.DEEP if primary else UI.TEXT,15)
	b.pressed.connect(cb)
	b.pressed.connect(prefs.click)
	return b


func _title(text: String, close := true) -> void:
	var row := UI.row(content)
	UI.label(row,text,24,UI.TEXT,true)
	UI.spacer(row)
	if close:
		_button(row,"Wróć   Esc",118,_back)
	var line := ColorRect.new()
	line.color = UI.EDGE
	line.custom_minimum_size.y = 2
	content.add_child(line)


func _copy(text: String, ink := UI.MUTED, px := 15) -> Label:
	var label := UI.label(content,text,px,ink)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _space() -> void:
	var space := Control.new()
	space.size_flags_vertical = SIZE_EXPAND_FILL
	content.add_child(space)


func _row(text: String) -> HBoxContainer:
	var row := UI.row(content,12)
	UI.label(row,text,16,UI.TEXT,true)
	UI.spacer(row)
	return row


func open(mode: String) -> void:
	if book.blocked() or (run.ending and mode not in [run.ending,"new"] and not (run.ending=="won" and mode in ["file","files"])):
		return
	if game.toolbar.cases.visible and game.toolbar.cases.section == "encounter" and mode in ["pause","mail"]:
		return
	if game.furniture_menu.visible or game.toolbar.dialog.visible:
		return
	game.toolbar.notice.hide()
	if mode in ["gang","won","mail","pause","files","file"]:
		game.toolbar.company_panel.hide()
		game.toolbar.cases.hide()
		game.toolbar.talents.hide()
		game.toolbar.finance.hide()
		game._set_views(false,false)
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	section = mode
	card.show()
	show()
	_center()
	match mode:
		"quit_confirm":
			_title("Wyjść z gry?")
			_copy("Niezapisany postęp zostanie utracony.",UI.GOLD)
			_button(content,"Wyjdź",260,get_tree().quit)
		"start","pause": _home()
		"new": _create()
		"guide": _guide()
		"settings": _settings()
		"mail": _mail()
		"files": _files()
		"file": _file()
		"stats": _stats()
		"rank": _rank()
		"gang","won": _end()


func _home() -> void:
	var row := UI.row(content,34)
	row.custom_minimum_size.y = 506
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 363
	left.add_theme_constant_override("separation",10)
	row.add_child(left)
	UI.label(left,"SCAM CENTRE",35,UI.TEXT,true)
	UI.label(left,"TYCOON",45,UI.GOLD,true)
	var art := Control.new()
	art.custom_minimum_size = Vector2(346,225)
	left.add_child(art)
	art.draw.connect(_illustrate.bind(art))
	UI.label(left,"Nowa zmiana" if at_start else book.company.title,20,UI.MINT,true)
	UI.label(left,"15 rozmów. Pięć historii. Jeden wyrok." if not run.freeplay else "Freeplay",14,UI.MUTED)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation",10)
	right.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(right)
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	UI.spacer(right)
	if at_start:
		_button(right,"Kampania",200,_choose.bind(false),true,48)
		_button(right,"Freeplay",200,_choose.bind(true))
	else:
		_button(right,"Wróć do biura",200,hide,true,48)
		_button(right,"Poczta i wpływy    M",200,open.bind("mail"))
		_button(right,"Zapisz grę",200,_save)
	_button(right,"Wczytaj grę",200,_load).disabled = not game.storage.exists()
	var duo := UI.row(right)
	_button(duo,"Samouczek",184,open.bind("guide"))
	_button(duo,"Ustawienia",184,open.bind("settings"))
	_button(right,"Statystyki i osiągnięcia",200,open.bind("stats"))
	_button(right,"Ranking lokalny",200,open.bind("rank"))
	if not at_start:
		_button(right,"Nowa gra",200,_choose.bind(false))
	_button(right,"Wyjdź z gry",200,open.bind("quit_confirm"))
	UI.spacer(right)
	if caption:
		UI.label(right,caption,14,UI.GOLD)
		caption = ""


func _illustrate(art: Control) -> void:
	var i := 0
	for kind in [0,2,1,25,11,16]:
		var p := Vector2(70+(i%3)*106,65+floori(i/3.0)*105)
		art.draw_colored_polygon(PackedVector2Array([p+Vector2(-51,16),p+Vector2(0,-8),p+Vector2(51,16),p+Vector2(0,41)]),UI.TILE)
		var tex: Texture2D = CatalogManager.furniture_list[kind].icon
		var scaled := tex.get_size() * minf(87.0/tex.get_width(),85.0/tex.get_height())
		art.texture_filter = TEXTURE_FILTER_NEAREST
		art.draw_texture_rect(tex,Rect2(p+Vector2(-scaled.x/2,24-scaled.y),scaled),false)
		i += 1


func _save() -> void:
	hide()
	game.toolbar.request_save()


func _load() -> void:
	if not at_start and not run.ending:
		hide()
		game.toolbar.request_load()
		return
	if game.storage.load_office(game) == OK:
		at_start = false
		hide()
	else:
		caption = "Nie udało się wczytać zapisu."
		open("start" if at_start else run.ending)


func _choose(free: bool) -> void:
	sandbox_choice = free
	open("new")


func _create() -> void:
	_title("Freeplay" if sandbox_choice else "Kampania")
	_copy("Podaj nazwę firmy i imię szefa. Wygląd zmienisz w zakładce Firma → Właściciel.")
	var fields := []
	for pair in [["Nazwa firmy",book.company.title],["Imię szefa",book.company.owner]]:
		var field := LineEdit.new()
		field.text = pair[1]
		field.max_length = 24
		field.custom_minimum_size = Vector2(420,44)
		_row(pair[0]).add_child(field)
		fields.append(field)
	_copy("Buduj firmę bez finału fabularnego. Ryzyko więzienia i długi nadal obowiązują." if sandbox_choice else "Lipiec 2008. Otwierasz biuro. Sprzedajesz chmury i zaginione poniedziałki. Pieniądze wpływają naprawdę. Kto je traci? Otwieraj żółte wykrzykniki i czytaj zeznania w poczcie.",UI.GOLD,16)
	if not at_start:
		_copy("Nowa gra zastąpi niezapisany postęp.",UI.GOLD)
	_space()
	_button(content,"Rozpocznij z samouczkiem",320,_begin.bind(fields,true),true,50)
	_button(content,"Rozpocznij bez podpowiedzi",320,_begin.bind(fields,false))


func _begin(fields: Array, guide: bool) -> void:
	var title: String = fields[0].text.strip_edges()
	var owner: String = fields[1].text.strip_edges()
	if not title or not owner:
		var hint: Label = content.get_child(2)
		hint.text = "Nazwa firmy i imię szefa nie mogą być puste."
		hint.add_theme_color_override("font_color",UI.GOLD)
		return
	if not at_start:
		_restart(title,owner,guide)
		return
	book.company.title = title
	book.company.owner = owner
	run.tutorial = guide
	run.freeplay = sandbox_choice
	at_start = false
	hide()


func _restart(title: String, owner: String, guide: bool) -> void:
	var ledger = preload("res://Skrypty/economy.gd").new()
	ledger.company.title = title
	ledger.company.owner = owner
	ledger.campaign.tutorial = guide
	ledger.campaign.freeplay = sandbox_choice
	var tree := get_tree()
	tree.set_meta("resume_new",true)
	if tree.reload_current_scene() == OK:
		ScamManager.economy = ledger
		ScamManager.unlocked.clear()
		WorkerManager.reset_team()
		CatalogManager.selected_furniture = null
	else:
		tree.remove_meta("resume_new")
		_copy("Nie udało się ponownie uruchomić sceny.",UI.GOLD)


func _guide() -> void:
	_title("Samouczek")
	for i in STEPS.size():
		var ink := UI.MINT if i == _step() else UI.TEXT
		_copy("%d.   %s" % [i+1,tr(STEPS[i])],ink,16)
	_copy("Kliknij żółty wykrzyknik nad biurkiem lub otwórz M → Akta. Kliknięcie salda otwiera finanse, a daty przywraca widok biura.",UI.MINT,14)
	_copy("Morale poniżej 40 zwiększa ryzyko zgłoszeń. Trzy dni na minusie kończą grę. Załatw sprawy w poczcie przed końcem dnia.",UI.GOLD)
	_copy("Pad • lewy drążek steruje kursorem, A wybiera, X otwiera menu obiektu, B cofa, Y obraca. Prawy drążek przewija. Start otwiera menu.")
	_space()
	if not at_start:
		_button(content,"Wyłącz podpowiedzi" if run.tutorial else "Włącz podpowiedzi",240,_toggle_tutorial,true)


func _toggle_tutorial() -> void:
	run.tutorial = not run.tutorial
	guide_next = 0.0
	hide()


func _settings() -> void:
	_title("Ustawienia")
	for key in ["master","office","effects"]:
		var title: String = {"master":"Głośność ogólna","office":"Odgłosy biura","effects":"Efekty"}[key]
		var line := _row(title)
		line.custom_minimum_size.y = 36
		var slider := HSlider.new()
		slider.custom_minimum_size.x = 385
		slider.value = prefs.options[key]
		line.add_child(slider)
		var level := UI.label(line,"%d%%" % slider.value,14,UI.MINT)
		level.custom_minimum_size.x = 50
		slider.value_changed.connect(func(v):
			level.text = "%d%%" % v
			prefs.change(key,int(v)))
		_slider_sound(slider)
	var names := ["Okno","Pełny ekran","Pełny ekran na wyłączność"]
	_button(_row("Obraz"),names[prefs.options.screen],325,_option.bind("screen",3))
	_button(_row("V-Sync"),["Wyłączony","Włączony","Adaptacyjny","Mailbox"][prefs.options.sync],325,_option.bind("sync",4))
	_button(_row("Limit FPS"),["Bez limitu","60","90","120","144","165","240"][prefs.options.cap],325,_option.bind("cap",7))
	_button(_row("Język / Language"),["Polski","English"][prefs.options.language],325,_option.bind("language",2),true)
	_copy("G-SYNC • W panelu sterowania NVIDIA włącz G-SYNC dla wybranego monitora i trybu okna. Gra korzysta z ustawień sterownika.",UI.GOLD,14)


func _slider_sound(slider: HSlider) -> void:
	slider.drag_ended.connect(func(_changed): prefs.click())


func _option(key: String, count: int) -> void:
	prefs.change(key,(int(prefs.options[key])+1)%count)
	_refresh_language()
	open("settings")


func _refresh_language() -> void:
	game.toolbar.refresh()
	game.workers.refresh_lists()
	game.catalog.refresh_catalog()
	guide_next = 0.0


func _mail() -> void:
	_title("Poczta i wpływy")
	var row := _row(tr("Policja   %d/100    •    %d zł") % [book.heat,book.balance])
	_button(row,tr("Akta  ·  %d") % run.story.pending(),108,open.bind("files"))
	_button(row,"Wpływy",118,open_risk)
	_button(row,"Historia",134,_history)
	_copy(tr("Dzień %d   •   Podejrzenia +%d   •   Niezadowoleni %d   •   Zgłoszenia %d") % run.report if run.report else "Pierwsza wiadomość przyjdzie na koniec dnia.")
	if run.debt_days:
		_copy(_debt_warning(),UI.GOLD)
	if run.inbox.is_empty():
		_copy("Nowe zeznania czekają w aktach." if run.story.pending() else "Wszystkie sprawy załatwione.",UI.MINT,18)
		return
	if focus_mail not in run.inbox:
		focus_mail = run.inbox[0]
	var letter: Array = run.LETTERS[focus_mail]
	row = _row("%s    •    %d / %d" % [tr(letter[0]),run.inbox.find(focus_mail)+1,run.inbox.size()])
	_button(row,"‹",56,_next_mail.bind(-1))
	_button(row,"›",56,_next_mail.bind(1))
	_copy(letter[1],UI.TEXT,19)
	_space()
	for choice in 2:
		var slot := 2+4*choice
		var effect := "%+d zł      •      %s %+d      •      %s %+d" % [letter[slot+1],tr("Policja"),letter[slot+2],tr("Morale"),letter[slot+3]]
		var line := _row(effect)
		_button(line,letter[slot],324,_reply.bind(focus_mail,choice),choice == 0,48).disabled = letter[slot+1] < 0 and book.balance < -letter[slot+1]
	if not game.assigned_workers.is_empty():
		_copy("Po odpowiedzi szef odwiedzi jednego z pracowników.",UI.MUTED,14)


func _history() -> void:
	hide()
	game.toolbar._company()
	game.toolbar.company_panel._show_tab(6)


func _next_mail(direction: int) -> void:
	focus_mail = run.inbox[posmod(run.inbox.find(focus_mail)+direction,run.inbox.size())]
	open("mail")


func _reply(id: int, choice: int) -> void:
	if not run.reply(book,id,choice):
		return
	var team: Array = game.assigned_workers
	if not team.is_empty():
		book.company.talking_to = team[id%team.size()].employee_id
		book.company.cooldown = maxf(book.company.cooldown,9.0)
	if not book.blocked():
		open("mail")


func open_risk() -> void:
	open("risk")
	_title(tr("Wpływy    •    %d / 100") % book.heat)
	_copy("Codziennie +4. Każda osoba z morale poniżej 40 dodaje 2 pkt (do 10), a zgłoszenie kolejne 5. Przy 100 przychodzi ultimatum.",UI.GOLD)
	var descriptions := ["−12 pkt raz dziennie","−3 pkt za 25 zł co 30 s przy dodatnim pasku","−40 pkt od razu","−8 pkt i trzy dni bez bazowego wzrostu"]
	for i in 4:
		var row := _row(run.ACTIONS[i])
		UI.label(row,descriptions[i],14,UI.MUTED)
		var caption_text := "%d zł" % run.price(book,i)
		if i == 1 and run.laundry:
			caption_text = "Aktywna"
		if i == 3 and run.tax_days:
			caption_text = tr("%d dni") % run.tax_days
		_button(row,caption_text,155,_pay.bind(i),true).disabled = not run.allowed(book,i)
	_space()
	_button(content,"Otwórz pocztę",250,open.bind("mail"))


func _pay(index: int) -> void:
	run.pay(book,index)
	open_risk()


func _stats() -> void:
	_title("Statystyki i osiągnięcia")
	_copy(tr("Dzień %d    •    Sprzedaż %d zł    •    Wynik %d") % [book.day,run.turnover,run.score(book)],UI.GOLD,18)
	_copy(tr("Sukcesy %d    •    Wpadki %d    •    Zgłoszenia %d    •    Łapówki %d    •    Maile %d") % [run.calls,run.failures,run.reports,run.bribes,run.resolved],UI.TEXT)
	var hints := ["Ukończ rozmowę pracownikiem","Postaw 3 biurka","Utrzymaj komfort 80 przez minutę","Wesprzyj fundację","Ukończ 100 rozmów","Odpowiedz na 12 maili","Kup biurowiec","Odblokuj wszystkie scamy","Poznaj finał kampanii"]
	for i in BADGES.size():
		var has: bool = i in prefs.badges or i in run.earned
		var row := _row(("✓  " if has else "○  ") + tr(BADGES[i]))
		UI.label(row,hints[i],14,UI.MINT if has else UI.MUTED)


func _rank() -> void:
	if not at_start:
		prefs.record(book)
	_title("Ranking lokalny")
	_copy("Najlepszy wynik każdej gry na tym komputerze. Liczą się straty, chaos, poziom, odblokowane scamy, udane rozmowy i saldo po spłacie pożyczki.")
	if prefs.scores.is_empty():
		_copy("Rozegraj pierwszy dzień, żeby zapisać wynik.")
	for i in prefs.scores.size():
		var score: Array = prefs.scores[i]
		var row := _row("%02d    %s" % [i+1,score[1]])
		UI.label(row,tr("Dzień %d    •    %d pkt") % [score[2],score[3]],16,UI.GOLD,true)


func _end() -> void:
	var story = run.story
	var index: int = story.chief_case()
	var trial := section == "won"
	if trial and not verdict_shown:
		_title("Ostatnia rozmowa",false)
		_copy(book.company.title,UI.GOLD,23)
		_copy("Osiągasz poziom 25. Wszystkie linie są zajęte, gdy do biura wchodzi policja. W aktach sprawy zamiast nazw produktów widzisz nazwiska.",UI.TEXT,18)
		if index>=0:
			_witness(index)
		_space()
		_button(content,"Odczytaj wyrok",280,_verdict,true,50)
		return
	_title(tr(story.verdict(run.score(book))) if trial else "Ostatnia rata",false)
	if trial:
		_copy("WYROK    /    WIĘZIENIE",UI.GOLD,20)
		_copy(story.epilogue(run.score(book)),UI.TEXT,18)
	else:
		_copy("Trzeci dzień na minusie. Pod biuro zajeżdża czarny samochód. Ludzie gangu przyszli po dług. Gasną światła. Szef ginie, a firma zostaje zamknięta.",UI.TEXT,17)
		if index>=0:
			_copy(tr(story.FILES[index][1])+"   •   "+tr(story.FILES[index][2]),UI.MUTED,15)
	_copy(tr("Straty %d zł    •    Chaos %d    •    Wynik %d") % [story.total(),story.chaos,run.score(book)],UI.GOLD,17)
	_space()
	if trial:
		_button(content,"Kontynuuj w trybie freeplay",280,_freeplay,true,49)
	_button(content,"Wczytaj zapis",280,_load).disabled = not game.storage.exists()
	_button(content,"Nowa gra",280,_choose.bind(false))


func _verdict() -> void:
	verdict_shown = true
	open("won")


func _freeplay() -> void:
	run.freeplay = true
	run.ending = ""
	hide()


func _dismissed(worker: WorkerData) -> void:
	if book.blocked() or visible or run.ending:
		return
	open("departure")
	card.hide()
	cinematic = Departure.new()
	add_child(cinematic)
	cinematic.start(worker)
	cinematic.finished.connect(_finish_departure)
	prefs.click()


func _finish_departure() -> void:
	if is_instance_valid(cinematic):
		cinematic.queue_free()
	cinematic = null
	hide()


func open_file(index: int) -> void:
	if index<0 or index>=run.story.FILES.size() or run.story.losses[index]<=0:
		open("mail")
		return
	case_index = index
	open("file")


func _files() -> void:
	_title("Akta poszkodowanych")
	var story = run.story
	_copy(tr("Straty %d zł    •    Chaos %d    •    Wynik %d") % [story.total(),story.chaos,run.score(book)],UI.GOLD,17)
	_copy("W biurze każda operacja ma kryptonim. W aktach znajdziesz jej prawdziwe skutki. Wpadki i ryzykowne decyzje zwiększają chaos, nawet gdy zainteresowanie policji później spada.")
	for i in story.FILES.size():
		var known: bool = story.losses[i]>0
		var row := _row("%02d    %s" % [i+1, tr(story.FILES[i][0])])
		if known:
			UI.label(row,"%d zł" % story.losses[i],15,UI.TEXT)
		var fresh: bool = story.answers[i]<0
		_button(row,("Zeznanie" if fresh else "Przeczytaj") if known else "Brak zeznań",153,open_file.bind(i),fresh and known).disabled = not known
	_space()
	_copy("Każde zeznanie zawiera pytanie o bezpieczeństwo. Odpowiedź nie zmienia wypłaty ani wyroku.",UI.MUTED,14)


func _witness(index: int) -> void:
	var row := UI.row(content,18)
	var portrait := TextureRect.new()
	var witness := WorkerData.new()
	witness.employee_name = book.cases.values()[index].client
	witness.employee_id = 1001+index
	portrait.texture = Portrait.new().make(witness)
	portrait.texture_filter = TEXTURE_FILTER_NEAREST
	portrait.custom_minimum_size = Vector2(102,102)
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	row.add_child(portrait)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation",7)
	row.add_child(box)
	var info: Array = run.story.FILES[index]
	UI.label(box,info[1]+"    /    "+tr(info[0]),18,UI.GOLD,true)
	var line := UI.label(box,info[2],16,UI.TEXT)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _file() -> void:
	_title("Zeznanie")
	_witness(case_index)
	var story = run.story
	var info: Array = story.FILES[case_index]
	var names := PackedStringArray()
	for id in story.TYPES:
		if story.TYPES[id]==case_index and ScamManager.unlocked.has(StringName(id)):
			names.append(tr(book.cases[id].display_name))
	if not names.is_empty():
		_copy(tr("Kryptonimy")+"    •    "+"   /   ".join(names),UI.MUTED,14)
	_space()
	_copy(info[3],UI.TEXT,17)
	_space()
	if story.answers[case_index]<0:
		for i in 2:
			_button(content,info[4+i],350,_answer.bind(i),false,48)
	else:
		var correct: bool = story.answers[case_index]==case_index%2
		_copy("Dobra decyzja" if correct else "To byłoby ryzykowne",UI.MINT if correct else UI.GOLD,19)
		_copy(info[6],UI.TEXT,16)
		_button(content,"Wróć do biura",320,hide,true,46)


func _answer(option: int) -> void:
	if run.story.answer(case_index,option):
		open("file")
