extends Node

signal seating_changed

# Tylko wizualizacja. WorkerManager i biurko zachowują pełną kontrolę nad obsadą.
const ChairPath = preload("res://Skrypty/Workers/chair_path.gd")
const Look = preload("res://Skrypty/Workers/worker_look.gd")
const Actor = preload("res://Skrypty/Workers/walking_worker.gd")
const UI = preload("res://Skrypty/ui_style.gd")
const COFFEE := 4
const PLANT := 2
const SIP_SECONDS := 32.0 / 7.0

var game
var actors: Dictionary[WorkerData, Actor] = {}
var points := PackedVector2Array()
var _cols: int
var _blocked := {}
var _waiting: Dictionary[WorkerData, int] = {}
# Kolejność rozpoczęcia przerwy jest niezależna od ID i od kolejności rysowania.
var _break_order: Array[WorkerData] = []
var _partners: Dictionary[WorkerData, WorkerData] = {}
var _chat_scan := 0.0
var _marker: Label
var _focus: WorkerData
var _time_left := 0.0


func setup(office) -> void:
	game = office
	_cols = game.grid.columns
	for cell in game.grid.get_children():
		points.append(game.anchor_position(cell))
	_marker = UI.label(game.get_node("HUD"), "", 17, UI.TEXT)
	_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marker.add_theme_stylebox_override("normal", UI.box(UI.DEEP, UI.GOLD, 4, 2))
	var arrow := Polygon2D.new()
	arrow.color = UI.GOLD
	arrow.polygon = PackedVector2Array([Vector2(-6,0), Vector2(6,0), Vector2(0,7)])
	_marker.add_child(arrow)
	_marker.resized.connect(func(): arrow.position = Vector2(_marker.size.x/2, _marker.size.y))
	_marker.hide()
	layout_changed()


func _process(delta: float) -> void:
	# Pozycja, z której liczymy podgląd trasy, musi pozostać aktualna do kliknięcia.
	if game.workers.visible or game.picker.visible or game.moving_furniture or game.simulation_paused():
		_marker.hide()
		return
	advance(delta)


func advance(delta: float) -> void:
	var served := false
	for worker in actors.keys():
		var actor := actors[worker]
		if actor.phase == Actor.Phase.WALK and actors.size() > 1:
			actor.advance(delta * _pace(worker, actor))
		else:
			actor.advance(delta)
		if actor.phase == Actor.Phase.DONE:
			_finish(worker)
		elif actor.phase == Actor.Phase.REST and actor.coffee and actor.cup_time >= SIP_SECONDS * 2:
			if actor.cup_time >= SIP_SECONDS * 4 or _has_queue(actor.machine):
				actor.had_coffee = true
				served = true
	# Przesuwamy kolejki dopiero po wykonaniu kroku wszystkich osób.
	if served:
		_plan_breaks()
		WorkerManager.notify_stats_changed()
	_update_conversations(delta)
	if _focus:
		_time_left -= delta
		_update_marker()


# Rozmowa odbywa się w miejscu. Nie zmienia tras, kolejki ani zegara pracy.
func _update_conversations(delta: float) -> void:
	for worker in _partners.keys():
		if _partners.has(worker) and actors[worker].chat_time >= Actor.REPLY_TIME * 2.0:
			_stop_conversation(worker)
	_chat_scan -= delta
	if _chat_scan > 0.0 or _break_order.size() < 2:
		return
	_chat_scan = 0.25
	var nearby := {}
	for worker in _break_order:
		var actor := actors[worker]
		if actor.can_chat():
			nearby[actor.cell] = worker
	for worker in _break_order:
		var actor := actors[worker]
		if not actor.wants_to_chat():
			continue
		for cell in _neighbors(actor.cell):
			if not nearby.has(cell):
				continue
			var partner: WorkerData = nearby[cell]
			_partners[worker] = partner
			_partners[partner] = worker
			var left := points[cell].x < points[actor.cell].x
			actor.start_chat(left, true)
			actors[partner].start_chat(not left, false)
			nearby.erase(cell)
			nearby.erase(actor.cell)
			break


func _stop_conversation(worker: WorkerData) -> void:
	if not _partners.has(worker):
		return
	var partner := _partners[worker]
	_partners.erase(worker)
	_partners.erase(partner)
	actors[worker].stop_chat()
	actors[partner].stop_chat()


