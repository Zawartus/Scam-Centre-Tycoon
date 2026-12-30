extends Control

signal close_requested
const UI = preload("res://Skrypty/ui_style.gd")
@export var furniture_card_scene: PackedScene
@onready var column: VBoxContainer = $PanelContainer/MarginContainer/VBoxContainer
@onready var furniture_list: GridContainer = column.get_node("ScrollContainer/GridContainer")
@onready var categories: HBoxContainer = column.get_node("Categories")
var selected_category := "All"


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_position_catalog)
	UI.panel($PanelContainer)
	UI.font(column.get_node("Title"), 21, UI.TEXT, true)
	UI.font(column.get_node("Info"), 13, UI.MUTED)
	var close: Button = column.get_node("Title/Close")
	UI.button(close, UI.TILE, UI.TEXT, 18)
	close.pressed.connect(func(): close_requested.emit())
	for b in categories.get_children():
		var category := String(b.name)
		b.visible = category == "All" or CatalogManager.furniture_list.any(
			func(item: FurnitureData): return item.category == category)
		b.custom_minimum_size = Vector2(0, 32)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.pressed.connect(filter_category.bind(category))
	refresh_catalog()
	_position_catalog()
	ScamManager.economy.changed.connect(_balance_changed)


func _balance_changed() -> void:
	if visible:
		refresh_selection()


func _position_catalog() -> void:
	$PanelContainer.position = Vector2(size.x - 332, 80)
	$PanelContainer.size = Vector2(316, size.y - 142)


func filter_category(category: String) -> void:
	selected_category = category
	refresh_catalog()


func refresh_catalog() -> void:
	for child in furniture_list.get_children():
		furniture_list.remove_child(child)
		child.queue_free()
	for b in categories.get_children():
		var selected: bool = b.name == selected_category
		UI.button(b, UI.MINT if selected else UI.TILE, UI.DEEP if selected else UI.MUTED, 12)
	for furniture in CatalogManager.furniture_list:
		if selected_category != "All" and furniture.category != selected_category:
			continue
		var card = furniture_card_scene.instantiate()
		card.size_flags_horizontal = SIZE_EXPAND_FILL
		furniture_list.add_child(card)
		card.setup(furniture)
	refresh_selection()


func refresh_selection() -> void:
	for card in furniture_list.get_children():
		card.show_selection(card.furniture_data == CatalogManager.selected_furniture)
	var selected: FurnitureData = CatalogManager.selected_furniture
	var info: Label = column.get_node("Info")
	if not selected:
		info.text = "Wybierz mebel, a potem pole."
	elif selected.price > ScamManager.money:
		info.text = "Brakuje $%d do zakupu" % (selected.price - ScamManager.money)
	else:
		info.text = "Po zakupie zostanie $%d" % (ScamManager.money - selected.price)
