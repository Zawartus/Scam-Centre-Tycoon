extends Control

const UI = preload("res://Skrypty/ui_style.gd")
@onready var days = get_node("/root/Days")
@onready var mail = days.mail
var badge: Label
var launcher: Button
var overlay := CanvasLayer.new()
var shade := ColorRect.new()
var letter := false
var folder := 0
var selected := ""
var toast: Label
var motion: Tween
var scroll_y := 0
var list: ScrollContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	launcher = _button(self, "", Rect2(256, 658, 56, 56), _open)
	launcher.tooltip_text = "Poczta [M]"
	_envelope(launcher, Vector2(10, 17), 2)
	badge = _label(launcher, "", 33, -8, 20, UI.TEXT)
	badge.add_theme_stylebox_override("normal", UI.box(Color("c13340"), UI.DEEP))
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.custom_minimum_size = Vector2(28, 26)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast = _label(self, "", 0, 0, 20, UI.TEXT)
	toast.add_theme_stylebox_override("normal", UI.box(UI.PANEL, UI.GOLD))
	toast.size = Vector2(254, 44)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.hide()
	_envelope(toast, Vector2(10, 11), 2)
	overlay.layer = 35
	add_child(overlay)
	overlay.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color("030e29bd")
	shade.hide()
	mail.changed.connect(_refresh)
	mail.delivered.connect(_notify)
	days.replacing_state.connect(_close)
	get_parent().stats.visibility_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	launcher.visible = get_parent().stats.visible
	badge.visible = mail.unread() > 0
	badge.text = str(mail.unread())
	launcher.tooltip_text = "Poczta [M]   Do dziś: %d" % mail.due_today()


func _notify(id: String) -> void:
	if motion:
		motion.kill()
	toast.text = "      " + ("Nowy list" if mail.template_for(id).get("letter", false) else "Nowy e-mail")
	toast.position = Vector2(256, 644)
	toast.modulate.a = 1
	toast.show()
	motion = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_STOP)
	motion.tween_property(toast, "position:y", 598.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	motion.tween_interval(2)
	motion.tween_property(toast, "modulate:a", 0.0, 0.3)
	motion.tween_callback(toast.hide)


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if shade.visible and event.keycode in [KEY_ESCAPE, KEY_M]:
		_close()
	elif event.keycode == KEY_M and launcher.visible and not get_tree().paused:
		_open()
	else:
		return
	get_viewport().set_input_as_handled()


func _close() -> void:
	if shade.visible:
		shade.hide()
		days.release(self)
		launcher.release_focus()


func _exit_tree() -> void:
	_close()


func _open() -> void:
	if get_tree().paused and not shade.visible:
		return
	get_node("/root/Days").hold(self)
	shade.show()
	_switch(letter, 0)


func request_end() -> void:
	if not mail.due_today():
		days.end_day()
		return
	get_node("/root/Days").hold(self)
	shade.show()
	_clear()
	var box := _panel(shade, Rect2(340, 262, 600, 196), UI.BLUE)
	_label(box, "Dziś mija termin odpowiedzi", 28, 22, 20, UI.GOLD)
	_label(box, "Bez odpowiedzi sprawa potoczy się dalej.", 28, 66, 20, UI.TEXT)
	_button(box, "Otwórz pocztę", Rect2(24, 120, 246, 48), _urgent, true)
	_button(box, "Zakończ mimo to", Rect2(282, 120, 294, 48), _ignore)


func _urgent() -> void:
	for id in mail.messages:
		if mail.needs_reply(id) and mail.messages[id].due == mail.day:
			letter = mail.template_for(id).get("letter", false)
			folder = 1
			scroll_y = 0
			_render(id)
			return


func _ignore() -> void:
	_close()
	days.end_day()


func _clear() -> void:
	for child in shade.get_children():
		shade.remove_child(child)
		child.queue_free()


func _switch(channel: bool, mode: int) -> void:
	letter = channel
	folder = mode
	scroll_y = 0
	_render("")


func _select(id: String) -> void:
	scroll_y = list.scroll_vertical
	_render(id)


func _render(id: String) -> void:
	_clear()
	var ids := mail.messages.keys() as Array
	ids.reverse()
	var matching := []
	for key in ids:
		if mail.template_for(key).get("letter", false) != letter or mail.messages[key].archived != (folder == 2):
			continue
		if folder != 1 or mail.needs_reply(key):
			matching.append(key)
	selected = id if matching.has(id) else ""
	if selected.is_empty() and not matching.is_empty():
		selected = matching[0]
		for key in matching:
			if not mail.messages[key].read:
				selected = key
				break
	if not selected.is_empty():
		mail.read(selected)
	var frame := _panel(shade, Rect2(90, 60, 1100, 600), UI.BLUE)
	_envelope(frame, Vector2(22, 21), 2)
	_label(frame, "Poczta", 72, 20, 20, UI.TEXT)
	_button(frame, "E-maile (%d)" % mail.unread(0), Rect2(350, 12, 192, 42), _switch.bind(false, 0), not letter)
	_button(frame, "Listy (%d)" % mail.unread(1), Rect2(550, 12, 192, 42), _switch.bind(true, 0), letter)
	_button(frame, "X", Rect2(1044, 12, 42, 42), _close)
	var left := _panel(frame, Rect2(14, 66, 384, 520), UI.PANEL)
	for i in 3:
		_button(left, ["Odebrane", "Decyzje", "Archiwum"][i], Rect2(10 + 122 * i, 12, 120, 40), _switch.bind(letter, i), folder == i)
	list = ScrollContainer.new()
	list.position = Vector2(10, 64)
	list.size = Vector2(364, 444)
	list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(list)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 6)
	list.add_child(rows)
	for key in matching:
		var item: Dictionary = mail.messages[key]
		var data: Dictionary = mail.template_for(key)
		var b := _button(rows, "", Rect2(0, 0, 0, 92), _select.bind(key))
		b.custom_minimum_size.y = 92
		if key == selected:
			b.add_theme_stylebox_override("normal", UI.box(UI.BLUE, UI.GOLD))
		var prefix := "* " if not item.read else ""
		_label(b, prefix + data.from, 12, 8, 20, UI.GOLD if not item.read else UI.SKY)
		_label(b, data.subject, 12, 35, 20, UI.TEXT)
		var status := "Dzień %d" % item.day
		if mail.needs_reply(key):
			status += "   Do dnia %d" % item.due
		elif item.answer != -1:
			status += "   " + ("Po terminie" if item.answer == -2 else "Odpowiedziano")
		_label(b, status, 12, 62, 20, UI.GOLD if mail.needs_reply(key) else UI.MUTED)
	list.set_deferred("scroll_vertical", scroll_y)
	var page := _panel(frame, Rect2(410, 66, 676, 520), Color("f6e8c5") if letter else UI.PAPER)
	if selected.is_empty():
		_label(page, "Brak wiadomości w tym folderze", 130, 244, 20, UI.PANEL)
	else:
		_detail(page, selected)