# Na skrzyżowaniu pierwszeństwo ma bliższa osoba, przy remisie rozstrzyga ID.
# Zatrzymanie lub zwolnienie nie przesuwa cyklu stóp względem podłogi.
func _pace(worker: WorkerData, actor: Actor) -> float:
	var next: int = actor.route.front()
	var remaining := actor.global_position.distance_to(points[next])
	var pace := 1.0
	var crossing := false
	for person in actors:
		var other := actors[person]
		if person == worker:
			continue
		# Poczekaj przed wspólnym wejściem, aż poprzednik zajmie krzesło.
		if other.cell == next and other.phase in [Actor.Phase.SIT, Actor.Phase.RISE]:
			pace = minf(pace, smoothstep(36.0, 65.0, remaining))
		if other.phase != Actor.Phase.WALK:
			continue
		# Para zamieniająca się polami musi wyjść pierwsza. W przeciwnym
		# razie każdy czeka na osobę dochodzącą z boku i zatyka korytarz.
		if other.cell == next and other.route.front() == actor.cell and next != actor.cell:
			crossing = true
			actor.pass_on_side()
			continue
		var ahead := other.global_position.distance_to(points[next])
		if other.route.front() == next:
			if remaining > ahead + 0.1 or (absf(remaining-ahead) <= 0.1 and person.employee_id < worker.employee_id):
				pace = minf(pace, smoothstep(40.0, 68.0, remaining - ahead))
		elif other.cell == next and other.route.front() != actor.cell:
			pace = minf(pace, smoothstep(40.0, 68.0, remaining + ahead))
	return 1.0 if crossing else pace


func locate(worker: WorkerData) -> void:
	game._set_views(false, false)
	game.camera.reset_view()
	_focus = worker
	_time_left = 5.0
	_update_marker()


func _update_marker() -> void:
	var target: Node2D = actors.get(_focus)
	var offset := Vector2(0,-53)
	if target and (_focus.coffee_place != 0 or _partners.has(_focus)):
		offset.y = -74
	if not target:
		target = game.get_worker_workplace(_focus)
		if target:
			offset = Vector2(16 if target.flip_h else -16,-49)
	if _time_left <= 0.0 or not WorkerManager.employees.has(_focus):
		_focus = null
		_marker.hide()
		return
	if not target:
		_marker.text = "  Brak przejścia • odblokuj miejsce przy biurku  "
		_marker.reset_size()
		_marker.position = Vector2((game.get_viewport_rect().size.x - _marker.size.x)/2, 20)
		_marker.show()
		return
	_marker.text = "  " + _focus.employee_name + "  "
	_marker.reset_size()
	var p := target.get_global_transform_with_canvas() * offset
	p -= Vector2(_marker.size.x * 0.5, _marker.size.y + 6 + sin(_time_left*6)*2)
	_marker.position = p.clamp(Vector2.ZERO, game.get_viewport_rect().size - _marker.size).round()
	_marker.show()


func clear() -> void:
	_focus = null
	_marker.hide()
	_waiting.clear()
	for worker in actors.keys():
		_drop(worker)


func _drop(worker: WorkerData) -> void:
	_stop_conversation(worker)
	var actor := actors[worker]
	actors.erase(worker)
	_break_order.erase(worker)
	worker.coffee_place = 0
	actor.hide()
	actor.queue_free()


func _finish(worker: WorkerData) -> void:
	var desk = game.get_worker_workplace(worker)
	if desk:
		desk.set_travelling(false)
	if actors.has(worker):
		_drop(worker)
		seating_changed.emit()


func _spawn(worker: WorkerData, cell: int) -> Actor:
	var actor := Actor.new()
	actor.name = "Walker%d" % worker.employee_id
	actor.points = points
	actor.profile = Look.profile(worker)
	actor.temperament = worker.temperament
	actor.cell = cell
	actor.speed = 136 + (worker.employee_id % 4) * 5
	game.get_node("Furnitures").add_child(actor)
	actor.global_position = points[cell]
	actors[worker] = actor
	return actor


