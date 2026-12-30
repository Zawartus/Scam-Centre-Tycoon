extends Control

const PAD_MOUSE := 55
const KEYS := {JOY_BUTTON_B:KEY_ESCAPE,JOY_BUTTON_Y:KEY_R,JOY_BUTTON_DPAD_LEFT:KEY_B,
	JOY_BUTTON_DPAD_UP:KEY_C,JOY_BUTTON_DPAD_RIGHT:KEY_V,JOY_BUTTON_DPAD_DOWN:KEY_G,JOY_BUTTON_BACK:KEY_M}
var game
var pointer := Vector2.ZERO
var stick := Vector2.ZERO
var scroll := 0.0
var delay := 0.0
var mask := 0
var keyboard: ColorRect
var field: LineEdit
var draft: LineEdit
var upper := true
const UI = preload("res://Skrypty/ui_style.gd")


func setup(scene) -> void:
	game = scene
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	pointer = get_viewport_rect().size/2
	hide()
	Input.joy_connection_changed.connect(_connection)


func _connection(_id: int, connected: bool) -> void:
	if not connected:
		stick = Vector2.ZERO
		scroll = 0.0
		if mask & MOUSE_BUTTON_MASK_LEFT:
			_click(MOUSE_BUTTON_LEFT,false)
		if mask & MOUSE_BUTTON_MASK_RIGHT:
			_click(MOUSE_BUTTON_RIGHT,false)
		hide()


func _input(event: InputEvent) -> void:
	if is_instance_valid(keyboard) and event is InputEventKey and event.pressed and event.keycode in [KEY_ESCAPE,KEY_ENTER]:
		get_viewport().set_input_as_handled()
		_close_keyboard(event.keycode==KEY_ENTER)
		return
	if event is InputEventMouse and event.device != PAD_MOUSE:
		pointer = event.position
		hide()
		return
	if event is InputEventJoypadMotion:
		match event.axis:
			JOY_AXIS_LEFT_X: stick.x = event.axis_value
			JOY_AXIS_LEFT_Y: stick.y = event.axis_value
			JOY_AXIS_RIGHT_Y: scroll = event.axis_value
		get_viewport().set_input_as_handled()
	if not event is InputEventJoypadButton:
		return
	show()
	queue_redraw()
	get_viewport().set_input_as_handled()
	var idx: int = event.button_index
	if is_instance_valid(keyboard) and idx in [JOY_BUTTON_B,JOY_BUTTON_START]:
		if event.pressed:
			_close_keyboard(idx==JOY_BUTTON_START)
		return
	if idx == JOY_BUTTON_A or idx == JOY_BUTTON_X:
		_click(MOUSE_BUTTON_LEFT if idx == JOY_BUTTON_A else MOUSE_BUTTON_RIGHT,event.pressed)
		if idx == JOY_BUTTON_A and not event.pressed and not is_instance_valid(keyboard):
			var focus := get_viewport().gui_get_focus_owner()
			if focus is LineEdit and focus.get_global_rect().has_point(pointer):
				_type_name(focus)
	elif is_instance_valid(keyboard):
		return
	elif KEYS.has(idx):
		var key := InputEventKey.new()
		key.keycode = KEYS[idx]
		key.physical_keycode = key.keycode
		key.pressed = event.pressed
		get_viewport().push_input(key,true)
	elif idx == JOY_BUTTON_START and event.pressed:
		if game.console.visible:
			game.console._back()
		else:
			game.console.open("pause")
	elif idx in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER] and event.pressed:
		_wheel(idx == JOY_BUTTON_LEFT_SHOULDER)


func _click(button: MouseButton, pressed: bool) -> void:
	var e := InputEventMouseButton.new()
	var bit := 1 << (button-1)
	mask = (mask | bit) if pressed else (mask & ~bit)
	e.button_mask = mask
	e.device = PAD_MOUSE
	e.position = pointer
	e.global_position = pointer
	e.button_index = button
	e.pressed = pressed
	get_viewport().push_input(e,true)


func _wheel(down: bool) -> void:
	var button := MOUSE_BUTTON_WHEEL_DOWN if down else MOUSE_BUTTON_WHEEL_UP
	_click(button,true)
	_click(button,false)


func _process(delta: float) -> void:
	if not get_window().has_focus() and DisplayServer.get_name() != "headless":
		return
	var force := clampf((stick.length()-0.20)/0.80,0,1)
	if force > 0:
		var old := pointer
		pointer = (pointer + stick.normalized()*force*force*1050*delta).clamp(Vector2.ONE,size-Vector2.ONE)
		var motion := InputEventMouseMotion.new()
		motion.device = PAD_MOUSE
		motion.position = pointer
		motion.global_position = pointer
		motion.relative = pointer-old
		motion.button_mask = mask
		get_viewport().push_input(motion,true)
		show()
		queue_redraw()
	delay -= delta
	if absf(scroll) > 0.45 and delay < 0:
		_wheel(scroll > 0)
		delay = 0.18/absf(scroll)


func _draw() -> void:
	draw_circle(pointer,10,Color("101c30"),false,5)
	draw_circle(pointer,10,Color("69efd0"),false,2)
	draw_circle(pointer,2.5,Color.WHITE)


func _type_name(target: LineEdit) -> void:
	field = target
	upper = true
	keyboard = ColorRect.new()
	keyboard.color = Color("070f1deb")
	get_parent().add_child(keyboard)
	get_parent().move_child(self,-1)
	keyboard.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var centre := CenterContainer.new()
	keyboard.add_child(centre)
	centre.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var keys := VBoxContainer.new()
	centre.add_child(keys)
	keys.add_theme_constant_override("separation",8)
	draft = LineEdit.new()
	draft.text = field.text
	draft.max_length = field.max_length
	draft.custom_minimum_size.y = 48
	keys.add_child(draft)
	var buttons := GridContainer.new()
	buttons.columns = 12
	keys.add_child(buttons)
	for character in "1234567890-.QWERTYUIOPĄĆASDFGHJKLĘŁŃZXCVBNMÓŚŹŻ&":
		var key := UI.action(buttons,character,53,45)
		key.pressed.connect(_add_letter.bind(key))
	var row := UI.row(keys)
	UI.action(row,"Aa",74,45).pressed.connect(_shift.bind(buttons))
	UI.action(row,"Spacja",130,45).pressed.connect(_space)
	UI.action(row,"⌫",75,45).pressed.connect(_erase)
	UI.action(row,"Wyczyść",115,45).pressed.connect(draft.clear)
	UI.action(row,"Anuluj",112,45).pressed.connect(_close_keyboard.bind(false))
	var done := UI.action(row,"OK",122,45)
	UI.button(done,UI.MINT,UI.DEEP)
	done.pressed.connect(_close_keyboard.bind(true))


func _shift(buttons: GridContainer) -> void:
	upper = not upper
	for button in buttons.get_children():
		button.text = button.text.to_upper() if upper else button.text.to_lower()


func _space() -> void:
	draft.text += " "


func _erase() -> void:
	draft.text = draft.text.left(-1)


func _add_letter(button: Button) -> void:
	draft.text += button.text
	if upper:
		_shift(button.get_parent())


func _close_keyboard(apply: bool) -> void:
	if apply and is_instance_valid(field):
		field.text = draft.text
	keyboard.queue_free()
	keyboard = null
	field = null
	draft = null
