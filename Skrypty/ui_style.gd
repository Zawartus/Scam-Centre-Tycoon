@tool
extends RefCounted

const PixelFont = preload("res://Skrypty/pixel_font.gd")
const NAVY := Color("162136")
const MINT := Color("78e1be")
const BLUE := Color("4c76b5")
const DEEP := Color("00122f")
const PANEL := Color("2c4c7c")
const TILE := Color("365b91")
const EDGE := Color("11294b")
const TEXT := Color("ffffff")
const MUTED := Color("dbeaff")
const SKY := Color("abd1ff")
const GOLD := Color("ffdb75")
const INK := Color("100e0b")
const PAPER := Color("f9f8ed")


static func box(fill: Color, edge: Color = Color.TRANSPARENT, radius := 4, line := 2) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(radius)
	style.corner_detail = 1
	style.anti_aliasing = false
	style.border_color = edge
	if edge.a > 0:
		style.set_border_width_all(line)
	return style


static func panel(node: Control, fill := BLUE) -> void:
	var frame := box(fill, DEEP, 7, 3)
	frame.shadow_color = Color("050d2199")
	frame.shadow_size = 5
	frame.shadow_offset = Vector2(0, 3)
	node.add_theme_stylebox_override("panel", frame)


static func font(node: Control, px: int, color: Color, _bold := false) -> void:
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.add_theme_font_override("font", PixelFont.get_font())
	node.add_theme_font_size_override("font_size", px)
	node.add_theme_color_override("font_color", color)


static func label(parent: Node, title: String, px: int, color := TEXT, bold := false) -> Label:
	var item := Label.new()
	item.text = title
	item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	font(item, px, color, bold)
	parent.add_child(item)
	return item


static func button(b: Button, fill := TILE, fg := TEXT, px := 20) -> void:
	font(b, px, fg)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal", box(fill, EDGE))
	b.add_theme_stylebox_override("hover", box(fill.lightened(0.14), SKY))
	b.add_theme_stylebox_override("pressed", box(fill.darkened(0.15), DEEP))
	b.add_theme_stylebox_override("disabled", box(Color("3e5779"), EDGE))
	b.add_theme_stylebox_override("focus", box(Color.TRANSPARENT, GOLD, 4, 2))
	for state in ["hover", "pressed", "focus", "hover_pressed"]:
		b.add_theme_color_override("font_" + state + "_color", fg)
	b.add_theme_color_override("font_disabled_color", Color("bec8d2"))
	b.add_theme_constant_override("h_separation", 8)
	if b.icon and not b.text.is_empty():
		for state in ["normal", "hover", "pressed", "disabled"]:
			b.get_theme_stylebox(state).content_margin_left = 12


static func action(parent: Node, title: String, width: int, height := 36) -> Button:
	var b := Button.new()
	b.text = title
	b.custom_minimum_size = Vector2(width, height)
	button(b)
	parent.add_child(b)
	return b


