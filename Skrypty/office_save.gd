extends RefCounted

# JSON zawiera tylko dane gry. Sceny dobieramy wyłącznie z lokalnego katalogu.
const FILE := "user://sct_office_v1.json"
const VERSION := 1
const FIELDS := [
	"employee_id", "employee_name", "age", "origin", "job", "description", "salary",
	"praca_pod_presja", "sila_perswazji", "hapiness", "energy", "workplace_id",
	"specialty", "work_steps"
]
var path := FILE


func _people(workers: Array) -> Array:
	var result := []
	for worker in workers:
		# Opcjonalny numer portretu, nigdy ścieżka do zasobu.
		var record := {
			"portrait_slot": worker.portrait_slot,
			"temperament": worker.temperament,
			"auto_breaks_enabled": worker.auto_breaks_enabled,
			"on_auto_break": worker.on_auto_break
		}
		for key in FIELDS:
			record[key] = worker.get(key)
		result.append(record)
	return result


func snapshot(game) -> Dictionary:
	var furniture := []
	for item in game.placed_furniture:
		var moving: bool = game.moving_furniture and item == game.object
		var cells: Array = game.previous_cells if moving else item.occupied_cells
		furniture.append({
			"type": item.furniture_data.furniture_id,
			"cell": cells[0].get_index(),
			"flip": game.previous_flip_h if moving else item.flip_h,
			"desk": item.workplace_id if game._is_workplace(item) else -1
		})
	return {
		"version": VERSION,
		"saved_at": Time.get_datetime_string_from_system(false, true),
		"columns": game.grid.columns, "cells": game.grid.get_child_count(),
		"furniture": furniture, "next_desk": game.next_workplace_id,
		"employees": _people(WorkerManager.employees),
		"candidates": _people(WorkerManager.candidates),
		"next_employee": WorkerManager.next_employee_id
	}


func exists() -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak")


func save_office(game) -> Error:
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify(snapshot(game)))
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK or _prepare(game, _read(temp)).is_empty():
		return ERR_FILE_CANT_WRITE
	# Zachowaj poprzedni plik do chwili bezpiecznej podmiany.
	var backup := path + ".bak"
	if FileAccess.file_exists(path):
		error = DirAccess.rename_absolute(path, backup)
		if error != OK:
			return error
	error = DirAccess.rename_absolute(temp, path)
	if error != OK and FileAccess.file_exists(backup):
		DirAccess.rename_absolute(backup, path)
	return error


func _read(file_path: String) -> Dictionary:
	var f := FileAccess.open(file_path, FileAccess.READ)
	if not f or f.get_length() > 4194304:
		return {}
	var json := JSON.new()
	if json.parse(f.get_as_text()) == OK and json.data is Dictionary:
		return json.data
	return {}


func _int_in(v, lo: int, hi: int) -> bool:
	return (v is float or v is int) and v >= lo and v <= hi and v == int(v)


func _restore_person(data, hired: bool, desks: Dictionary, used_ids: Dictionary, limit: int) -> WorkerData:
	if not data is Dictionary or not data.has_all(FIELDS):
		return null
	for key in ["employee_name", "origin", "job", "description"]:
		if not data[key] is String or data[key].length() > 512:
			return null
	for key in ["praca_pod_presja", "sila_perswazji", "hapiness"]:
		if not _int_in(data[key], 0, 100):
			return null
	if not _int_in(data.employee_id, 1, limit - 1) or used_ids.has(int(data.employee_id)):
		return null
	if not _int_in(data.age, 16, 100) or not _int_in(data.salary, 0, 2147483647):
		return null
	if not _int_in(data.specialty, 0, 2) or not _int_in(data.work_steps, 0, 2147483647):
		return null
	if not (data.energy is int or data.energy is float) or not (data.energy >= 0 and data.energy <= 100):
		return null
	if not _int_in(data.workplace_id, -1, 2147483647):
		return null
	var desk := int(data.workplace_id)
	if desk != -1 and (not hired or not desks.has(desk) or desks[desk] != null):
		return null
	var slot = data.get("portrait_slot", -1)
	if not _int_in(slot, -1, WorkerManager.PORTRAIT_AGES.size() - 1):
		return null
	var temperament = data.get("temperament", WorkerData.default_temperament(int(data.employee_id)))
	if not _int_in(temperament, 0, WorkerData.TRAITS.size() - 1):
		return null
	# Oba pola są opcjonalne w starszych biurach v1.
	var enabled = data.get("auto_breaks_enabled", true)
	var resting = data.get("on_auto_break", false)
	if not enabled is bool or not resting is bool:
		return null
	if resting and (desk == -1 or not enabled):
		return null
	var worker := WorkerData.new()
	worker.auto_breaks_enabled = enabled
	worker.on_auto_break = resting
	worker.temperament = int(temperament) as WorkerData.Temperament
	worker.portrait_slot = int(slot)
	for key in FIELDS:
		worker.set(key, int(data[key]) if worker.get(key) is int else data[key])
	worker.is_hired = hired
	used_ids[worker.employee_id] = true
	if desk != -1:
		desks[desk] = worker
	return worker


