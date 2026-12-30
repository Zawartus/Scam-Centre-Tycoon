extends Control


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	# Dyskretna siatka zostaje na ekranie, gdy kamera przesuwa pokój.
	draw_rect(Rect2(Vector2.ZERO, size), Color("10192f"))
	for row in range(-1, ceili(size.y / 24.0) + 1):
		for col in range(-1, ceili(size.x / 96.0) + 1):
			var at := Vector2(col * 96 + posmod(row, 2) * 48, row * 24)
			var tint := Color("1e2d49") if posmod(col + row, 4) else Color("273956")
			draw_rect(Rect2(at, Vector2(3, 2)), tint)