static func row(parent: Node, gap := 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	parent.add_child(h)
	return h


static func spacer(parent: Node) -> void:
	var blank := Control.new()
	blank.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(blank)


# Ikony paska są rysowane raz, w całkowitej skali. Kolor # zależy od kontekstu.
const ICONS := {
	"calendar": [
		"..dd....dd..", ".dwwddddwwd.", "darrarraarrd", "drrrrrrrrrrd",
		"dwwwwwwwwwwd", "dwDDwDDwDDwd", "dwwwwwwwwwwd", "dwDDwrrwDDwd",
		"dwwwwwwwwwwd", "dbbbbbbbbbbd", ".dddddddddd."
	],
	"funds": [
		"....dddddd..", "...d###w#d..", "..d##ww#dd..", ".dddddddddd.",
		"daaaaaaaaayd", "daaooooooood", "daaooDDDDDDD", "daaooDwwaayD",
		"daaooDDDDDDD", "doooooooooOd", ".dddddddddd."
	],
	"star": [
		".....dd.....", "....dwyd....", "....dyyd....", ".dddyyyyddd.",
		"dwwyyyyyyayd", ".dyyyyyaaad.", "..dyyyaaad..", "..dyyayaad..",
		".dyyaadaaad.", ".daad..daad.", ".ddd....ddd."
	],
	"headset": [
		"....dddd....", "..ddwwwwdd..", ".dwbddddbwd.", ".dbd....dbd.",
		"dVbd....dbVd", "dVvd....dvVd", "dVvd....dvVd", "dVvd....dvVd",
		".dd..dd..bd.", "....d##bbb..", ".....dd....."
	],
	"shield": [
		".....dd.....", "..dddwwddd..", "ddwbbbbbbwdd", "dwbbbwwbbbwd",
		"dbbVyyyyVbbd", "dbbVayyaVbbd", ".dbVyyyyVbd.", ".dbVVaaVVbd.",
		"..dbVvvVbd..", "...dbvvbd...", "....dbbd....", ".....dd....."
	],
	"mail": ["..........","##########","##......##","#.#....#.#","#..#..#..#","#...##...#","#........#","#........#","##########",".........."],
	"bars": ["##########",".#..##..#.",".#..##..#.",".#..##..#.",".#..##..#.",".#..##..#.",".#..##..#.",".#..##..#.",".#..##..#.","##########"],
	"monitor": ["##########","#........#","#.###....#","#........#","#....###.#","#........#","##########","....##....","..######..",".........."],
	"office": [
		"......dd......", ".....daod.....", "....daaaod....", "...daaaaooD...",
		"..daaaaaoooD..", ".daaaaaaooooD.", "dOOOOOOOOOOOOD", "..dwwwwwwwbd..",
		"..dwbddbbwbD..", "..dwbddbbwbD..", "..dwbddbbwbD..", "..dwbddbbwbD..",
		".dddddddddddd.", ".............."
	],
	"build": [
		"....wwwww.....", "...wbwwwbb....", "..bb...wbbb...", ".......bbaa...",
		"......obbwwwb.", ".....oa.bbwbb.", "....oaa..bbb..", "...oaa....b...",
		"..oaa.........", ".oaa..........", "Oaa...........", "Oa............",
		"..............", ".............."
	],
	"team": [
		".....dddd.....", "....dppppd....", "....pppPPd....", "....ppppPd....",
		"....ppppPd....", "....PppPPd....", ".....pPPd.....", "...bbwppwbb...",
		"..bbdwrrwdbb..", ".bbddwrrwddbb.", ".bdddbrrbdddb.", ".ddddbrhbdddd.",
		".dddddbbddddd.", "..dddddddddd.."
	],
	"save": [
		".dddddddddd...", "dVdwwwwwbdddd.", "dVdwwddwbdVVdd", "dVdwwddwbdVvvd",
		"dVdwwwwbbdVvvd", "dVddddddddVvvd", "dVVVVVVVVVVvvd", "dVdddddddddvvd",
		"dVdwwwwwwwdvvd", "dVdwbbbbbwdvvd", "dVdwwwwwwwdvvd", "dVdwbbbbbwdvvd",
		"dvdwwwwwwwdvvd", ".dddddddddddd."
	],
	"load": [
		"..............", ".ddddd........", "daaaaoD.......", "daaaaaodddddd.",
		"daaaaaaaaaaaod", "dawwwwwwwwwaod", "dbdddddddddddd", "ddayyyyyyyyoad",
		"dayyyyyyyyyaod", "dayyyyyyyyyaod", "dayyyyyyyyyaod", "daaaaaaaaaaood",
		".dddddddddddd.", ".............."
	],
	"reset": [
		"..............", ".bbbb....bbbb.", ".bwwb....bwwb.", ".bw..bbbb..wb.",
		".bb.b....b.bb.", "...b..yy..b...", "...b.yyyy.b...", "...b.yyyy.b...",
		"...b..yy..b...", ".bb.b....b.bb.", ".bw..bbbb..wb.", ".bwwb....bwwb.",
		".bbbb....bbbb.", ".............."
	],
	"gear": [
		".....OOOO.....", "..OO.OaaO.OO..", ".OaaOyaaaOaaO.", ".OyaaaaaaaaoO.",
		"..OaaoOOoaaO..", "OOyaoDbbDOaaOO", "OyaoDb..bDoaaO", "OaaoDb..bDoaoO",
		"OOaaoDbbDOooOO", "..OaaoOOoaoO..", ".OyaaaaaaaaoO.", ".OaoOaaooOooO.",
		"..OO.OooO.OO..", ".....OOOO....."
	],
	"slider": [
		".dddddd.", "dwwwwwwd", "dw#####d", "dw#dd##d", "dw#dd##d",
		"dw#dd##d", "dw#dd##d", "dw#####d", "dvvvvvvd", ".dddddd."
	],
	"desk": [
		".########.", ".#......#.", ".#......#.", ".########.", "....##....",
		"##########", ".#......#.", ".#......#.", ".#......#.", ".........."
	]
}


static func icon(kind: String, color := TEXT, scale := 2) -> Texture2D:
	var palette := {
		"#": color, "d": DEEP, "D": EDGE, "w": TEXT, "b": SKY, "r": Color("c94741"),
		"h": Color("762d31"), "p": Color("ffd8a4"), "P": Color("ce8b6a"), "y": GOLD,
		"a": Color("ff993e"), "o": Color("d3682d"), "O": Color("803b21"),
		"V": Color("658bd9"), "v": Color("415e9e")
	}
	var pattern: Array = ICONS[kind]
	var im := Image.create_empty(pattern[0].length() * scale, pattern.size() * scale, false, Image.FORMAT_RGBA8)
	for y in pattern.size():
		for x in pattern[y].length():
			var pixel: String = pattern[y][x]
			if pixel != ".":
				im.fill_rect(Rect2i(x * scale, y * scale, scale, scale), palette[pixel])
	return ImageTexture.create_from_image(im)
