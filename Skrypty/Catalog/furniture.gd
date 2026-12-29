extends Sprite2D

# Wymiary zajętych pól są niezależne od rozmiaru grafiki w pikselach.
@export var rect := Rect2(0, 0, 80, 80)
@export var floor_offset := 4
@export var shadow_radius := 11

var occupied_cells: Array = []
var furniture_data: FurnitureData


func get_global_rect() -> Rect2:
	return Rect2(global_position - rect.size / 2, rect.size)


func set_on_place() -> void:
	modulate.a = 1.0
