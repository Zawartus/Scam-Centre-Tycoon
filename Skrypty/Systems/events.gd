extends RefCounted

signal opened

const WEIGHTS := [60, 25, 12, 3]
const CHANCE := 35
const COOLDOWN := 7
# Wydarzenia kryzysowe z zegarem 20 s pozostają pomysłem na później.
var catalog: Dictionary = preload("res://Skrypty/Systems/event_catalog.gd").DATA
var rng := RandomNumberGenerator.new()
var day := 0
var trigger := 0.0
var selected := ""
var active := false
var finish_after := false
var history := []
var pending := []


func reset() -> void:
	day = 0
	selected = ""
	active = false
	finish_after = false
	history.clear()
	pending.clear()


func eligible(id: String, level: int, risk: float) -> bool:
	var data: Dictionary = catalog[id]
	if day < data.get("min_day", 2) or level < data.get("level", 1) or risk < data.get("risk", 0):
		return false
	for i in range(history.size() - 1, -1, -1):
		var entry: Dictionary = history[i]
		if entry.id == id:
			return not data.get("once", false) and day - entry.day >= COOLDOWN
	return true


func schedule(number: int, level: int, risk: float) -> void:
	if number == day or active:
		return
	day = number
	selected = ""
	finish_after = false
	trigger = rng.randf_range(0.1, 0.9)
	if day < 2:
		return
	for item in pending:
		if item.due <= day and eligible(item.id, level, risk):
			selected = item.id
			pending.erase(item)
			return
	if rng.randi_range(0, 99) >= CHANCE:
		return
	var groups := [[], [], [], []]
	var total := 0
	for id in catalog:
		var data: Dictionary = catalog[id]
		if data.get("followup", false) or not eligible(id, level, risk):
			continue
		var tier: int = data.tier
		if groups[tier].is_empty():
			total += WEIGHTS[tier]
		groups[tier].append(id)
	if total == 0:
		return
	var roll := rng.randi_range(0, total - 1)
	for tier in groups.size():
		var pool: Array = groups[tier]
		if pool.is_empty():
			continue
		roll -= WEIGHTS[tier]
		if roll < 0:
			selected = pool[rng.randi_range(0, pool.size() - 1)]
			return


func check(progress: float, ending: bool) -> bool:
	if active:
		return true
	if selected == "" or (not ending and progress < trigger):
		return false
	active = true
	finish_after = ending
	opened.emit()
	return true


func decide(index: int, meter: Node) -> Dictionary:
	if not active:
		return {}
	var data: Dictionary = catalog[selected]
	if index < 0 or index >= data.options.size():
		return {}
	var option: Dictionary = data.options[index]
	var entry := {"day": day, "id": selected, "option": index, "change": 0.0}
	active = false
	selected = ""
	if option.has("next"):
		pending.append({"id": option.next, "due": day + maxi(1, option.get("delay", 1))})
	history.append(entry)
	entry.change = meter.add(option.get("delta", 0), "Wydarzenie • " + data.title, false)
	return entry


func save() -> Dictionary:
	return {"day": day, "trigger": trigger, "selected": selected, "active": active,
		"finish": finish_after, "history": history, "pending": pending}.duplicate(true)


func valid(data: Variant, number: int) -> bool:
	if not data is Dictionary or data.get("day") != number or not data.get("active") is bool or not data.get("finish") is bool:
		return false
	if not _number(data.get("trigger")) or data.trigger < 0.09999 or data.trigger > 0.90001:
		return false
	if data.get("selected") != "" and not catalog.has(data.get("selected")):
		return false
	if data.active and data.selected == "" or not data.get("history") is Array or not data.get("pending") is Array:
		return false
	var last := 1
	for entry in data.history:
		if not entry is Dictionary or not catalog.has(entry.get("id")) or not _number(entry.get("change")):
			return false
		if not _number(entry.get("day")) or int(entry.day) != entry.day or entry.day <= last or entry.day > number:
			return false
		if not _number(entry.get("option")) or int(entry.option) != entry.option or entry.option < 0 or entry.option >= catalog[entry.id].options.size():
			return false
		last = int(entry.day)
	for item in data.pending:
		if not item is Dictionary or not catalog.has(item.get("id")) or not _number(item.get("due")) or int(item.due) != item.due or item.due < 2:
			return false
	return last != number or data.selected == ""


func _number(value: Variant) -> bool:
	return typeof(value) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(value))


func restore(data: Dictionary) -> void:
	day = int(data.day)
	trigger = data.trigger
	selected = data.selected
	active = data.active
	finish_after = data.finish
	history = data.history.duplicate(true)
	pending = data.pending.duplicate(true)
