extends RefCounted

# Krótki odcinek między krzesłem i wolnym polem, wspólny dla planu i ruchu.
# Po przeniesieniu biurka stare punkty pozwalają zawrócić bez skoku położenia.
var seat: Vector2
var stand: Vector2
var floor_y: float
var mirror: bool
var curve := Curve2D.new()
var length: float


func _init(desk: Sprite2D, door: Vector2) -> void:
	floor_y = desk.global_position.y
	mirror = desk.flip_h
	var side := 1 if mirror else -1
	var local := desk.to_local(door)
	var depth := 1 if local.y > 0 else -1
	seat = desk.to_global(Vector2(16 * side, -3))
	stand = desk.to_global(Vector2(22 * side, depth))
	curve.bake_interval = 3.0
	curve.add_point(stand)
	if local.x * side < 0:
		# Od strony monitora obchodzimy przednią albo tylną krawędź blatu.
		# Zostaw margines na wygięcie krzywej przy krawędzi podłogi.
		var tangent := desk.global_transform.x * (3 * side)
		curve.add_point(desk.to_global(Vector2(0, 12 * depth)), tangent, -tangent)
	curve.add_point(door)
	length = curve.get_baked_length()


func matches(desk: Sprite2D) -> bool:
	var local_seat := Vector2(16 if mirror else -16, -3)
	return desk.flip_h == mirror and seat.is_equal_approx(desk.to_global(local_seat))


func append_section(line: PackedVector2Array, start: float, end: float) -> void:
	var steps := ceili(absf(end - start) / 7.0)
	for i in range(1, steps + 1):
		line.append(curve.sample_baked(lerpf(start, end, float(i) / steps)))
