extends Panel

const UI = preload("res://Skrypty/ui_style.gd")
@onready var levels = get_node("/root/Levels")
var title: Label
var counter: Label
var progress := ProgressBar.new()
var notice: Label
var animation: Tween
var pending_xp := 0
var promoted_in_batch := false


func _ready() -> void:
	position = Vector2(0, 62)
	UI.panel(self)
	title = UI.label(self, "", 20, UI.GOLD)
	title.position = Vector2(41, 7)
	counter = UI.label(self, "", 20, UI.TEXT)
	counter.position = Vector2(10, 52)
	counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	progress.show_percentage = false
	progress.position = Vector2(10, 34)
	progress.add_theme_stylebox_override("background", UI.box(UI.EDGE, UI.DEEP, 3))
	progress.add_theme_stylebox_override("fill", UI.box(UI.GOLD, Color.TRANSPARENT, 2))
	add_child(progress)
	notice = UI.label(self, "", 20, UI.GOLD)
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.mouse_filter = MOUSE_FILTER_IGNORE
	notice.hide()
	levels.changed.connect(_refresh)
	levels.experience_gained.connect(_notify)
	get_node("/root/Days").replacing_state.connect(_clear_notice)
	_refresh()


func _refresh() -> void:
	title.text = "Poziom %d" % levels.level
	counter.text = "%d / %d XP" % [levels.experience, levels.experience_required]
	size = Vector2(maxf(162, maxf(counter.get_minimum_size().x + 20, title.get_minimum_size().x + 52)), 82)
	counter.size.x = size.x - 20
	progress.size = Vector2(size.x - 20, 13)
	progress.max_value = levels.experience_required
	progress.value = levels.experience


func _clear_notice() -> void:
	if animation:
		animation.kill()
	notice.hide()
	pending_xp = 0
	promoted_in_batch = false


func _notify(amount: int, promoted: bool) -> void:
	if animation:
		animation.kill()
	pending_xp += amount
	promoted_in_batch = promoted_in_batch or promoted
	promoted = promoted_in_batch
	notice.text = "+%d XP" % pending_xp
	if promoted:
		notice.text += "\nAwans! Poziom %d" % levels.level
	notice.add_theme_stylebox_override("normal", UI.box(UI.PANEL, UI.GOLD if promoted else UI.SKY))
	notice.size = Vector2(maxf(size.x, notice.get_minimum_size().x + 20), 62 if promoted else 36)
	notice.position = Vector2(0, 103)
	notice.modulate.a = 1.0
	notice.show()
	animation = create_tween()
	animation.tween_property(notice, "position:y", 88.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	animation.tween_interval(2.5 if promoted else 1.3)
	animation.tween_property(notice, "modulate:a", 0.0, 0.4)
	animation.tween_callback(_clear_notice)


func _draw() -> void:
	var star := ["....#....", "...###...", "...###...", "#########", ".#######.", "..#####..", "..#####..", ".###.###.", ".#.....#."]
	for y in star.size():
		for x in star[y].length():
			if star[y][x] == "#":
				draw_rect(Rect2(10 + x * 3, 5 + y * 3, 3, 3), UI.GOLD if y < 5 else Color("ff993e"))
