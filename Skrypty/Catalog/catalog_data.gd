extends Resource

class_name FurnitureData


@export var furniture_id : int
@export var furniture_name: String
@export_multiline var description: String

@export var price: int = 100
@export var icon: Texture2D
@export var furniture_scene : PackedScene

@export_enum("Desks", "Chairs", "Electronics", "Decorations", "Rooms")
var category: String = "Desks"

@export var worker_slots: int = 0
@export var light_range := 0
@export var cooling_range := 0

@export_range(-100, 100) var comfort_bonus: int = 0
@export_range(0.0, 2000.0, 1.0, "or_greater") var comfort_radius: float = 350.0


@export var use := ""
@export var group := ""
@export var fame := 0
@export var unlock := 0


func stored(company) -> int:
	return int(company.warehouse.get(str(furniture_id), 0))


func cost(company) -> int:
	return 0 if stored(company) else price


func lock_text(company) -> String:
	if stored(company):
		return ""
	if use == "palm" and not company.claims & 4:
		return "Misja komfortu"
	if unlock > company.prestige:
		return tr("Prestiż %d") % unlock
	return ""
