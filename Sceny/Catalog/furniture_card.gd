extends PanelContainer

const UI = preload("res://Skrypty/ui_style.gd")
var furniture_data: FurnitureData
@onready var icon: TextureRect = $VBoxContainer/Icon
@onready var furniture_name: Label = $VBoxContainer/Name
@onready var price: Label = $VBoxContainer/Price
@onready var select_button: Button = $VBoxContainer/Select


func _ready() -> void:
	select_button.pressed.connect(_on_select_pressed)
	select_button.custom_minimum_size.y = 31
	$VBoxContainer.add_theme_constant_override("separation", 3)
	UI.font(furniture_name, 16, UI.TEXT, true)
	UI.font(price, 13, UI.MUTED)
	furniture_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.draw.connect(_draw_stand)
	for child in $VBoxContainer.get_children():
		if child != select_button:
			child.mouse_filter = MOUSE_FILTER_IGNORE
	$VBoxContainer.mouse_filter = MOUSE_FILTER_IGNORE
	mouse_default_cursor_shape = CURSOR_POINTING_HAND


func _draw_stand() -> void:
	var p := icon.size / 2.0
	var points := PackedVector2Array([p+Vector2(-69,14),p+Vector2(0,-14),p+Vector2(69,14),p+Vector2(0,40)])
	icon.draw_colored_polygon(points, Color("9cdacf1a"))


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("LeftMouse"):
		_on_select_pressed()
		accept_event()


func setup(furniture: FurnitureData) -> void:
	furniture_data = furniture
	icon.texture = furniture.icon
	furniture_name.text = furniture.furniture_name
	var effect := tr("+%d stanowisko") % furniture.worker_slots if furniture.worker_slots else tr("+%d komfortu") % furniture.comfort_bonus
	if furniture.light_range > 0:
		effect = tr("Światło do %d pól") % furniture.light_range
	elif furniture.cooling_range > 0:
		effect = tr("Chłodzenie do %d pól") % furniture.cooling_range
	if furniture.group:
		effect = tr(furniture.description)
	price.text = "%d zł    •    %s" % [furniture.price, effect]
	tooltip_text = furniture.description


func show_selection(selected: bool) -> void:
	var bg := UI.box(Color("24444b") if selected else UI.PANEL, UI.MINT if selected else UI.EDGE, 8, 2 if selected else 1)
	bg.set_content_margin_all(8)
	add_theme_stylebox_override("panel", bg)
	UI.button(select_button, UI.MINT if selected else UI.EDGE, UI.DEEP if selected else UI.TEXT, 13)
	var lock := furniture_data.lock_text(ScamManager.economy.company)
	if lock:
		select_button.disabled = true
		select_button.text = lock
		return
	if furniture_data.stored(ScamManager.economy.company):
		select_button.disabled = false
		select_button.text = tr("Z magazynu  ×%d") % furniture_data.stored(ScamManager.economy.company)
		return
	var missing: int = furniture_data.price - ScamManager.money
	select_button.disabled = missing > 0
	if missing > 0:
		select_button.text = tr("Brakuje %d zł") % missing
	else:
		select_button.text = tr("Wybrano") if selected else tr("Wybierz")
		var xp: int = ScamManager.economy.office.furniture_reward(furniture_data)
		if xp > 0:
			select_button.text += "    •    +%d XP" % xp


func _on_select_pressed() -> void:
	if not select_button.disabled:
		CatalogManager.select_furniture(furniture_data)
