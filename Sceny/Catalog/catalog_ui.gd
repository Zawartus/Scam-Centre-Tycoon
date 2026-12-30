extends Control

signal close_requested
signal category_changed
const UI = preload("res://Skrypty/ui_style.gd")
@export var furniture_card_scene: PackedScene
@onready var column: VBoxContainer = $PanelContainer/MarginContainer/VBoxContainer
@onready var furniture_list: GridContainer = column.get_node("ScrollContainer/GridContainer")
@onready var categories: HBoxContainer = column.get_node("Categories")
var selected_category := "All"
var preview_visible := false
var budget: Button


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_position_catalog)
	UI.panel($PanelContainer, UI.NAVY)
	budget = UI.action(self, "", 212, 54)
	budget.icon = UI.icon("funds", UI.MINT, 3)
	UI.button(budget, UI.PANEL, UI.GOLD, 18)
	budget.tooltip_text = "Finanse i tempo pracy   [F]"
	budget.pressed.connect(func(): get_node("../Toolbar")._toggle_finance())
	column.get_node("Info").custom_minimum_size.y = 31
	column.get_node("Info").add_theme_stylebox_override("normal", UI.box(UI.PANEL, UI.EDGE))
	var scroll: ScrollContainer = column.get_node("ScrollContainer")
	var bar := scroll.get_v_scroll_bar()
	bar.add_theme_stylebox_override("scroll", UI.box(UI.DEEP))
	var thumb := UI.box(UI.SKY)
	thumb.content_margin_left = 4
	thumb.content_margin_right = 4
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		bar.add_theme_stylebox_override(state, thumb)
	UI.font(column.get_node("Title"), 24, UI.TEXT)
	UI.font(column.get_node("Info"), 16, UI.TEXT)
	var close: Button = column.get_node("Title/Close")
	UI.button(close, UI.TILE, UI.TEXT, 18)
	close.pressed.connect(func(): close_requested.emit())
	for b in categories.get_children():
		var category := String(b.name)
		b.visible = category == "All" or CatalogManager.furniture_list.any(
			func(item: FurnitureData): return item.category == category)
		b.custom_minimum_size = Vector2(0, 32)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.size_flags_stretch_ratio = b.text.length() + 3.0
		b.pressed.connect(filter_category.bind(category))
	refresh_catalog()
	_position_catalog.call_deferred()
	ScamManager.economy.changed.connect(_balance_changed)


func _balance_changed() -> void:
	if visible:
		_refresh_budget()
		if not preview_visible:
			show_preview()
		for card in furniture_list.get_children():
			card.show_selection(card.furniture_data == CatalogManager.selected_furniture)


func _refresh_budget() -> void:
	budget.text = "Saldo  " + preload("res://Skrypty/finance_panel.gd").dollars(ScamManager.money)


func _position_catalog() -> void:
	budget.position = Vector2(size.x - 302, 8)
	$PanelContainer.position = Vector2(size.x - 302, 68)
	$PanelContainer.size = Vector2(286, size.y - 136)


func filter_category(category: String) -> void:
	if category != selected_category:
		category_changed.emit()
	selected_category = category
	var item := CatalogManager.selected_furniture
	if item and category != "All" and item.category != category:
		CatalogManager.clear_selection()
	column.get_node("ScrollContainer").scroll_vertical = 0
	refresh_catalog()


func refresh_catalog() -> void:
	for child in furniture_list.get_children():
		furniture_list.remove_child(child)
		child.queue_free()
	for b in categories.get_children():
		var selected: bool = b.name == selected_category
		UI.button(b, UI.GOLD if selected else UI.PANEL, UI.DEEP if selected else UI.TEXT, 14)
	for furniture in CatalogManager.furniture_list:
		if selected_category != "All" and furniture.category != selected_category:
			continue
		var card = furniture_card_scene.instantiate()
		card.size_flags_horizontal = SIZE_EXPAND_FILL
		furniture_list.add_child(card)
		card.setup(furniture)
	refresh_selection()


func refresh_selection() -> void:
	_refresh_budget()
	for card in furniture_list.get_children():
		card.show_selection(card.furniture_data == CatalogManager.selected_furniture)
	show_preview()


func show_preview(message := "", tint := UI.TEXT) -> void:
	preview_visible = not message.is_empty()
	var info: Label = column.get_node("Info")
	var selected := CatalogManager.selected_furniture
	if message.is_empty():
		if not selected:
			message = "Wybierz mebel, a potem pole."
		elif selected.price > ScamManager.money:
			message = "Brakuje $%d" % (selected.price - ScamManager.money)
		else:
			message = "Po zakupie zostanie $%d" % (ScamManager.money - selected.price)
	info.text = message
	info.add_theme_color_override("font_color", tint)
