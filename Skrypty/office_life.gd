extends RefCounted

const Actor = preload("res://Skrypty/Workers/office_actor.gd")
var boss: Actor
var refresh := 0.0
var walls := {}
var rooms := {}
var routes := AStarGrid2D.new()
var last_prestige := -1
var last_alert := 0
var layout_revision := 0


func reset() -> void:
	if is_instance_valid(boss):
		boss.free()
	boss = null
	refresh = 0.0
	last_prestige = -1
	last_alert = 0


func relocate(game) -> void:
	var book = game.book
	var c = book.company
	var next: int = c.site + 1
	if next >= c.SITES.size() or book.office_level() < c.LEVEL[next] or book.blocked():
		return
	if not book.purchase(c.PRICE[next]):
		return
	game._set_views(false, false)
	var tiles := []
	for item in game.placed_furniture:
		tiles.append(game.conditions._tile(game, item))
	c.site = next
	resize(game, c.SIDE[next])
	for i in tiles.size():
		var tile: Vector2i = tiles[i] + Vector2i.ONE
		var cell = game.grid.get_child(tile.y * game.grid.columns + tile.x)
		var item = game.placed_furniture[i]
		item.occupied_cells = [cell]
		cell.full = true
		item.global_position = game.anchor_position(cell)
	rebuild(game)
	game._refresh_comfort(true)
	game.crew.tick(game, 0.0, true)
	game.camera.reset_view()
	book.changed.emit()


func resize(game, side: int) -> void:
	game.crew.clear()
	game.conditions.clear()
	reset()
	var grid = game.grid
	if grid.columns != side:
		grid.set_anchors_preset(Control.PRESET_TOP_LEFT, true)
		grid.width = side
		grid.height = side
		grid.size = Vector2.ONE * (side * 83 - 3)
		grid.position = Vector2(15.45648, 5.6745) - grid.size / 2.0
	game.get_node("Office").queue_redraw()


func rebuild(game) -> void:
	var c = game.book.company
	c.furniture.clear()
	walls.clear()
	rooms.clear()
	c.power = 0
	c.max_pcs = 0
	var functions := {}
	var side: int = game.grid.columns
	routes.region = Rect2i(0,0,side,side)
	routes.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	routes.update()
	routes.fill_solid_region(routes.region, false)
	for item in game.placed_furniture:
		var data: FurnitureData = item.furniture_data
		var kind := data.use
		if game._is_workplace(item):
			c.power += item.gear.pc_level
			c.max_pcs += int(item.gear.pc_level == 5)
		elif data.category == "Electronics" or kind == "server":
			c.power += 3 if data.cooling_range else 1
		if kind.is_empty():
			continue
		if not c.furniture.has(kind):
			c.furniture[kind] = []
		c.furniture[kind].append(item)
		if kind == "wall":
			var tile: Vector2i = game.conditions._tile(game,item)
			walls[tile] = true
			routes.set_point_solid(tile)
		if kind in ["food","drink","wc","rest","game","train","boss","storage","server"]:
			functions["food" if kind == "drink" else kind] = true
	c.rooms = functions.size()
	if not c.has("boss"):
		c.owner_job = false
	layout_revision += 1
	# Ściany i drzwi rozdzielają strefy akustyczne. Drzwi pozostają przechodnie.
	var barriers := walls.duplicate()
	for door in c.furniture.get("door", []):
		barriers[game.conditions._tile(game,door)] = true
	for y in side:
		for x in side:
			var start := Vector2i(x,y)
			if barriers.has(start) or rooms.has(start):
				continue
			var pending := [start]
			rooms[start] = start
			while pending:
				var p: Vector2i = pending.pop_back()
				for offset in [Vector2i.LEFT,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN]:
					var q: Vector2i = p + offset
					if routes.region.has_point(q) and not barriers.has(q) and not rooms.has(q):
						rooms[q] = start
						pending.append(q)
	_update_team(game, 0.0)
	game.get_node("Office").queue_redraw()


func _update_team(game, delta: float) -> void:
	var c = game.book.company
	var team: Array[WorkerData] = WorkerManager.employees
	var mood := 0.0
	var comfort := 0.0
	var leads := {}
	var fame: int = c.site * 9 + 2 * String.num_int64(c.claims, 2).count("1")
	var unique := {}
	var server := 0.0
	for item in game.placed_furniture:
		var data: FurnitureData = item.furniture_data
		if not unique.has(data):
			fame += data.fame
			unique[data] = true
		if data.use == "server":
			server += minf(0.1, data.price / 25000.0)
	for w in team:
		if w.job == "Kierownik" and w.working():
			leads[w.division] = true
		mood += w.hapiness
		comfort += w.komfort
	for w in team:
		w.supervised = leads.has(w.division)
		w.boost = 1.0 + minf(0.3, server) + (0.08 if w.supervised else 0.0)
	if team.size() > 0:
		fame += floori(mood / team.size() / 5.0)
		if comfort / team.size() >= 80.0:
			c.comfort_time = minf(60, c.comfort_time + delta)
		elif c.comfort_time < 60:
			c.comfort_time = 0
	WorkerManager.prestige = clampi(fame, 0, 100)
	c.prestige = WorkerManager.prestige
	if last_prestige != c.prestige:
		last_prestige = c.prestige
		if game.catalog.visible:
			game.catalog.refresh_selection()


