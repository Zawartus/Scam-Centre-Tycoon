extends RefCounted

# JSON zawiera tylko dane gry. Sceny dobieramy wyłącznie z lokalnego katalogu.
const FILE := "user://sct_office_v1.json"
const VERSION := 9
const Company = preload("res://Skrypty/company.gd")
const STAFF := ["hunger", "thirst", "bladder", "division", "raise_at", "upset", "rapport", "buddy", "inspiration"]
const V7_XP_PER_LEVEL := 100
const OfficeProgress = preload("res://Skrypty/office_progress.gd")
const Gear = preload("res://Skrypty/station_gear.gd")
const Economy = preload("res://Skrypty/economy.gd")
const Progress = preload("res://Scripts/talent_progress.gd")
const MAX_AMOUNT := 9000000000000
const FIELDS := [
	"employee_id", "employee_name", "age", "origin", "job", "description", "salary",
	"praca_pod_presja", "sila_perswazji", "hapiness", "energy", "workplace_id",
	"specialty", "personality", "work_seconds", "job_seconds", "job_income", "completed",
	"earned_total", "last_payout", "on_break"
]
var path := FILE


func _people(workers: Array) -> Array:
	var result := []
	for worker in workers:
		var record := {}
		for key in FIELDS + STAFF:
			record[key] = worker.get(key)
		record["scam_id"] = worker.scam_id
		record["mistakes"] = worker.mistakes
		record["report_bias"] = worker.report_bias
		result.append(record)
	return result


