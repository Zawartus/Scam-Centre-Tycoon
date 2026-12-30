extends Camera2D

@onready var game := get_parent().get_parent()
var zoom_factor := 1.0
var pan := Vector2.ZERO


func _ready() -> void:
	get_viewport().size_changed.connect(frame_office)
	frame_office()


func frame_office() -> void:
	var size := get_viewport_rect().size
	var building := not bool(game.can_open_build_view)
	var reserved := 336.0 if building else 0.0
	var fit := minf((size.x - reserved - 64.0) / 1192.0, (size.y - (158.0 if building else 87.0)) / 778.0)
	fit *= 8.0 / float(game.get_node("Grid_Node_2D/Grid").columns)
	var ratio := maxf(0.12, fit * (1.0 if building else zoom_factor))
	zoom = Vector2.ONE * ratio
	position = Vector2(3.0 + reserved / (2 * ratio), -83.0 if building else -41.0)
	if not building:
		position += pan
	force_update_scroll()


func reset_view() -> void:
	zoom_factor = 1.0
	pan = Vector2.ZERO
	frame_office()


func _unhandled_input(event: InputEvent) -> void:
	if game.console.visible or not game.can_open_emplyee_view or not game.can_open_build_view:
		return
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		pan = (pan - event.relative / zoom).clamp(Vector2(-600,-420), Vector2(600,420))
	elif event.is_action_pressed("MouseWheelUp"):
		zoom_factor = minf(2.4, zoom_factor * 1.12)
	elif event.is_action_pressed("MouseWheelDown"):
		zoom_factor = maxf(0.7, zoom_factor / 1.12)
	else:
		return
	frame_office()