func tick(game, delta: float) -> void:
	_boss(game, delta)
	refresh += delta
	var c = game.book.company
	if last_alert != c.alert:
		last_alert = c.alert
		if c.alert and c.warnings.size() and not game.book.blocked():
			game.toolbar.notify_player(c.warnings[0], Color("ffd085"))
	if refresh < 1.0:
		return
	var dt := refresh
	refresh = 0
	_update_team(game, dt)
	var leaving := []
	for w in WorkerManager.employees:
		if not w.working():
			continue
		if w.work_seconds >= w.raise_at and w.work_seconds - dt < w.raise_at:
			c.mail("%s prosi o podwyżkę. Otwórz Firma → Kadry." % w.employee_name)
			game.toolbar.notify_player(c.warnings.front())
		w.upset = w.upset + dt if w.hapiness < 10 else 0.0
		if w.upset >= 240.0:
			leaving.append(w)
		elif w.upset >= 120.0 and w.upset - dt < 120.0:
			c.mail("%s myśli o odejściu. Podnieś morale w ciągu 2 minut." % w.employee_name)
			game.toolbar.notify_player(c.warnings.front())
		var desk = game.get_worker_workplace(w)
		if not desk:
			continue
		var near = null
		var best := 3
		var p: Vector2i = game.conditions._tile(game, desk)
		for other in game.placed_furniture:
			if other == desk or not game._is_workplace(other) or not other.has_worker() or not other.assigned_worker.working():
				continue
			var q: Vector2i = game.conditions._tile(game, other)
			var dist := p.distance_squared_to(q)
			if dist < best and rooms.get(p) == rooms.get(q):
				best = dist
				near = other.assigned_worker
		if not near:
			w.rapport = move_toward(w.rapport,0,dt)
			if w.rapport == 0:
				w.buddy = 0
			continue
		if w.buddy != near.employee_id:
			w.buddy = near.employee_id
			w.rapport = 0
		var tension: bool = (w.personality + near.personality) % 4 == 1
		w.rapport = move_toward(w.rapport, -100 if tension else 100, dt * 0.4)
	for w in leaving:
		WorkerManager.fire_worker(w, true)
		c.mail("%s odchodzi z powodu niskiego morale." % w.employee_name)
		game.toolbar.notify_player(c.warnings.front())
	game._refresh_comfort()


func break_spot(game, person: WorkerData, fallback: Vector2) -> Vector2:
	var c = game.book.company
	var wants := {"wc":person.bladder,"drink":person.thirst,"food":person.hunger,
		"rest":100.0-person.energy,"game":100.0-person.hapiness}
	if is_instance_valid(person.visit) and game.placed_furniture.has(person.visit):
		if wants.get(person.visit.furniture_data.use,0) > 2:
			return game._committed_position(person.visit) + Vector2(0,24)
	person.visit = null
	var best := 2.0
	for kind in wants:
		if wants[kind] <= best:
			continue
		for place in c.furniture.get(kind, []):
			if WorkerManager.employees.any(func(other): return other != person and other.visit == place and other.on_break):
				continue
			best = wants[kind]
			person.visit = place
			break
	return game._committed_position(person.visit) + Vector2(0,24) if person.visit else fallback


func _boss(game, delta: float) -> void:
	var c = game.book.company
	var grid: GridContainer = game.grid
	var layout := grid.get_global_transform()
	var goal := layout * Vector2(grid.size.x * 0.78, 22)
	if not is_instance_valid(boss):
		var profile := WorkerData.new()
		profile.employee_id = 200 + c.look
		profile.employee_name = c.owner
		boss = Actor.new()
		game.get_node("Furnitures").add_child(boss)
		boss.setup(profile,goal)
		boss.chief = true
	boss.jacket = Color(c.CLOTHES[c.outfit])
	var worker: WorkerData = WorkerManager.get_employee_by_id(c.talking_to)
	var desk = game.get_worker_workplace(worker) if worker else null
	var seated := false
	if desk and c.cooldown > 0:
		goal = game._committed_position(desk) + Vector2(16, 29)
	elif c.owner_job and c.has("boss"):
		goal = game._committed_position(c.furniture.boss[0]) + Vector2(-24,-9)
		seated = true
	else:
		var phase: float = game.book.elapsed * 0.14
		goal = layout * Vector2(grid.size.x * (0.53 + 0.28 * sin(floorf(phase))), 16)
	if boss.destination != goal or (not boss.arrived() and boss.revision != layout_revision):
		boss.plan(layout, Vector2(83,83), grid.size, goal, seated, false, false)
	boss.activity = "talk" if desk and c.cooldown > 0 and boss.arrived() else ""
	boss.step(delta)
	c.at_computer = seated and boss.arrived()


# Przy stawianiu ścian zostaw przejście. Drzwi można umieścić w ostatniej luce.
func can_partition(game, index: int) -> bool:
	var side: int = game.grid.columns
	var blocked := walls.duplicate()
	if game.moving_furniture:
		blocked.erase(game.conditions._tile(game, game.object))
	blocked[Vector2i(index % side, floori(float(index)/side))] = true
	var entrance := Vector2i(floori((side * 83 - 3) * 420.0 / 592.0 / 83.0),0)
	if blocked.has(entrance):
		return false
	var seen := {}
	seen[entrance] = true
	var queue := [entrance]
	while queue:
		var p: Vector2i = queue.pop_back()
		for offset in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.UP]:
			var q: Vector2i = p + offset
			if routes.region.has_point(q) and not seen.has(q) and not blocked.has(q):
				seen[q] = true
				queue.append(q)
	return seen.size() + blocked.size() == side * side
