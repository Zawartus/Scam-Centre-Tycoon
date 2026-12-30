
extends "res://Skrypty/Catalog/furniture.gd"

const SeatedWorker = preload("res://Skrypty/Workers/seated_worker.gd")
var _seated: SeatedWorker

# Przypisany pracownik
var workplace_id: int = -1
var assigned_worker: WorkerData = null


func assign_worker(worker: WorkerData) -> void:
	assigned_worker = worker
	worker.workplace_id = workplace_id
	if not _seated:
		_seated = SeatedWorker.new()
		_seated.name = "SeatedWorker"
		add_child(_seated)
	_seated.start(worker)
	set_facing(flip_h)


func set_travelling(value: bool) -> void:
	if value:
		_seated.stop()
	elif assigned_worker:
		_seated.start(assigned_worker)


func set_facing(mirrored: bool) -> void:
	flip_h = mirrored
	if not _seated:
		return
	# Środek grafiki 40 × 40, z głową wysuniętą o 24 px ponad górną krawędź.
	var center := get_rect().position + Vector2(20, -4)
	_seated.position = Vector2(-center.x if mirrored else center.x, center.y)
	_seated.flip_h = mirrored
	_seated.queue_redraw()


func set_compact_bubble(enabled: bool) -> void:
	if _seated:
		_seated.bubble.set_compact(enabled)


func hits_employee(local: Vector2) -> bool:
	return has_worker() and _seated != null and _seated.visible and _seated.is_pixel_opaque(_seated.transform.affine_inverse() * local)


func unassign_worker() -> void:
	if assigned_worker != null:
		assigned_worker.workplace_id = -1
		assigned_worker.on_auto_break = false
	assigned_worker = null
	if _seated:
		_seated.stop()


func has_worker() -> bool:
	return assigned_worker != null


func _exit_tree() -> void:
	unassign_worker()
