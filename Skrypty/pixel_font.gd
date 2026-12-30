@tool
extends RefCounted

# Litery 5 x 7, wiersz po wierszu od góry. Bit 1 oznacza pełny piksel.
# Dwa dodatkowe wiersze z każdej strony mieszczą akcenty i ogonki.
const ROWS := {
	"0": [14, 17, 19, 21, 25, 17, 14],
	"1": [2, 6, 2, 2, 2, 2, 7],
	"2": [14, 17, 1, 2, 4, 8, 31],
	"3": [30, 1, 1, 14, 1, 1, 30],
	"4": [2, 6, 10, 18, 31, 2, 2],
	"5": [31, 16, 16, 30, 1, 1, 30],
	"6": [14, 16, 16, 30, 17, 17, 14],
	"7": [31, 1, 2, 4, 4, 4, 4],
	"8": [14, 17, 17, 14, 17, 17, 14],
	"9": [14, 17, 17, 15, 1, 1, 14],
	" ": [0],
	"A": [14, 17, 17, 31, 17, 17, 17],
	"B": [30, 17, 17, 30, 17, 17, 30],
	"C": [15, 16, 16, 16, 16, 16, 15],
	"D": [30, 17, 17, 17, 17, 17, 30],
	"E": [31, 16, 16, 30, 16, 16, 31],
	"F": [31, 16, 16, 30, 16, 16, 16],
	"G": [15, 16, 16, 23, 17, 17, 15],
	"H": [17, 17, 17, 31, 17, 17, 17],
	"I": [7, 2, 2, 2, 2, 2, 7],
	"J": [7, 2, 2, 2, 2, 18, 12],
	"K": [17, 18, 20, 24, 20, 18, 17],
	"L": [8, 8, 8, 8, 8, 8, 15],
	"M": [17, 27, 21, 21, 17, 17, 17],
	"N": [17, 25, 25, 21, 19, 19, 17],
	"O": [14, 17, 17, 17, 17, 17, 14],
	"P": [30, 17, 17, 30, 16, 16, 16],
	"Q": [14, 17, 17, 17, 21, 18, 13],
	"R": [30, 17, 17, 30, 20, 18, 17],
	"S": [15, 16, 16, 14, 1, 1, 30],
	"T": [31, 4, 4, 4, 4, 4, 4],
	"U": [17, 17, 17, 17, 17, 17, 14],
	"V": [17, 17, 17, 17, 10, 10, 4],
	"W": [17, 17, 17, 21, 21, 21, 10],
	"X": [17, 17, 10, 4, 10, 17, 17],
	"Y": [17, 17, 10, 4, 4, 4, 4],
	"Z": [31, 1, 2, 4, 8, 16, 31],
	"a": [0, 0, 14, 1, 15, 9, 15],
	"b": [8, 8, 14, 9, 9, 9, 14],
	"c": [0, 0, 7, 8, 8, 8, 7],
	"d": [1, 1, 7, 9, 9, 9, 7],
	"e": [0, 0, 6, 9, 15, 8, 7],
	"f": [3, 4, 7, 4, 4, 4, 4],
	"g": [0, 0, 7, 9, 9, 9, 7, 1, 14],
	"h": [8, 8, 14, 9, 9, 9, 9],
	"i": [1, 0, 1, 1, 1, 1, 1],
	"j": [1, 0, 1, 1, 1, 1, 1, 1, 6],
	"k": [8, 8, 9, 10, 12, 10, 9],
	"l": [2, 2, 2, 2, 2, 2, 1],
	"m": [0, 0, 26, 21, 21, 21, 21],
	"n": [0, 0, 14, 9, 9, 9, 9],
	"o": [0, 0, 6, 9, 9, 9, 6],
	"p": [0, 0, 14, 9, 9, 9, 14, 8, 8],
	"q": [0, 0, 7, 9, 9, 9, 7, 1, 1],
	"r": [0, 0, 11, 12, 8, 8, 8],
	"s": [0, 0, 7, 8, 6, 1, 14],
	"t": [0, 4, 7, 4, 4, 4, 3],
	"u": [0, 0, 9, 9, 9, 9, 7],
	"v": [0, 0, 17, 17, 17, 10, 4],
	"w": [0, 0, 17, 17, 21, 21, 10],
	"x": [0, 0, 17, 10, 4, 10, 17],
	"y": [0, 0, 9, 9, 9, 9, 7, 1, 14],
	"z": [0, 0, 15, 1, 6, 8, 15],
	"!": [1, 1, 1, 1, 1, 0, 1],
	"?": [14, 17, 1, 2, 4, 0, 4],
	".": [0, 0, 0, 0, 0, 0, 1],
	",": [0, 0, 0, 0, 0, 0, 1, 2],
	":": [0, 0, 1, 0, 0, 0, 1],
	";": [0, 0, 1, 0, 0, 0, 1, 2],
	"/": [1, 1, 2, 4, 8, 16, 16],
	"-": [0, 0, 0, 0, 15],
	"+": [0, 0, 4, 4, 31, 4, 4],
	"=": [0, 0, 0, 15, 0, 15],
	"%": [25, 25, 2, 4, 8, 19, 19],
	"#": [10, 10, 31, 10, 31, 10, 10],
	"$": [4, 15, 20, 14, 5, 30, 4],
	"(": [1, 2, 2, 2, 2, 2, 1],
	")": [2, 1, 1, 1, 1, 1, 2],
	"[": [3, 2, 2, 2, 2, 2, 3],
	"]": [3, 1, 1, 1, 1, 1, 3],
	"\"": [5, 5],
	"'": [1, 1],
	"„": [0, 0, 0, 0, 0, 0, 5, 10],
	"”": [5, 10],
	"•": [0, 0, 0, 7, 7, 7],
	"×": [0, 0, 17, 10, 4, 10, 17],
	"…": [0, 0, 0, 0, 0, 0, 21],
	"–": [0, 0, 0, 0, 31],
	"—": [0, 0, 0, 0, 63],
	"_": [0, 0, 0, 0, 0, 0, 15],
	"|": [1, 1, 1, 1, 1, 1, 1],
	">": [0, 4, 2, 1, 2, 4],
	"<": [0, 1, 2, 4, 2, 1],
	"ł": [4, 4, 5, 6, 12, 4, 3],
	"Ł": [8, 8, 12, 24, 8, 8, 15],
}
const MARKS := {
	"ą":"a", "ć":"c", "ę":"e", "ń":"n", "ó":"o", "ś":"s", "ź":"z", "ż":"z",
	"Ą":"A", "Ć":"C", "Ę":"E", "Ń":"N", "Ó":"O", "Ś":"S", "Ź":"Z", "Ż":"Z"
}
const NATIVE := 10
const CELL := Vector2i(9, 13)
static var _font: FontFile


