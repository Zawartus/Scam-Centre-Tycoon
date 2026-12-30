extends RefCounted

# Kolejność odpowiada polom Portrety.png, ostatni wpis to osobne zdjęcie Henryka.
# Wiersz określa cerę, włosy, ubranie, fryzurę, okulary i zarost.
enum Hair { PART, WAVE, CURL, SHORT, BALD, BOB, LONG, BUN, PIXIE, FULL }
enum Beard { NONE, MOUSTACHE, BEARD, STUBBLE }
const HENRY := 16
const PROFILES := [
	["f2bd91", "b67d42", "5476ba", Hair.PART, true, Beard.NONE],
	["d69b75", "5f3b32", "b5543e", Hair.WAVE, false, Beard.MOUSTACHE],
	["d99f72", "362736", "788451", Hair.CURL, false, Beard.NONE],
	["e5ad86", "b5a69c", "3e507e", Hair.PART, false, Beard.NONE],
	["975d43", "392832", "933847", Hair.SHORT, false, Beard.NONE],
	["efb78e", "745047", "546396", Hair.BALD, true, Beard.NONE],
	["df9f78", "a24e27", "d59338", Hair.WAVE, false, Beard.BEARD],
	["d59a70", "50362d", "65799f", Hair.PIXIE, false, Beard.STUBBLE],
	["f3c09d", "e5b668", "484a80", Hair.BOB, false, Beard.NONE],
	["e5ac86", "834c32", "bf6344", Hair.BUN, true, Beard.NONE],
	["edb089", "722f39", "40847f", Hair.LONG, false, Beard.NONE],
	["d99a6c", "342938", "da9b45", Hair.FULL, false, Beard.NONE],
	["e3ac87", "a09591", "9a517b", Hair.BUN, true, Beard.NONE],
	["99583f", "40292f", "618ec3", Hair.FULL, false, Beard.NONE],
	["f4bd96", "ae5128", "447561", Hair.BUN, false, Beard.NONE],
	["dfa580", "513737", "943e54", Hair.PIXIE, false, Beard.NONE],
	["fac28f", "d2ccbf", "b74026", Hair.BALD, true, Beard.BEARD],
]
const INK := Color("392b3d")
var skin: Color
var cheek: Color
var hair: Color
var dark: Color
var shine: Color
var coat: Color
var shadow: Color
var light: Color
var edge: Color
var accent: Color
var style: int
var glasses: bool
var beard: int
var tie: bool


static func profile(person: WorkerData) -> int:
	if person.has_first_profile():
		return HENRY
	if person.portrait_slot >= 0:
		return person.portrait_slot
	return posmod(person.employee_id, HENRY)


func _init(index: int) -> void:
	var row: Array = PROFILES[index]
	skin = Color(row[0])
	cheek = skin.lerp(Color("843848"), 0.35)
	hair = Color(row[1])
	dark = hair.lerp(INK, 0.46)
	shine = hair.lerp(Color("ffe4b2"), 0.29)
	coat = Color(row[2])
	shadow = coat.lerp(Color("342a50"), 0.38)
	light = coat.lerp(Color("fff4db"), 0.29)
	edge = coat.lerp(Color("392d4b"), 0.66)
	accent = Color("efb752") if index in [3, 5, 8, 12] else edge
	style = row[3]
	glasses = row[4]
	beard = row[5]
	tie = index in [3, 5, 9, 12, 14]


