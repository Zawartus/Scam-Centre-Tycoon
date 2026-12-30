
extends Sprite2D

@export var rect: Rect2
var gear := preload("res://Skrypty/station_gear.gd").new()

var dirt := 0.0
var last_work := 0.0
var running := false
var occupied_cells: Array = []
var furniture_data: FurnitureData

# Przypisany pracownik
var workplace_id: int = -1
var assigned_worker: WorkerData = null


func get_global_rect():
	return Rect2(
		global_position - rect.size / 2,
		rect.size
	)


func set_on_place():
	modulate.a = 1


func assign_worker(worker: WorkerData) -> void:
	assigned_worker = worker
	last_work = worker.work_seconds
	worker.workplace_id = workplace_id
	worker.station = gear


func unassign_worker() -> void:
	if assigned_worker != null:
		assigned_worker.workplace_id = -1
		assigned_worker.station = null
	assigned_worker = null


func has_worker() -> bool:
	return assigned_worker != null


func _exit_tree() -> void:
	unassign_worker()


func _draw() -> void:
	if not texture or (dirt < 20.0 and gear.desk_level == 1 and gear.pc_level == 1):
		return
	var origin := get_rect().position
	if flip_h:
		origin.x += get_rect().size.x
	draw_set_transform(origin, 0, Vector2(-1 if flip_h else 1, 1))
	var crumbs := [Vector2(12, 21), Vector2(45, 12), Vector2(16, 22), Vector2(41, 12), Vector2(10, 19)]
	for i in floori(dirt / 20.0):
		draw_rect(Rect2(crumbs[i], Vector2(3, 2)), Color("72483a"))
		draw_rect(Rect2(crumbs[i], Vector2.ONE), Color("df9851"))
	var mint := Color("58e4bf")
	var gold := Color("ffcd69")
	if gear.desk_level > 1:
		var trim := gold if gear.desk_level == 3 else mint
		var shade := Color("a96732") if gear.desk_level == 3 else Color("286660")
		for i in 11:
			draw_rect(Rect2(1 + i * 2, 19 + i, 2, 2), shade)
			draw_rect(Rect2(1 + i * 2, 19 + i, 2, 1), trim)
		for i in 17:
			draw_rect(Rect2(23 + i * 2, 29 - i, 2, 1), trim)
		if gear.desk_level == 3:
			for foot in [Vector2(2, 34), Vector2(20, 43), Vector2(52, 26)]:
				draw_rect(Rect2(foot, Vector2(4, 2)), gold)
	if gear.pc_level > 1:
		var light := gold if gear.pc_level == 3 else mint
		for i in 5:
			draw_rect(Rect2(26 + i * 2, 12 - i, 2, 4), Color("1b3043"))
			draw_rect(Rect2(26 + i * 2, 12 - i, 2, 1), light)
		for i in gear.pc_level - 1:
			draw_rect(Rect2(27 + i * 4, 14 - i * 2, 2, 1), light)
