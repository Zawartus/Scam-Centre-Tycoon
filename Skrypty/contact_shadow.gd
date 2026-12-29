extends Node2D


func _draw() -> void:
	# Szerokość kolejnych rzędów w pikselach mebla.
	var radius: int = get_parent().shadow_radius
	var height := maxi(2, roundi(radius * 0.35))
	for y in range(-height, height + 1):
		var ratio := float(y) / (height + 0.5)
		var width := roundi(radius * sqrt(1.0 - ratio * ratio))
		draw_rect(Rect2(1 - width, 2 + y, width * 2, 1), Color("56466068"))
