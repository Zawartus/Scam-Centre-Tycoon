extends RefCounted

const Actor = preload("res://Skrypty/Workers/office_actor.gd")
const DIRT_RATE := 0.25
const CLEAN_RATE := 8.0
const CLEAN_AT := 10.0
const CLEAN_PRICE := 20
var cleaner: Actor
var target: Sprite2D


func clear() -> void:
	if is_instance_valid(cleaner):
		cleaner.free()
	cleaner = null
	target = null


func _tile(game, item) -> Vector2i:
	var cells: Array = game.previous_cells if game.moving_furniture and item == game.object else item.occupied_cells
	var index: int = cells[0].get_index()
	return Vector2i(index % game.grid.columns, floori(float(index) / game.grid.columns))


func report(game, desk) -> Dictionary:
	var base: int = 50 + desk.furniture_data.comfort_bonus + desk.gear.comfort() + 3 * game.book.talents.ranks[4]
	var person: WorkerData = desk.assigned_worker
	if person and person.personality == WorkerData.Personality.OPTIMISM:
		base += 10
	if person and person.rapport < -40:
		base -= 6
	var tile := _tile(game, desk)
	var origin: Vector2 = game._committed_position(desk)
	var nearby := 0
	var noisy := 0
	var pcs := 0
	var cooled := false
	var lamp := false
	for item in game.placed_furniture:
		var data: FurnitureData = item.furniture_data
		var other := _tile(game, item)
		var offset := (other - tile).abs()
		if game.life.rooms.get(other) != game.life.rooms.get(tile):
			continue
		var radius := maxi(offset.x, offset.y)
		if radius == 1:
			nearby += 1
		if game._is_workplace(item) and item.has_worker() and item.assigned_worker.working():
			if radius <= 2:
				pcs += 1
			if offset.x + offset.y == 1:
				noisy += 1
		if item == desk:
			continue
		if data.comfort_bonus and origin.distance_to(game._committed_position(item)) <= data.comfort_radius:
			base += data.comfort_bonus
		lamp = lamp or radius <= data.light_range
		cooled = cooled or radius <= data.cooling_range
	var degrees := 22 if cooled else 22 + 2 * clampi(pcs - 2, 0, 4)
	var noise := noisy * 5
	var dirt := floori(desk.dirt / 5.0)
	var heat := 2 * (degrees - 22)
	var crowd := maxi(0, nearby - 3) * 3
	var daylight: bool = tile.x < 3 and not game.book.night() and game.life.rooms.get(tile) == game.life.rooms.get(Vector2i(0,tile.y))
	var light := 0 if daylight or lamp else 10
	return {
		"base": base, "total": clampi(base - noise - dirt - heat - crowd - light, 0, 100),
		"noise": noise, "dirt": dirt, "heat": heat, "crowd": crowd, "light": light,
		"nearby": nearby, "noisy": noisy, "pcs": pcs, "degrees": degrees,
		"daylight": daylight, "lamp": lamp, "cooled": cooled
	}


func clean_once(game, desk) -> void:
	if game.book.blocked() or not game.placed_furniture.has(desk) or desk.dirt < 5.0:
		return
	if game.book.purchase(CLEAN_PRICE):
		desk.dirt = 0.0
		desk.queue_redraw()
		if target == desk:
			target = null
		game._refresh_comfort()


func tick(game, delta: float) -> void:
	var changed := false
	var dirtiest: Sprite2D
	for desk in game.placed_furniture:
		if not game._is_workplace(desk):
			continue
		var worker: WorkerData = desk.assigned_worker
		var active: bool = worker != null and worker.working()
		if active != desk.running:
			desk.running = active
			changed = true
		if worker:
			# Użyj wyłącznie czasu faktycznie przepracowanego przez obecną osobę.
			var work := maxf(0.0, worker.work_seconds - desk.last_work)
			desk.last_work = worker.work_seconds
			changed = _soil(desk, DIRT_RATE * work) or changed
		if desk.dirt >= CLEAN_AT and (not dirtiest or desk.dirt > dirtiest.dirt):
			dirtiest = desk
	if WorkerManager.cleaner_hired:
		if not is_instance_valid(target) or not game.placed_furniture.has(target):
			target = dirtiest
		changed = _clean(game, delta) or changed
	elif cleaner:
		clear()
	if changed:
		game._refresh_comfort()


func _soil(desk, amount: float) -> bool:
	var before := floori(desk.dirt / 5.0)
	desk.dirt = clampf(desk.dirt + amount, 0.0, 100.0)
	if before != floori(desk.dirt / 5.0):
		desk.queue_redraw()
		return true
	return false


static func profile() -> WorkerData:
	var person := WorkerData.new()
	person.employee_id = 81
	person.employee_name = "Irena Maj"
	return person


func _clean(game, delta: float) -> bool:
	var layout: Transform2D = game.grid.get_global_transform()
	var pitch: Vector2 = game.gridSize + Vector2.ONE * float(game.grid.borderSize)
	var extent: Vector2 = game.grid.size
	var entry := layout * Vector2(extent.x * 420.0 / 592.0, 9.0)
	if not cleaner:
		cleaner = Actor.new()
		game.get_node("Furnitures").add_child(cleaner)
		cleaner.setup(profile(), entry)
		cleaner.cleaner = true
	var goal := entry
	if target:
		goal = game._committed_position(target) + Vector2(0, 30)
	if cleaner.destination != goal or (not cleaner.arrived() and cleaner.revision != game.life.layout_revision):
		cleaner.plan(layout, pitch, extent, goal, false, false, false)
	cleaner.sweeping = target != null and cleaner.arrived()
	cleaner.step(delta)
	if not cleaner.sweeping:
		return false
	var changed := _soil(target, -CLEAN_RATE * delta)
	if target.dirt <= 0.0:
		target = null
	return changed
