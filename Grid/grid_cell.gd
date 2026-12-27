extends PanelContainer

@export var full := false

func change_color(color: Color) -> void:
	var style := get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	if color == Color.GREEN:
		style.bg_color = Color("48d99abc")
		style.border_color = Color("c2ffdb")
	elif color == Color.RED:
		style.bg_color = Color("ef5d5dbf")
		style.border_color = Color("ffd9c8")
	else:
		style.bg_color = Color("fff3e222")
		style.border_color = Color("fff3de90")
	add_theme_stylebox_override("panel", style)
