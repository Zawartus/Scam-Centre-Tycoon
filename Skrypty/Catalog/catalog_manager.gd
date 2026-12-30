extends Node


signal furniture_selected

# Numery z formatu zapisu v9 służą też do otwierania właściwej karty katalogu.
const DESK_ID := 1
const PLANT_ID := 2
const LAMP_ID := 5
const COOLER_ID := 6


@export var furniture_list: Array[FurnitureData] = []
var selected_furniture: FurnitureData

func add_furniture(furniture: FurnitureData) -> void:
	furniture_list.append(furniture)

func select_furniture(furniture: FurnitureData) -> void:
	selected_furniture = furniture
	furniture_selected.emit()
	print("Selected furniture: ", furniture.furniture_name)

func clear_selection() -> void:
	if selected_furniture != null:
		selected_furniture = null
		furniture_selected.emit()


func _ready() -> void:
	add_furniture(preload("res://Sceny/Catalog/Furnitures/basic_desk.tres"))
	add_furniture(preload("res://Sceny/Catalog/Furnitures/plant_1.tres"))
	add_furniture(preload("res://Sceny/Catalog/Furnitures/printer.tres"))
	add_furniture(preload("res://Sceny/Catalog/Furnitures/coffee_maker.tres"))
	var appliances = preload("res://Skrypty/Catalog/appliances.gd")
	add_furniture(appliances.new().make(true))
	add_furniture(appliances.new().make(false))