# Przygotuj komplet danych poza drzewem. Wadliwy zapis nie usuwa bieżącej gry.
func _prepare(game, data: Dictionary) -> Dictionary:
	var count: int = game.grid.get_child_count()
	if not _int_in(data.get("version"), VERSION, VERSION):
		return {}
	if not _int_in(data.get("columns"), game.grid.columns, game.grid.columns) or not _int_in(data.get("cells"), count, count):
		return {}
	if not _int_in(data.get("next_employee"), 1, 2147483647) or not _int_in(data.get("next_desk"), 1, 2147483647):
		return {}
	for key in ["furniture", "employees", "candidates"]:
		if not data.get(key) is Array or data[key].size() > maxi(count, 256):
			return {}
	var catalog := {}
	for item in CatalogManager.furniture_list:
		catalog[item.furniture_id] = item
	var occupied := {}
	var desks := {}
	var items := []
	var capacity := 0
	for entry in data.furniture:
		if not entry is Dictionary or not _int_in(entry.get("type"), 1, 2147483647):
			return {}
		var kind: FurnitureData = catalog.get(int(entry.type))
		if not kind or not kind.furniture_scene or not _int_in(entry.get("cell"), 0, count - 1):
			return {}
		if not entry.get("flip") is bool or not _int_in(entry.get("desk"), -1, int(data.next_desk) - 1):
			return {}
		var desk := int(entry.desk)
		if kind.worker_slots > 0:
			if desk <= 0 or desks.has(desk):
				return {}
			desks[desk] = null
			capacity += kind.worker_slots
		elif desk != -1:
			return {}
		var temp := kind.furniture_scene.instantiate()
		var cells: Array = game.cells_at(int(entry.cell), temp.rect.size)
		temp.free()
		if cells.is_empty():
			return {}
		for cell in cells:
			if occupied.has(cell):
				return {}
			occupied[cell] = true
		items.append({"kind": kind, "cells": cells, "desk": desk, "flip": entry.flip})
	if data.employees.size() > capacity:
		return {}
	var ids := {}
	var team: Array[WorkerData] = []
	var offers: Array[WorkerData] = []
	for hired in [true, false]:
		for record in (data.employees if hired else data.candidates):
			var person := _restore_person(record, hired, desks, ids, int(data.next_employee))
			if person == null:
				return {}
			if hired:
				team.append(person)
			else:
				offers.append(person)
	return {"items": items, "desks": desks, "team": team, "offers": offers}


func load_office(game) -> Error:
	var data := _read(path if FileAccess.file_exists(path) else path + ".bak")
	var plan := _prepare(game, data)
	if plan.is_empty():
		return ERR_FILE_CORRUPT
	game._set_views(false, false, false)
	game.walks.clear()
	game.selected_object = null
	game.worker_menu_choices.clear()
	game.furniture_menu.clear()
	CatalogManager.selected_furniture = null
	game.catalog.refresh_selection()
	for old in game.placed_furniture:
		old.free()
	game.placed_furniture.clear()
	for cell in game.grid.get_children():
		cell.full = false

	WorkerManager.employees = plan.team
	WorkerManager.candidates = plan.offers
	WorkerManager.fill_missing_portraits()
	WorkerManager.next_employee_id = int(data.next_employee)
	game.next_workplace_id = int(data.next_desk)
	for entry in plan.items:
		var item = game.create_furniture(entry.kind)
		item.occupied_cells = entry.cells
		item.global_position = game.anchor_position(entry.cells[0])
		game.set_facing(item, entry.flip)
		for cell in entry.cells:
			cell.full = true
		if entry.desk > 0:
			item.workplace_id = entry.desk
			if plan.desks[entry.desk] != null:
				item.assign_worker(plan.desks[entry.desk])
		game.placed_furniture.append(item)

	game._sync_workplace_capacity()
	game._layout_changed()
	WorkerManager.employees_changed.emit()
	game.get_node("WorkerStatsTimer").start()
	game.get_node("Camera/Camera2D").reset_view()
	return OK
