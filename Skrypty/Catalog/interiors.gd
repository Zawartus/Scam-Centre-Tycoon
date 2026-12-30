extends RefCounted

const ITEMS := [
	["Ściana", "wall", 65, "Ścianki", "bf8163"],
	["Drzwi", "door", 95, "Ścianki", "925d46"],
	["Szklana ścianka", "wall", 170, "Ścianki", "76cdd5"],
	["Drzwi dębowe", "door", 250, "Ścianki", "68465b"],
	["Lodówka", "food", 240, "Kuchnia", "cde5e7"],
	["Bufet", "food", 360, "Kuchnia", "d8914b"],
	["Ekspres do kawy", "drink", 160, "Kuchnia", "765251"],
	["Dystrybutor wody", "drink", 130, "Kuchnia", "5eafe0"],
	["Automat z kanapkami", "food", 540, "Kuchnia", "ce5d51"],
	["Kabina WC", "wc", 195, "Łazienka", "77c5c6"],
	["Toaleta VIP", "wc", 680, "Łazienka", "c8ac66", 18],
	["Umywalka", "sink", 130, "Łazienka", "81b6e3"],
	["Kanapa", "rest", 320, "Relaks", "329987"],
	["Fotel", "rest", 210, "Relaks", "cc6554"],
	["Leżanka", "rest", 480, "Relaks", "617bc9"],
	["Konsola", "game", 480, "Gry", "5f70b6"],
	["Automat arcade", "game", 780, "Gry", "b15aac"],
	["Stół bilardowy", "game", 1150, "Gry", "2d9771", 20],
	["Tablica", "train", 420, "Szkolenia", "376764"],
	["Projektor", "train", 850, "Szkolenia", "506881"],
	["Pulpit szkoleniowy", "train", 1100, "Szkolenia", "d18b53"],
	["Biurko prezesa", "boss", 720, "Gabinet", "844e38"],
	["Gabinet premium", "boss", 3200, "Gabinet", "34536c", 30],
	["Sejf", "vault", 1400, "Gabinet", "486077"],
	["Serwer", "server", 1250, "Serwerownia", "456887"],
	["Szafa sieciowa", "server", 2400, "Serwerownia", "385573", 20],
	["Klaster obliczeniowy", "server", 6200, "Serwerownia", "37534c", 45],
	["Regał magazynowy", "storage", 250, "Magazyn", "a37454"],
	["Szafka", "storage", 370, "Magazyn", "7692a1"],
	["Kontener", "storage", 450, "Magazyn", "da9656"],
	["Złota palma", "palm", 350, "Ozdoby", "ecc450"],
	["Bonsai", "tree", 170, "Ozdoby", "679e66"],
	["Fikus", "tree", 125, "Ozdoby", "39966d"],
	["Akwarium", "tank", 480, "Ozdoby", "58c5dd"],
	["Biblioteczka", "books", 320, "Ozdoby", "855748"],
	["Rzeźba", "art", 1600, "Ozdoby", "d8b15d", 22],
	["Fontanna", "spring", 2200, "Ozdoby", "69badc", 30],
	["Puchar prezesa", "art", 5000, "Ozdoby", "ffd558", 55],
	["Neonowe drzewko", "tree", 2800, "Ozdoby", "dc6cbd", 40],
	["Fortepian", "piano", 7500, "Ozdoby", "403755", 65]
]
const HELP := {
	"wall":"Przegroda • R obraca", "door":"Przejście • R obraca",
	"food":"Posiłki na przerwie", "drink":"Napoje na przerwie",
	"wc":"Toaleta na przerwie", "rest":"Szybszy odpoczynek",
	"game":"Poprawia morale", "train":"Odblokowuje kursy",
	"boss":"Praca i szkolenia szefa", "server":"Przyspiesza komputery",
	"storage":"Przechowywanie mebli"
}
var image: Image
var color: Color
const DARK := Color("29334a")
const WHITE := Color("fff3d4")
const LIGHT := Color("83ffce")


func build() -> Array[FurnitureData]:
	var result: Array[FurnitureData] = []
	for i in ITEMS.size():
		var row: Array = ITEMS[i]
		var item := FurnitureData.new()
		item.furniture_id = 5 + i
		item.furniture_name = row[0]
		item.use = row[1]
		item.price = row[2]
		item.group = row[3]
		item.unlock = row[5] if row.size() > 5 else 0
		item.fame = 0 if item.group == "Ścianki" else clampi(ceili(item.price / 450.0), 1, 8)
		item.category = "Decorations" if item.group == "Ozdoby" else "Rooms"
		if not HELP.has(item.use):
			item.comfort_bonus = mini(15, 5 + item.fame * 2)
		item.description = HELP.get(item.use, "+%d komfortu" % item.comfort_bonus)
		image = Image.create_empty(64, 76, false, Image.FORMAT_RGBA8)
		color = Color(row[4])
		_draw_item(item.use, i)
		item.icon = ImageTexture.create_from_image(image)
		var sprite := preload("res://Sceny/Catalog/Furnitures/plant_1.gd").new()
		sprite.texture = item.icon
		sprite.scale = Vector2(2, 2)
		sprite.rect = Rect2(0, 0, 80, 80)
		item.furniture_scene = PackedScene.new()
		item.furniture_scene.pack(sprite)
		sprite.free()
		result.append(item)
	return result


