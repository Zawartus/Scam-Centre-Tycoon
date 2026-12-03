extends Camera2D

@onready var test = get_tree().current_scene

var zoom_multiplayer = 5
var camera_speed = 1
var zoom_end = 1 


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.is_action_pressed("RightMouse"):
		global_position += -(event.relative) * camera_speed
	
	if Input.is_action_pressed("MouseWheelUp") and test.can_open_build_view == true and test.can_open_emplyee_view == true:
		zoom += Vector2(0.001,0.001) * zoom_multiplayer
	if Input.is_action_pressed("MouseWheelDown")and test.can_open_build_view == true and test.can_open_emplyee_view == true:
		zoom -= Vector2(0.001,0.001) * zoom_multiplayer
