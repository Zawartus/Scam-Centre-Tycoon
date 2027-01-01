extends Node

signal changed
signal experience_gained(amount: int, promoted: bool)
signal level_up(new_level: int)

enum Difficulty { VERY_EASY, EASY, MEDIUM, HARD, VERY_HARD }
const REWARDS := [10, 20, 40, 70, 100]

var level := 1
var experience := 0
var experience_required: int:
	get:
		return 100 + 50 * (level - 1)
var experience_total: int:
	get:
		return 25 * (level - 1) * (level + 2) + experience
var today := 0
var last_day_xp := 0


func _ready() -> void:
	get_node("/root/Days").day_ended.connect(_finish_day)


func _finish_day(_day: int) -> void:
	last_day_xp = today
	today = 0


# Punkt wejscia dla przyszlej integracji z rozmowami.
func record_result(success: bool, difficulty: Difficulty, by_worker := false) -> int:
	if not success or difficulty < 0 or difficulty >= REWARDS.size():
		return 0
	var amount: int = REWARDS[difficulty]
	if by_worker:
		amount = roundi(amount * 0.5)
	gain_experience(amount)
	return amount


func gain_experience(amount: int) -> void:
	if amount <= 0:
		return
	var previous := level
	today += amount
	experience += amount
	while experience >= experience_required:
		experience -= experience_required
		level += 1
		level_up.emit(level)
	changed.emit()
	experience_gained.emit(amount, level > previous)


func reset() -> void:
	level = 1
	experience = 0
	today = 0
	last_day_xp = 0
	changed.emit()


func save() -> Dictionary:
	return {"level": level, "experience": experience, "today": today}


func valid_data(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	for key in ["level", "experience", "today"]:
		var value = data.get(key)
		if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(value)) or value < 0 or int(value) != value:
			return false
	var n := float(data.level)
	return n >= 1 and data.experience < 50 * (n + 1) and data.today <= 25 * (n - 1) * (n + 2) + data.experience


func load_data(data: Variant, notify := true) -> void:
	if not valid_data(data):
		return
	level = int(data.level)
	experience = int(data.experience)
	today = int(data.today)
	last_day_xp = 0
	if notify:
		changed.emit()
