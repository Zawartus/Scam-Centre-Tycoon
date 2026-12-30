extends Resource

class_name FurnitureData


@export var furniture_id : int
@export var furniture_name: String
@export_multiline var description: String

@export var price: int = 100
@export var icon: Texture2D
@export var furniture_scene : PackedScene

@export_enum("Desks", "Chairs", "Electronics", "Decorations")
var category: String = "Desks"

@export var worker_slots: int = 0
@export var light_range := 0
@export var cooling_range := 0

@export_range(-100, 100) var comfort_bonus: int = 0
@export_range(0.0, 2000.0, 1.0, "or_greater") var comfort_radius: float = 350.0
