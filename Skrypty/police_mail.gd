extends ColorRect

const UI = preload("res://Skrypty/ui_style.gd")
const Finance = preload("res://Skrypty/finance_panel.gd")
const Economy = preload("res://Skrypty/economy.gd")
const RED := Color("ff9389")
const WIDTH := 684
const HEIGHT := 424

var game
var book: Economy
var card := Panel.new()
var icon := TextureRect.new()
var heading: Label
var badge: Label
var sender: Label
var subject: Label
var body: Label
var balance: Label
var detail: Label
var accept: Button
var decline: Button
var ending := false
var incident := ""


func _line(y: int, h: int, px: int, ink: Color, bold := false) -> Label:
	var label := UI.label(card, "", px, ink, bold)
	label.position = Vector2(32, y)
	label.size = Vector2(WIDTH - 64, h)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = MOUSE_FILTER_IGNORE
	return label


func setup(scene, ledger: Economy) -> void:
	game = scene
	book = ledger
	hide()
	color = Color("050e20d9")
	z_index = 100
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = false
	add_child(card)
	UI.panel(card)
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.size = Vector2(WIDTH, HEIGHT)
	card.position = (size - card.size) * 0.5
	card.add_child(icon)
	icon.position = Vector2(32, 24)
	icon.texture_filter = TEXTURE_FILTER_NEAREST
	heading = _line(22, 36, 16, UI.GOLD, true)
	heading.position.x = 78
	heading.size.x = 345
	badge = _line(23, 34, 14, RED, true)
	badge.position.x = 469
	badge.size.x = 183
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_stylebox_override("normal", UI.box(Color("472d3c"), Color("7c414e")))
	var rule := ColorRect.new()
	card.add_child(rule)
	rule.position = Vector2(32, 76)
	rule.size = Vector2(WIDTH - 64, 1)
	rule.color = UI.EDGE
	sender = _line(92, 26, 14, UI.MUTED)
	subject = _line(122, 42, 26, UI.TEXT, true)
	body = _line(171, 82, 17, UI.TEXT)
	balance = _line(267, 32, 16, UI.GOLD, true)
	detail = _line(300, 30, 14, UI.MUTED)
	accept = UI.action(card, "", 302, 48)
	accept.position = Vector2(32, 348)
	decline = UI.action(card, "", 302, 48)
	decline.position = Vector2(350, 348)
	accept.pressed.connect(_accept)
	decline.pressed.connect(_decline)
	for button in [accept, decline]:
		var other: Button = decline if button == accept else accept
		button.focus_next = button.get_path_to(other)
		button.focus_previous = button.get_path_to(other)
		button.focus_neighbor_right = button.get_path_to(other)
		button.focus_neighbor_left = button.get_path_to(other)
	book.mistake.connect(_remember_incident)
	book.changed.connect(_sync)
	_sync()


func _remember_incident(worker: WorkerData, lost_morale: int, gain: int) -> void:
	if book.blocked() and gain > 0:
		incident = "Wpadka    •    %s    /    Morale −%d" % [worker.employee_name, lost_morale]


func _sync() -> void:
	if not book.blocked():
		incident = ""
		hide()
		return
	if not visible or ending != book.jailed:
		var focused := get_viewport().gui_get_focus_owner()
		if focused:
			focused.release_focus()
		game.toolbar.notice.hide()
		game.desk_overlay.hide()
		ending = book.jailed
		if ending:
			_show_prison()
		else:
			_show_mail()
		show()


func _show_mail() -> void:
	icon.texture = UI.icon("mail", UI.GOLD, 3)
	heading.text = "SKRZYNKA ODBIORCZA    /    1 NOWA"
	badge.text = "POLICJA    100 / 100"
	sender.text = "Od   Nieznany nadawca      •      Dzień %d" % book.day
	if not incident.is_empty():
		sender.text += "      •      " + incident
	subject.text = "Ostatnia szansa"
	body.text = "Mamy już dość dowodów, żeby zamknąć twoje biuro. Zapłać mi %s, a sprawa ucichnie. Jeśli odmówisz, trafisz za kratki." % Finance.dollars(Economy.BRIBE)
	balance.text = "Saldo    %s       /       Żądana kwota    %s" % [Finance.dollars(book.balance), Finance.dollars(Economy.BRIBE)]
	detail.text = "Zapłata obniży zainteresowanie policji do %d%%. Czas w biurze jest zatrzymany." % Economy.HEAT_RESET
	accept.disabled = book.balance < Economy.BRIBE
	if accept.disabled:
		detail.text = "Brakuje %s. Nie masz środków na łapówkę." % Finance.dollars(Economy.BRIBE - book.balance)
	detail.add_theme_color_override("font_color", RED if accept.disabled else UI.MUTED)
	accept.text = "Przekup    •    %s" % Finance.dollars(Economy.BRIBE)
	decline.text = "Odmów i idź do więzienia"
	UI.button(accept, UI.GOLD, UI.DEEP, 16)
	UI.button(decline, Color("472d3c"), RED, 15)


func _show_prison() -> void:
	game.toolbar.cases.hide()
	game.toolbar.finance.hide()
	game.toolbar.talents.hide()
	icon.texture = UI.icon("bars", RED, 3)
	heading.text = "KONIEC GRY"
	badge.text = "WYROK    /    WIĘZIENIE"
	sender.text = "Akta sprawy      •      Dzień %d" % book.day
	subject.text = "Trafiasz za kratki"
	body.text = "Policja zamknęła biuro. Pracownicy rozeszli się do domów, a ty resztę dnia spędzisz w celi. Ta rozgrywka dobiegła końca."
	balance.text = "Poziom biura   %d     •     Zespół   %d     •     Saldo   %s" % [
		book.office_level(), WorkerManager.employees.size(), Finance.dollars(book.balance)]
	accept.disabled = not game.storage.exists()
	detail.text = "Brak zapisu. Możesz zacząć nową grę." if accept.disabled else "Poprzedni zapis pozostał na dysku."
	detail.add_theme_color_override("font_color", UI.MUTED)
	accept.text = "Wczytaj ostatni zapis"
	decline.text = "Nowa gra"
	UI.button(accept, UI.MINT, UI.DEEP, 15)
	UI.button(decline, UI.TILE, UI.TEXT, 15)


func _accept() -> void:
	if not visible or accept.disabled:
		return
	if not ending:
		if book.pay_bribe():
			game.toolbar.notify_player("Zapłacono %s    •    Policja %d/100" % [Finance.dollars(Economy.BRIBE), book.heat])
		return
	game.toolbar.loading = true
	var result: Error = game.storage.load_office(game)
	game.toolbar.loading = false
	if result != OK:
		detail.text = "Nie udało się odczytać zapisu. Możesz zacząć nową grę."
		detail.add_theme_color_override("font_color", RED)
		return
	game.toolbar.refresh()


func _decline() -> void:
	if not visible:
		return
	if not ending:
		book.refuse_bribe()
		return
	decline.disabled = true
	accept.disabled = true
	_restart.call_deferred()


func _restart() -> void:
	var tree := get_tree()
	if tree.reload_current_scene() != OK:
		detail.text = "Nie udało się ponownie uruchomić sceny."
		decline.disabled = false
		accept.disabled = not game.storage.exists()
		return
	ScamManager.economy = Economy.new()
	ScamManager.unlocked.clear()
	WorkerManager.reset_team()
	CatalogManager.selected_furniture = null
