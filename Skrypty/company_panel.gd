extends ColorRect

const UI = preload("res://Skrypty/ui_style.gd")
const Portrait = preload("res://Skrypty/Workers/portrait.gd")
const TABS := ["Rozwój", "Misje", "Kadry", "Działy", "Właściciel", "Koszty", "Poczta"]
var game
var book
var c
var board := Panel.new()
var page: VBoxContainer
var tab := 0
var staff_id := 0
var note := ""
var scroll: ScrollContainer


func setup(scene) -> void:
	game = scene
	book = scene.book
	c = book.company
	color = Color("080f1ade")
	mouse_force_pass_scroll_events = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(board)
	UI.panel(board)
	board.size = Vector2(1020,560)
	resized.connect(_center)
	hide()


func _center() -> void:
	board.scale = Vector2.ONE * minf(1, minf(size.x / 1040.0, size.y / 590.0))
	board.position = (size - board.size * board.scale) * 0.5


func open() -> void:
	show()
	_center()
	_show_tab(tab)


func _button(parent, caption: String, width: int, callback: Callable, active := false) -> Button:
	var btn := UI.action(parent,caption,width,36)
	UI.button(btn,UI.MINT if active else UI.TILE,UI.DEEP if active else UI.TEXT,14)
	btn.pressed.connect(callback)
	return btn


func _line(title: String, detail := "") -> HBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel",UI.box(UI.PANEL))
	page.add_child(panel)
	var line := UI.row(panel,10)
	line.custom_minimum_size.y = 56
	var pad := Control.new()
	pad.custom_minimum_size.x = 6
	line.add_child(pad)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = SIZE_EXPAND_FILL
	copy.size_flags_vertical = SIZE_SHRINK_CENTER
	line.add_child(copy)
	UI.label(copy,title,15,UI.TEXT,true)
	if detail:
		UI.label(copy,detail,13,UI.MUTED)
	return line


func _show_tab(index: int, feedback := "", keep := false) -> void:
	var previous := scroll.scroll_vertical if keep and is_instance_valid(scroll) else 0
	tab = index
	note = feedback
	for node in board.get_children():
		board.remove_child(node)
		node.queue_free()
	var header := UI.label(board,"%s    /    %s" % [c.title,tr(c.SITES[c.site])],21,UI.TEXT,true)
	header.position = Vector2(24,16)
	header.clip_text = true
	header.size = Vector2(480,38)
	var stats := UI.label(board,tr("Poz. %d     •     Prestiż %d    •    %d zł") % [book.office_level(),c.prestige,book.balance],16,UI.GOLD,true)
	stats.position = Vector2(520,25)
	_button(board,"Zamknij   Esc",131,hide).position = Vector2(865,16)
	var bar := UI.row(board,8)
	bar.position = Vector2(24,71)
	for i in TABS.size():
		_button(bar,TABS[i],131,_show_tab.bind(i),i == tab)
	scroll = ScrollContainer.new()
	scroll.position = Vector2(24,126)
	scroll.size = Vector2(972,367)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	board.add_child(scroll)
	page = VBoxContainer.new()
	page.size_flags_horizontal = SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation",8)
	scroll.add_child(page)
	[_sites,_missions,_staff,_departments,_owner,_costs,_mail][tab].call()
	scroll.set_deferred("scroll_vertical",previous)
	var footer := UI.label(board,note if note else "Czas zatrzymany     •     Zmiany w firmie obowiązują od razu",14,UI.MINT)
	footer.position = Vector2(24,510)


func _sites() -> void:
	for i in c.SITES.size():
		var row := _line(c.SITES[i],tr("%d × %d pól     •     Poziom %d     •     Czynsz %d zł dziennie") % [c.SIDE[i],c.SIDE[i],c.LEVEL[i],c.RENT[i]])
		var current: bool = i == c.site
		var text := "Tutaj jesteś" if current else ("Poprzednie biuro" if i < c.site else tr("Przenieś za %d zł") % c.PRICE[i])
		var btn := _button(row,text,206,_relocate,current)
		btn.disabled = i != c.site + 1 or book.office_level() < c.LEVEL[i] or book.balance < c.PRICE[i]
	note = "Całe biuro przenosi się z Tobą. Prestiż odblokowuje meble i podnosi umiejętności nowych kandydatów."


