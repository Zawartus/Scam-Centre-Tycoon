@tool
extends RefCounted

signal changed
signal point_earned
signal ranks_changed

const START := 1
const PER_POINT := 2100
const LIMITS := [5, 3, 1, 1, 5, 2, 1]
const REQUIRES := [[], [0], [1], [2, 6], [], [4], [5]]
const TITLES := ["Szkolenia", "Skupienie", "Pełne obroty", "Zgrany zespół",
	"Ergonomia", "Dobry sen", "Strefa relaksu"]
const EFFECTS := ["+4% przychodu", "+1 zł co 5 s od 60 energii", "+15% w sprincie",
	"+15% od 70 komfortu", "+3 komfortu przy biurku", "+4 na nocnej przerwie", "+3 energii na przerwie"]

var ranks: Array[int] = [0, 0, 0, 0, 0, 0, 0]
var work := 0


static func capacity() -> int:
	var total := 0
	for limit in LIMITS:
		total += limit
	return total


func available() -> int:
	var points := mini(capacity(), START + floori(float(work) / PER_POINT))
	for rank in ranks:
		points -= rank
	return points


func record_work(amount: int) -> void:
	if amount <= 0 or work >= (capacity() - START) * PER_POINT:
		return
	var before := available()
	work = mini((capacity() - START) * PER_POINT, work + amount)
	changed.emit()
	if available() > before:
		point_earned.emit()


static func _has_parents(index: int, levels: Array) -> bool:
	for parent in REQUIRES[index]:
		if levels[parent] == 0:
			return false
	return true


func unlocked(index: int) -> bool:
	return _has_parents(index, ranks)


func can_refund(index: int) -> bool:
	if ranks[index] == 0:
		return false
	if ranks[index] == 1:
		for i in ranks.size():
			if ranks[i] > 0 and REQUIRES[i].has(index):
				return false
	return true


func change(index: int, delta: int) -> void:
	if index < 0 or index >= ranks.size():
		return
	if delta == 1 and available() > 0 and unlocked(index) and ranks[index] < LIMITS[index]:
		ranks[index] += 1
	elif delta == -1 and can_refund(index):
		ranks[index] -= 1
	else:
		return
	ranks_changed.emit()
	changed.emit()


func snapshot() -> Dictionary:
	return {"work": work, "ranks": ranks.duplicate()}


static func valid(data) -> bool:
	if not data is Dictionary or not data.get("ranks") is Array:
		return false
	var earned = data.get("work")
	if not (earned is int or earned is float) or earned < 0 or earned > (capacity() - START) * PER_POINT or earned != int(earned):
		return false
	var levels: Array = data.ranks
	if levels.size() != LIMITS.size():
		return false
	var spent := 0
	for i in levels.size():
		var v = levels[i]
		if not (v is int or v is float) or v < 0 or v > LIMITS[i] or v != int(v):
			return false
		if v > 0 and not _has_parents(i, levels):
			return false
		spent += int(v)
	return spent <= START + floori(float(earned) / PER_POINT)


func restore(data: Dictionary) -> void:
	work = int(data.work)
	for i in ranks.size():
		ranks[i] = int(data.ranks[i])
	changed.emit()
