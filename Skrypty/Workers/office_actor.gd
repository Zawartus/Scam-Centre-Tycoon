extends Node2D

const Portrait = preload("res://Skrypty/Workers/portrait.gd")
const INK := Color("292638")
const WHITE := Color("fff1d2")
const PACE := 205.0
const FPS := 12.0
var destination := Vector2.INF
var feet: Vector2
var path := PackedVector2Array()
var waypoint := 0
var to_desk := false
var mirrored := false
var facing := 1
var away := false
var clock := 0.0
var distance := 0.0
var seated := false
var on_break := false
var cleaner := false
var chief := false
var activity := ""
var revision := -1
var sweeping := false
var skin: Color
var hair: Color
var jacket: Color
var style: int


func setup(worker: WorkerData, entry: Vector2) -> void:
	var palette := Portrait.new().colors(worker)
	skin = palette.skin
	hair = palette.hair
	jacket = palette.jacket
	style = palette.style
	clock = worker.employee_id * 0.43
	feet = entry
	global_position = entry


func _corner(point: Vector2, pitch: Vector2, extent: Vector2) -> Vector2:
	# Trasy biegną wzdłuż krawędzi pól, zamiast przecinać środki mebli.
	return (point + Vector2(1.5, 1.5)).snapped(pitch).clamp(Vector2(9, 9), extent - Vector2(9, 9))


func plan(layout: Transform2D, pitch: Vector2, extent: Vector2, goal: Vector2, desk: bool, flip: bool, snap: bool) -> void:
	var life = get_parent().get_parent().life
	revision = life.layout_revision
	destination = goal
	to_desk = desk
	mirrored = flip
	path.clear()
	waypoint = 0
	if snap:
		feet = goal
		return
	var inverse := layout.affine_inverse()
	if not life.walls.is_empty():
		var a := Vector2i(((inverse * feet) / pitch).floor()).clamp(Vector2i.ZERO, life.routes.region.size - Vector2i.ONE)
		var b := Vector2i(((inverse * goal) / pitch).floor()).clamp(Vector2i.ZERO, life.routes.region.size - Vector2i.ONE)
		if a != b and not life.routes.is_point_solid(a) and not life.routes.is_point_solid(b):
			var steps: Array[Vector2i] = life.routes.get_id_path(a,b)
			if not steps.is_empty():
				for tile in steps.slice(1, steps.size() - 1):
					path.append(layout * ((Vector2(tile) + Vector2(0.82,0.82)) * pitch))
				path.append(goal)
				return
	var start := _corner(inverse * feet, pitch, extent)
	var finish := _corner(inverse * goal, pitch, extent)
	var turn := Vector2(finish.x, start.y)
	if absf(finish.x - start.x) < absf(finish.y - start.y):
		turn = Vector2(start.x, finish.y)
	var previous := feet
	for p in [layout * start, layout * turn, layout * finish, goal]:
		if previous.distance_to(p) > 0.01:
			path.append(p)
			previous = p


func travel_time() -> float:
	var length := 0.0
	var last := feet
	for p in path:
		length += last.distance_to(p)
		last = p
	return length / PACE


func arrived() -> bool:
	return waypoint >= path.size()


func step(delta: float) -> void:
	var before := floori(clock * FPS)
	clock += delta
	var budget := delta * PACE
	var walking := not arrived()
	while budget > 0 and not arrived():
		var offset := path[waypoint] - feet
		var amount := minf(offset.length(), budget)
		if absf(offset.x) > 0.01:
			facing = signi(roundi(offset.x * 100))
		away = offset.y < 0
		feet = feet.move_toward(path[waypoint], amount)
		distance += amount
		budget -= amount
		if feet.distance_squared_to(path[waypoint]) < 0.0001:
			waypoint += 1
	seated = to_desk and arrived()
	if arrived():
		away = false
		facing = -1 if mirrored or (not seated and feet.x > 0) else 1
	# Punkt sortowania siedzącej postaci leży tuż przed blatem.
	global_position = feet.round() + Vector2(0, 19 if seated else 0)
	if before != floori(clock * FPS) or walking != (not arrived()) or delta == 0:
		queue_redraw()


func _r(x: float, y: float, width: int, height: int, color: Color) -> void:
	draw_rect(Rect2(roundf(x), roundf(y), width, height), color)


