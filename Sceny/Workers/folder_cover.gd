extends Control

# Okładka jest osobną warstwą. Karta i jej przyciski pozostają na swoich miejscach.
const UI = preload("res://Skrypty/ui_style.gd")
const ART := preload("res://Assety/Workers/worker_art.tres")
const FOLDER := preload("res://Assety/Workers/FIles.png")
const WIDTH := 712.0
const HEIGHT := 487.0
const BOTTOM := 537.0
const DURATION := 0.42
const STEPS := 18
var frame := 0
var elapsed := 0.0
var caption := ""


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_NEAREST
	finish()


func open_file(worker: WorkerData) -> void:
	caption = worker.employee_name
	if caption.length() > 30:
		caption = caption.left(29) + "…"
	frame = 0
	elapsed = 0.0
	show()
	queue_redraw()
	set_process(true)


func finish() -> void:
	set_process(false)
	hide()


func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= DURATION:
		finish()
		return
	var next := floori(elapsed * STEPS / DURATION)
	if next != frame:
		frame = next
		queue_redraw()


func _draw() -> void:
	# Okładka obraca się wokół dolnego zgięcia. Lekko rozszerza się przy podniesieniu.
	var t := smoothstep(0.08, 1.0, float(frame) / STEPS)
	var height := maxf(1, roundf(HEIGHT * cos(t * PI * 0.5)))
	var top := BOTTOM - height
	var overhang := roundf(12 * sin(t * PI))
	var shadow := roundf(20 * sin(t * PI))
	if shadow > 0:
		draw_rect(Rect2(10, top - shadow, WIDTH - 20, shadow), Color("533c2424"))
		draw_rect(Rect2(8, top - shadow / 2, WIDTH - 16, shadow / 2), Color("533c2429"))
	draw_set_transform(Vector2(-overhang, top), 0.0, Vector2(1 + 2 * overhang / WIDTH, height / HEIGHT))
	if ART.cover:
		draw_texture_rect(ART.cover, Rect2(0, 0, WIDTH, HEIGHT), false)
		return
	draw_texture_rect_region(FOLDER, Rect2(0, 0, WIDTH, HEIGHT), Rect2(130, 298, WIDTH, HEIGHT))
	draw_rect(Rect2(18, 6, 676, 3), Color("e4d1a2"))
	for y in [444, 458]:
		draw_rect(Rect2(9, y, 693, 3), Color("aa9066"))
		draw_rect(Rect2(9, y + 3, 693, 3), Color("e4d1a2"))
	_label()
	if t > 0:
		draw_rect(Rect2(5, 6, WIDTH - 10, HEIGHT - 12), Color(0.24, 0.13, 0.06, 0.25 * t))


func _label() -> void:
	var typeface := UI.PixelFont.get_font()
	draw_rect(Rect2(138, 109, 446, 195), Color("a88e60"))
	draw_rect(Rect2(133, 103, 446, 195), Color("f5edda"))
	draw_rect(Rect2(145, 115, 422, 171), Color("c9be9e"), false, 3)
	draw_rect(Rect2(164, 184, 384, 3), Color("b9b394"))
	draw_string(typeface, Vector2(145, 167), "AKTA OSOBOWE", HORIZONTAL_ALIGNMENT_CENTER, 422, 40, Color("443629"))
	var font_size := 30 if caption.length() <= 22 else 20
	draw_string(typeface, Vector2(145, 248), caption, HORIZONTAL_ALIGNMENT_CENTER, 422, font_size, Color("395373"))
	# Metalowy spinacz.
	draw_rect(Rect2(166, 87, 24, 66), Color("787975"), false, 5)
	draw_rect(Rect2(166, 87, 21, 63), Color("dddcd4"), false, 3)
	draw_rect(Rect2(174, 89, 8, 53), Color("928f82"), false, 2)
	# Pieczątka na okładce.
	draw_rect(Rect2(491, 343, 153, 57), Color("9b5142"), false, 4)
	draw_rect(Rect2(499, 351, 137, 41), Color("a9624b"), false, 2)
	draw_string(typeface, Vector2(499, 381), "KADRY", HORIZONTAL_ALIGNMENT_CENTER, 137, 30, Color("914835"))