func snapshot(game) -> Dictionary:
	var furniture := []
	for item in game.placed_furniture:
		var moving: bool = game.moving_furniture and item == game.object
		var cells: Array = game.previous_cells if moving else item.occupied_cells
		furniture.append({
			"type": item.furniture_data.furniture_id,
			"dirt": item.dirt if game._is_workplace(item) else 0.0,
			"cell": cells[0].get_index(),
			"flip": game.previous_flip_h if moving else item.flip_h,
			"desk": item.workplace_id if game._is_workplace(item) else -1,
			"desk_level": item.gear.desk_level if game._is_workplace(item) else 1,
			"pc_level": item.gear.pc_level if game._is_workplace(item) else 1
		})
	return {
		"version": VERSION,
		"company": game.book.company.snapshot(),
		"campaign": game.book.campaign.snapshot(),
		"cleaner": WorkerManager.cleaner_hired,
		"economy": ScamManager.economy.snapshot(),
		"unlocked": ScamManager.unlocked.keys(),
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
	file.store_string(JSON.stringify(snapshot(game), "", true, true))
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK or _read(temp).is_empty():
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


func _number(value, maximum: float) -> bool:
	return (value is float or value is int) and value >= 0.0 and value <= maximum


func _restore_person(data, hired: bool, desks: Dictionary, used_ids: Dictionary, limit: int) -> WorkerData:
	if not data is Dictionary or not data.has_all(FIELDS):
		return null
	for key in ["employee_name", "origin", "job", "description"]:
		if not data[key] is String or data[key].length() > 512:
			return null
	for key in ["praca_pod_presja", "sila_perswazji"]:
		if not _int_in(data[key], 0, 100):
			return null
	if not _int_in(data.employee_id, 1, limit - 1) or used_ids.has(int(data.employee_id)):
		return null
	if not _int_in(data.age, 16, 100) or not _int_in(data.salary, 0, 2147483647):
		return null
	if not _int_in(data.personality, 0, WorkerData.TRAITS.size() - 1):
		return null
	if not _int_in(data.specialty, 0, 2) or not _number(data.work_seconds, MAX_AMOUNT):
		return null
	for key in ["completed", "earned_total", "last_payout"]:
		if not _int_in(data[key], 0, MAX_AMOUNT):
			return null
	if not _number(data.job_seconds, 60) or not _number(data.job_income, 10000) or not data.on_break is bool or (not hired and data.on_break):
		return null
	if not _number(data.hapiness, 100) or not _number(data.energy, 100):
		return null
	if not _int_in(data.workplace_id, -1, 2147483647):
		return null
	var desk := int(data.workplace_id)
	if desk != -1 and (not hired or not desks.has(desk) or desks[desk] != null):
		return null
	var worker := WorkerData.new()
	for key in FIELDS:
		worker.set(key, int(data[key]) if worker.get(key) is int else data[key])
	if not _int_in(data.get("mistakes", 0), 0, MAX_AMOUNT):
		return null
	for field in STAFF:
		var value = data.get(field, worker.get(field))
		var limit_value := 2147483647 if field in ["raise_at","buddy"] else (3 if field == "division" else 1000)
		if worker.get(field) is int:
			if not _int_in(value,0,limit_value - 1):
				return null
			worker.set(field,int(value))
		elif not _number(value,limit_value) and not (field == "rapport" and _number(-float(value) if value is float or value is int else null, 100)):
			return null
		else:
			worker.set(field,value)
	if not _int_in(data.get("report_bias",10), 0, 100):
		return null
	worker.report_bias = int(data.get("report_bias",10))
	worker.mistakes = int(data.get("mistakes", 0))
	worker.scam_id = data.get("scam_id", "")
	worker.is_hired = hired
	used_ids[worker.employee_id] = true
	if desk != -1:
		desks[desk] = worker
	return worker


func _valid_finances(data: Dictionary) -> bool:
	var ledger = data.get("economy")
	if not ledger is Dictionary or not _int_in(ledger.get("balance"), -MAX_AMOUNT, MAX_AMOUNT):
		return false
	if not _int_in(ledger.get("heat"), 0, Economy.HEAT_LIMIT) or not _int_in(ledger.get("fines"), 0, MAX_AMOUNT):
		return false
	if not ledger.has("talents"):
		ledger["talents"] = Progress.new().snapshot()
	if data.version < 9 and ledger.talents is Dictionary and _int_in(ledger.talents.get("work"),0,1920):
		var earned := int(ledger.talents.work)
		ledger.talents.work = mini((Progress.capacity() - 1) * Progress.PER_POINT, Progress.PER_POINT + floori(earned * Progress.PER_POINT / 120.0))
	if not Progress.valid(ledger.talents):
		return false
	if not _int_in(ledger.get("day"), 1, 2147483647) or not _number(ledger.get("elapsed"), Economy.DAY_SECONDS) or ledger.elapsed >= Economy.DAY_SECONDS:
		return false
	if not _int_in(ledger.get("pace"), 0, Economy.SPEEDS.size() - 1):
		return false
	if not _number(ledger.get("accrued_wages"), MAX_AMOUNT):
		return false
	for key in ["sales", "bonuses", "purchases", "resale"]:
		if not _int_in(ledger.get(key), 0, MAX_AMOUNT):
			return false
	if not ledger.get("history") is Array or ledger.history.size() != mini(int(ledger.day) - 1, 7):
		return false
	for value in ledger.history:
		if not _int_in(value, -MAX_AMOUNT, MAX_AMOUNT):
			return false
	if not data.get("unlocked") is Array or data.unlocked.size() > 4096:
		return false
	for id in data.unlocked:
		if not id is String or id.is_empty() or id.length() > 256:
			return false
	return true


func _upgrade(data: Dictionary) -> bool:
	var counts := {}
	for group in ["employees", "candidates"]:
		if not data.get(group) is Array:
			return false
		for record in data[group]:
			if not record is Dictionary or not _int_in(record.get("work_steps"), 0, 2147483647):
				return false
			record["work_seconds"] = float(record.work_steps) * 5.0
			record.merge({"job_seconds": 0.0, "job_income": 0.0, "completed": 0,
				"earned_total": 0, "last_payout": 0, "on_break": false}, true)
			var id = record.get("scam_id", "")
			if not id is String:
				return false
			if not id.is_empty():
				counts[id] = counts.get(id, 0) + 1
				if counts[id] > ScamManager.MAX_ASSIGNED:
					record.scam_id = ""
	if data.version == 1:
		data["economy"] = Economy.new().snapshot()
		data["unlocked"] = []
	else:
		var old = data.get("economy")
		if not old is Dictionary or not _int_in(old.get("step"), 0, 11) or not _int_in(old.get("wage_units"), 0, MAX_AMOUNT):
			return false
		var left = data.get("tick_left", 5.0)
		if not _number(left, 5.01):
			return false
		old["elapsed"] = old.step * 5.0 + clampf(5.0 - left, 0.0, 4.99)
		old["accrued_wages"] = old.wage_units / 12.0
		if old.has("talents"):
			if not old.talents is Dictionary or not _int_in(old.talents.get("work"), 0, 384):
				return false
			old.talents.work *= 5
	data.version = 3
	return true


# Przygotuj komplet danych poza drzewem. Wadliwy zapis nie usuwa bieżącej gry.
func _prepare(game, data: Dictionary) -> Dictionary:
	if not game.book.campaign.valid(data.get("campaign",{})):
		return {}
	var count: int = game.grid.get_child_count()
	# JSON zwraca liczby jako float, a sprawdzanie wersji w tablicy rozróżnia typy.
	if not _int_in(data.get("version"), 1, VERSION):
		return {}
	if not data.get("cleaner", false) is bool:
		return {}
	data.version = int(data.version)
	if data.version in [1, 2] and not _upgrade(data):
		return {}
	if data.get("version") == 3:
		if not data.get("furniture") is Array:
			return {}
		for entry in data.furniture:
			if not entry is Dictionary:
				return {}
			entry["desk_level"] = 1
			entry["pc_level"] = 1
		data.version = 4
	if data.get("version") == 4:
		if not data.get("economy") is Dictionary:
			return {}
		data.economy["heat"] = 0
		data.economy["fines"] = 0
		for key in ["employees", "candidates"]:
			if not data.get(key) is Array:
				return {}
			for record in data[key]:
				if not record is Dictionary or not _int_in(record.get("employee_id"), 1, 2147483647):
					return {}
				# Stare profile dostają tę samą cechę przy każdym wczytaniu.
				record["personality"] = (int(record.employee_id) * 7 + 1) % WorkerData.TRAITS.size()
		data.version = 5
	var legacy: bool = data.get("version") == 5
	if data.get("version") in [5, 6]:
		# Automatyczny odpoczynek ze starych zapisów nie jest decyzją gracza.
		for group in ["employees", "candidates"]:
			if not data.get(group) is Array:
				return {}
			for record in data[group]:
				if not record is Dictionary:
					return {}
				record["on_break"] = false
		data.version = 7
	if data.get("version") not in [7, 8, VERSION] or not _valid_finances(data):
		return {}
	if data.version < 9:
		data["company"] = Company.new().snapshot()
		data.economy.elapsed *= 3
	if not _valid_company(data.get("company")):
		return {}
	var side: int = Company.SIDE[int(data.company.site)]
	count = side * side
	if data.get("columns") != side or data.get("cells") != count:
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
	var decorations := 0
	for entry in data.furniture:
		if not entry is Dictionary or not _int_in(entry.get("type"), 1, 2147483647):
			return {}
		var kind: FurnitureData = catalog.get(int(entry.type))
		if not kind or not kind.furniture_scene or not _int_in(entry.get("cell"), 0, count - 1):
			return {}
		if not entry.get("flip") is bool or not _int_in(entry.get("desk"), -1, int(data.next_desk) - 1):
			return {}
		var max_level := Gear.MAX_LEVEL if kind.worker_slots > 0 else 1
		if not _int_in(entry.get("desk_level"), 1, max_level) or not _int_in(entry.get("pc_level"), 1, max_level):
			return {}
		if not _number(entry.get("dirt", 0.0), 100.0):
			return {}
		var desk := int(entry.desk)
		if kind.worker_slots > 0:
			if desk <= 0 or desks.has(desk):
				return {}
			desks[desk] = null
			capacity += kind.worker_slots
		elif desk != -1:
			return {}
		elif kind.category == "Decorations":
			decorations += 1
		# Katalog zawiera meble jednopolowe. Sprawdź mapę przed zmianą siatki.
		var cell := int(entry.cell)
		if occupied.has(cell):
			return {}
		occupied[cell] = true
		items.append({"kind": kind, "dirt": float(entry.get("dirt", 0.0)), "cell": cell, "desk": desk, "flip": entry.flip,
			"desk_level": int(entry.desk_level), "pc_level": int(entry.pc_level)})
	if data.employees.size() > capacity:
		return {}
	var ids := {}
	var counts := {}
	var team: Array[WorkerData] = []
	var offers: Array[WorkerData] = []
	for hired in [true, false]:
		for record in (data.employees if hired else data.candidates):
			if not record is Dictionary or not record.get("scam_id", "") is String:
				return {}
			var person := _restore_person(record, hired, desks, ids, int(data.next_employee))
			if person == null:
				return {}
			if not person.scam_id.is_empty():
				var job: ScamDefinition = ScamManager.economy.cases.get(person.scam_id)
				if not hired or not job or not data.unlocked.has(person.scam_id) or person.job_seconds >= job.duration_seconds:
					return {}
				counts[person.scam_id] = counts.get(person.scam_id, 0) + 1
				if counts[person.scam_id] > ScamManager.MAX_ASSIGNED:
					return {}
			elif person.job_seconds > 0.0 or person.job_income > 1.0:
				return {}
			if hired:
				team.append(person)
			else:
				offers.append(person)
	var owned := Vector3i(desks.size(), team.size(), decorations)
	if legacy:
		# W wersji 5 kolejne scenariusze wymagały 60, 120 i 180 sekund pracy.
		# Zachowaj dostęp oraz postęp pomiędzy progami, bez podwójnego XP.
		var old_seconds := mini(180, int(data.economy.talents.work))
		var old_xp := floori(old_seconds * (2.0 * V7_XP_PER_LEVEL / 60.0))
		var migrated := OfficeProgress.new()
		migrated.sync(owned)
		migrated.carried = maxi(0, old_xp - migrated.total())
		data.economy["office"] = migrated.snapshot()
	var saved = data.economy.get("office")
	if not saved is Dictionary or not _int_in(saved.get("desks"), owned.x, count):
		return {}
	if not _int_in(saved.get("staff"), owned.y, int(saved.desks)) or not _int_in(saved.get("decor"), owned.z, count):
		return {}
	# Przelicz tylko zdobyte XP. Nowe zakupy dają standardową liczbę punktów.
	var peaks := Vector3i(int(saved.desks), int(saved.staff), int(saved.decor))
	var base := OfficeProgress.score(peaks)
	var ratio := float(OfficeProgress.PER_LEVEL) / V7_XP_PER_LEVEL
	var old_limit := 6 * V7_XP_PER_LEVEL
	var max_carried := old_limit if data.version == 7 else floori((base + old_limit) * ratio) - base
	if data.version >= 9:
		max_carried = MAX_AMOUNT
	if not _int_in(saved.get("carried"), 0, max_carried):
		return {}
	if data.version == 7:
		saved.carried = floori((base + int(saved.carried)) * ratio) - base
	if data.version < 9:
		var old_total := base + int(saved.carried)
		var level := mini(25, 1 + floori(old_total / 150.0))
		saved.carried = maxi(0, OfficeProgress.required(level) + floori((old_total % 150) * OfficeProgress.cost(level) / 150.0) - base)
		data.version = VERSION
	var progress := OfficeProgress.new()
	progress.restore(saved)
	for id in data.unlocked:
		var scenario: ScamDefinition = ScamManager.economy.cases.get(id)
		if not scenario or progress.level() < scenario.required_level:
			return {}
	return {"items": items, "desks": desks, "team": team, "offers": offers}


func load_office(game) -> Error:
	var data := _read(path if FileAccess.file_exists(path) else path + ".bak")
	var plan := _prepare(game, data)
	if plan.is_empty():
		return ERR_FILE_CORRUPT
	game._set_views(false, false)
	game.life.resize(game, Company.SIDE[int(data.company.site)])
	game.book.company.restore(data.company)
	game.book.campaign.restore(data.get("campaign",{}))
	game.selected_object = null
	game.worker_menu_choices.clear()
	game.furniture_menu.clear()
	CatalogManager.selected_furniture = null
	for old in game.placed_furniture:
		old.free()
	game.placed_furniture.clear()
	for cell in game.grid.get_children():
		cell.full = false

	WorkerManager.cleaner_hired = data.get("cleaner", false)
	WorkerManager.employees = plan.team
	WorkerManager.candidates = plan.offers
	WorkerManager.next_employee_id = int(data.next_employee)
	game.next_workplace_id = int(data.next_desk)
	for entry in plan.items:
		var item = game.create_furniture(entry.kind)
		item.occupied_cells = [game.grid.get_child(entry.cell)]
		item.global_position = game.anchor_position(item.occupied_cells[0])
		item.flip_h = entry.flip
		for cell in item.occupied_cells:
			cell.full = true
		if entry.desk > 0:
			item.dirt = entry.dirt
			item.workplace_id = entry.desk
			item.gear.desk_level = entry.desk_level
			item.gear.pc_level = entry.pc_level
			item.queue_redraw()
			if plan.desks[entry.desk] != null:
				item.assign_worker(plan.desks[entry.desk])
		game.placed_furniture.append(item)

	ScamManager.unlocked.clear()
	for id in data.unlocked:
		ScamManager.unlocked[StringName(id)] = true
	ScamManager.economy.restore(data.economy)
	game.life.rebuild(game)
	game.catalog.refresh_catalog()
	game._sync_workplace_capacity()
	game._refresh_comfort()
	game.crew.tick(game, 0.0, true)
	WorkerManager.employees_changed.emit()
	game.get_node("Camera/Camera2D").reset_view()
	return OK


func _valid_company(data) -> bool:
	if not data is Dictionary or not data.has_all(Company.SAVED):
		return false
	var defaults := Company.new()
	for key in Company.SAVED:
		var value = data[key]
		match typeof(defaults.get(key)):
			TYPE_INT:
				if not _int_in(value, 0, MAX_AMOUNT):
					return false
			TYPE_FLOAT:
				if not _number(value,MAX_AMOUNT):
					return false
			TYPE_STRING:
				if not value is String or value.length() > 48:
					return false
			TYPE_BOOL:
				if not value is bool:
					return false
	if data.site >= Company.SIDE.size() or data.outfit >= Company.CLOTHES.size() or data.look > 99:
		return false
	if not data.warnings is Array or data.warnings.size() > 12 or not data.warehouse is Dictionary:
		return false
	for line in data.warnings:
		if not line is String or line.length() > 512:
			return false
	for key in data.warehouse:
		if not key is String or not key.is_valid_int() or not CatalogManager.find_item(int(key)) or not _int_in(data.warehouse[key], 1, 1000000):
			return false
	return true
