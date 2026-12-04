
extends Control

@export var furniture_card_scene: PackedScene

@onready var furniture_list: GridContainer = $PanelContainer/MarginContainer/VBoxContainer/ScrollContainer/GridContainer

@onready var categories: HBoxContainer = $PanelContainer/MarginContainer/VBoxContainer/Categories

var selected_category: String = "All"


func _ready() -> void:
	categories.get_node("All").pressed.connect(filter_category.bind("All"))
	categories.get_node("Desks").pressed.connect(filter_category.bind("Desks"))
	categories.get_node("Chairs").pressed.connect(filter_category.bind("Chairs"))
	categories.get_node("Electronics").pressed.connect(filter_category.bind("Electronics"))
	categories.get_node("Decorations").pressed.connect(filter_category.bind("Decorations"))

	refresh_catalog()


func filter_category(category: String) -> void:
	selected_category = category
	refresh_catalog()


func refresh_catalog() -> void:
	for child in furniture_list.get_children():
		furniture_list.remove_child(child)
		child.queue_free()

	if furniture_card_scene == null:
		push_warning("Brak sceny FurnitureCard!")
		return

	for furniture in CatalogManager.furniture_list:
		if selected_category != "All" and furniture.category != selected_category:
			continue

		var card = furniture_card_scene.instantiate()
		furniture_list.add_child(card)
		card.setup(furniture)