func _relocate() -> void:
	game.life.relocate(game)
	_show_tab(0)


func _missions() -> void:
	var values: Array = c.measure(book)
	for i in c.TASKS.size():
		var task: Array = c.TASKS[i]
		var taken := bool(c.claims & (1 << i))
		var ready: bool = values[i] >= task[1]
		var extra := " + talent" if i in [3,7,11] else (" + Złota palma" if i == 2 else "")
		var row := _line(task[0],"%d zł   •   %d XP%s" % [task[2],task[3],extra])
		var bar := ProgressBar.new()
		bar.max_value = task[1]
		bar.value = task[1] if taken else values[i]
		bar.custom_minimum_size = Vector2(165,10)
		bar.size_flags_vertical = SIZE_SHRINK_CENTER
		bar.show_percentage = false
		bar.add_theme_stylebox_override("background",UI.box(UI.DEEP))
		bar.add_theme_stylebox_override("fill",UI.box(UI.MINT))
		row.add_child(bar)
		var action := "Odebrano" if taken else ("Odbierz" if ready else "%d / %d" % [values[i],task[1]])
		_button(row,action,165,_claim.bind(i),ready and not taken).disabled = taken or not ready


func _claim(i: int) -> void:
	c.claim(book,i)
	game.life.rebuild(game)
	_show_tab(tab,"Nagroda odebrana",true)


func _staff() -> void:
	var team: Array[WorkerData] = WorkerManager.employees
	if team.is_empty():
		_line("Zatrudnij pierwszą osobę","Otwórz Zespół klawiszem V.")
		return
	var w: WorkerData = WorkerManager.get_employee_by_id(staff_id)
	if not w:
		w = team[0]
	staff_id = w.employee_id
	var row := _line(w.employee_name + "    /    " + tr(c.DIVISIONS[w.division]),tr("%s    •    %d zł dziennie    •    Morale %d    •    Energia %d") % [tr("Obsługa" if w.job == "Caller" else w.job),w.salary,w.hapiness,w.energy])
	_button(row,"‹",42,_step.bind(-1))
	UI.label(row,"%d / %d" % [team.find(w)+1,team.size()],14)
	_button(row,"›",42,_step.bind(1))
	_button(row,"Wznów" if w.on_break else "Przerwa",110,_act.bind("rest"),true)
	var friend: WorkerData = WorkerManager.get_employee_by_id(w.buddy)
	var relation := "Brak relacji"
	if friend:
		relation = "%s  %s  (%+d)" % ["Konflikt" if w.rapport < -40 else ("Przyjaźń" if w.rapport > 40 else "Znajomość"),friend.employee_name,roundi(w.rapport)]
	row = _line(tr("Głód %d%%    •    Pragnienie %d%%    •    Potrzeba WC %d%%") % [w.hunger,w.thirst,w.bladder],relation)
	_button(row,"Premia 100 zł",146,_act.bind("bonus"))
	_button(row,"Podwyżka +20 zł",160,_act.bind("raise"),w.work_seconds >= w.raise_at).disabled = w.work_seconds < w.raise_at
	row = _line(tr("Specjalizacja    /    ") + tr(w.SPECIALTIES[w.specialty]),tr("Presja %d    •    Perswazja %d    •    Kurs +5 do obu cech") % [w.praca_pod_presja,w.sila_perswazji])
	_button(row,"Zmień specjalizację",183,_act.bind("skill"))
	_button(row,"Szkolenie 250 zł",160,_act.bind("train")).disabled = not c.has("train") or c.cooldown > 0 or (w.praca_pod_presja == 100 and w.sila_perswazji == 100)
	row = _line(tr("Dział    /    ") + tr(c.DIVISIONS[w.division]),"Kierownik przy biurku daje zespołowi +8% tempa i obniża ryzyko wpadki.")
	_button(row,"Zmień dział",142,_act.bind("division"))
	_button(row,"Awans 600 zł",144,_act.bind("lead")).disabled = w.job == "Kierownik" or book.office_level() < 5
	row = _line("Rozmowa z szefem",tr("Kolejna rozmowa za %d s") % ceili(c.cooldown) if c.cooldown else "Motywacja daje +15% przychodu przez 2 minuty pracy.")
	_button(row,"Porozmawiaj",135,_act.bind("talk")).disabled = c.cooldown > 0
	_button(row,"Motywuj",120,_act.bind("motivate")).disabled = c.cooldown > 0
	if not note:
		note = "Kursy wymagają wyposażenia do szkoleń. Awans od poz. 5. Spadek morale poniżej 10 na 4 minuty grozi odejściem."


