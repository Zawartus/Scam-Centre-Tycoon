extends Node2D

# Stan wyłącznie wizualny. Zmiana ikony nie modyfikuje statystyk.
enum Kind { NONE, ENERGY, MOOD, COMFORT, HEART }
const ART := preload("res://Assety/Workers/worker_art.tres")
const INK := Color("433649")
const PAPER := Color("fffae5")
const BOB := [0, -1, -2, -2, -1, 0, 0, 0]
const HINT_DURATION := 2.4

var kind := Kind.NONE
var compact := false
var _tail := 0
var _left := 0.0
var _age := 0.0
var _frame := 0
var _last_steps := -1
var _comfort := -1.0


func _ready() -> void:
	z_index = 2
	texture_filter = TEXTURE_FILTER_NEAREST
	hide()


func set_compact(enabled: bool) -> void:
	if compact == enabled:
		return
	compact = enabled
	scale = Vector2.ONE * (0.75 if compact else 1.0)
	queue_redraw()


func clear() -> void:
	_last_steps = -1
	_comfort = -1.0
	_set_kind(Kind.NONE)


func sync(worker: WorkerData) -> void:
	if not worker or not worker.has_workplace():
		clear()
		return
	var improved := _comfort >= 0 and _comfort < 70 and worker.komfort >= 70
	var tick := _last_steps >= 0 and _last_steps != worker.work_steps
	_last_steps = worker.work_steps
	_comfort = worker.komfort
	if worker.is_tired():
		_set_kind(Kind.ENERGY)
	elif worker.hapiness < 40:
		_set_kind(Kind.MOOD)
	elif worker.komfort < 50:
		_set_kind(Kind.COMFORT)
	elif improved:
		_set_kind(Kind.HEART, HINT_DURATION)
	elif tick and worker.komfort < 70 and (worker.work_steps + worker.employee_id) % 6 == 0:
		# Krótka podpowiedź co 6 kroków pracy, z przesunięciem zależnym od osoby.
		_set_kind(Kind.COMFORT, HINT_DURATION)
	elif _left <= 0 or (kind == Kind.HEART and worker.komfort < 70):
		_set_kind(Kind.NONE)


func _set_kind(value: Kind, duration := 0.0) -> void:
	_left = duration
	if kind == value:
		return
	kind = value
	_age = 0.0
	_frame = 0
	visible = kind != Kind.NONE
	queue_redraw()


func advance(delta: float, mirrored: bool) -> void:
	if kind == Kind.NONE:
		return
	if _left > 0:
		_left -= delta
		if _left <= 0:
			_set_kind(Kind.NONE)
			return
	_age += delta
	var step := floori(_age * 5.0) % BOB.size()
	if step != _frame:
		_frame = step
		queue_redraw()
	var rise := maxi(0, 3 - floori(_age * 22))
	var x := 7.0 if mirrored else -7.0
	var tail := 0
	if compact:
		# Środek biurka ma stały odstęp od sąsiadów, nawet po odbiciu.
		x = -get_parent().position.x
		tail = 7 if mirrored else -7
	if tail != _tail:
		_tail = tail
		queue_redraw()
	position = Vector2(x, -11 + BOB[_frame] + rise)


func _draw() -> void:
	if kind == Kind.NONE:
		return
	# Schodkowy obrys, cień i ogonek kończący się nad głową.
	_box(-10, -23, 20, 20, INK)
	_box(-12, -21, 24, 16, INK)
	_box(-13, -19, 26, 12, INK)
	_box(_tail - 4, -4, 8, 3, INK)
	_box(_tail - 2, -1, 4, 2, INK)
	_box(-9, -22, 18, 18, Color("c9bed1"))
	_box(-11, -20, 22, 14, PAPER)
	_box(-12, -18, 24, 10, PAPER)
	_box(-9, -22, 18, 16, PAPER)
	_box(_tail - 3, -6, 6, 4, PAPER)
	_box(_tail - 1, -2, 2, 2, PAPER)
	var custom: Texture2D = [null, ART.energy_icon, ART.mood_icon, ART.comfort_icon, ART.heart_icon][kind]
	if custom:
		draw_texture_rect(custom, Rect2(-8, -21, 16, 16), false)
		return
	match kind:
		Kind.ENERGY:
			_battery()
		Kind.MOOD:
			_face()
		Kind.COMFORT:
			_plant()
		Kind.HEART:
			_heart()


func _box(x: int, y: int, w: int, h: int, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)


func _battery() -> void:
	_box(-7, -20, 4, 2, INK)
	_box(-9, -18, 8, 12, INK)
	_box(-8, -17, 6, 10, Color("877983"))
	_box(-8, -11, 6, 4, Color("d64a43") if _frame < 5 else Color("ff964c"))
	_box(-7, -11, 4, 1, Color("ffbf68"))
	_box(2, -20, 6, 9, INK)
	_box(3, -11, 4, 1, INK)
	_box(3, -19, 4, 6, Color("ffcf11"))
	_box(4, -13, 2, 2, Color("ffcf11"))
	_box(3, -9, 4, 4, INK)
	_box(4, -8, 2, 2, Color("ffcf11"))


func _face() -> void:
	_box(-5, -20, 10, 14, INK)
	_box(-7, -18, 14, 10, INK)
	_box(-4, -19, 8, 12, Color("ee9845"))
	_box(-6, -17, 12, 8, Color("ffd365"))
	_box(-4, -19, 8, 10, Color("ffd365"))
	for x in [-4, 2]:
		_box(x, -16, 2, 1 if _frame == 4 else 3, INK)
	_box(-2, -12, 4, 1, INK)
	_box(-3, -11, 1, 2, INK)
	_box(2, -11, 1, 2, INK)


func _plant() -> void:
	_box(-1, -18, 2, 8, Color("406044"))
	var sway := 1 if _frame < 4 else 0
	_box(0, -18, 3, 2, Color("406044"))
	for x in [-6, 1]:
		var y := -16 if x < 0 else -20
		_box(x + sway, y, 5, 4, Color("47724b"))
		_box(x + sway, y, 4, 2, Color("99cc49"))
		_box(x + 1 + sway, y - 1, 3, 1, Color("bad859"))
	_box(-6, -12, 12, 3, INK)
	_box(-4, -9, 8, 4, INK)
	_box(-5, -11, 10, 1, Color("ffb762"))
	_box(-3, -9, 6, 3, Color("bf6942"))


func _heart() -> void:
	var widths := [5, 6, 7, 7, 7, 6, 5, 4, 3, 2, 1]
	var lift := 1 if _frame in [1, 3] else 0
	for y in widths.size():
		var w: int = widths[y]
		_box(-w, -18 + y - lift, w * 2, 1, Color("a13c51"))
		if w > 1:
			_box(1 - w, -18 + y - lift, w * 2 - 2, 1, Color("ef5960"))
	_box(-2, -18 - lift, 4, 1, PAPER)
	_box(-1, -17 - lift, 2, 1, PAPER)
	_box(-5, -16 - lift, 3, 2, Color("ffa891"))
