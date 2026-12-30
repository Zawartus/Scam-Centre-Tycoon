extends Node2D

const Art = preload("res://Skrypty/Workers/walk_art.gd")
const REPLY_TIME := 1.8
const SCALE := 2.65
const ChairPath = preload("res://Skrypty/Workers/chair_path.gd")
const SIT_TIME := 0.38
const TURN_TIME := 0.12
const BRAKE_TIME := 0.075
const STRIDE := 32.0 * SCALE
enum Phase { RISE, WALK, REST, SIT, DONE }

var phase := Phase.REST
var points: PackedVector2Array
var body := Sprite2D.new()
var _upper := Sprite2D.new()
var profile := 0
var temperament := WorkerData.Temperament.SOCIAL
var chatting := false
var chat_time := 0.0
var _chat_left := false
var _starts_chat := false
var _chat_wait := 0.0
var cell := -1
var route: Array[int] = []
var destination := -1
var desk: Sprite2D
var coffee := false
var machine := -1
var had_coffee := false
var cup_time := 0.0
var _bubble_frame := -1
var rest_left := false
var speed := 140.0
var _distance := 0.0
var _passing := false
var _pose_index := -1
var _clip: StringName
var _elapsed := 0.0
var _chair: ChairPath
var _chair_duration := 0.0
var _chair_distance := 0.0
var _shadow := 1.0


func _ready() -> void:
	scale = Vector2.ONE * SCALE
	body.texture_filter = TEXTURE_FILTER_NEAREST
	body.offset = Vector2(Art.SIZE) / 2.0 - Art.FOOT
	add_child(body)
	y_sort_enabled = true
	_upper.texture_filter = TEXTURE_FILTER_NEAREST
	_upper.region_enabled = true
	_upper.region_rect = Rect2(0,0,Art.SIZE.x,36)
	_upper.centered = false
	_upper.hide()
	add_child(_upper)


func _draw() -> void:
	draw_set_transform(body.position)
	var shade := Color(0.23,0.19,0.31,0.24*_shadow)
	draw_rect(Rect2(-10,-2,20,5), shade)
	draw_rect(Rect2(-7,-4,14,2), shade)
	draw_rect(Rect2(-7,3,14,2), shade)
	draw_rect(Rect2(-6,-1,12,3), shade)
	if _bubble_frame >= 0:
		_draw_break_bubble()


# Klatki dymku zmieniają się tylko podczas postoju, bez osobnego zegara.
func _draw_break_bubble() -> void:
	var ink := Color("433649")
	var paper := Color("fff9e6")
	draw_set_transform(Vector2(0, -63))
	draw_rect(Rect2(-9,-5,18,10), ink)
	draw_rect(Rect2(-7,-7,14,14), ink)
	draw_rect(Rect2(-2,7,4,2), ink)
	draw_rect(Rect2(-8,-4,16,8), paper)
	draw_rect(Rect2(-6,-6,12,12), paper)
	draw_rect(Rect2(-1,5,2,3), paper)
	if chatting:
		if _starts_chat:
			# Kolejne linie wypowiedzi.
			draw_rect(Rect2(-5,-3,10,1), ink)
			draw_rect(Rect2(-5,0,6 + _bubble_frame,1), ink)
			draw_rect(Rect2(-5,3,4,1), ink)
		else:
			# Odpowiedź rozmówcy.
			draw_rect(Rect2(-4,-5,8,10), Color("ffc362"))
			draw_rect(Rect2(-5,-3,10,6), Color("ffc362"))
			for x in [-3,2]:
				draw_rect(Rect2(x,-2,1,2), ink)
				draw_rect(Rect2(x,1,1,1), ink)
			draw_rect(Rect2(-2,2,4,1), ink)
	elif coffee:
		draw_rect(Rect2(2,-1,4,4), ink)
		draw_rect(Rect2(3,0,2,2), paper)
		draw_rect(Rect2(-5,-1,9,5), ink)
		draw_rect(Rect2(-4,0,7,3), Color("e89248"))
		draw_rect(Rect2(-3,0,2,2), Color("ffcd72"))
		for i in 2:
			var x := -3 + 3*i
			draw_rect(Rect2(x,-3,1,2), Color("9c7357"))
			draw_rect(Rect2(x + (_bubble_frame + i) % 2,-5,1,2), Color("9c7357"))
	else:
		for i in 3:
			var active := _bubble_frame == i
			draw_rect(Rect2(4*i-5,-2 if active else 0,2,2), ink if active else Color("b09b89"))


func _pose(clip: StringName, index: int, left: bool) -> void:
	body.flip_h = left
	if index != _pose_index or clip != _clip:
		_pose_index = index
		_clip = clip
		body.texture = Art.frame(clip, index, profile)


func _continues_step(path: Array[int]) -> bool:
	return phase == Phase.WALK and not route.is_empty() and path.size() > 1 \
		and path[0] == cell and path[1] == route.front()


