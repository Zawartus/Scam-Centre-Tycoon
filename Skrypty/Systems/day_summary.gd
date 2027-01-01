extends CanvasLayer

const UI = preload("res://Skrypty/ui_style.gd")
const SOURCES := {
	"wzrost_dzienny": "Codzienny wzrost",
	"limit_wskaznika": "Korekta do granic 0–100%",
	"ustawione": "Zmiana poziomu podejrzeń",
	"nieznane": "Inne źródła",
}
const WEEK := ["Poniedziałek", "Wtorek", "Środa", "Czwartek", "Piątek", "Sobota", "Niedziela"]


func present(data: Dictionary, level_name: String, tint: Color) -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_node("/root/Days").hold(self)
	var shade := ColorRect.new()
	shade.color = Color("030e29aa")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var changes: Dictionary = data.zmiany.duplicate()
	for source in changes.keys():
		if is_zero_approx(changes[source]):
			changes.erase(source)
	var extra := 60 + 30 * clampi(changes.size(), 1, 5)
	var events = get_node("/root/Days").events
	var has_event: bool = not events.history.is_empty() and events.history.back().day == data.dzien
	if has_event:
		extra = mini(extra, 180) + 32
	var card := _panel(shade, Rect2(0, 0, 568, 480 + extra), UI.BLUE)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	var day := int(data.dzien)
	_calendar(card, day)
	_text(card, "Podsumowanie dnia", 110, 22, 40, UI.TEXT)
	_text(card, "%s  /  Tydzień %d" % [WEEK[(day - 1) % 7], ceili(day / 7.0)], 112, 68, 20, UI.MUTED)

	var risk := _panel(card, Rect2(22, 110, 524, 152), UI.PANEL)
	_text(risk, "Podejrzenia", 18, 14, 20, UI.TEXT)
	_right(risk, level_name, 14, tint.lightened(0.25))
	_text(risk, ("%.1f%%" % data.wartosc_koniec).replace(".", ","), 16, 43, 40, UI.TEXT)
	var delta_value := float(data.wartosc_koniec) - float(data.wartosc_start)
	_right(risk, _amount(delta_value), 55, _color(delta_value))
	var track := _panel(risk, Rect2(18, 94, 488, 14), UI.DEEP)
	var fill := ColorRect.new()
	fill.color = tint
	fill.position = Vector2(2, 2)
	fill.size = Vector2(roundf(484 * data.wartosc_koniec / 100.0), 10)
	track.add_child(fill)
	_text(risk, "Początek dnia", 18, 118, 20, UI.MUTED)
	_right(risk, ("%.1f%%" % data.wartosc_start).replace(".", ","), 118, UI.MUTED)

	_breakdown(card, changes, extra - 32 if has_event else extra)
	if has_event:
		var entry: Dictionary = events.history.back()
		var event: Dictionary = events.catalog[entry.id]
		var line := _text(card, "Wydarzenie • " + event.title, 24, 242 + extra, 20, UI.GOLD)
		line.size.x = 520
		line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		line.tooltip_text = event.options[int(entry.option)].result
		line.mouse_filter = Control.MOUSE_FILTER_PASS
	var workers = get_node("/root/WorkerManager")
	var stats := Control.new()
	stats.position.y = 274 + extra
	card.add_child(stats)
	_stat(stats, 22, "team", "Zespół", workers.employees.size())
	_stat(stats, 200, "desk", "Stanowiska", workers.workplace_capacity)
	_stat(stats, 378, "office", "Wolne etaty", workers.free_workers)
	var xp := _panel(card, Rect2(22, 352 + extra, 524, 42), UI.PANEL)
	_text(xp, "Zdobyte doświadczenie", 18, 10, 20, UI.TEXT)
	_right(xp, "+%d XP" % get_node("/root/Levels").last_day_xp, 10, UI.GOLD)
	var next := Button.new()
	next.name = "Continue"
	next.text = "Rozpocznij dzień %d" % (day + 1)
	next.position = Vector2(22, 406 + extra)
	next.size = Vector2(524, 52)
	UI.button(next, UI.GOLD, UI.DEEP)
	card.add_child(next)
	next.pressed.connect(queue_free)
	next.grab_focus()


func _amount(value: float) -> String:
	if is_zero_approx(value):
		return "0,0 p.p."
	var number := String.num(absf(value), 4)
	if not number.contains("."):
		number += ".0"
	return ("+" if value > 0 else "-") + number.replace(".", ",") + " p.p."


func _color(value: float) -> Color:
	if is_zero_approx(value):
		return UI.MUTED
	return UI.GOLD if value > 0 else Color("75ff8e")


func _breakdown(card: Control, changes: Dictionary, height: int) -> void:
	var panel := _panel(card, Rect2(22, 274, 524, height - 12), UI.PANEL)
	_text(panel, "Źródła zmian podejrzeń", 18, 10, 20, UI.TEXT)
	if changes.is_empty():
		_text(panel, "Brak zmian", 18, 43, 20, UI.MUTED)
		return
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(18, 40)
	scroll.size = Vector2(488, height - 60)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 0)
	scroll.add_child(rows)
	for source in changes:
		var row := HBoxContainer.new()
		row.custom_minimum_size.y = 30
		rows.add_child(row)
		var title: String = SOURCES.get(source, str(source).replace("_", " "))
		title = title.left(1).to_upper() + title.substr(1)
		var label := UI.label(row, title, 20, UI.MUTED)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.mouse_filter = Control.MOUSE_FILTER_PASS
		label.tooltip_text = title
		var value := float(changes[source])
		UI.label(row, _amount(value), 20, _color(value))



func _panel(parent: Control, rect: Rect2, color: Color) -> Panel:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	UI.panel(panel, color)
	parent.add_child(panel)
	return panel


func _text(parent: Control, title: String, x: int, y: int, px: int, color: Color) -> Label:
	var label := UI.label(parent, title, px, color)
	label.position = Vector2(x, y)
	return label


func _right(parent: Control, title: String, y: int, color: Color) -> void:
	var label := _text(parent, title, 0, y, 20, color)
	label.size.x = parent.size.x - 18
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _calendar(card: Control, day: int) -> void:
	var page := _panel(card, Rect2(22, 24, 72, 68), UI.PAPER)
	_panel(page, Rect2(0, 0, 72, 19), UI.GOLD)
	for x in [14, 48]:
		_panel(page, Rect2(x, -6, 10, 17), UI.SKY)
	var number := _text(page, str(day), 0, 20 if day < 100 else 32, 40 if day < 100 else 20, UI.DEEP)
	number.size.x = 72
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _stat(card: Control, x: int, kind: String, title: String, value: int) -> void:
	var tile := _panel(card, Rect2(x, 0, 168, 66), UI.TILE)
	var icon := TextureRect.new()
	icon.texture = UI.icon(kind, UI.SKY, 2)
	icon.position = Vector2(10, 19)
	tile.add_child(icon)
	_text(tile, title, 44, 9, 20, UI.MUTED)
	_text(tile, str(value), 44, 35, 20, UI.TEXT)