# Wspólny punkt głowy dla wszystkich animacji. Współrzędne w pikselach klatki.
func head(image: Image, center: Vector2, back := false, front := false, speaking := false) -> void:
	var p := Vector2i(center.round())
	var wide := style in [Hair.BOB, Hair.LONG, Hair.FULL]
	var length := 9 if style == Hair.BOB else 13
	if wide:
		_rect(image, p, -7, -3, 13, 8, dark)
		_rect(image, p, -7, 0, 5, length-3, dark)
		_rect(image, p, -6, -2, 11, 6, hair)
		_rect(image, p, -6, 1, 3, length-5, hair)
		if style == Hair.FULL:
			_rect(image, p, -8, 1, 3, 6, dark)
			_rect(image, p, 5, 1, 3, 5, dark)
			_rect(image, p, -7, 0, 2, 5, shine)
	_rect(image, p, -4, -5, 9, 11, cheek)
	_rect(image, p, -5, -4, 11, 8, cheek)
	_rect(image, p, -3, -6, 7, 11, skin)
	_rect(image, p, -4, -4, 9, 8, skin)
	_rect(image, p, -2, 4, 6, 1, skin)
	_rect(image, p, -3, -5, 4, 1, skin.lightened(0.25))
	if back:
		_rect(image, p, -4, -2, 8, 7, dark)
		_rect(image, p, -5, -3, 9, 6, hair)
		_rect(image, p, 3, 0, 2, 3, cheek)
		if wide:
			_rect(image, p, -5, 0, 10, length-4, hair)
			_rect(image, p, -4, 2, 2, length-7, shine)
	else:
		var dx := 0 if front else 2
		_rect(image, p, -5, 0, 2, 3, cheek)
		for x in [-2 + dx, 2 + dx]:
			_rect(image, p, x-1, -1, 2, 1, dark)
			_rect(image, p, x, 0, 1, 2, INK)
			if glasses:
				_rect(image, p, x-2, -1, 4, 4, INK)
				_rect(image, p, x-1, 0, 2, 2, Color("dbc3ae"))
				_rect(image, p, x, 1, 1, 1, INK)
		_rect(image, p, dx, 2, 1, 1, cheek)
		if beard == Beard.BEARD:
			_rect(image, p, -4, 3, 9, 3, dark)
			_rect(image, p, -2, 5, 6, 3, hair)
			_rect(image, p, -1, 6, 3, 1, shine)
		if beard == Beard.STUBBLE:
			_rect(image, p, -3, 4, 7, 2, cheek.darkened(0.18))
		if beard == Beard.MOUSTACHE:
			_rect(image, p, dx-3, 3, 6, 2, dark)
		if beard != Beard.MOUSTACHE:
			_rect(image, p, dx-1, 4 if beard == Beard.BEARD else 3, 2, 2 if speaking else 1, INK if speaking else cheek.darkened(0.32))
	_hair(image, p, back)


func _hair(image: Image, p: Vector2i, back: bool) -> void:
	if style == Hair.BALD:
		_rect(image, p, -5, -3, 2, 3, hair)
		_rect(image, p, -4, -4, 1, 2, shine)
		if back:
			_rect(image, p, -4, -3, 7, 3, skin)
		return
	var y := -5 if style == Hair.SHORT else -6
	_rect(image, p, -5, y+1, 11, 3, dark)
	_rect(image, p, -4, y, 9, 3, hair)
	_rect(image, p, -5, -3, 2 if style == Hair.SHORT else 3, 3, hair)
	_rect(image, p, -3, y, 4, 1, shine)
	if style == Hair.SHORT:
		_rect(image, p, -3, -4, 8, 1, skin if not back else hair)
		return
	_rect(image, p, -3, -7, 6, 2, hair)
	match style:
		Hair.CURL, Hair.FULL:
			for x in [-6,-3,0,3]:
				var top := -6 if x in [-6,3] else -8
				_rect(image, p, x, top, 4, 4, dark)
				_rect(image, p, x, top, 3, 3, hair)
				_rect(image, p, x, top, 2, 1, shine)
			_rect(image, p, -4, -4, 3, 2, dark)
		Hair.BUN:
			_rect(image, p, -5, -10, 6, 5, dark)
			_rect(image, p, -4, -11, 4, 5, hair)
			_rect(image, p, -4, -10, 3, 1, shine)
			_rect(image, p, -4, -7, 4, 1, accent)
		Hair.LONG:
			_rect(image, p, -5, -5, 11, 3, hair)
			_rect(image, p, -5, -4, 1, 9, shine)
			_rect(image, p, 2, -4, 1, 2, shine)
		Hair.BOB:
			_rect(image, p, -6, -4, 4, 5, hair)
			_rect(image, p, -5, -4, 1, 7, shine)
			_rect(image, p, -3, -4, 4, 2, hair)
		Hair.PIXIE:
			_rect(image, p, -6, -4, 6, 2, hair)
			_rect(image, p, 2, -8, 3, 3, hair)
			_rect(image, p, -2, -6, 3, 1, shine)
		_:
			_rect(image, p, -5, -5, 6, 3, hair)
			_rect(image, p, -3, -6, 5, 2, shine)
			_rect(image, p, 3, -6, 2, 2, dark)
			if style == Hair.WAVE:
				_rect(image, p, -6, -7, 5, 3, hair)
				_rect(image, p, -4, -8, 5, 2, shine)


func _rect(image: Image, p: Vector2i, x: int, y: int, w: int, h: int, color: Color) -> void:
	image.fill_rect(Rect2i(p + Vector2i(x, y), Vector2i(w, h)), color)
