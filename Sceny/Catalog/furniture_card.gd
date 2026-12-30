extends PanelContainer

const UI = preload("res://Skrypty/ui_style.gd")
var furniture_data: FurnitureData
@onready var icon: TextureRect = $Row/Icon
@onready var furniture_name: Label = $Row/Details/Name
@onready var effect: Label = $Row/Details/Effect
@onready var price: Label = $Row/Details/Action/Price
@onready var select_button: Button = $Row/Details/Action/Select


func _ready() -> void:
	select_button.pressed.connect(_on_select_pressed)
	UI.font(furniture_name, 18, UI.TEXT)
	UI.font(price, 18, UI.GOLD)
	UI.font(effect, 15, UI.MUTED)
	mouse_default_cursor_shape = CURSOR_POINTING_HAND


func _draw() -> void:
	var p := Vector2(38, size.y * 0.5)
	draw_style_box(UI.box(Color("1d3558"), UI.EDGE, 5, 2), Rect2(6, p.y - 33, 65, 66))
	var points := PackedVector2Array([p+Vector2(-31,14), p+Vector2(0,0), p+Vector2(31,14), p+Vector2(0,30)])
	draw_colored_polygon(points, Color("abcaff40"))


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("LeftMouse"):
		_on_select_pressed()
		accept_event()


func setup(furniture: FurnitureData) -> void:
	furniture_data = furniture
	icon.texture = furniture.icon
	furniture_name.text = furniture.furniture_name
	if furniture.worker_slots > 0:
		effect.text = "+%d stanowisko" % furniture.worker_slots
	elif furniture.light_range > 0:
		effect.text = "Światło do %d pól" % furniture.light_range
	elif furniture.cooling_range > 0:
		effect.text = "Chłodzenie do %d pól" % furniture.cooling_range
	elif furniture.comfort_bonus != 0:
		effect.text = "%+d komfortu" % furniture.comfort_bonus
	else:
		effect.text = "Sprzęt biurowy"
	price.text = "$%d" % furniture.price
	tooltip_text = furniture.description


func show_selection(selected: bool) -> void:
	var bg := UI.box(UI.TILE if selected else UI.PANEL, UI.GOLD if selected else UI.EDGE, 6, 2)
	bg.set_content_margin_all(7)
	add_theme_stylebox_override("panel", bg)
	UI.button(select_button, UI.GOLD if selected else UI.BLUE, UI.DEEP if selected else UI.TEXT, 16)
	select_button.disabled = ScamManager.money < furniture_data.price
	select_button.text = "Wybrano" if selected else "Wybierz"
	icon.modulate = Color("99a4be") if select_button.disabled else Color.WHITE
	price.add_theme_color_override("font_color", Color("ffafa0") if select_button.disabled else UI.GOLD)
	select_button.tooltip_text = "Rozwój biura   +%d XP" % ScamManager.economy.office.furniture_reward(furniture_data)
	if select_button.disabled:
		select_button.text = "Brak $%d" % (furniture_data.price - ScamManager.money)
		select_button.clip_text = true
		select_button.tooltip_text = "Brakuje $%d" % (furniture_data.price - ScamManager.money)


func _on_select_pressed() -> void:
	if ScamManager.money >= furniture_data.price:
		CatalogManager.select_furniture(furniture_data)