func _same_chair(target: Sprite2D, door: int) -> bool:
	return target != null and door == cell and _chair.matches(target)


# Podgląd zaczyna się dokładnie przy stopach. Ponowny wybór tego samego
# biurka w trakcie wstawania powinien pokazać tylko drogę powrotną.
func approach_guide(path: Array[int], target: Sprite2D) -> PackedVector2Array:
	if path.is_empty():
		return PackedVector2Array()
	var line := PackedVector2Array([global_position])
	if phase == Phase.RISE or phase == Phase.SIT:
		if _same_chair(target, path.back()):
			_chair.append_section(line, _chair_distance, 0)
			if _chair_distance == 0.0 and not global_position.is_equal_approx(_chair.seat):
				line.append(_chair.seat)
			return line
		if _chair_distance <= 0.0:
			line.append(_chair.stand)
		_chair.append_section(line, _chair_distance, _chair.length)
	var first := 1 if _continues_step(path) else 0
	for i in range(first, path.size()):
		if not line[-1].is_equal_approx(points[path[i]]):
			line.append(points[path[i]])
	var approach := ChairPath.new(target, points[path.back()])
	approach.append_section(line, approach.length, 0)
	return line


func set_route(path: Array[int], target: Sprite2D, drink: bool, left: bool) -> void:
	# Nie wracaj na środek pola po przebudowie, jeśli kolejny krok jest ten sam.
	if _continues_step(path):
		path.pop_front()
	route = path
	destination = path.back()
	desk = target
	coffee = drink
	rest_left = left
	if phase == Phase.RISE or phase == Phase.SIT:
		# Przy zmianie zdania w połowie ruchu odtwarzamy pozostały fragment wstecz.
		var action := Phase.SIT if _same_chair(target, destination) else Phase.RISE
		if phase != action:
			_elapsed = _chair_duration - _elapsed
			phase = action
		return
	phase = Phase.WALK
	_elapsed = 0.0
	advance(0.0)


func leave(chair: Sprite2D, exit_cell: int) -> void:
	cell = exit_cell
	_start_chair(chair, Phase.RISE)


func _start_chair(chair: Sprite2D, action: Phase) -> void:
	phase = action
	_elapsed = 0.0
	_chair = ChairPath.new(chair, points[cell])
	_chair_duration = SIT_TIME + TURN_TIME + _chair.length / speed + BRAKE_TIME * 0.5
	_chair_pose(0.0 if action == Phase.RISE else _chair_duration)


# Czas od siedzenia do pola wejściowego. Przy powrocie czytamy tę samą
# oś czasu od końca, więc można zawrócić bez skoku położenia.
func _chair_pose(time: float) -> void:
	var progress := clampf(time / SIT_TIME, 0.0, 1.0)
	var amount := smoothstep(0.0, 1.0, progress)
	_shadow = amount
	queue_redraw()
	_upper.hide()
	if time < SIT_TIME:
		_chair_distance = 0.0
		global_position = _chair.seat.lerp(_chair.stand, amount)
		_pose(&"rise", roundi(progress*9), _chair.mirror)
		# Nogi pozostają za blatem. Tylko głowa, tułów i ręce trafiają
		# przed krzesło, nadal za sprzętami stojącymi bliżej kamery.
		if global_position.y <= _chair.floor_y and progress < 0.86:
			_upper.texture = body.texture
			_upper.flip_h = body.flip_h
			_upper.position.y = (_chair.floor_y + 1.0 - global_position.y) / scale.y
			_upper.offset = -Art.FOOT - _upper.position
			_upper.show()
		return

	var direction := 1.0 if phase == Phase.RISE else -1.0
	var walking := maxf(time - SIT_TIME - TURN_TIME, 0.0)
	var distance := speed * (walking - BRAKE_TIME * 0.5)
	if walking < BRAKE_TIME:
		distance = 0.5 * speed * walking * walking / BRAKE_TIME
	var heading_vector := (points[cell] - _chair.stand) * direction
	_chair_distance = minf(distance, _chair.length)
	global_position = _chair.curve.sample_baked(_chair_distance)
	if time <= SIT_TIME + TURN_TIME:
		var facing := -1 if _chair.mirror else 1
		var heading := (1 if heading_vector.y >= 0 else 3) * (-1 if heading_vector.x < 0 else 1)
		var turn := smoothstep(SIT_TIME, SIT_TIME + TURN_TIME, time)
		var angle := roundi(lerpf(facing, heading, turn))
		_pose(&"turn", absi(angle), angle < 0)
		return

	# Ostatni krok kończy się ze zbliżonymi stopami.
	var frame := posmod(4 + roundi(direction * distance * 16.0 / (STRIDE * 1.12)), 16)
	_pose(&"walk_front" if heading_vector.y >= 0 else &"walk_back", frame, heading_vector.x < 0)


