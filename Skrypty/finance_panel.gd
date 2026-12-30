extends ColorRect

const UI = preload("res://Skrypty/ui_style.gd")
const Economy = preload("res://Skrypty/economy.gd")
const LOSS := Color("ff9389")
var book: Economy
var heading: Label
var cash: Label
var forecast: Label
var summary: Label
var values: Array[Label] = []
var speeds: Array[Button] = []
var graph: Control
var tip: Label
var police: Label


static func dollars(value: int, signed := false) -> String:
	var digits := str(absi(value))
	var pos := digits.length() - 3
	while pos > 0:
		digits = digits.insert(pos, " ")
		pos -= 3
	var prefix := "−" if value < 0 else ("+" if signed and value > 0 else "")
	return prefix + digits + " zł"


static func tint(value: int) -> Color:
	return LOSS if value < 0 else UI.MINT


func setup(ledger: Economy) -> void:
	book = ledger
	color = Color("070e20b8")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()
	var panel := PanelContainer.new()
	add_child(panel)
	UI.panel(panel)
	var margin := MarginContainer.new()
	panel.add_child(margin)
	for side in ["top", "bottom", "left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 22)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 9)
	margin.add_child(body)
	body.custom_minimum_size.x = 560
	var title := UI.row(body)
	heading = UI.label(title, "", 20, UI.TEXT, true)
	UI.spacer(title)
	var close := UI.action(title, "Zamknij   Esc", 115, 32)
	close.pressed.connect(hide)
	var totals := UI.row(body, 12)
	cash = _metric(totals, "SALDO")
	forecast = _metric(totals, "PROGNOZA ZMIANY SALDA")
	for caption in ["Praca zespołu i właściciela", "Nagrody za rozmowy", "Sprzedaż mebli", "Zakupy i sprzątanie", "Pensje naliczone do tej pory", "Łapówki i kary"]:
		var line := UI.row(body)
		UI.label(line, caption, 14, UI.MUTED)
		UI.spacer(line)
		values.append(UI.label(line, "", 15, UI.TEXT, true))
	summary = UI.label(body, "", 13, UI.GOLD)
	police = UI.label(body, "", 13, UI.TEXT)
	var modes := UI.row(body)
	UI.label(modes, "Tempo bazowe", 15, UI.TEXT, true)
	UI.spacer(modes)
	for i in Economy.SPEEDS.size():
		var button := UI.action(modes, Economy.SPEEDS[i], 113, 32)
		button.pressed.connect(book.set_pace.bind(i))
		speeds.append(button)
	tip = UI.label(body, "", 13, UI.MUTED)
	UI.label(body, "Zmiana salda  /  ostatnie 7 dni", 15, UI.TEXT, true)
	graph = Control.new()
	graph.custom_minimum_size.y = 90
	graph.draw.connect(_draw_graph)
	body.add_child(graph)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	gui_input.connect(_backdrop_input)
	visibility_changed.connect(refresh)
	book.changed.connect(refresh)
	WorkerManager.employees_changed.connect(refresh)
	WorkerManager.worker_stats_changed.connect(refresh)


func _backdrop_input(event: InputEvent) -> void:
	if event.is_action_pressed("LeftMouse"):
		hide()


func _metric(parent: Control, caption: String) -> Label:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UI.box(UI.DEEP))
	parent.add_child(card)
	var column := VBoxContainer.new()
	card.add_child(column)
	column.add_theme_constant_override("separation", 0)
	var label := UI.label(column, caption, 12, UI.MUTED, true)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.custom_minimum_size.y = 28
	var value := UI.label(column, "", 22, UI.MINT, true)
	value.custom_minimum_size.y = 36
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return value


func refresh() -> void:
	if not visible or not book:
		return
	heading.text = tr("Dzień %d    /    Wypłata za %d s") % [book.day, ceili(Economy.DAY_SECONDS - book.elapsed)]
	var net := book.projected_net()
	cash.text = dollars(book.balance)
	cash.add_theme_color_override("font_color", tint(book.balance))
	forecast.text = dollars(net, true)
	forecast.add_theme_color_override("font_color", tint(net))
	var amounts := [book.sales, book.bonuses, book.resale, -book.purchases, -book.payroll(), -book.fines]
	for i in values.size():
		var value: int = amounts[i]
		values[i].text = dollars(value, true)
		values[i].add_theme_color_override("font_color", UI.MUTED if value == 0 else tint(value))
	summary.text = tr("Pensje ok. %s    •    Biuro i rata ok. %s    •    Szczegóły w Firma → Koszty") % [dollars(book.payroll(Economy.DAY_SECONDS - book.elapsed)), dollars(roundi(book.company.costs + book.company.running_cost() * (Economy.DAY_SECONDS - book.elapsed) / Economy.DAY_SECONDS) + book.company.installment())]
	police.text = tr("Policja   %d/100     •     +%d–%d za wpadkę     •     +%d za zgłoszenie     •     +%d dziennie") % [
		book.heat, Economy.HEAT_MIN, Economy.HEAT_MAX, Economy.HEAT_REPORT, Economy.HEAT_DAY]
	police.text += tr("\nPrzy 100 pkt dostaniesz mail. Łapówka %d zł albo więzienie.") % book.bribe()
	police.add_theme_color_override("font_color", LOSS if book.heat >= 80 else UI.MUTED)
	for i in speeds.size():
		var active := i == book.pace
		UI.button(speeds[i], UI.MINT if active else UI.TILE, UI.DEEP if active else UI.TEXT)
	tip.text = ["86% przychodu  ·  −1 energii", "100% przychodu  ·  −2 energii", "124% przychodu  ·  −4 energii"][book.pace]
	tip.text += tr(" co 5 s    /    Nocą +%d energii tylko na przerwie.") % book.night_rest()
	graph.queue_redraw()


func _draw_graph() -> void:
	var font := ThemeDB.fallback_font
	var w := graph.size.x
	var days := book.history.size()
	if days == 0:
		graph.draw_rect(Rect2(0, 0, w, 90), UI.DEEP)
		graph.draw_string(font, Vector2(0, 50), "Pierwszy wynik pojawi się po zakończeniu dnia.", HORIZONTAL_ALIGNMENT_CENTER, w, 14, UI.MUTED)
		return
	var peak := 1
	for value in book.history:
		peak = maxi(peak, absi(value))
	graph.draw_line(Vector2(0, 44), Vector2(w, 44), UI.EDGE)
	var slot := w / 7.0
	for i in days:
		var net := book.history[i]
		var height := maxf(1.0, 26.0 * absi(net) / peak)
		var x := slot * i
		var y := 44.0 - height if net >= 0 else 44.0
		graph.draw_rect(Rect2(x + 12, y, slot - 24, height), tint(net))
		graph.draw_string(font, Vector2(x, 13), dollars(net, true), HORIZONTAL_ALIGNMENT_CENTER, slot, 12, tint(net))
		graph.draw_string(font, Vector2(x, 86), tr("Dz. %d") % (book.day - days + i), HORIZONTAL_ALIGNMENT_CENTER, slot, 12, UI.MUTED)
