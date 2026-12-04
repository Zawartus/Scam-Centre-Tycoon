
extends Sprite2D

@export var rect: Rect2

var occupied_cells: Array = []
var furniture_data: FurnitureData

func get_global_rect():
	return Rect2(
		global_position - rect.size / 2,
		rect.size
	)

func set_on_place():
	modulate.a = 1

func rotate_furniture():
	flip_h = not flip_h
