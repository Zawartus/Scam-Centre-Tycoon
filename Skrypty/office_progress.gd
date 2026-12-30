extends RefCounted

# Kolejność liczników: stanowiska, pracownicy, dekoracje.
const PER_LEVEL := 150
const LIMIT := 25
const DESK := 50
const HIRE := 35
const DECOR := 15

var current := Vector3i.ZERO
var peaks := Vector3i.ZERO
var carried := 0


static func score(counts: Vector3i) -> int:
	return counts.x * DESK + counts.y * HIRE + counts.z * DECOR


static func required(level: int) -> int:
	var result := 0
	for n in range(1, clampi(level, 1, LIMIT)):
		result += cost(n)
	return result


static func cost(n: int) -> int:
	return mini(1000, PER_LEVEL + maxi(0, n - 2) * 40)


func total() -> int:
	return score(peaks) + carried


func level() -> int:
	var n := 1
	var left := total()
	while n < LIMIT and left >= cost(n):
		left -= cost(n)
		n += 1
	return n


func fraction() -> int:
	var n := level()
	return cost(n) if n == LIMIT else total() - required(n)


func sync(counts: Vector3i) -> int:
	var before := total()
	current = counts
	peaks = peaks.max(current)
	return total() - before


func furniture_reward(item: FurnitureData) -> int:
	if item.worker_slots > 0:
		return DESK if current.x >= peaks.x else 0
	if item.category == "Decorations":
		return DECOR if current.z >= peaks.z else 0
	return 0


func hire_reward() -> int:
	return HIRE if current.y >= peaks.y else 0


func snapshot() -> Dictionary:
	return {"desks": peaks.x, "staff": peaks.y, "decor": peaks.z, "carried": carried}


func restore(data: Dictionary) -> void:
	peaks = Vector3i(int(data.desks), int(data.staff), int(data.decor))
	carried = int(data.carried)
	current = Vector3i.ZERO