func _detail(page: Control, id: String) -> void:
	var data: Dictionary = mail.template_for(id)
	var item: Dictionary = mail.messages[id]
	var ink := Color("783d2e") if letter else UI.PANEL
	_label(page, data.subject, 26, 22, 20, UI.INK)
	_label(page, "Od: " + data.from + "   /   Dzień %d" % item.day, 26, 56, 20, ink)
	if letter:
		var stamp := _label(page, " LIST ", 540, 27, 20, ink)
		stamp.add_theme_stylebox_override("normal", UI.box(Color.TRANSPARENT, ink))
		stamp.rotation = -0.09
		page.position.y += 14
		create_tween().tween_property(page, "position:y", 66.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var line := ColorRect.new()
	line.position = Vector2(26, 94)
	line.size = Vector2(624, 2)
	line.color = ink
	page.add_child(line)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(26, 116)
	scroll.size = Vector2(624, 386)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 6)
	scroll.add_child(content)
	var message: String = data.body
	if data.has("kind"):
		message += "\n\nSprawa %02d/%d · możliwa kontrola w dniu %d.\nJeśli kontrola się nie odbędzie, sprawa zostanie umorzona.\n\nDyżurny komisariatu" % [data.kind + 1, item.day, item.day + 2]
	var body := UI.label(content, message, 20, UI.INK)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	if mail.needs_reply(id):
		UI.label(content, "Odpowiedz do końca dnia %d" % item.due, 20, Color("972f24"))
		for i in data.choices.size():
			var choice: Dictionary = data.choices[i]
			var button := UI.action(content, choice.text, 0, 42)
			button.pressed.connect(_reply.bind(id, i))
			var hint := UI.label(content, choice.hint, 20, ink)
			hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		if item.answer != -1:
			var answer := "Termin minął bez odpowiedzi." if item.answer == -2 else "Odpowiedź: " + str(data.choices[int(item.answer)].text)
			var reply := UI.label(content, answer, 20, ink)
			reply.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var archive := UI.action(content, "Przywróć" if item.archived else "Archiwizuj", 202, 44)
		archive.size_flags_horizontal = Control.SIZE_SHRINK_END
		archive.pressed.connect(_archive.bind(id))


func _reply(id: String, option: int) -> void:
	if mail.answer(id, option):
		folder = 0
		_render(id)


func _archive(id: String) -> void:
	mail.archive(id)
	_render("")


func _panel(parent: Node, rect: Rect2, color: Color) -> Panel:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	UI.panel(panel, color)
	parent.add_child(panel)
	return panel


func _label(parent: Node, title: String, x: int, y: int, px: int, color: Color) -> Label:
	var label := UI.label(parent, title, px, color)
	label.position = Vector2(x, y)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _button(parent: Node, title: String, rect: Rect2, action: Callable, active := false) -> Button:
	var b := Button.new()
	b.position = rect.position
	b.size = rect.size
	b.text = title
	UI.button(b, UI.GOLD if active else UI.TILE, UI.DEEP if active else UI.TEXT)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _envelope(parent: Control, pos: Vector2, scale_px: int) -> void:
	var icon := Control.new()
	icon.position = pos
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)
	icon.draw.connect(func():
		icon.draw_rect(Rect2(0, 0, 18 * scale_px, 12 * scale_px), UI.DEEP)
		icon.draw_rect(Rect2(scale_px, scale_px, 16 * scale_px, 10 * scale_px), UI.PAPER)
		for i in 8:
			for x in [i + 1, 16 - i]:
				icon.draw_rect(Rect2(x * scale_px, (2 + floori(i * 0.75)) * scale_px, scale_px, scale_px), UI.PANEL)
	)
