extends CanvasLayer

const UI = preload("res://Skrypty/ui_style.gd")


func show_arrest() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_node("/root/Days").hold(self)
	var shade := ColorRect.new()
	add_child(shade)
	shade.color = Color("030e29ee")
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := _box(shade, Rect2(0, 0, 608, 242), UI.PANEL)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	_badge(card)
	_label(card, "Zatrzymanie", 88, 16, Color("ff8989"), 40)
	_label(card, "Podejrzenia osiągnęły 100%. Koniec gry.", 24, 104, UI.TEXT)
	var finish := UI.action(card, "Zakończ grę", 560, 50)
	finish.position = Vector2(24, 166)
	finish.pressed.connect(get_tree().quit)


func _percent(value: float) -> String:
	return ("%.1f%%" % value).replace(".", ",")


func _box(parent: Control, rect: Rect2, color: Color) -> Panel:
	var panel := Panel.new()
	parent.add_child(panel)
	panel.position = rect.position
	panel.size = rect.size
	UI.panel(panel, color)
	return panel


func _label(parent: Control, title: String, x: int, y: int, color: Color, px := 20) -> Label:
	var label := UI.label(parent, title, px, color)
	label.position = Vector2(x, y)
	return label


func _right(parent: Control, title: String, y: int, color: Color, px := 20) -> Label:
	var label := _label(parent, title, 0, y, color, px)
	label.size.x = parent.size.x - 18
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return label


func _rect(parent: Control, rect: Rect2, color: Color) -> void:
	var block := ColorRect.new()
	block.position = rect.position
	block.size = rect.size
	block.color = color
	parent.add_child(block)


func _badge(parent: Control) -> void:
	var rows := ["...XXX...", "XXXoooXXX", "Xooo*oooX", "Xoo***ooX", "Xo*****oX", "Xoo***ooX", ".Xo*o*oX.", "..XoooX..", "...XoX...", "....X...."]
	var palette := {"X": UI.DEEP, "o": UI.PANEL, "*": UI.GOLD}
	for y in rows.size():
		for x in rows[y].length():
			var key: String = rows[y][x]
			if palette.has(key):
				_rect(parent, Rect2(23 + 5 * x, 14 + 5 * y, 5, 5), palette[key])
