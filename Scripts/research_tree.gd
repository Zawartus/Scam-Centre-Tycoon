@tool
extends TextureButton
class_name TalentSlot

signal requested(index: int, delta: int)
const UI = preload("res://Skrypty/ui_style.gd")
const Progress = preload("res://Scripts/talent_progress.gd")
const GLYPHS := [
	["....##....", "..######..", "##########", "..######.#", "....##...#", "..#....#..", "..######..", "...####..."],
	["....##....", "..######..", ".##....##.", ".#..##..#.", "###.##.###", ".#......#.", ".##....##.", "..######..", "....##...."],
	[".....###..", "....###...", "...###....", "..######..", "...####...", "....##....", "...##.....", "..##......", ".#........"],
	["....##....","....##....","...####...","##########",".########.","..######..","..######..",".###..###.",".##....##."],
	["..#####...", "..######..", "..######..", "...####...", ".########.", ".########.", "....##....", "..######..", ".##....##."],
	["...###....", "..###.....", ".###...#..", ".###..###.", ".###...#..", ".####.....", "..#####..#", "...######.", "....####.."],
	["..#..#....", "...#..#...", "..........", ".########.", ".######.##", ".######.##", "..#######.", "...###....", "#########."]
]
const LOCK := ["...####...", "..##..##..", "..##..##..", ".########.", ".###..###.", ".###..###.", ".########.", ".########."]
@export var talent_id := "Skill1"
var index: int:
	get:
		return clampi(talent_id.to_int() - 1, 0, Progress.LIMITS.size() - 1)
var level := 0
var unlocked := true
var affordable := true


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	unlocked = Progress.REQUIRES[index].is_empty()
	if Engine.is_editor_hint():
		return
	pressed.connect(func(): requested.emit(index, 1))
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		requested.emit(index, -1)
		accept_event()


func refresh(progress: Progress) -> void:
	level = progress.ranks[index]
	unlocked = progress.unlocked(index)
	affordable = progress.available() > 0
	var missing := PackedStringArray()
	for parent in Progress.REQUIRES[index]:
		if progress.ranks[parent] == 0:
			missing.append(Progress.TITLES[parent])
	tooltip_text = Progress.TITLES[index] + "  •  " + Progress.EFFECTS[index]
	if Progress.LIMITS[index] > 1:
		tooltip_text += " za poziom"
	if not unlocked:
		tooltip_text += "\nWymaga: " + ", ".join(missing)
	elif level > 0 and not progress.can_refund(index):
		tooltip_text += "\nNajpierw cofnij zależne talenty."
	elif not affordable and level < Progress.LIMITS[index]:
		tooltip_text += "\nZdobądź kolejny punkt lub cofnij inny talent."
	queue_redraw()


func _draw() -> void:
	var accent := UI.GOLD if index >= 4 else UI.MINT
	if index == 3:
		accent = Color("c2abff")
	var hovered := is_hovered() or has_focus()
	var ink := accent if unlocked else UI.MUTED
	var fill := UI.PANEL if unlocked else UI.DEEP
	if level > 0:
		fill = fill.lerp(accent, 0.1)
	if hovered:
		fill = fill.lightened(0.06)
	var border := ink if hovered or level > 0 else (UI.EDGE if unlocked else UI.TILE)
	draw_style_box(UI.box(fill, border, 9, 2 if level > 0 else 1), Rect2(Vector2.ZERO, size))
	draw_style_box(UI.box(ink.darkened(0.69)), Rect2(14, 14, 40, 40))
	# Widoczna ikona opisuje również talent, którego jeszcze nie można kupić.
	var glyph: Array = GLYPHS[index]
	for y in glyph.size():
		for x in glyph[y].length():
			if glyph[y][x] == "#":
				draw_rect(Rect2(19 + 3*x, 20 + 3*y, 3, 3), ink)
	var font := UI.PixelFont.get_font()
	draw_string(font, Vector2(65, 30), Progress.TITLES[index], HORIZONTAL_ALIGNMENT_LEFT, 164, 18, UI.TEXT if unlocked else UI.MUTED)
	var limit: int = Progress.LIMITS[index]
	var caption := "Poziom %d / %d" % [level, limit]
	if not unlocked:
		caption = "Zablokowany"
	elif level == limit:
		caption = "Maksymalny poziom"
	draw_string(font, Vector2(65, 49), caption, HORIZONTAL_ALIGNMENT_LEFT, 164, 14, ink)
	draw_string(font, Vector2(15, 79), Progress.EFFECTS[index], HORIZONTAL_ALIGNMENT_LEFT, 212, 15, UI.TEXT if unlocked else UI.MUTED)
	var width := (156.0 - (limit - 1) * 5) / limit
	for i in limit:
		draw_style_box(UI.box(ink if level > i else UI.EDGE, Color.TRANSPARENT, 2), Rect2(16 + i*(width+5), 102, width, 6))
	if not unlocked:
		for y in LOCK.size():
			for x in LOCK[y].length():
				if LOCK[y][x] == "#":
					draw_rect(Rect2(196 + 2*x, 95 + 2*y, 2, 2), UI.MUTED)
		return
	var action := "+" if affordable else "–"
	if level == limit:
		action = "✓"
	var bright := unlocked and (affordable or level == limit)
	draw_style_box(UI.box(ink if bright else UI.TILE), Rect2(191, 91, 30, 26))
	draw_string(font, Vector2(191, 110), action, HORIZONTAL_ALIGNMENT_CENTER, 30, 18, UI.DEEP if bright else UI.MUTED)
