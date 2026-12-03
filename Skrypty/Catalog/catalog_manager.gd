extends Node


signal furniture_selected


var furniture_list: Array[FurnitureData] = []
var selected_furniture: FurnitureData

func add_furniture(furniture: FurnitureData) -> void:
	furniture_list.append(furniture)

func select_furniture(furniture: FurnitureData) -> void:
	selected_furniture = furniture
	furniture_selected.emit()
	print("Selected furniture: ", furniture.furniture_name)
