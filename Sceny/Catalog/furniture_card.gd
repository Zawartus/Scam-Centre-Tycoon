extends PanelContainer

var furniture_data: FurnitureData

@onready var icon: TextureRect = $VBoxContainer/Icon
@onready var furniture_name: Label = $VBoxContainer/Name
@onready var price: Label = $VBoxContainer/Price
@onready var select_button: Button = $VBoxContainer/Select



func _ready() -> void:
	select_button.pressed.connect(_on_select_pressed)

func setup(furniture: FurnitureData) -> void:
	furniture_data = furniture
	
	icon.texture = furniture.icon
	furniture_name.text = furniture.furniture_name
	price.text = "$" + str(furniture.price)

func _on_select_pressed() -> void:
	CatalogManager.select_furniture(furniture_data)
