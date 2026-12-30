@tool
extends Control
class_name TalentTree

const UI = preload("res://Skrypty/ui_style.gd")
const Progress = preload("res://Scripts/talent_progress.gd")
const BOARD := Vector2(1100, 560)
var progress := Progress.new()
var feedback := ""
var message_timer: Timer


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	mouse_force_pass_scroll_events = false
	resized.connect(queue_redraw)
	if has_node("Close"):
		UI.button($Close, UI.TILE, UI.TEXT, 16)
	if Engine.is_editor_hint():
		return
	progress = ScamManager.economy.talents
	$Close.pressed.connect(close)
	message_timer = Timer.new()
	message_timer.one_shot = true
	add_child(message_timer)
	message_timer.timeout.connect(func():
		feedback = ""
		queue_redraw()
	)
	for slot in get_children():
		if slot is TalentSlot:
			slot.requested.connect(_change)
	progress.changed.connect(_refresh)
	visibility_changed.connect(_refresh)
	_refresh()


func close() -> void:
	if get_tree().current_scene == self:
		get_tree().change_scene_to_file("res://Sceny/Test.tscn")
	else:
		hide()


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and get_tree().current_scene == self and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("LeftMouse") and not Rect2((size - BOARD) / 2, BOARD).has_point(event.position):
		accept_event()
		close()


func _refresh() -> void:
	if visible:
		for slot in get_children():
			if slot is TalentSlot:
				slot.refresh(progress)
		queue_redraw()


func _change(index: int, delta: int) -> void:
	feedback = ""
	if delta > 0 and not progress.unlocked(index):
		var missing := PackedStringArray()
		for parent in Progress.REQUIRES[index]:
			if progress.ranks[parent] == 0:
				missing.append(Progress.TITLES[parent])
		feedback = "Najpierw odblokuj: " + ", ".join(missing)
	elif delta > 0 and progress.ranks[index] == Progress.LIMITS[index]:
		feedback = "Ten talent ma już maksymalny poziom."
	elif delta > 0 and progress.available() == 0:
		feedback = "Brakuje punktów. Praca zespołu odblokuje kolejne."
	elif delta < 0 and not progress.can_refund(index):
		feedback = "Najpierw cofnij zależne talenty." if progress.ranks[index] else "Brak punktów do zwrotu."
	else:
		progress.change(index, delta)
	if not feedback.is_empty():
		message_timer.start(2.4)
	queue_redraw()


func _text(at: Vector2, value: String, px: int, ink: Color, width := -1.0) -> void:
	draw_string(UI.PixelFont.get_font(), at, value, HORIZONTAL_ALIGNMENT_LEFT, width, px, ink)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("080f1ade"))
	draw_set_transform((size - BOARD) / 2, 0.0)
	draw_style_box(UI.box(UI.NAVY, UI.EDGE, 12), Rect2(Vector2.ZERO, BOARD))
	_text(Vector2(36, 54), "Rozwój biura", 30, UI.TEXT)
	_text(Vector2(252, 51), "Każdy poziom kosztuje 1 punkt.", 17, UI.MUTED)
	draw_style_box(UI.box(Color("294c50")), Rect2(737, 25, 187, 38))
	_text(Vector2(751, 50), "Wolne punkty  %d" % progress.available(), 18, UI.MINT)
	draw_line(Vector2(36, 85), Vector2(1064, 85), UI.TILE, 2)
	_text(Vector2(36, 120), "01   WYDAJNOŚĆ", 18, UI.MINT)
	_text(Vector2(36, 310), "02   WARUNKI PRACY", 18, UI.GOLD)
	_text(Vector2(828, 214), "03   SYNERGIA", 18, Color("c2abff"))
	for branch in 2:
		var y: float = 199.0 + branch * 190
		var accent := UI.MINT if branch == 0 else UI.GOLD
		for i in 3:
			var x: float = 272.0 + i * 264
			var ink := accent if progress.ranks[branch * 4 + i] > 0 else UI.EDGE
			if i < 2:
				draw_line(Vector2(x, y), Vector2(x + 28, y), ink, 3)
				draw_rect(Rect2(x + 10, y - 4, 8, 8), ink)
			else:
				var target: int = 272 + branch * 44
				draw_polyline(PackedVector2Array([Vector2(x, y), Vector2(x + 14, y),
					Vector2(x + 14, target), Vector2(x + 28, target)]), ink, 3)
	draw_line(Vector2(36, 477), Vector2(1064, 477), UI.TILE, 2)
	var completed := progress.work >= (Progress.capacity() - Progress.START) * Progress.PER_POINT
	var fraction := Progress.PER_POINT if completed else progress.work % Progress.PER_POINT
	var caption := "Wszystkie punkty zdobyte" if completed else "Praca zespołu    %d / %d s" % [fraction, Progress.PER_POINT]
	_text(Vector2(36, 508), caption, 17, UI.TEXT)
	draw_style_box(UI.box(UI.TILE), Rect2(36, 522, 380, 7))
	if fraction > 0:
		draw_style_box(UI.box(UI.MINT), Rect2(36, 522, 380.0 * fraction / Progress.PER_POINT, 7))
	if feedback.is_empty():
		_text(Vector2(500, 520), "LPM  Rozwiń talent     PPM  Zwróć punkt     Esc  Wróć", 18, UI.MUTED)
	else:
		_text(Vector2(516, 520), feedback, 15, UI.GOLD, 548)