func _step(direction: int) -> void:
	var team: Array[WorkerData] = WorkerManager.employees
	var index := team.find(WorkerManager.get_employee_by_id(staff_id))
	staff_id = team[posmod(index + direction,team.size())].employee_id
	_show_tab(tab)


func _act(action: String) -> void:
	var w: WorkerData = WorkerManager.get_employee_by_id(staff_id)
	if not w:
		return
	var price: int = {"train":250,"bonus":100,"lead":600}.get(action,0)
	if price and not book.purchase(price):
		_show_tab(tab,"Brakuje środków na tę decyzję.")
		return
	var message := ""
	match action:
		"rest":
			game._on_break_requested(w)
		"division":
			w.division = (w.division + 1) % 3
		"skill":
			w.specialty = (w.specialty + 1) % 3
		"lead":
			w.job = "Kierownik"
			w.salary += 40
		"train":
			w.praca_pod_presja = mini(100,w.praca_pod_presja+5)
			w.sila_perswazji = mini(100,w.sila_perswazji+5)
			c.training += 1
			c.talking_to = w.employee_id
			c.cooldown = 12.0
		"bonus","raise":
			if action == "raise":
				w.salary += 20
				w.raise_at += 900
			w.hapiness = minf(100,w.hapiness+25)
			w.upset = 0
		"talk","motivate":
			c.cooldown = 30.0
			c.talking_to = w.employee_id
			if action == "motivate":
				w.inspiration = 120
				message = "Szef zmotywował pracownika na dwie minuty."
			else:
				w.hapiness = minf(100,w.hapiness+12)
				message = w.employee_name + " mówi „" + _reply(w) + "”"
	WorkerManager.employees_changed.emit()
	game.life.rebuild(game)
	_show_tab(tab,message)


func _reply(w: WorkerData) -> String:
	if w.work_seconds >= w.raise_at:
		return "Czas porozmawiać o podwyżce."
	if w.energy < 30:
		return "Potrzebuję chwili wolnego."
	if w.komfort < 50:
		return "Sprawdź warunki przy moim biurku."
	if w.rapport < -40:
		return "Możesz mnie przesadzić?"
	return "Dzięki, że zaglądasz. Dobrze mi tu."


func _departments() -> void:
	for i in 3:
		var team: Array[WorkerData] = WorkerManager.employees.filter(func(w): return w.division == i)
		var active := team.filter(func(w): return w.working()).size()
		var led := team.any(func(w): return w.job == "Kierownik" and w.working())
		var row := _line(tr("%s    •    Pracuje %d z %d") % [tr(c.DIVISIONS[i]),active,team.size()],"Kierownik na stanowisku" if led else "Brak aktywnego kierownika")
		_button(row,"Przerwa działu",156,_group.bind(i,true)).disabled = team.is_empty()
		_button(row,"Wznów pracę",156,_group.bind(i,false)).disabled = team.is_empty()
	_line("Przydziały w zakładce Kadry","Podczas przerwy pracownicy sami wybierają wolne miejsce zgodnie ze swoimi potrzebami.")


func _group(i: int, pause: bool) -> void:
	for w in WorkerManager.employees:
		if w.division == i and w.on_break != pause:
			game._on_break_requested(w)
	_show_tab(tab)


