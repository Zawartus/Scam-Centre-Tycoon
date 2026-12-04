
extends Sprite2D

@export var rect: Rect2

var occupied_cells: Array = []
var furniture_data: FurnitureData

# Przypisany pracownik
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


func unassign_worker() -> void:
	assigned_worker = null


func has_worker() -> bool:
	return assigned_worker != null