func _draw() -> void:
	draw_set_transform(Vector2(0, -19 if seated else 0), 0.0, Vector2(2 * facing, 2))
	var walk := not arrived()
	var swing := sin(distance / 9.0) if walk else 0.0
	var bob := -roundi(absf(swing) * 2.0) if walk else (1 if sin(clock * 2.9) > 0.76 else 0)
	var base := -13 + bob
	if not seated:
		_r(-9, -1, 18, 3, Color("432f4040"))
		_r(-6, -2, 12, 4, Color("432f4033"))
		for side in [-1, 1]:
			var x := roundi(side * (3 + swing * 4))
			var lift := roundi(maxf(0, side * cos(distance / 9.0)) * 3) if walk else 0
			_r(side * 2 - 2, base - 1, 5, 8, INK)
			_r(x - 2, -8 - lift, 5, 7, INK)
			_r(x - 1, -8 - lift, 2, 6, Color("505373"))
			_r(x - 2, -3 - lift, 7, 3, INK)
			_r(x + 1, -3 - lift, 3, 1, Color("877579"))
	else:
		base = -11
	_r(-7, base - 12, 14, 13, INK)
	_r(-6, base - 11, 12, 10, jacket)
	_r(-6, base - 10, 3, 9, jacket.darkened(0.23))
	_r(-4, base - 11, 9, 1, jacket.lightened(0.40))
	if not away:
		_r(1, base - 11, 4, 4, WHITE)
		_r(2, base - 9, 2, 7, INK)
	if seated:
		# Dłonie stukają w klawiaturę, druga ręka sięga myszy.
		for i in 2:
			var x := 3 - 8 * i
			var y := base - 3 + i * 4 + roundi(sin(clock * 11 + i * PI))
			_r(x, base - 8, 5, 9, INK)
			_r(x + 1, base - 7, 3, 7, jacket.lightened(0.15))
			_r(x + 1, y - 1, 10, 5, INK)
			_r(x + 1, y, 6, 3, jacket)
			_r(x + 7, y, 4, 3, skin)
	else:
		for side in [-1, 1]:
			var x: int = side * 7 - 2
			var shift := roundi(-swing * side * 3)
			_r(x, base - 10, 5, 9, INK)
			_r(x + 1, base - 9, 3, 7, jacket)
			_r(x + shift, base - 5, 5, 8, INK)
			_r(x + shift + 1, base - 4, 3, 3, jacket)
			_r(x + shift + 1, base - 1, 3, 3, skin)
		if not walk and activity == "food":
			var bite := roundi(sin(clock * 5) * 3)
			_r(3, base - 8 + bite, 10, 5, Color("f5c177"))
			_r(3, base - 6 + bite, 10, 1, Color("649947"))
		elif not walk and activity == "drink":
			_r(4, base - 5, 7, 6, INK)
			_r(5, base - 4, 5, 4, WHITE)
			_r(5, base - 4, 5, 1, Color("9b5840"))
			_r(7 + sin(clock * 4), base - 9, 1, 3, Color("fffbe6aa"))
	if cleaner:
		_r(-5, base - 7, 10, 10, Color("267777"))
		_r(-4, base - 7, 8, 8, Color("52d6b8"))
		_r(-3, base - 4, 6, 2, WHITE)
		var mop := 10 + (roundi(4 * sin(clock * 6)) if sweeping else 0)
		_r(mop, -24, 2, 24, INK)
		_r(mop, -23, 1, 21, Color("f6bd65"))
		_r(mop - 5, -2, 12, 4, INK)
		_r(mop - 4, -2, 10, 2, Color("52d6b8"))
		for i in 5:
			_r(mop - 4 + 2 * i, 0, 1, 2, WHITE)
		_r(mop - 1, base, 4, 3, skin)
	_head(base - 18 + (bob if seated else 0))
	if chief:
		_r(-2,base-9,3,7,Color("ffcd69"))
		_r(-4,base-28,10,2,Color("ffcd69"))
	if activity == "talk" and not walk:
		_r(5,-40,15,8,WHITE)
		_r(7,-32,3,2,WHITE)
		for j in 3:
			_r(8+j*4,-36+sin(clock*6+j),2,2,INK)


func _head(y: int) -> void:
	_r(-8, y - 6, 16, 13, INK)
	_r(-6, y - 8, 12, 17, INK)
	_r(-7, y - 5, 14, 11, skin)
	_r(-5, y + 5, 10, 3, skin.darkened(0.13))
	_r(-7, y - 5, 5, 11, hair.darkened(0.17))
	_r(-7, y - 5, 14, 5, hair)
	_r(-5, y - 7, 10, 5, hair)
	_r(-5, y - 6, 7, 1, hair.lightened(0.32))
	_r(-2, y - 1, 4, 2, hair)
	if style == 0:
		_r(1, y - 9, 4, 4, hair)
	if style == 1 or style == 4:
		_r(-8, y + 3, 5, 9, INK)
		_r(-7, y + 3, 3, 8, hair)
	if style == 3:
		for i in 3:
			_r(-6 + i * 5, y - 8, 4, 3, hair)
	if away:
		_r(-7, y - 2, 14, 8, hair)
		_r(-5, y + 5, 10, 2, hair.darkened(0.18))
		return
	_r(-4, y + 2, 3, 4, skin.darkened(0.15))
	for x in [1, 5]:
		_r(x, y + 2, 2, 1 if fmod(clock, 3.7) < 0.15 else 3, INK)
	_r(3, y + 6, 3, 1, Color("853e48"))
	if seated:
		_r(-6, y - 6, 2, 10, INK)
		_r(-7, y, 5, 6, INK)
		_r(-6, y + 1, 3, 4, Color("7296b2"))
		_r(-4, y + 5, 2, 3, INK)
		_r(-3, y + 7, 6, 1, INK)
		_r(1, y + 6, 2, 2, Color("55e4ba"))
