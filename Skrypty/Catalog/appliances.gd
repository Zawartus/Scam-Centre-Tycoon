extends RefCounted

# Jeden rysunek w oryginalnej skali pikseli służy jako ikona i mebel na mapie.
var pixels := Image.create_empty(46, 56, false, Image.FORMAT_RGBA8)


func _rect(x: int, y: int, w: int, h: int, tint: String) -> void:
	pixels.fill_rect(Rect2i(x, y, w, h), Color(tint))


func _lamp() -> void:
	for i in 6:
		_rect(10 + 2*i, 47-i, 26-4*i, 3+2*i, "29283e")
		_rect(12 + 2*i, 47-i, 22-4*i, 1+2*i, "bd8749")
	_rect(20, 15, 6, 33, "332c42")
	_rect(22, 16, 2, 31, "f7c269")
	_rect(26, 22, 1, 9, "784545")
	_rect(25, 30, 3, 3, "ffda84")
	_rect(20, 1, 6, 5, "493047")
	for i in 7:
		_rect(9-i, 4+i*2, 28+2*i, 9, "4c3340")
		_rect(11-i, 6+i*2, 24+2*i, 5, "e9923f")
		_rect(13-i, 6+i*2, 16+i, 5, "ffca60")
		_rect(16, 6+i*2, 5, 5, "ffe492")
	_rect(6, 20, 34, 3, "fff6bb")
	_rect(16, 24, 14, 3, "ffe586")


func _cooler() -> void:
	for i in 10:
		_rect(3+2*i, 11-i, 40-4*i, 34+2*i, "29283e")
	for i in 9:
		_rect(5+2*i, 12-i, 36-4*i, 31+2*i, "f2fbef")
		_rect(5+2*i, 13+i, 2, 30, "accddb")
		_rect(39-2*i, 13+i, 2, 30, "688aa9")
		_rect(5+2*i, 17+i, 2, 10, "284267")
		_rect(5+2*i, 19+i, 2, 2, "78e0ef")
		_rect(5+2*i, 23+i, 2, 2, "49bddd")
		_rect(39-2*i, 35+i, 2, 5, "38557a")
	_rect(28, 23, 8, 6, "173959")
	_rect(30, 25, 4, 2, "78ead7")
	_rect(12, 31, 2, 10, "f8ffff")
	_rect(8, 35, 10, 2, "f8ffff")
	for i in 4:
		_rect(9+2*i, 32+2*i, 2, 2, "f8ffff")
		_rect(9+2*i, 38-2*i, 2, 2, "f8ffff")


func make(lamp: bool) -> FurnitureData:
	var data := FurnitureData.new()
	data.category = "Electronics"
	if lamp:
		_lamp()
		data.furniture_id = 3
		data.furniture_name = "Lampa stojąca"
		data.price = 90
		data.light_range = 2
		data.use = "lamp"
		data.description = "Oświetla biurka do 2 pól w każdym kierunku. Przy oknach wystarcza światło dzienne."
	else:
		_cooler()
		data.furniture_id = 4
		data.furniture_name = "Klimatyzator"
		data.price = 250
		data.cooling_range = 3
		data.description = "Utrzymuje 22°C do 3 pól w każdym kierunku, nawet przy wielu komputerach."
	data.icon = ImageTexture.create_from_image(pixels)
	var sprite := preload("res://Sceny/Catalog/Furnitures/plant_1.gd").new()
	sprite.texture = data.icon
	sprite.scale = Vector2(2, 2)
	sprite.rect = Rect2(0, 0, 80, 80)
	data.furniture_scene = PackedScene.new()
	data.furniture_scene.pack(sprite)
	sprite.free()
	return data
