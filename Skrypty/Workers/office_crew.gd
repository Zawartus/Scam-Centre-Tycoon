extends RefCounted

const Actor = preload("res://Skrypty/Workers/office_actor.gd")
var actors: Dictionary = {}
var seats: Dictionary = {}


func clear() -> void:
	for actor in actors.values():
		actor.free()
	actors.clear()
	seats.clear()


func _rest_spot(slot: int, size: Vector2, pitch: Vector2) -> Vector2:
	# Przerwy przy otwartych krawędziach podłogi, z dala od drzwi.
	var count := maxi(1, roundi(size.x / pitch.x))
	var column := floori(slot * 0.5) % count
	var line := floori(float(slot) / (count * 2))
	var point := Vector2((column + 0.5) * pitch.x, size.y - 12 - line * pitch.y)
	return point if slot % 2 == 0 else Vector2(point.y, point.x)


func tick(game, delta: float, restoring := false) -> void:
	var grid: GridContainer = game.grid
	var layout := grid.get_global_transform()
	var pitch: Vector2 = game.gridSize + Vector2.ONE * float(game.grid.borderSize)
	var extent := grid.size
	var entry := layout * Vector2(extent.x * 420.0 / 592.0, 9.0)
	var team: Array[WorkerData] = WorkerManager.employees
	if actors.is_empty() and team.is_empty():
		return
	seats.clear()
	for item in game.placed_furniture:
		if game._is_workplace(item) and item.assigned_worker:
			seats[item.assigned_worker] = item
	var leaving := actors.duplicate()
	var on_break := 0
	for person in team:
		leaving.erase(person)
		var actor: Actor = actors.get(person)
		if actor == null:
			actor = Actor.new()
			actors[person] = actor
			game.get_node("Furnitures").add_child(actor)
			actor.setup(person, entry)
		var desk: Sprite2D = seats.get(person)
		actor.on_break = person.on_break
		var at_desk := desk != null and not person.on_break
		var goal: Vector2
		var flipped := false
		if at_desk:
			flipped = game.previous_flip_h if game.moving_furniture and desk == game.object else desk.flip_h
			goal = game._committed_position(desk) + Vector2(34 if flipped else -34, -17)
		else:
			goal = layout * _rest_spot(on_break, extent, pitch)
			if person.on_break:
				goal = game.life.break_spot(game, person, goal)
			on_break += 1
		if restoring or (not actor.arrived() and actor.revision != game.life.layout_revision) or actor.destination != goal or actor.to_desk != at_desk:
			actor.plan(layout, pitch, extent, goal, at_desk, flipped, restoring)
			person.walk_left = actor.travel_time() if at_desk else 0.0
		actor.step(delta)
		person.activity = ""
		if not person.on_break:
			person.visit = null
		elif actor.arrived() and is_instance_valid(person.visit):
			person.activity = person.visit.furniture_data.use
		actor.activity = person.activity
		if person.on_break and actor.arrived() and person.activity == "" and person.buddy:
			actor.activity = "talk"
	for person in leaving:
		var actor: Actor = actors[person]
		if actor.destination != entry:
			actor.plan(layout, pitch, extent, entry, false, false, false)
		actor.step(delta)
		if actor.arrived():
			actor.queue_free()
			actors.erase(person)
