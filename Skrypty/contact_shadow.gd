extends Node2D

func _draw() -> void:
	var desk: bool = get_parent().furniture_data.worker_slots > 0
	draw_set_transform(Vector2(1, 2), 0.0, Vector2(1.0, 0.44))
	var r := 28 if desk else 11
	draw_circle(Vector2.ZERO, r + 2, Color("52334533"))
	draw_circle(Vector2.ZERO, r, Color("44263751"))
