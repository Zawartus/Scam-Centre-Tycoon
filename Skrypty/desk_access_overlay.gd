extends Control

# Warstwa HUD nie przechwytuje myszy. Znaczniki leżą przy stopie biurka,
# dzięki czemu nie zasłaniają siedzącej postaci ani dymka potrzeb.
const UI = preload("res://Skrypty/ui_style.gd")
const Hint = preload("res://Grid/grid_cell.gd").Hint
const MINT := Color("87edbf")
var closed := {}
var newly_closed: Array = []
var reopened: Array = []
var game
var heading: Label
var detail: Label
var banner := Panel.new()
var status_icon: Label
var _tag := UI.box(UI.GOLD, UI.DEEP, 5, 2)


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter = TEXTURE_FILTER_NEAREST
	add_child(banner)
	banner.mouse_filter = MOUSE_FILTER_IGNORE
	banner.size = Vector2(456, 58)
	status_icon = UI.label(banner, "", 26, UI.DEEP)
	status_icon.size = Vector2(36, 36)
	status_icon.position = Vector2(12, 11)
	status_icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading = UI.label(banner, "", 20, UI.GOLD)
	heading.position = Vector2(61, 6)
	detail = UI.label(banner, "", 16, UI.TEXT)
	detail.position = Vector2(61, 31)
	for label in [status_icon, heading, detail]:
		label.mouse_filter = MOUSE_FILTER_IGNORE
	resized.connect(_arrange)
	_arrange()


func _arrange() -> void:
	banner.position = Vector2(roundf((size.x - 312 - banner.size.x) / 2), 6)
	queue_redraw()


func refresh(office) -> void:
	game = office
	closed.clear()
	newly_closed.clear()
	reopened.clear()
	visible = game.catalog.visible and not game.picker.visible
	queue_redraw()
	if not visible:
		return
	var before: Dictionary = game.walks.closed_desks()
	var preview: bool = game.object != null and game.isValid and not game.objectCells.is_empty()
	closed = game.walks.closed_desks(game.object, game.objectCells) if preview else before
	for desk in closed:
		if not before.has(desk):
			newly_closed.append(desk)
	for desk in before:
		if not closed.has(desk):
			reopened.append(desk)
	banner.visible = not closed.is_empty() or not reopened.is_empty()
	if not banner.visible:
		return
	var tint := UI.GOLD
	var message := "Zostaw wolne pole przy boku biurka."
	if not newly_closed.is_empty():
		for cell in game.objectCells:
			cell.show_hint(Hint.CAUTION)
		var desk = newly_closed[0]
		if newly_closed.size() > 1:
			heading.text = "Zamkniesz dojście do biurek (%d)" % newly_closed.size()
		elif desk == game.object:
			heading.text = "Tu nie ma dojścia do biurka"
		else:
			heading.text = "Zamkniesz dojście do biurka %d" % desk.workplace_id
		message = "Wybierz inne pole lub postaw mimo to."
	elif not reopened.is_empty():
		tint = MINT
		heading.text = "Przywrócisz dojście do biurka %d" % reopened[0].workplace_id
		if reopened.size() > 1:
			heading.text = "Przywrócisz dojście do biurek (%d)" % reopened.size()
		message = "Po przeniesieniu droga będzie wolna."
	elif closed.size() == 1:
		heading.text = "Brak dojścia do biurka %d" % closed.keys()[0].workplace_id
	else:
		heading.text = "Biurka bez dojścia   %d" % closed.size()
	detail.text = message
	status_icon.text = "!" if tint == UI.GOLD else "+"
	status_icon.add_theme_stylebox_override("normal", UI.box(tint, UI.DEEP, 5))
	heading.add_theme_color_override("font_color", tint)
	banner.add_theme_stylebox_override("panel", UI.box(UI.PANEL, tint, 6, 2))


func _draw() -> void:
	var font: Font = UI.PixelFont.get_font()
	if game and game.advised_desk > 0:
		for item in game.placed_furniture:
			if game._is_workplace(item) and item.workplace_id == game.advised_desk and not closed.has(item):
				var p: Vector2 = item.get_global_transform_with_canvas().origin + Vector2(-46, 3)
				draw_style_box(_tag, Rect2(p.round(), Vector2(92, 24)))
				draw_string(font, p.round() + Vector2(0,17), "Biurko %02d" % item.workplace_id, HORIZONTAL_ALIGNMENT_CENTER, 92, 16, UI.DEEP)
				break
	for desk in closed:
		if not is_instance_valid(desk):
			continue
		var cell: int = closed[desk]
		var point: Vector2 = game.get_canvas_transform() * game.walks.points[cell]
		var id: int = desk.workplace_id
		var caption := "!  %d" % id if id > 0 else "!"
		var width := 28 if id <= 0 else maxi(42, ceili(font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x)+12)
		var p := (point + Vector2(-width * 0.5, 2)).round()
		draw_style_box(_tag, Rect2(p, Vector2(width, 24)))
		draw_string(font, p + Vector2(0, 17), caption, HORIZONTAL_ALIGNMENT_CENTER, width, 16, UI.DEEP)