func sync_staff() -> void:
	for worker in _waiting.keys():
		if not WorkerManager.employees.has(worker) or worker.has_workplace():
			_waiting.erase(worker)
	for worker in actors.keys():
		if not WorkerManager.employees.has(worker):
			_drop(worker)
	for worker in WorkerManager.employees:
		if worker.is_working() or actors.has(worker):
			continue
		if worker.on_auto_break or worker.on_break:
			# Odczyt zapisu lub odblokowanie wyjścia w trakcie odpoczynku.
			var reserved = game.get_worker_workplace(worker)
			if reserved and not game.moving_furniture:
				_leave_chair(worker, reserved)
			continue
		# Zapamiętaj jedynie numer odciętego biurka. Nie trzymaj usuniętego węzła.
		if _waiting.has(worker):
			var chair = _waiting_chair(worker)
			if chair and not chair.has_worker():
				if not game.moving_furniture:
					_leave_chair(worker, chair)
				continue
			_waiting.erase(worker)
		var taken := _reserved(worker)
		for other in actors.values():
			taken[other.cell] = true
		# Nowo zatrudnieni zaczynają przy przedniej krawędzi podłogi.
		for index in range(points.size()-1, -1, -1):
			if not _blocked.has(index) and not taken.has(index):
				_spawn(worker, index)
				_break_order.append(worker)
				break
	_plan_breaks()


func _waiting_chair(worker: WorkerData) -> Sprite2D:
	for item in game.placed_furniture:
		if game._is_workplace(item) and item.workplace_id == _waiting[worker]:
			return item
	return null


func layout_changed() -> void:
	_blocked.clear()
	for item in game.placed_furniture:
		var cells: Array = game.previous_cells if item == game.object and game.moving_furniture else item.occupied_cells
		for cell in cells:
			_blocked[cell.get_index()] = item.furniture_data.furniture_id
	for worker in actors.keys():
		if worker.is_working():
			_plan_return(worker, game.get_worker_workplace(worker))
	sync_staff()


func depart(worker: WorkerData, chair: Sprite2D) -> void:
	_leave_chair(worker, chair)
	_plan_breaks()


func _leave_chair(worker: WorkerData, chair: Sprite2D) -> void:
	if not actors.has(worker):
		var exits := _doors(chair)
		if exits.is_empty():
			if not worker.on_auto_break and not worker.on_break:
				_waiting[worker] = chair.workplace_id
			return
		_waiting.erase(worker)
		var doorway := _choose_exit(exits, worker)
		var actor := _spawn(worker, doorway)
		if worker.on_auto_break or worker.on_break:
			chair.set_travelling(true)
		actor.leave(chair, doorway)
	if not _break_order.has(worker):
		_break_order.append(worker)


func return_to(worker: WorkerData, desk: Sprite2D) -> void:
	_waiting.erase(worker)
	if actors.has(worker):
		_stop_conversation(worker)
		_break_order.erase(worker)
		worker.coffee_place = 0
		var actor := actors[worker]
		actor.had_coffee = false
		actor.cup_time = 0
		actor.machine = -1
		desk.set_travelling(true)
		_plan_return(worker, desk)
		_plan_breaks()


func _neighbors(i: int) -> Array[int]:
	var result: Array[int] = []
	if i + _cols < points.size():
		result.append(i+_cols)
	if i % _cols < _cols-1 and i+1 < points.size():
		result.append(i+1)
	if i >= _cols:
		result.append(i-_cols)
	if i % _cols > 0:
		result.append(i-1)
	return result


func _doors(desk: Sprite2D) -> Array[int]:
	return _open_sides(desk.occupied_cells[0].get_index(), desk.flip_h, _blocked)


func _open_sides(i: int, flipped: bool, occupied: Dictionary) -> Array[int]:
	var order := [1,-_cols,_cols,-1] if flipped else [_cols,-1,1,-_cols]
	var adjacent := _neighbors(i)
	var doors: Array[int] = []
	for offset in order:
		var cell: int = i + offset
		if adjacent.has(cell) and not occupied.has(cell):
			doors.append(cell)
	return doors


# Porównanie dwóch układów nie zmienia siatki, zajętości ani tras pracowników.
# Wynik łączy konkretne biurko z polem jego znacznika, również przed nadaniem ID.
func closed_desks(preview: Sprite2D = null, footprint: Array = []) -> Dictionary:
	var occupied := _blocked.duplicate()
	var desks: Array = game.placed_furniture.duplicate()
	if preview:
		if game.moving_furniture:
			for cell in game.previous_cells:
				occupied.erase(cell.get_index())
		else:
			desks.append(preview)
		for cell in footprint:
			occupied[cell.get_index()] = preview.furniture_data.furniture_id
	var closed := {}
	for item in desks:
		if not game._is_workplace(item):
			continue
		var cells: Array = item.occupied_cells
		if item == preview:
			cells = footprint
		elif game.moving_furniture and item == game.object:
			cells = game.previous_cells
		if not cells.is_empty():
			var index: int = cells[0].get_index()
			if _open_sides(index, item.flip_h, occupied).is_empty():
				closed[item] = index
	return closed


