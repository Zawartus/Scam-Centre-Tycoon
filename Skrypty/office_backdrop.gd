extends Control

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("18243a"))
	for i in range(-int(size.y), int(size.x + size.y), 64):
		var start := Vector2(i, 0)
		for side in [-1, 1]:
			draw_line(start, start + Vector2(2 * size.y * side, size.y), Color("23324b"), 1)
	for y in range(0, int(size.y), 64):
		for x in range(0, int(size.x), 128):
			draw_rect(Rect2(x - 1,y - 1,3,3), Color("35455d"))
