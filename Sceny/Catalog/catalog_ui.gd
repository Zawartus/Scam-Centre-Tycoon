extends Control

signal close_requested
const UI = preload("res://Skrypty/ui_style.gd")
@export var furniture_card_scene: PackedScene
@onready var column: VBoxContainer = $PanelContainer/MarginContainer/VBoxContainer
@onready var furniture_list: GridContainer = column.get_node("ScrollContainer/GridContainer")
@onready var categories: HBoxContainer = column.get_node("Categories")
var selected_category := "All"
var filter := OptionButton.new()
var groups := ["All", "Desks", "Electronics", "Decorations", "Stock"]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_position_catalog)
	UI.panel($PanelContainer)
	UI.font(column.get_node("Title"), 21, UI.TEXT, true)
	UI.font(column.get_node("Info"), 13, UI.MUTED)
	var close: Button = column.get_node("Title/Close")
	UI.button(close, UI.TILE, UI.TEXT, 18)
	close.pressed.connect(func(): close_requested.emit())
	for child in categories.get_children():
		child.hide()
	categories.add_child(filter)
	filter.size_flags_horizontal = SIZE_EXPAND_FILL
	filter.custom_minimum_size.y = 34
	UI.button(filter, UI.TILE, UI.MINT)
	for caption in ["Wszystko", "Biurka", "Sprzęt", "Dekoracje", "Magazyn firmy"]:
		filter.add_item(caption)
	for item in CatalogManager.furniture_list:
		if item.category == "Rooms" and not groups.has(item.group):
			groups.append(item.group)
			filter.add_item(item.group)
	filter.item_selected.connect(func(i): filter_category(groups[i]))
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
	filter.selected = groups.find(selected_category)
	column.get_node("ScrollContainer").scroll_vertical = 0
	for furniture in CatalogManager.furniture_list:
		if selected_category == "Stock":
			if not furniture.stored(ScamManager.economy.company):
				continue
		elif selected_category not in ["All", furniture.category, furniture.group]:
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
	if selected_category == "Stock" and furniture_list.get_child_count() == 0:
		info.text = "Regał → PPM na meblu → Schowaj"
	elif not selected:
		info.text = "Wybierz mebel, a potem pole."
	elif selected.stored(ScamManager.economy.company):
		info.text = tr("W magazynie  %d") % selected.stored(ScamManager.economy.company)
	elif selected.price > ScamManager.money:
		info.text = tr("Brakuje %d zł do zakupu") % (selected.price - ScamManager.money)
	else:
		info.text = tr("Po zakupie zostanie %d zł") % (ScamManager.money - selected.price)
