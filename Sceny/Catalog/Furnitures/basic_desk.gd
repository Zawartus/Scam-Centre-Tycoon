
extends Sprite2D

@export var rect: Rect2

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
	worker.workplace_id = workplace_id


func unassign_worker() -> void:
	if assigned_worker != null:
		assigned_worker.workplace_id = -1
	assigned_worker = null


func has_worker() -> bool:
	return assigned_worker != null


func _exit_tree() -> void:
	unassign_worker()