# Po zmianie planu wracamy do osi korytarza, bez ścinania narożników.
func nearest_cell(blocked: Dictionary) -> int:
	if phase == Phase.WALK and not route.is_empty():
		var next: int = route.front()
		if not blocked.has(next) and (blocked.has(cell) or global_position.distance_squared_to(points[next]) < global_position.distance_squared_to(points[cell])):
			return next
	return cell


func can_chat() -> bool:
	return phase == Phase.REST and not coffee and not chatting and _chat_wait <= 0.0 and _elapsed >= 0.6


func wants_to_chat() -> bool:
	if temperament == WorkerData.Temperament.CALM:
		return false
	return can_chat() and (temperament == WorkerData.Temperament.SOCIAL or _elapsed >= 2.0)


func start_chat(left: bool, first: bool) -> void:
	chatting = true
	_starts_chat = first
	_chat_left = left
	chat_time = 0.0
	queue_redraw()
	advance(0.0)


func stop_chat() -> void:
	chatting = false
	queue_redraw()
	_chat_wait = 7.0 if temperament == WorkerData.Temperament.SOCIAL else 14.0
	advance(0.0)


func advance(delta: float) -> void:
	_elapsed += delta
	if phase == Phase.RISE or phase == Phase.SIT:
		var t := minf(_chair_duration, _elapsed)
		_chair_pose(t if phase == Phase.RISE else _chair_duration-t)
		if t < _chair_duration:
			return
		if phase == Phase.SIT:
			phase = Phase.DONE
			return
		phase = Phase.WALK
		delta = _elapsed - _chair_duration
		_chair = null
		_elapsed = 0.0
	if phase == Phase.WALK:
		_walk(delta)
	if chatting and phase == Phase.REST:
		chat_time += delta
		var speaking := (chat_time < REPLY_TIME) == _starts_chat
		var frame := floori(chat_time * 16.0 / REPLY_TIME) % 16
		_pose(&"talk" if speaking else &"listen", frame, _chat_left)
		_set_bubble(frame >> 2 if speaking else -1)
		return
	_chat_wait = maxf(0.0, _chat_wait - delta)
	_set_bubble(floori(_elapsed * 4.0) % 4 if phase == Phase.REST and machine != -1 else -1)
	if phase == Phase.REST:
		_rest_pose()


func _set_bubble(bubble: int) -> void:
	if _bubble_frame != bubble:
		_bubble_frame = bubble
		queue_redraw()


func _rest_pose() -> void:
	var frame := floori(_elapsed * 7.0)
	if coffee:
		cup_time = _elapsed
		_pose(&"coffee", frame % 32, rest_left)
		return
	# Chwila spokojnego stania między pełnymi cyklami rozciągania.
	var pause := 56 if machine != -1 else 28
	if temperament == WorkerData.Temperament.CALM:
		pause += 32
	elif temperament == WorkerData.Temperament.LIVELY:
		pause -= 18
	var t := frame % (pause + 32)
	if t < pause:
		_pose(&"turn", 2 if t % 22 in [7,8,9,10,11] else 1, rest_left)
	else:
		_pose(&"stretch", t - pause, rest_left)


# Przesuwamy sylwetkę i cień razem. Środek przejścia pozostaje odniesieniem
# dla rezerwacji pól, krok boczny znika przy końcu mijanego odcinka.
func pass_on_side() -> void:
	_passing = true


func _walk(delta: float) -> void:
	if _shadow != 1.0:
		_shadow = 1.0
		queue_redraw()
	var budget := speed * delta
	while not route.is_empty():
		var next: int = route.front()
		var goal := points[next]
		var diff := goal - global_position
		var length := diff.length()
		if length > 0.01:
			global_position = global_position.move_toward(goal, budget)
			if _passing and next != cell:
				var lane := goal - points[cell]
				var t := clampf(global_position.distance_to(goal) / lane.length(), 0.0, 1.0)
				var offset := lane.orthogonal().normalized() * (8.0 * sin(PI * t))
				body.position = body.position.move_toward(offset, 48.0 * delta)
				queue_redraw()
			# Rytm zależy od drogi przebytej w poziomie, także przy spadku FPS.
			_distance += absf(diff.x) * minf(1.0, budget / length)
			var clip := &"walk_front" if diff.y > 0 else &"walk_back"
			_pose(clip, floori(_distance * 16.0 / STRIDE) % 16, diff.x < 0)
			if length > budget:
				return
			budget -= length
		if _passing:
			body.position = Vector2.ZERO
			_passing = false
			queue_redraw()
		cell = route.pop_front()
		global_position = goal
	_elapsed = 0.0
	if desk:
		_start_chair(desk, Phase.SIT)
		if budget > 0.0:
			advance(budget / speed)
	else:
		phase = Phase.REST
