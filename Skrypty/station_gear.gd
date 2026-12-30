extends Resource

# Koszt kolejnych ulepszeń.
const DESK_COST := [150, 350, 1300, 3600]
const PC_COST := [300, 650, 2000, 5000]
const COMFORT := [0, 10, 20, 26, 32]
const DRAIN := [1.0, 0.9, 0.8, 0.72, 0.65]
const SPEED := [1.0, 1.25, 1.5, 1.8, 2.1]
const MAX_LEVEL := 5

@export_storage var desk_level := 1
@export_storage var pc_level := 1


func price(pc: bool) -> int:
	var level := pc_level if pc else desk_level
	if level >= MAX_LEVEL:
		return 0
	return PC_COST[level - 1] if pc else DESK_COST[level - 1]


func investment() -> int:
	var total := 0
	for i in desk_level - 1:
		total += DESK_COST[i]
	for i in pc_level - 1:
		total += PC_COST[i]
	return total


func speed() -> float:
	return SPEED[pc_level - 1]


func comfort() -> int:
	return COMFORT[desk_level - 1]


func drain() -> float:
	return DRAIN[desk_level - 1]