# Bryły na rombowej siatce. Każda warstwa ma dwie ściany i jasny blat.
func _box(x: int, y: int, z: int, w: int, d: int, h: int, ink: Color) -> void:
	for a in range(-d, w):
		var left := a < w - d
		var bottom := 45 + x + y + (2*d + a if left else 2*w - a) - z
		var px := 30 + (x - y + a) * 2
		var top := 45 + x + y + absi(a) - z - h
		image.fill_rect(Rect2i(px, top, 2, bottom - top + 1), DARK)
		image.fill_rect(Rect2i(px, bottom - h, 2, h), ink.darkened(0.06 if left else 0.29))
		image.fill_rect(Rect2i(px, top, 2, bottom - h - top), ink.lightened(0.25))


func _draw_item(kind: String, i: int) -> void:
	match kind:
		"wall", "door":
			if kind == "wall":
				_box(0,6,0,15,2,43,color)
				for k in [0,7,14]:
					_box(k,6,0,1,2,44,color.darkened(0.22))
			else:
				for k in [0,13]:
					_box(k,6,0,2,2,44,color)
			_box(0,6,44,15,2,3,WHITE)
		"tree", "palm", "art", "spring":
			_box(3,3,0,8,8,10,Color("be7661"))
			_box(2,2,10,10,10,3,WHITE)
			_box(6,6,13,2,2,20,color.darkened(0.25))
			if kind == "art":
				_box(3,3,28,8,8,11,color)
				_box(2,2,39,10,10,2,WHITE)
			else:
				for j in 5:
					_box(1+j*2, 1+(j*7)%10, 22+j*3, 5, 5, 6, color.lightened(j*0.05))
		"rest":
			var w := 9 if i == 13 else 14
			_box(0,2,0,w,10,10,color.darkened(0.2))
			_box(0,2,10,w,3,15,color)
			_box(0,5,10,w,7,4,color.lightened(0.22))
			for j in [0,w-2]:
				_box(j,3,10,2,9,8,color)
		"boss", "train", "piano", "sink":
			for j in [1,11]:
				_box(j,3,0,3,8,15,color)
			_box(0,2,15,15,10,3,color.lightened(0.12))
			if kind == "sink":
				_box(3,4,18,8,6,3,WHITE)
				_box(4,5,21,6,4,1,color)
			elif kind == "piano":
				_box(0,2,18,15,6,14,DARK)
				_box(0,8,18,15,3,2,WHITE)
				for k in 6:
					_box(1+2*k,8,20,1,2,1,DARK)
			else:
				var tall := kind == "train"
				_box(1,3,18,13,2,22 if tall else 13,DARK)
				_box(2,5,21,11,1,16 if tall else 8,WHITE if tall else LIGHT)
				_box(3,8,18,7,3,1,WHITE)
		"storage", "books", "server", "vault":
			_box(2,2,0,11,8,39,color)
			for j in 4:
				_box(3,10,3+j*9,9,1,7,DARK)
				if kind == "server":
					_box(4,11,6+j*9,6,1,1,LIGHT)
				else:
					for k in 3:
						_box(3+3*k,11,3+j*9,2,1,4+k,[WHITE,color,Color("e68d5e")][k])
		"wc":
			_box(1,1,0,12,12,41,color)
			_box(2,13,2,10,1,36,WHITE)
			_box(5,14,24,4,1,6,color)
			_box(10,14,16,1,1,2,DARK)
		"game" when i == 17:
			_box(1,2,0,13,10,13,color.darkened(0.6))
			_box(2,3,13,11,8,2,color)
			for k in 4:
				_box(3+k*2,4+(k*3)%6,15,1,1,2,WHITE)
		_:
			var height := 24 if kind == "tank" or i == 5 else 40
			_box(2,2,0,11,10,height,color)
			_box(2,2,height,11,10,2,WHITE)
			_box(3,12,height-17,9,1,13,DARK)
			_box(4,13,height-15,7,1,9,color.lightened(0.32))
			_box(4,13,height-10,3,1,2,LIGHT)
			if kind == "drink" or kind == "game":
				_box(3,11,10,9,4,2,WHITE)
				_box(6,12,12,2,2,5,Color("d75845"))
