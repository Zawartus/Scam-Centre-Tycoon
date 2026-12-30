extends Node2D
# Dekoracja świata. Wszystkie wymiary wynikają z tej samej siatki co budowanie.
@onready var grid: GridContainer = $"../Grid_Node_2D/Grid"
const INK := Color("28293c")
const DOWN := Vector2.DOWN


func _ready() -> void:
	grid.resized.connect(queue_redraw)
	grid.visibility_changed.connect(queue_redraw)


var preview_cell: Control
var preview_item: Sprite2D


func _process(_delta: float) -> void:
	if not grid.is_visible_in_tree():
		return
	var game = get_parent()
	if preview_cell != game.targetCell or preview_item != game.object:
		preview_cell = game.targetCell
		preview_item = game.object
		queue_redraw()


func _draw() -> void:
	var tr := grid.get_global_transform()
	var a := tr.origin
	var b := tr * Vector2(grid.size.x, 0)
	var c := tr * grid.size
	var d := tr * Vector2(0, grid.size.y)
	for i in range(7, 0, -1):
		var shadow := PackedVector2Array([a, b, c, d])
		draw_colored_polygon(Transform2D(0, Vector2(0, 30 + 4 * i)) * shadow, Color("10162928"))
	_edge(d, c, Color("9b6855"))
	_edge(c, b, Color("744f4a"))
	draw_set_transform_matrix(tr)
	_floor()
	# Ściany mają pionową oś Y i wspólną krawędź z podłogą.
	var left := Transform2D((a - d) / 592.0, DOWN, d)
	var right := Transform2D((b - a) / 592.0, DOWN, a)
	draw_set_transform_matrix(left)
	_wall(true)
	_window(46, 1)
	_window(314, 3)
	_clock(286, -106)
	draw_set_transform_matrix(right)
	_wall(false)
	_pinboard(52)
	_door(374)
	_vent(492)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	for point in [a, b, d]:
		draw_line(point + Vector2.UP * 165, point, Color("344053"), 4)
		draw_line(point + Vector2(2, -162), point + Vector2(2, -4), Color("bdd5cb"), 2)


func _edge(p: Vector2, q: Vector2, tint: Color) -> void:
	var depth := Vector2(0, 29)
	draw_colored_polygon(PackedVector2Array([p, q, q + depth, p + depth]), tint)
	draw_line(p + depth, q + depth, INK, 5)
	draw_line(p + DOWN * 20, q + DOWN * 20, Color("432f40"), 6)
	draw_line(p + DOWN * 9, q + DOWN * 9, Color("613e41"), 2)
	for i in 9:
		var s := p.lerp(q, i / 8.0)
		draw_line(s, s + depth * 0.62, Color("503843"), 2)


func _floor() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 789
	var palette := ["edbd88", "e9b883", "eab985", "efc491", "e6b07f", "f1c48e"]
	draw_rect(Rect2(Vector2.ZERO, grid.size), Color("bd8867"))
	for row in 24:
		var y := grid.size.y * row / 24.0
		var h := grid.size.y / 24.0
		var start := -float((row * 73) % 165)
		while start < grid.size.x:
			var x := maxf(start, 0.0)
			var width := minf(start + 166, grid.size.x) - x
			if width > 1:
				draw_rect(Rect2(x, y, width - 1, h - 1), Color(palette[rng.randi_range(0, 5)]))
				draw_rect(Rect2(x, y, width - 1, 1.5), Color("ffe6ad"))
				for n in 3:
					var gx := rng.randf_range(x, x + width * 0.65)
					var gy := rng.randf_range(y + 5, y + h - 4)
					draw_rect(Rect2(gx, gy, minf(width * 0.25, 30), 1.7), Color("ad675128"))
			start += 166
	for i in 4:
		draw_rect(Rect2(0,0, grid.size.x, 7 + 7*i), Color("60354414"))
		draw_rect(Rect2(0,0, 7 + 7*i, grid.size.y), Color("60354414"))
	# Światło z okien, z przerwami w miejscu ram.
	for x in [55, 350]:
		for i in 3:
			draw_rect(Rect2(25, x + 73*i, 165, 65), Color("ffedaf3a"))
			draw_rect(Rect2(191, x + 73*i, 48, 65), Color("ffefb52a"))
	draw_rect(Rect2(Vector2.ZERO, grid.size), Color("8f5749"), false, 4)
	if grid.is_visible_in_tree():
		draw_rect(Rect2(Vector2.ZERO, grid.size), Color("1b405982"))
		var pitch: float = grid.cellWidth + float(grid.borderSize)
		if preview_cell and is_instance_valid(preview_item):
			var data: FurnitureData = preview_item.furniture_data
			var radius := maxi(data.light_range, data.cooling_range)
			if radius > 0:
				var tint := Color("ffe08270") if data.light_range else Color("69ddff70")
				var zone := preview_cell.get_rect().grow(radius * pitch)
				draw_rect(zone.intersection(Rect2(Vector2.ZERO, grid.size)), tint)
		for index in range(grid.columns+1):
			var line := minf(index * pitch - 1.5, grid.size.x)
			draw_line(Vector2(line,0), Vector2(line, grid.size.y),Color("fef5d6bf"),2.5)
			draw_line(Vector2(0,line), Vector2(grid.size.x,line),Color("fef5d6bf"),2.5)