static func get_font() -> FontFile:
	if _font:
		return _font
	_font = FontFile.new()
	_font.font_name = "Biuro"
	_font.fixed_size = NATIVE
	_font.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_ENABLED
	_font.set_cache_ascent(0, NATIVE, 9.0)
	_font.set_cache_descent(0, NATIVE, 2.0)
	var atlas := Image.create_empty(16 * CELL.x, 10 * CELL.y, false, Image.FORMAT_RGBA8)
	var letters := ROWS.keys() + MARKS.keys()
	for i in letters.size():
		var origin := Vector2i(i % 16, i >> 4) * CELL + Vector2i.ONE
		_draw_letter(atlas, origin, letters[i])
	_font.set_texture_image(0, Vector2i(NATIVE, 0), 0, atlas)
	return _font


static func _draw_letter(atlas: Image, origin: Vector2i, letter: String) -> void:
	var rows: Array = ROWS[MARKS.get(letter, letter)]
	var width := 3 if letter == " " else 1
	while rows.max() >= (1 << width):
		width += 1
	for y in rows.size():
		for x in width:
			if rows[y] & (1 << (width - x - 1)):
				atlas.set_pixelv(origin + Vector2i(x, y + 2), Color.WHITE)
	if letter in MARKS:
		var mid := width >> 1
		var mark_y := 0 if letter == letter.to_upper() else 1
		if letter.to_lower() in ["ą", "ę"]:
			atlas.set_pixelv(origin + Vector2i(width-2, 9), Color.WHITE)
			atlas.set_pixelv(origin + Vector2i(width-1, 10), Color.WHITE)
		elif letter.to_lower() == "ż":
			atlas.set_pixelv(origin + Vector2i(mid, mark_y), Color.WHITE)
		else:
			atlas.set_pixelv(origin + Vector2i(mid+1, mark_y), Color.WHITE)
			atlas.set_pixelv(origin + Vector2i(mid, mark_y+1), Color.WHITE)
	var code := letter.unicode_at(0)
	var size := Vector2i(NATIVE, 0)
	_font.set_glyph_advance(0, NATIVE, code, Vector2(width + 1, 0))
	_font.set_glyph_offset(0, size, code, Vector2(0, -9))
	_font.set_glyph_size(0, size, code, Vector2(width, 11))
	_font.set_glyph_uv_rect(0, size, code, Rect2(origin, Vector2i(width, 11)))
	_font.set_glyph_texture_idx(0, size, code, 0)
