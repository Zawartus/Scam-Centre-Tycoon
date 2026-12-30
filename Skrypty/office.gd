extends Node2D

# Podłoga ma 409 x 205 px. Dwie połówki ściany spotykają się w osi pokoju.
const FLOOR := preload("res://Assety/Map_layers/floorbase.png")
const WALL := preload("res://Assety/Map_layers/wall.png")
const RIM := Color("786f82")
const WORN := Color("877e92")
const Details = preload("res://Skrypty/office_details.gd")
const WINDOWS := [26, 114]
const CLOCK := Vector2(338, 42)
var window: Texture2D
var noticeboard: Texture2D
var dial: Texture2D
var clock_step := 0
var focused := Vector2.INF
@onready var grid: GridContainer = $"../Grid_Node_2D/Grid"


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	var details := Details.new()
	window = details.window()
	noticeboard = details.noticeboard()
	dial = details.dial()
	ScamManager.economy.changed.connect(_time_changed)
	_time_changed()
	grid.resized.connect(queue_redraw)
	grid.visibility_changed.connect(queue_redraw)


func highlight(point: Vector2) -> void:
	if point != focused:
		focused = point
		queue_redraw()


func _time_changed() -> void:
	var step := floori(ScamManager.economy.elapsed / 5.0)
	if clock_step != step:
		clock_step = step
		queue_redraw()


func _draw() -> void:
	var grid_transform := grid.get_global_transform()
	var rear := grid_transform.origin
	var right := grid_transform * Vector2(grid.size.x, 0)
	var front := grid_transform * grid.size
	var left := grid_transform * Vector2(0, grid.size.y)
	var scale_px := Vector2(right.x - left.x, front.y - rear.y) / FLOOR.get_size()
	draw_set_transform(Vector2(left.x, rear.y), 0.0, scale_px)
	# Podest złożony z tych samych rombów co podłoga.
	draw_texture(FLOOR, Vector2(0, 10), Color("171327b0"))
	draw_texture(FLOOR, Vector2(0, 7), Color("4a4664"))
	draw_texture(FLOOR, Vector2(0, 5), Color("645977"))
	draw_texture(FLOOR, Vector2(0, 2), RIM)
	draw_texture(FLOOR, Vector2(0, 1), Color("8a8097"))
	draw_texture(FLOOR, Vector2.ZERO)
	# Symetria bez obracania grafiki ściany lub siatki.
	for side in [1, -1]:
		var origin := Vector2(left.x if side == 1 else right.x, rear.y)
		draw_set_transform(origin, 0.0, scale_px * Vector2(side, 1))
		for i in 102:
			var p := Vector2(i * 2, 102 - i)
			draw_rect(Rect2(p, Vector2(2, 3)), Color("82758966"))
			draw_rect(Rect2(p, Vector2(2, 1)), Color("71677c"))
		draw_texture(WALL, Vector2(-4, -53))
		_wall_marks(side)
	draw_set_transform(Vector2(left.x, rear.y), 0.0, scale_px)
	_floor_marks()
	for x in WINDOWS:
		draw_texture(window, Vector2(x, 30 - x / 2))
		if not grid.is_visible_in_tree():
			_sun(x)
	draw_texture(noticeboard, Vector2(244, -21))
	draw_texture(dial, CLOCK - Vector2(12, 18))
	var hand := Vector2.UP.rotated(TAU * clock_step / 12.0)
	for i in 8:
		var step := (hand * i).round()
		draw_rect(Rect2(CLOCK + Vector2(step.x, step.y + floorf(step.x / 2.0)) - Vector2.ONE, Vector2(2, 2)), Color("ce5254"))
	if grid.is_visible_in_tree():
		draw_set_transform_matrix(grid_transform)
		_build_grid()
	elif focused.is_finite():
		# Podświetlenie pod nogami biurka, a nie na ekranie komputera.
		draw_set_transform(focused, 0)
		var gold := Color("ffe28a")
		for i in 4:
			var corner := Vector2(0, -84).rotated(i * PI / 2)
			var next := corner.rotated(PI / 2)
			var edge := PackedVector2Array()
			for t in [0.0, 0.26, 0.74, 1.0]:
				edge.append(corner.lerp(next, t) * Vector2(1, 0.5))
			draw_multiline(edge, Color("594256"), 7)
			draw_multiline(edge, gold, 4)


# Światło pada z lewej ściany, po stronie pól z premią światła dziennego.
func _sun(x: int) -> void:
	for pane in [6, 24, 42]:
		for i in 16:
			var start := Vector2(x + pane + 24, 102 - (x + pane) / 2.0 + 12)
			var color := Color("ffedc1", 0.19 - i * 0.007)
			for j in 7:
				draw_rect(Rect2(start + Vector2(2*(i+j), i-j), Vector2(2, 2)), color)


func _wall_marks(side: int) -> void:
	var marks := [20, 77, 102, 158, 196] if side == 1 else [35, 92, 113, 172]
	for x: int in marks:
		var y := 86 - floori(x * 0.5) - (x % 13)
		var width := 1 + x % 4
		for i in width:
			var p := Vector2(x+i*2, y-i)
			draw_rect(Rect2(p, Vector2(2, 2)), Color("a69fb0"))
			draw_rect(Rect2(p + Vector2.DOWN*2, Vector2(2, 1)), Color("cdc7d4"))
		if x % 2 == 0:
			draw_rect(Rect2(x+2, y-2, 3, 2), Color("aaa2b3"))


func _floor_marks() -> void:
	# Stałe ziarno zachowuje deseń przy każdym przełączeniu widoku.
	var rng := RandomNumberGenerator.new()
	rng.seed = 152
	for index in 72:
		var a := rng.randi_range(1, 96)
		var b := rng.randi_range(1, 96)
		var p := Vector2(204 + 2*(a-b), a+b)
		draw_rect(Rect2(p, Vector2(2, 1)), WORN)
		if index % 3 == 0:
			draw_rect(Rect2(p + Vector2(-1, 1), Vector2(1, 2)), Color("908598"))
			draw_rect(Rect2(p + Vector2(2, 0), Vector2(1, 1)), Color("b0a5b8"))


func _build_grid() -> void:
	draw_rect(Rect2(Vector2.ZERO, grid.size), Color("564e7020"))
	var pitch := Vector2(grid.cellWidth, grid.cellHeight) + Vector2.ONE * float(grid.borderSize)
	for i in range(1, grid.columns):
		var x := i * pitch.x - float(grid.borderSize) * 0.5
		draw_line(Vector2(x, 0), Vector2(x, grid.size.y), Color("eee7faab"), 1.8)
	for i in range(1, grid.height):
		var y := i * pitch.y - float(grid.borderSize) * 0.5
		draw_line(Vector2(0, y), Vector2(grid.size.x, y), Color("eee7faab"), 1.8)