func _box(x: float, y: float, w: float, h: float, col: String) -> void:
	draw_rect(Rect2(x, y, w, h), Color(col))


func _wall(light: bool) -> void:
	_box(-3,-166,598,170,"28293c")
	_box(0,-158,592,154,"a6c5b7" if light else "83a9a7")
	for i in range(0,592,16):
		_box(i,-158,2,114,"42717421")
	_box(0,-164,592,8,"f3ddae")
	_box(0,-157,592,5,"986951")
	_box(0,-152,592,4,"5d696d63")
	_box(0,-49,592,48,"395667")
	for i in 8:
		_box(5+i*74,-42,65,33,"294559")
		_box(7+i*74,-39,61,29,"587681" if light else "496575")
		_box(8+i*74,-39,60,2,"719095")
	_box(0,-51,592,3,"efd4a7")
	_box(0,-48,592,4,"814f41")
	_box(0,-8,592,7,"293c50")
	_box(0,-9,592,2,"889692")


func _window(x: int, variation: int) -> void:
	_box(x+4,-134,214,99,"2d566657")
	_box(x-4,-140,216,100,"3c4554")
	_box(x,-136,208,92,"fff0ca")
	_box(x+6,-130,196,80,"507891")
	for i in 8:
		draw_rect(Rect2(x+9,-128+i*9,190,10),Color("68bbd8").lerp(Color("ffdeb5"),i/7.0))
	for j in 3:
		var cx := x+18+60*j
		_box(cx,-110-j*5,35,3,"e9fcff")
		_box(cx+9,-114-j*5,16,5,"e9fcff")
	for i in 10:
		var bh := (13*i + 7*variation)%29 + 10
		_box(x+9+19*i,-54-bh,19,bh,"7395b2")
		if i%3==0:
			_box(x+13+19*i,-63-bh,4,10,"7395b2")
		for j in range(6,bh,10):
			_box(x+12+19*i,-54-j,4,4,"ffedc8")
			_box(x+20+19*i,-54-j,4,4,"bddde5")
	for i in [68,133]:
		_box(x+i,-128,7,78,"5a7784")
		_box(x+i,-128,5,78,"ffefc7")
	_box(x+6,-90,195,5,"fff1cb")
	for i in 3:
		_box(x+3,-134+i*5,202,4,"efb667")
		_box(x+3,-134+i*5,202,1,"fff5c3")
	_box(x-7,-50,222,10,"7e5447")
	_box(x-7,-52,222,5,"ffe1a3")


func _pinboard(x: int) -> void:
	_box(x+7,-125,232,86,"34556366")
	_box(x,-133,232,86,"3d3544")
	_box(x+3,-130,226,79,"e5ac70")
	_box(x+8,-125,216,69,"9b6345")
	_box(x+10,-123,214,67,"bb8053")
	for i in 6:
		var px := x+17+i*34
		var py := -115+(i*17)%19
		_box(px+3,py+3,27,34,"71473780")
		_box(px,py,27,34,["faf0cf","faad84","fada76","ffefcd","9ed7d2","ffebbc"][i])
		_box(px+11,py-2,5,5,"ce4948" if i%2 else "306574")
		for j in 3:
			_box(px+4,py+9+j*6,17-j*3,2,"6b53477a")


func _door(x: int) -> void:
	_box(x-8,-144,108,148,"293d4e")
	_box(x-5,-141,102,141,"e4b077")
	_box(x,-136,92,136,"613f40")
	_box(x+4,-132,84,131,"b6734e")
	_box(x+9,-127,74,124,"cf8956")
	_box(x+15,-119,61,58,"805041")
	_box(x+19,-115,53,50,"aad0ce")
	_box(x+20,-110,51,9,"d1e4d1")
	_box(x+16,-50,57,38,"af684a")
	_box(x+68,-62,13,16,"513947")
	_box(x+57,-60,21,5,"ffee96")


func _vent(x: int) -> void:
	_box(x,-131,72,37,"496675")
	_box(x+2,-129,68,31,"f1e3ba")
	for i in 4:
		_box(x+8,-124+i*6,56,3,"64828a")


func _clock(x: int, y: int) -> void:
	var p := Vector2(x,y)
	draw_circle(p,23,INK)
	draw_circle(p,19,Color("fff1cb"))
	for i in 12:
		var u := Vector2.from_angle(i * TAU / 12)
		draw_line(p+u*14,p+u*17,INK,2)
	draw_line(p, p+Vector2(-7,-5),INK,3)
	draw_line(p, p+Vector2(7,-11),INK,3)
	draw_circle(p,3,Color("de6253"))
