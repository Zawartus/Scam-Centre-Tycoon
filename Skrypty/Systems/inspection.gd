extends "res://Skrypty/Systems/police_window.gd"

var days
var risk
var police
var card: Panel
var clock: Label
var fill: ColorRect
var decided := false
var resume_day := false


func start(day_system: Node, meter: Node) -> void:
	days = day_system
	risk = meter
	police = days.police
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_node("/root/Days").hold(self)
	var shade := ColorRect.new()
	add_child(shade)
	shade.color = Color("030e29c5")
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card = _box(shade, Rect2(0, 0, 744, 530), UI.BLUE)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	_badge(card)
	var scene: Array = police.SCENES[police.kind]
	_label(card, scene[0], 84, 16, UI.TEXT, 40)
	_right(card, "Dzień %d" % days.dzien, 30, UI.MUTED)
	_label(card, scene[1 + police.variant_index], 24, 78, UI.TEXT)
	var reason := "Zapowiedziana" if police.case_id != "" else "Niezapowiedziana"
	_label(card, "%s   •   Poprzednie uchybienia: %d" % [reason, police.faults()], 24, 108, UI.MUTED)
	var timer := _box(card, Rect2(20, 148, 704, 98), UI.PANEL)
	_label(timer, "Czas na decyzję", 16, 16, UI.TEXT)
	clock = _right(timer, "", 8, UI.GOLD, 40)
	var track := _box(timer, Rect2(16, 62, 672, 18), UI.DEEP)
	fill = ColorRect.new()
	track.add_child(fill)
	fill.position = Vector2(3, 3)
	fill.size = Vector2(666, 12)
	for i in 3:
		var opt: Array = police.OPTIONS[i]
		var button := UI.action(card, "", 704, 62)
		button.position = Vector2(20, 260 + 72 * i)
		button.size = button.custom_minimum_size
		button.pressed.connect(_decide.bind(i))
		_label(button, opt[0], 16, 19, UI.TEXT)
		var details: String = ["Mały wzrost podejrzeń", "Umiarkowane ryzyko", "Wysokie ryzyko"][i]
		_right(button, details, 19, UI.GOLD)
	_label(card, "Brak odpowiedzi zwiększy podejrzenia.", 24, 486, UI.MUTED)
	_right(card, "Podejrzenia: " + _percent(risk.wartosc), 486, UI.TEXT)
	_process(0.0)


func _notification(what: int) -> void:
	if not police or decided:
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		police.suspend_clock(true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		police.suspend_clock(false)


func _process(_delta: float) -> void:
	if decided or not police:
		return
	var left: float = police.remaining()
	clock.text = "00:%02d" % ceili(left)
	fill.size.x = 666 * left / police.SECONDS
	fill.color = Color("ff8989") if left <= 5 else UI.GOLD
	if left <= 0:
		_decide(3)


func _decide(choice: int) -> void:
	if decided or police.suspended_at >= 0:
		return
	decided = true
	var entry: Dictionary = police.decide(choice, risk)
	if entry.is_empty():
		queue_free()
		return
	if risk.zlapany and risk.mozna_przegrac:
		return
	for node in card.get_children():
		node.queue_free()
	card.size.y = 464
	card.position.y += 33
	_badge(card)
	_label(card, "Protokół kontroli", 84, 16, UI.TEXT, 40)
	var result := _box(card, Rect2(20, 82, 704, 246), UI.PANEL)
	var title := "Bez zastrzeżeń" if entry.passed else "Wykryto uchybienia"
	_label(result, title, 20, 18, Color("75ff8e") if entry.passed else UI.GOLD, 40)
	_label(result, "Decyzja", 20, 90, UI.MUTED)
	_right(result, police.OPTIONS[entry.choice][0], 90, UI.TEXT)
	_label(result, "Zmiana podejrzeń", 20, 141, UI.MUTED)
	_right(result, ("%+.1f p.p." % entry.change).replace(".", ","), 141, UI.GOLD)
	_label(result, "Aktualne podejrzenia", 20, 192, UI.MUTED)
	_right(result, _percent(risk.wartosc), 192, UI.TEXT)
	_label(card, "Wpis dodano do kartoteki policyjnej.", 24, 346, UI.TEXT)
	resume_day = police.finish_after and not risk.zlapany
	var next := UI.action(card, "Zakończ dzień" if resume_day else "Wróć do biura", 704, 54)
	UI.button(next, UI.GOLD, UI.DEEP)
	next.position = Vector2(20, 390)
	next.pressed.connect(_continue, CONNECT_ONE_SHOT)


func _continue() -> void:
	if resume_day:
		tree_exited.connect(days.end_day, CONNECT_ONE_SHOT)
	queue_free()
