extends Node


signal furniture_selected


@export var furniture_list: Array[FurnitureData] = []
var selected_furniture: FurnitureData

func add_furniture(furniture: FurnitureData) -> void:
	furniture_list.append(furniture)

func select_furniture(furniture: FurnitureData) -> void:
	selected_furniture = furniture
	furniture_selected.emit()
	print("Selected furniture: ", furniture.furniture_name)

func _ready() -> void:
	add_furniture(preload("res://Sceny/Catalog/Furnitures/basic_desk.tres"))
	add_furniture(preload("res://Sceny/Catalog/Furnitures/plant_1.tres"))
	var appliances = preload("res://Skrypty/Catalog/appliances.gd")
	add_furniture(appliances.new().make(true))
	add_furniture(appliances.new().make(false))
	furniture_list.append_array(preload("res://Skrypty/Catalog/interiors.gd").new().build())


func find_item(id: int) -> FurnitureData:
	for item in furniture_list:
		if item.furniture_id == id:
			return item
	return null
