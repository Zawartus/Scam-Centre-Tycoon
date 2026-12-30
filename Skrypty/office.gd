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


var frame := -1
var light := 0.0
var site := 0
var seconds := 0.0
var rain := false
var patrol := false


func _process(_delta: float) -> void:
	var book = get_parent().book
	seconds = book.elapsed
	var current := floori(seconds * 8.0)
	if frame != current:
		frame = current
		site = book.company.site
		patrol = book.heat >= 50
		rain = book.day % 3 == 2
		light = smoothstep(97.0,137.0,seconds) * (1.0 - smoothstep(166.0,180.0,seconds))
		queue_redraw()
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
	_edge(d,c,Color("584e69"))
	_edge(c,b,Color("6d617e"))
	draw_set_transform_matrix(tr)
	_floor()
	if site == 1:
		draw_rect(Rect2(Vector2.ZERO,grid.size),Color("998cce25"))
	if site >= 2:
		var base := Color(["","","829eaa","526080","dfd2b9"][site])
		for y in grid.columns:
			for x in grid.columns:
				var pos := Vector2(x,y) * 83
				var shade := base.lightened(0.06) if (x+y)%2 else base
				draw_rect(Rect2(pos,Vector2(82,82)),shade)
				if site == 4:
					draw_line(pos+Vector2(8,3),pos+Vector2(55,80),Color("f1e4ce"),2)
				if site == 3:
					draw_rect(Rect2(pos+Vector2(3,3),Vector2(76,76)),Color("687491"),false,1)
	if site == 4:
		draw_rect(Rect2(Vector2(24,24),grid.size-Vector2(48,48)),Color("aa8148"),false,5)
	draw_rect(Rect2(Vector2.ZERO,grid.size),Color("0c1a4a",light * 0.54))
	for lamp in get_parent().book.company.furniture.get("lamp",[]):
		var pos: Vector2 = tr.affine_inverse() * get_parent()._committed_position(lamp)
		for j in 4:
			draw_circle(pos,40.0+25*j,Color("ffcd68",light*0.14))
	# Ściany mają pionową oś Y i wspólną krawędź z podłogą.
	var left := Transform2D((a - d) / 592.0, DOWN, d)
	var right := Transform2D((b - a) / 592.0, DOWN, a)
	draw_set_transform_matrix(left)
	_wall(true)
	if site > 0 or patrol or rain:
		_window(46,1)
	if site > 0:
		_window(314,3)
		_clock(286,-106)
	draw_set_transform_matrix(right)
	_wall(false)
	if site == 1:
		_pinboard(52)
	elif site > 1:
		_window(60,4)
	if site > 0:
		_door(374)
		_vent(492)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	for point in [a, b, d]:
		draw_line(point + Vector2.UP * 165, point, Color("716580"), 4)
		draw_line(point + Vector2(2, -162), point + Vector2(2, -4), Color("ccc4dc"), 2)


func _edge(p: Vector2, q: Vector2, tint: Color) -> void:
	var depth := Vector2(0, 10)
	draw_colored_polygon(PackedVector2Array([p, q, q + depth, p + depth]), tint)
	draw_line(p, q, Color("b0a7c3"), 3)
	draw_line(p + depth, q + depth, INK, 3)


func _floor() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 789
	draw_rect(Rect2(Vector2.ZERO,grid.size),Color("a69db5"))
	for i in grid.columns * grid.columns * 2:
		var x := rng.randi_range(16,int(grid.size.x)-16)
		var y := rng.randi_range(16,int(grid.size.y)-16)
		var tone := Color("9289a2") if i%3 else Color("b9b1c6")
		draw_rect(Rect2(x,y,5,3),tone)
		if i%4 == 0:
			draw_rect(Rect2(x-2,y+3,3,5),tone)
			draw_rect(Rect2(x+5,y-2,3,3),tone)
	for i in 4:
		draw_rect(Rect2(0,0, grid.size.x, 6 + 7*i), Color("52415f1b"))
		draw_rect(Rect2(0,0, 6 + 7*i, grid.size.y), Color("52415f1b"))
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
	if site == 0:
		_box(-2,-166,596,169,"716981")
		_box(0,-163,592,154,"c4bdd0" if light else "bdb5c8")
		_box(0,-163,592,10,"e8e4f2")
		_box(0,-153,592,9,"d8d2e4")
		_box(0,-144,592,20,"ccc6d7")
		_box(0,-24,592,8,"b1a8bf")
		_box(0,-16,592,12,"9d94ab")
		for xy in [Vector2(70,-68),Vector2(268,-104),Vector2(455,-55),Vector2(541,-104)]:
			var x: float = xy.x if light else 586-xy.x
			_box(x,xy.y,18,4,"a39bb1")
			_box(x+4,xy.y-5,9,5,"a39bb1")
			_box(x,xy.y+4,16,3,"dfd9e8")
		return
	_box(-3,-166,598,170,"28293c")
	var tone := Color(["a6c5b7","e9b698","98c7dc","9e97c6","e3d1a3"][site])
	draw_rect(Rect2(0,-158,592,154),tone if light else tone.darkened(0.18))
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
		var bh := (13*i + 7*variation+11*site)%29 + 10 + site*5
		_box(x+9+19*i,-54-bh,19,bh,"7395b2")
		if i%3==0:
			_box(x+13+19*i,-63-bh,4,10,"7395b2")
		for j in range(6,bh,10):
			_box(x+12+19*i,-54-j,4,4,"ffedc8")
			_box(x+20+19*i,-54-j,4,4,"bddde5")
	_street(x,variation)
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
	draw_line(p, p+Vector2.UP.rotated(seconds * TAU / 90.0)*10,INK,3)
	draw_line(p, p+Vector2.UP.rotated(seconds * TAU / 7.5)*15,INK,3)
	draw_circle(p,3,Color("de6253"))


func _street(x: int, variation: int) -> void:
	var dusk := sin(PI * light)
	draw_rect(Rect2(x+8,-129,192,76), Color("ff884e",0.48*dusk))
	draw_rect(Rect2(x+8,-129,192,76), Color("17204a",0.79*light))
	if light > 0.5:
		for i in 12:
			_box(x+12+(i*47)%180,-125+(i*13)%31,2,2,"fff1b1")
		draw_circle(Vector2(x+151,-113),8,Color("fff1c8"))
	_box(x+8,-70,192,18,"425163")
	for i in 8:
		_box(x+12+i*23,-60,10,1,"fff1c8")
	var car := x + 12 + int(fmod(seconds*32+variation*40,160))
	_box(car,-64,23,7,"e2a35a")
	_box(car+5,-68,12,4,"abdded")
	_box(car+21,-63,3,2,"ffeb80")
	if patrol and variation == 1:
		_box(x+87,-65,36,9,"dde7ff")
		_box(x+92,-71,24,7,"406792")
		_box(x+88,-63,34,3,"235eab")
		for dx in [91,110]:
			_box(x+dx,-58,7,5,"21263b")
		var flash := "ff544c" if frame%4 < 2 else "70cfff"
		_box(x+99,-74,10,4,flash)
		draw_circle(Vector2(x+104,-73),11,Color(flash,0.28))
	if rain:
		draw_rect(Rect2(x+8,-129,192,76),Color("35508952"))
		for i in 36:
			var p := Vector2(x+12+(i*47)%185,-129+fmod(i*13+seconds*90,68))
			draw_line(p,p+Vector2(-2,6),Color("d3f5ffab"),1.4)
