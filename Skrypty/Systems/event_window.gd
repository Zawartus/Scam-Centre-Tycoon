extends "res://Skrypty/Systems/police_window.gd"

const COLORS := [Color("cdd6e2"), Color("76f2ab"), Color("79d5ff"), Color("dda0ff")]
const TIERS := ["Zwykłe", "Niepospolite", "Rzadkie", "Epickie"]
var days
var events
var card: Panel
var journal := false
var decided := false


func present(system: Node, log_only: bool) -> void:
	days = system
	events = days.events
	journal = log_only
	layer = 43
	process_mode = Node.PROCESS_MODE_ALWAYS
	days.hold(self)
	var shade := ColorRect.new()
	add_child(shade)
	shade.color = Color("030e29cf")
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card = _box(shade, Rect2(0, 0, 780, 530), UI.BLUE)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	if journal:
		_history()
	else:
		_show_event(events.catalog[events.selected])


func _show_event(data: Dictionary) -> void:
	var color: Color = COLORS[data.tier]
	_label(card, "WYDARZENIE    /    DZIEŃ %d" % days.dzien, 24, 21, UI.TEXT)
	var tag := _box(card, Rect2(580, 14, 180, 38), UI.DEEP)
	_label(tag, TIERS[data.tier].to_upper(), 14, 7, color)
	var banner := _box(card, Rect2(20, 64, 740, 158), UI.PANEL)
	_rect(banner, Rect2(3, 3, 6, 152), color)
	var art := TextureRect.new()
	banner.add_child(art)
	art.position = Vector2(22, 19)
	art.size = Vector2(120, 120)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.texture = data.get("art")
	if not art.texture:
		var pixels := [".....+++.....","....+***+....","....+***+....","...+*****+...","...+**.**+...","..+***.***+..","..+***.***+..",".+*********+.",".+****.****+.","+***********+","+++++++++++++"]
		for y in pixels.size():
			for x in pixels[y].length():
				var c: String = pixels[y][x]
				if c != ".":
					_rect(art, Rect2(8 + 8*x, 16 + 8*y, 8, 8), color if c == "*" else color.darkened(0.35))
	var title := _label(banner, data.title, 156, 12, UI.TEXT, 40)
	title.size.x = 560
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var body := _label(banner, "", 158, 66, UI.TEXT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size = Vector2(552, 86)
	body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	body.clip_text = true
	body.text = data.body
	body.tooltip_text = data.body
	body.mouse_filter = Control.MOUSE_FILTER_PASS
	_label(card, "Twoja decyzja", 24, 236, UI.GOLD)
	_right(card, "Czas w biurze zatrzymany", 236, UI.MUTED)
	var step := mini(78, 244 / data.options.size())
	for i in data.options.size():
		var option: Dictionary = data.options[i]
		var b := UI.action(card, "", 740, step - 8)
		b.position = Vector2(20, 270 + step * i)
		b.size = b.custom_minimum_size
		_label(b, option.text, 18, (step - 32) / 2, UI.TEXT)
		_right(b, option.get("hint", ""), (step - 32) / 2, UI.GOLD)
		b.pressed.connect(_choose.bind(i))


func _choose(index: int) -> void:
	if decided or is_queued_for_deletion():
		return
	decided = true
	var entry: Dictionary = events.decide(index, days.meter)
	if entry.is_empty() or days.meter.zlapany:
		queue_free()
		return
	for node in card.get_children():
		node.queue_free()
	_label(card, "Skutki decyzji", 24, 20, UI.TEXT, 40)
	_row(card, entry).position = Vector2(20, 98)
	var next := UI.action(card, "Zakończ dzień" if events.finish_after else "Wróć do biura", 740, 54)
	UI.button(next, UI.GOLD, UI.DEEP)
	next.position = Vector2(20, 454)
	next.pressed.connect(_continue, CONNECT_ONE_SHOT)


func _continue() -> void:
	if events.finish_after:
		tree_exited.connect(days.end_day, CONNECT_ONE_SHOT)
	queue_free()


func _row(parent: Control, entry: Dictionary) -> Panel:
	var data: Dictionary = events.catalog[entry.id]
	var option: Dictionary = data.options[int(entry.option)]
	var row := _box(parent, Rect2(0, 0, 714, 150), UI.PANEL)
	row.custom_minimum_size.y = 150
	_label(row, "Dzień %d   /   %s" % [entry.day, data.title], 16, 12, COLORS[data.tier])
	_right(row, TIERS[data.tier], 12, COLORS[data.tier])
	_label(row, option.text, 16, 44, UI.TEXT)
	var result := _label(row, "", 16, 74, UI.MUTED)
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.size.x = 665
	result.text = option.result
	_label(row, ("Podejrzenia   %+.1f p.p." % entry.change).replace(".", ","), 16, 118, UI.GOLD)
	return row


func _history() -> void:
	_label(card, "Dziennik wydarzeń", 24, 14, UI.TEXT, 40)
	var close := UI.action(card, "Wróć", 110, 42)
	close.position = Vector2(648, 18)
	close.pressed.connect(queue_free)
	for i in 4:
		_rect(card, Rect2(24 + i*184, 88, 14, 14), COLORS[i])
		_label(card, TIERS[i], 48 + i*184, 82, COLORS[i])
	var scroll := ScrollContainer.new()
	card.add_child(scroll)
	scroll.position = Vector2(20, 124)
	scroll.size = Vector2(740, 384)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var rows := VBoxContainer.new()
	scroll.add_child(rows)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if events.history.is_empty():
		UI.label(rows, "Nie było jeszcze żadnych wydarzeń.", 20, UI.TEXT)
	for i in range(events.history.size() - 1, -1, -1):
		_row(rows, events.history[i])


func _input(event: InputEvent) -> void:
	if journal and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		queue_free()
