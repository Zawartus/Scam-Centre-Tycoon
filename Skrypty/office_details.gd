extends RefCounted

# Elementy ściany są tworzone raz, w pikselach oryginalnego biura.
# Każdy pasek o szerokości 2 px przesuwa się o 1 px w pionie.
const FRAME := Color("776e8b")
const TRIM := Color("fcf5ee")
const SHADE := Color("504461")
const CLOUD := Color("fffcdf")
var glass := Image.create_empty(62, 36, false, Image.FORMAT_RGBA8)
var board := Image.create_empty(52, 33, false, Image.FORMAT_RGBA8)
var clock := Image.create_empty(24, 24, false, Image.FORMAT_RGBA8)


static func _box(im: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	im.fill_rect(Rect2i(x, y, w, h), c)


static func _mount(im: Image, up: bool) -> Texture2D:
	var tilted := Image.create_empty(im.get_width(), im.get_height() + (im.get_width() >> 1), false, Image.FORMAT_RGBA8)
	for x in range(0, im.get_width(), 2):
		var y := (im.get_width() - 2 - x if up else x) >> 1
		tilted.blit_rect(im, Rect2i(x, 0, 2, im.get_height()), Vector2i(x, y))
	return ImageTexture.create_from_image(tilted)


func window() -> Texture2D:
	_box(glass, 3, 2, 58, 34, Color("83769388"))
	_box(glass, 2, 0, 58, 34, FRAME)
	_box(glass, 3, 1, 56, 32, TRIM)
	_box(glass, 5, 3, 52, 28, SHADE)
	for y in range(4, 30):
		_box(glass, 6, y, 50, 1, Color("6da6de").lerp(Color("ffecb4"), floorf(y / 4.0) / 7.0))
	for x in [9, 36, 44]:
		var y: int = 9 + x % 7
		_box(glass, x, y, 11, 2, CLOUD)
		_box(glass, x+3, y-2, 5, 3, CLOUD)
	for i in 10:
		var top: int = [25, 19, 16, 23, 21, 22, 18, 25, 20, 17][i]
		var x := 6 + i * 5
		_box(glass, x, top, 5, 30-top, Color("839bc1") if i % 2 else Color("90adcb"))
		_box(glass, x, top, 5, 1, Color("def2e9"))
		for y in range(top+2, 30, 3):
			_box(glass, x+1, y, 2, 1, Color("b4d7e5"))
	for i in 3:
		var x := 9 + i * 16
		_box(glass, x, 26-i*2, 10, 4+i*2, Color("6e81aa"))
		_box(glass, x+1, 27-i*2, 2, 1, CLOUD)
		_box(glass, x+5, 27-i*2, 2, 1, Color("b6dae4"))
	for x in [21, 39]:
		_box(glass, x, 3, 4, 29, FRAME)
		_box(glass, x, 3, 2, 29, TRIM)
	for y in [2, 5, 8]:
		_box(glass, 4, y, 54, 2, Color("e1e2f1"))
		_box(glass, 4, y+1, 54, 1, Color("9b9fbf"))
	_box(glass, 54, 6, 1, 12, TRIM)
	_box(glass, 53, 17, 3, 2, Color("fbd281"))
	_box(glass, 0, 31, 62, 4, FRAME)
	_box(glass, 0, 31, 62, 2, TRIM)
	_box(glass, 1, 33, 60, 1, Color("c2bbd4"))
	return _mount(glass, true)


func noticeboard() -> Texture2D:
	_box(board, 2, 2, 50, 31, Color("77678880"))
	_box(board, 0, 0, 50, 31, Color("785267"))
	_box(board, 1, 1, 48, 29, Color("ffc47f"))
	_box(board, 3, 3, 44, 25, Color("a96e58"))
	_box(board, 4, 4, 43, 24, Color("cd8c68"))
	for note in [[6, 7, 14, 17, "fff4db"], [24, 5, 8, 9, "92e4d7"], [22, 16, 12, 9, "ffde82"], [35, 7, 9, 13, "e3ecff"]]:
		var x: int = note[0]
		var y: int = note[1]
		var w: int = note[2]
		var h: int = note[3]
		_box(board, x+1, y+1, w, h, Color("aa6556"))
		_box(board, x, y, w, h, Color(note[4]))
		_box(board, x + (w >> 1)-1, y-1, 2, 2, Color("b04057"))
		for dy in range(4, h-2, 3):
			_box(board, x+2, y+dy, w-4, 1, Color("97879d"))
	return _mount(board, false)


func dial() -> Texture2D:
	for y in 24:
		for x in 24:
			var d := Vector2(x, y).distance_to(Vector2(11.5, 11.5))
			if d <= 11.7:
				var tint := SHADE if d > 10.6 else (Color("6194b7") if d > 9.0 else TRIM)
				clock.set_pixel(x, y, tint)
	for point in [Vector2i(11, 4), Vector2i(11, 18), Vector2i(4, 11), Vector2i(18, 11)]:
		clock.fill_rect(Rect2i(point, Vector2i(2, 2)), FRAME)
	_box(clock, 11, 7, 2, 6, SHADE)
	return _mount(clock, false)
