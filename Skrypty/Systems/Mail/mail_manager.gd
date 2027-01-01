extends Node

signal changed
signal delivered(id: String)
signal resolved(id: String, option: int)

const TEMPLATES = preload("res://Skrypty/Systems/Mail/mail_templates.gd")
var messages := {}
var pending := {}
var history := []
var day := 1
const LEVELS := [1, 1, 2, 3, 3, 4, 5]


func morning(level: int, police) -> void:
	if not messages.has("welcome"):
		return
	var faults: int = police.faults()
	for i in mini(faults, 5):
		var key := "notice%d" % i
		if not messages.has(key) and not pending.has(key):
			_deliver(key)
	if day == 3:
		send("info0")
	if day == 5:
		send("info1")
	if level >= 3:
		send("info2")
	if day >= 4 and day % 4 == 0:
		for i in LEVELS.size():
			if level >= LEVELS[i] and send("story%d" % i):
				break


func cases(police) -> Array:
	var result := []
	var visited := {}
	for record in police.records:
		visited[record.get("case_id", "")] = true
	for id in messages:
		var data := template_for(id)
		if not data.has("kind"):
			continue
		var review := int(messages[id].day) + 2
		var status := "W toku"
		if visited.has(id):
			status = "Kontrola"
		elif day > review or (day == review and police.checked and not police.active):
			status = "Umorzona"
		result.append({"id": id, "kind": data.kind, "title": data.subject, "review": review, "status": status})
	return result


func reset() -> void:
	messages.clear()
	pending.clear()
	history.clear()
	day = 1
	changed.emit()


func seed() -> void:
	if not messages.is_empty() or not pending.is_empty():
		return
	_deliver("welcome")
	_deliver("noise")
	_deliver("building")


func template_for(id: Variant) -> Dictionary:
	if not id is String:
		return {}
	return TEMPLATES.DATA.get(id.get_slice("#", 0), {})


# Oddzielna instancja szablonu wraz z jej dalsza korespondencja.
func send_copy(template_id: String, delay := 0) -> String:
	if not TEMPLATES.DATA.has(template_id):
		return ""
	var id := "%s#%d" % [template_id, messages.size() + pending.size() + 1]
	return id if send(id, delay) else ""


func send(id: String, delay := 0) -> bool:
	if template_for(id).is_empty() or messages.has(id) or pending.has(id):
		return false
	if delay > 0 or template_for(id).get("letter", false):
		pending[id] = day + maxi(1, delay)
	else:
		_deliver(id)
	return true


func _deliver(id: String) -> void:
	var duration := int(template_for(id).get("days", 0))
	messages[id] = {"day": day, "due": day + duration - 1 if duration else 0,
		"read": false, "archived": false, "answer": -1}
	changed.emit()
	delivered.emit(id)


func needs_reply(id: String) -> bool:
	return messages.has(id) and messages[id].answer == -1 and template_for(id).has("choices")


func due_today() -> int:
	var count := 0
	for id in messages:
		if needs_reply(id) and messages[id].due == day:
			count += 1
	return count


func unread(channel := -1) -> int:
	var count := 0
	for id in messages:
		if not messages[id].read and (channel == -1 or int(template_for(id).get("letter", false)) == channel):
			count += 1
	return count


func read(id: String) -> void:
	if messages.has(id) and not messages[id].read:
		messages[id].read = true
		changed.emit()


func archive(id: String) -> void:
	if messages.has(id) and not needs_reply(id):
		messages[id].archived = not messages[id].archived
		read(id)
		changed.emit()


func answer(id: String, option: int) -> bool:
	if not needs_reply(id) or option < 0 or option >= template_for(id).choices.size():
		return false
	_resolve(id, option)
	return true


func _resolve(id: String, option: int) -> void:
	var template: Dictionary = template_for(id)
	var result: Dictionary = template.timeout if option == -2 else template.choices[option]
	messages[id].answer = option
	messages[id].read = true
	history.append({"id": id, "day": day, "answer": option})
	if result.has("next"):
		var suffix := "#" + id.get_slice("#", 1) if id.contains("#") else ""
		send(result.next + suffix, result.get("delay", 0))
	changed.emit()
	resolved.emit(id, option)


func start_day(number: int) -> void:
	# Rozliczamy miniony dzien przed doreczeniem porannej poczty.
	while day < number:
		for id in messages.keys():
			if needs_reply(id) and messages[id].due > 0 and messages[id].due <= day:
				_resolve(id, -2)
		day += 1
		for id in pending.keys():
			if pending[id] <= day:
				pending.erase(id)
				_deliver(id)
	changed.emit()


func save() -> Dictionary:
	return {"day": day, "messages": messages, "pending": pending, "history": history}.duplicate(true)


func valid_data(data: Variant) -> bool:
	if not data is Dictionary or not data.get("messages") is Dictionary or not data.get("pending") is Dictionary or not data.get("history") is Array:
		return false
	if not _integer(data.get("day")) or data.day < 1:
		return false
	for id in data.messages:
		var item = data.messages[id]
		if template_for(id).is_empty() or not item is Dictionary:
			return false
		if not item.get("read") is bool or not item.get("archived") is bool:
			return false
		for key in ["day", "due", "answer"]:
			if not _integer(item.get(key)):
				return false
		var options: Array = template_for(id).get("choices", [])
		if item.answer < -2 or item.answer >= options.size() or (item.answer == -2 and options.is_empty()):
			return false
		var duration := int(template_for(id).get("days", 0))
		if item.day < 1 or item.day > data.day or item.due != (item.day + duration - 1 if duration else 0):
			return false
		if item.answer == -1 and not options.is_empty() and (item.archived or item.due < data.day):
			return false
	for id in data.pending:
		if template_for(id).is_empty() or data.messages.has(id) or not _integer(data.pending[id]) or data.pending[id] <= data.day:
			return false
	var seen := {}
	for entry in data.history:
		if not entry is Dictionary or not data.messages.has(entry.get("id")) or seen.has(entry.id):
			return false
		var item: Dictionary = data.messages[entry.id]
		if not _integer(entry.get("day")) or entry.day < item.day or entry.day > data.day:
			return false
		if entry.get("answer") != item.answer or item.answer == -1:
			return false
		seen[entry.id] = true
	for id in data.messages:
		if data.messages[id].answer != -1 and not seen.has(id):
			return false
	return true


func load_data(data: Variant, notify := true) -> bool:
	if not valid_data(data):
		return false
	day = int(data.day)
	messages = data.messages.duplicate(true)
	pending = data.pending.duplicate()
	history = data.history.duplicate(true)
	if notify:
		changed.emit()
	return true


func _integer(value: Variant) -> bool:
	return typeof(value) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(value)) and int(value) == value