# Po stronie krzesła może być ślepa wnęka. Sprawdź każdy rozłączny obszar
# tylko raz. Przy równych możliwościach zachowaj kolejność stron krzesła.
func _choose_exit(exits: Array[int], worker: WorkerData) -> int:
	var chosen := exits[0]
	if exits.size() == 1:
		return chosen
	var visited := {}
	var best := -1
	for entry in exits:
		if visited.has(entry):
			continue
		var area: Dictionary = _explore(entry, worker).distance
		if entry == exits[0] and area.has_all(exits):
			return chosen
		visited.merge(area)
		var attraction := 0
		for i: int in area:
			for neighbor in _neighbors(i):
				var item: int = _blocked.get(neighbor, 0)
				if item == COFFEE or item == PLANT:
					attraction = maxi(attraction, item)
		var score := attraction * points.size() + area.size()
		if score > best:
			best = score
			chosen = entry
	return chosen


func _reserved(except: WorkerData) -> Dictionary:
	var taken := {}
	for worker in actors:
		var other := actors[worker]
		if worker != except and not worker.is_working():
			taken[other.destination] = true
	return taken


# Dystans i poprzednik każdego dostępnego pola. Nigdy nie ścinamy narożników.
func _explore(start: int, worker: WorkerData) -> Dictionary:
	# Ludzie zwiększają koszt przejścia, lecz nie zamykają wąskiego korytarza.
	var traffic := {}
	var opposing := {}
	for other in actors:
		if other != worker:
			var actor := actors[other]
			traffic[actor.cell] = 3
			var from := actor.cell
			for i in actor.route:
				traffic[i] = 2
				opposing[Vector2i(i, from)] = true
				from = i
	for i in _reserved(worker):
		traffic[i] = 8
	var queue: Array[int] = [start]
	var previous := {start: -1}
	var distance := {start: 0}
	var cursor := 0
	while cursor < queue.size():
		var current := queue[cursor]
		cursor += 1
		for i in _neighbors(current):
			if _blocked.has(i):
				continue
			var cost: int = distance[current] + 1 + traffic.get(i, 0)
			# Dwóch ludzi na tej samej krawędzi w przeciwnych kierunkach
			# minie się innym przejściem, o ile istnieje rozsądne obejście.
			if opposing.has(Vector2i(current, i)):
				cost += 12
			if distance.has(i) and distance[i] <= cost:
				continue
			previous[i] = current
			distance[i] = cost
			queue.append(i)
	return {"previous": previous, "distance": distance}


func _has_queue(machine: int) -> bool:
	for person in _break_order:
		if actors[person].machine == machine and person.coffee_place > 1:
			return true
	return false


func _plan_breaks() -> void:
	var taken := {}
	var lines := {}
	# Najpierw miejsce dla obsługiwanych i oczekujących. Osoby po kawie
	# ustępują kolejce także wtedy, gdy jest tylko jedno dojście do ekspresu.
	var order: Array[WorkerData] = []
	for person in _break_order:
		if not actors[person].had_coffee:
			order.append(person)
	for person in _break_order:
		if actors[person].had_coffee:
			order.append(person)
	for person in order:
		var actor := actors[person]
		var paths := _explore(actor.nearest_cell(_blocked), person)
		var spot := _break_spot(actor, paths.distance, taken, lines)
		var goal: int = spot.cell
		if goal == -1:
			_finish(person)
			continue
		taken[goal] = true
		var machine: int = spot.machine
		var rank := 0
		if machine != -1:
			if not lines.has(machine):
				lines[machine] = []
			lines[machine].append(goal)
			rank = lines[machine].size()
		person.coffee_place = rank
		var drink := rank == 1
		if actor.machine != machine or not drink:
			actor.cup_time = 0.0
		actor.machine = machine
		if actor.phase == Actor.Phase.REST and goal == actor.destination and drink == actor.coffee:
			actor.rest_left = spot.left
			continue
		_stop_conversation(person)
		actor.set_route(_path(paths.previous, goal), null, drink, spot.left)


