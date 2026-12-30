extends Control

signal finished
const UI = preload("res://Skrypty/ui_style.gd")
var actor := preload("res://Skrypty/Workers/office_actor.gd").new()
var shaft := Control.new()
var person := ""
var elapsed := 0.0


func start(worker: WorkerData) -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter = TEXTURE_FILTER_NEAREST
	shaft.mouse_filter = MOUSE_FILTER_IGNORE
	shaft.clip_contents = true
	add_child(shaft)
	shaft.add_child(actor)
	actor.setup(worker,Vector2.ZERO)
	actor.destination = Vector2.ZERO
	person = worker.employee_name


func _process(delta: float) -> void:
	elapsed += delta
	var zoom := minf(1.0, minf(size.x/760.0, size.y/510.0))
	shaft.position = size/2 - Vector2(90,116)*zoom
	shaft.size = Vector2(180,282)*zoom
	var fall := maxf(0,elapsed-0.91)
	actor.scale = Vector2.ONE * 2.15 * zoom
	actor.position = Vector2(90,205+1150*fall*fall)*zoom
	actor.rotation = -minf(0.5,fall*0.85)
	actor.clock += delta
	actor.queue_redraw()
	queue_redraw()
	if elapsed >= 2.85:
		finished.emit()


func _gui_input(event: InputEvent) -> void:
	if elapsed > 0.2 and event is InputEventMouseButton and event.pressed:
		accept_event()
		finished.emit()


func _draw() -> void:
	var zoom := minf(1.0, minf(size.x/760.0, size.y/510.0))
	draw_set_transform(size/2,0,Vector2.ONE*zoom)
	draw_rect(Rect2(-350,-225,700,450),UI.PANEL)
	var font := ThemeDB.fallback_font
	draw_string(font,Vector2(-330,-166),tr("Koniec zmiany"),HORIZONTAL_ALIGNMENT_CENTER,660,31,UI.GOLD)
	draw_string(font,Vector2(-330,-127),person,HORIZONTAL_ALIGNMENT_CENTER,660,22,UI.TEXT)
	draw_rect(Rect2(-310,92,620,80),UI.DEEP)
	var pull := smoothstep(0.35,0.83,elapsed)
	var pivot := Vector2(-210,70)
	var handle := pivot + Vector2.UP.rotated(lerpf(-0.74,0.84,pull))*100
	draw_line(pivot,handle,UI.TEXT,10)
	draw_circle(handle,18,Color("ff766a"))
	draw_rect(Rect2(-252,63,84,29),UI.MUTED)
	var open := smoothstep(0.78,1.08,elapsed)-smoothstep(1.72,2.09,elapsed)
	for side in [-1,1]:
		var edge := Vector2(side*86,92)
		draw_line(edge,Vector2(side*310,92),UI.MUTED,11)
		draw_line(edge,edge+Vector2(-side*86,0).rotated(-side*open*1.35),UI.GOLD,9)
	draw_rect(Rect2(-340,168,680,57),UI.PANEL)
	draw_string(font,Vector2(-330,205),tr("Pomiń   ·   Esc"),HORIZONTAL_ALIGNMENT_CENTER,660,15,UI.MUTED)