func _owner() -> void:
	var row := _line("Profil właściciela","Imię szefa i nazwa firmy")
	var person := LineEdit.new()
	var firm := LineEdit.new()
	person.text = c.owner
	firm.text = c.title
	for field in [person,firm]:
		field.max_length = 24
		field.custom_minimum_size.x = 205
		field.size_flags_vertical = SIZE_SHRINK_CENTER
		row.add_child(field)
	_button(row,"Zapisz profil",133,_name.bind(person,firm),true)
	row = _line("Wygląd szefa","Wybierz portret postaci widocznej w biurze.")
	for i in [3,7,9,12,16,19,23,26]:
		var data := WorkerData.new()
		data.employee_id = 200+i
		data.employee_name = c.owner
		var b := _button(row,"",58,_look.bind(i),c.look == i)
		b.icon = Portrait.new().make(data)
		b.texture_filter = TEXTURE_FILTER_NEAREST
	row = _line("Garderoba","Kupiony strój możesz założyć ponownie.")
	for i in 4:
		var price := 0 if c.wardrobe & (1 << i) else 350 * i
		var b := _button(row,"Założony" if c.outfit == i else ("%d zł" % price if price else "Załóż"),115,_outfit.bind(i,price))
		UI.button(b,Color(c.CLOTHES[i]),UI.TEXT)
	row = _line("Gabinet szefa","Praca przy własnym komputerze daje 4 zł/s. Biurko dodaje też 20% postępu talentów.")
	_button(row,"Wstań" if c.owner_job else "Pracuj",135,_desk,true).disabled = not c.has("boss")
	_line("Szkolenia i rozmowy","W zakładce Kadry wybierz osobę, którą chcesz przeszkolić, zmotywować lub zapytać o samopoczucie.")


func _name(person: LineEdit, firm: LineEdit) -> void:
	if person.text.strip_edges() and firm.text.strip_edges():
		c.owner = person.text.strip_edges()
		c.title = firm.text.strip_edges()
		game.life.reset()
	_show_tab(tab)


func _desk() -> void:
	c.owner_job = not c.owner_job
	c.at_computer = false
	book.changed.emit()
	c.talking_to = 0
	_show_tab(tab)


func _look(i: int) -> void:
	c.look = i
	game.life.reset()
	_show_tab(tab)


func _outfit(i: int, price: int) -> void:
	if not price or book.purchase(price):
		c.wardrobe |= 1 << i
		c.outfit = i
		_show_tab(tab)
	else:
		_show_tab(tab,"Brakuje środków na zakup stroju.")


func _costs() -> void:
	_line(tr("Dzienny koszt biura    %d zł") % c.running_cost(),tr("Czynsz %d zł      •      Prąd %d zł      •      Internet %d zł      •      Kuchnia %d zł") % [c.RENT[c.site],c.electricity(),c.internet(),c.supplies()])
	_line(tr("Do rozliczenia dziś    %d zł") % (roundi(c.costs)+book.payroll()+c.installment()),tr("Biuro %d zł      •      Naliczone pensje %d zł      •      Rata %d zł      •      Dni na minusie %d") % [roundi(c.costs),book.payroll(),c.installment(),book.campaign.debt_days])
	var row := _line(tr("Pożyczka    /    Do spłaty %d zł") % c.loan,"10 rat dziennych. Łączny koszt 10% pożyczonej kwoty.")
	_button(row,tr("Pożycz %d zł") % (2000*(c.site+1)),182,_loan,true).disabled = c.loan > 0
	row = _line("Nocna zmiana","Ostatnie 27% dnia    •    +28% przychodu podstawowego    •    +50% zużycia energii")
	_button(row,"Wyłącz dodatek" if c.night_shift else "Włącz dodatek",182,_shift,c.night_shift)
	_line("Zaległości","Trzy kolejne dni z ujemnym saldem kończą grę. Spłać dług, zanim przyjdzie gang.")


func _shift() -> void:
	c.night_shift = not c.night_shift
	book.changed.emit()
	_show_tab(tab)


func _loan() -> void:
	c.borrow(book)
	_show_tab(tab)


func _mail() -> void:
	var inbox := _line(tr("Wiadomości do rozpatrzenia    %d") % book.campaign.inbox.size(),"Decyzje, darowizny i wpływ na podejrzenia")
	_button(inbox,"Otwórz pocztę   M",190,func(): game.console.open("mail"),true)
	_line(tr("Policja    %d / 100     •     Kwota łapówki %d zł") % [book.heat,book.bribe()],"25 • ostrzeżenie      50 • radiowóz      75 • stres zespołu      100 • ultimatum")
	for message in c.warnings:
		_line(message)
	if c.warnings.is_empty():
		_line("Brak wiadomości")
