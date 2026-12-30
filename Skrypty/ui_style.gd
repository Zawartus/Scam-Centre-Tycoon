extends RefCounted

const NAVY := Color("142847")
const DEEP := Color("0b1831")
const PANEL := Color("233e65")
const TILE := Color("305589")
const EDGE := Color("5079af")
const TEXT := Color("f5f4e9")
const MUTED := Color("b4c6d9")
const MINT := Color("78e1be")
const GOLD := Color("ffd085")
const INK := Color("292b38")
const PAPER := Color("fbf6e8")


static func box(fill: Color, edge: Color = Color.TRANSPARENT, radius := 6, line := 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(mini(3,radius))
	style.anti_aliasing = false
	style.border_color = edge
	if edge.a > 0:
		style.set_border_width_all(line)
	return style


static func panel(node: Control, fill := NAVY) -> void:
	var style := box(fill, EDGE, 10)
	style.shadow_color = Color("070e2080")
	style.shadow_size = 8
	style.shadow_offset = Vector2(0, 5)
	node.add_theme_stylebox_override("panel", style)


static func font(node: Control, px: int, color: Color, bold := false) -> void:
	node.add_theme_font_size_override("font_size", px)
	node.add_theme_color_override("font_color", color)
	if bold:
		var variant := FontVariation.new()
		variant.base_font = ThemeDB.fallback_font
		variant.variation_embolden = 0.65
		node.add_theme_font_override("font", variant)


static func label(parent: Node, title: String, px: int, color := TEXT, bold := false) -> Label:
	var item := Label.new()
	item.text = title
	item.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	font(item, px, color, bold)
	parent.add_child(item)
	return item


static func button(b: Button, fill := TILE, fg := TEXT, px := 14) -> void:
	font(b, px, fg, true)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal", box(fill))
	b.add_theme_stylebox_override("hover", box(fill.lightened(0.10)))
	b.add_theme_stylebox_override("pressed", box(fill.darkened(0.09)))
	b.add_theme_stylebox_override("disabled", box(Color("36445a")))
	b.add_theme_stylebox_override("focus", box(Color.TRANSPARENT, GOLD, 6, 2))
	for state in ["hover", "pressed", "focus", "hover_pressed"]:
		b.add_theme_color_override("font_" + state + "_color", fg)
	b.add_theme_color_override("font_disabled_color", Color("bec8d2"))
	b.add_theme_constant_override("h_separation", 8)
	if b.icon:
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


static func icon(kind: String, color: Color, scale := 2) -> Texture2D:
	var pattern: Array
	match kind:
		"office":
			pattern = ["..######..","..##..##..","..######..","..##..####","..######.#","..##..####","..######.#","..#..#####",".##..#####","##########"]
		"build":
			pattern = ["..#####...","..######..","....#####.","....######","...##..###","..##....#.",".##.......","##........","##........",".........."]
		"team":
			pattern = ["..###.....","..###..##.","..###..##.","..........",".#####.##.","#######.##","#######.##","#######.##","..........",".........."]
		"save":
			pattern = ["#########.","##....#.##","##....#.##","##########","##########","##......##","##.####.##","##......##","##########",".........."]
		"load":
			pattern = [".###......","#####.....","#..#######","#........#","#.########","#.#......#","##......#.","##......#.","########..",".........."]
		"mail":
			pattern = ["..........","##########","##......##","#.#....#.#","#..#..#..#","#...##...#","#........#","#........#","##########",".........."]
		"bars":
			pattern = ["##########",".#..##..#.",".#..##..#.",".#..##..#.",".#..##..#.",".#..##..#.",".#..##..#.",".#..##..#.",".#..##..#.","##########"]
		"monitor":
			pattern = ["##########","#........#","#.###....#","#........#","#....###.#","#........#","##########","....##....","..######..",".........."]
		"desk":
			pattern = [".########.",".#......#.",".#......#.",".########.","....##....","##########",".#......#.",".#......#.",".#......#.",".........."]
		_:
			pattern = ["..........","....##....","....##....","..######..","..######..","....##....","....##....","..........","..........",".........."]
	var im := Image.create_empty(10 * scale, 10 * scale, false, Image.FORMAT_RGBA8)
	for y in pattern.size():
		for x in pattern[y].length():
			if pattern[y][x] == "#":
				im.fill_rect(Rect2i(x*scale, y*scale, scale, scale), color)
	return ImageTexture.create_from_image(im)