# Każdy ekspres ma osobną kolejkę. Najpierw wybierz osiągalny ekspres,
# potem wolne pole obok poprzednika. Odległość mierzymy po polach siatki.
func _break_spot(actor: Actor, distance: Dictionary, taken: Dictionary, lines: Dictionary) -> Dictionary:
	var machine := -1
	var best := INF
	var service := -1
	if not actor.had_coffee:
		for item: int in _blocked:
			if _blocked[item] != COFFEE:
				continue
			var line: Array = lines.get(item, [])
			for door in _neighbors(item):
				if not distance.has(door) or _blocked.has(door) or (line.is_empty() and taken.has(door)):
					continue
				var cost: float = distance[door] + 8.0 * line.size()
				if points[door].y > points[item].y:
					cost -= 2.5
				# Nie zmieniaj kolejki przy zwykłym przeliczeniu ruchu.
				if item == actor.machine:
					cost -= points.size() * 10
					if door == actor.destination:
						cost -= 4
				if cost < best:
					best = cost
					machine = item
					service = door
	if machine != -1 and not lines.has(machine):
		return {"cell": service, "machine": machine, "left": points[machine].x < points[service].x}

	var tail: int = lines[machine].back() if machine != -1 else -1
	best = -INF
	var spot := {"cell": -1, "machine": machine, "left": false}
	for i: int in distance:
		if taken.has(i) or _blocked.has(i):
			continue
		var score := 1.0 if i == actor.destination else -absf(distance[i] - 3.0)
		var left := points[i].x > points[-1].x
		if tail != -1:
			var delta := Vector2i(i % _cols, floori(float(i) / _cols)) - Vector2i(tail % _cols, floori(float(tail) / _cols))
			score = -20.0 * (absi(delta.x) + absi(delta.y)) - distance[i]
			if i == actor.destination:
				score += 4.0
			left = points[tail].x < points[i].x
		else:
			for neighbor in _neighbors(i):
				if _blocked.get(neighbor) == PLANT:
					var value: float = 50.0 - distance[i]
					if actor.temperament == WorkerData.Temperament.CALM:
						value += 8.0
					if points[i].y > points[neighbor].y:
						value += 2.5
					if value > score:
						score = value
						left = points[neighbor].x < points[i].x
				elif _blocked.get(neighbor) == COFFEE and actor.had_coffee:
					score -= 60
			# Przy kilku miejscach obok roślin wybór zależy od towarzystwa.
			for neighbor in _neighbors(i):
				if not taken.has(neighbor):
					continue
				if actor.temperament == WorkerData.Temperament.SOCIAL:
					score += 6.0
					break
				if actor.temperament == WorkerData.Temperament.CALM:
					score -= 4.0
		var diagonal := _cols + 1
		if taken.has(i-diagonal) or taken.has(i+diagonal):
			score -= 120
		if score > best:
			best = score
			spot = {"cell": i, "machine": machine, "left": left}
	return spot


func _path(previous: Dictionary, goal: int) -> Array[int]:
	var path: Array[int] = []
	while goal != -1:
		path.push_front(goal)
		goal = previous[goal]
	return path


func _approach(distance: Dictionary, desk: Sprite2D) -> int:
	var chosen := -1
	var best := INF
	for door in _doors(desk):
		if not distance.has(door):
			continue
		# Porównaj w jednostkach siatki koszt marszu z uwzględnieniem tłoku
		# oraz ostatnie kroki wokół mebla. Przy remisie preferuj stronę krzesła.
		var path := ChairPath.new(desk, points[door])
		var pitch := desk.global_position.distance_to(points[door])
		var cost: float = distance[door] + path.length / pitch
		if cost < best - 0.05:
			best = cost
			chosen = door
	return chosen


# Jeden przebieg po siatce dla całej listy stanowisk. Pusta trasa oznacza
# przydział bez marszu, również gdy dla danej osoby nie ma miejsca na podłodze.
func desk_routes(worker: WorkerData, desks: Array[Sprite2D]) -> Dictionary:
	var paths := {"previous": {}, "distance": {}}
	if actors.has(worker):
		var start := actors[worker].nearest_cell(_blocked)
		paths = _explore(start, worker)
	var routes := {}
	for desk in desks:
		routes[desk] = _path(paths.previous, _approach(paths.distance, desk))
	return routes


func _plan_return(worker: WorkerData, desk: Sprite2D) -> void:
	var actor := actors[worker]
	var paths := _explore(actor.nearest_cell(_blocked), worker)
	var goal := _approach(paths.distance, desk)
	if goal == -1:
		# Brak drogi nie może zablokować przydziału ani wymusić przejścia przez meble.
		_finish(worker)
		return
	actor.set_route(_path(paths.previous, goal), desk, false, false)
