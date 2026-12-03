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
