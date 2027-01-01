extends Panel

const UI = preload("res://Skrypty/ui_style.gd")
const COLORS := [Color("75ff8e"), UI.GOLD, Color("ffac56"), Color("ff8989"), Color("c0000c")]
@onready var days = get_node("/root/Days")
@onready var risk = get_node("/root/Suspicion")
var day_label: Label
var clock: Label
var percent: Label
var bar := ProgressBar.new()
var last_second := -1
const PULSE_SECONDS := 2.4
var critical_track: StyleBoxFlat
var pulse_time := 0.0


func _ready() -> void:
	var toolbar = get_parent()
	var xp := preload("res://Skrypty/Systems/level_hud.gd").new()
	xp.name = "LevelHUD"
	toolbar.stats.add_child(xp)
	set_anchors_preset(PRESET_CENTER_TOP)
	offset_left = -282
	offset_right = 282
	offset_top = 6
	offset_bottom = 64
	UI.panel(self)
	toolbar.stats.visibility_changed.connect(_sync_visibility)
	toolbar.notice.visibility_changed.connect(_sync_visibility)
	_sync_visibility()
	day_label = UI.label(self, "", 20, UI.TEXT)
	day_label.position = Vector2(53, 6)
	clock = UI.label(self, "", 20, UI.GOLD)
	clock.position = Vector2(53, 29)
	clock.tooltip_text = "Czas do końca dnia"
	clock.mouse_filter = MOUSE_FILTER_STOP
	UI.label(self, "Podejrzenia", 20).position = Vector2(144, 6)
	percent = UI.label(self, "", 20, UI.TEXT)
	percent.position = Vector2(292, 6)
	percent.size.x = 76
	percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(bar)
	bar.position = Vector2(144, 33)
	bar.show_percentage = false
	bar.step = 0.01
	bar.max_value = risk.MAKS
	bar.size = Vector2(224, 16)
	for threshold in risk.PROGI.slice(1):
		var mark := ColorRect.new()
		mark.color = UI.DEEP
		mark.position.x = roundf(bar.size.x * threshold / risk.MAKS)
		mark.size = Vector2(2, bar.size.y)
		mark.mouse_filter = MOUSE_FILTER_IGNORE
		bar.add_child(mark)
	var details := Button.new()
	details.name = "PoliceDetails"
	details.position = Vector2(138, 3)
	details.size = Vector2(236, 52)
	details.flat = true
	details.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	details.tooltip_text = "Kliknij, aby zobaczyć zainteresowanie policji"
	details.add_theme_stylebox_override("hover", UI.box(Color.TRANSPARENT, UI.SKY))
	details.pressed.connect(_open_police)
	add_child(details)
	var finish := Button.new()
	finish.name = "EndDay"
	finish.text = "Zakończ dzień"
	finish.position = Vector2(386, 8)
	finish.size = Vector2(170, 42)
	UI.button(finish, UI.GOLD, UI.DEEP)
	add_child(finish)
	var inbox := preload("res://Skrypty/Systems/Mail/mail_inbox.gd").new()
	inbox.name = "Inbox"
	toolbar.add_child(inbox)
	finish.pressed.connect(inbox.request_end)
	days.day_started.connect(_new_day)
	days.day_ended.connect(_show_summary)
	days.police.inspection.connect(_open_inspection)
	days.events.opened.connect(_events)
	var journal := UI.action(self, "Wydarzenia", 160, 40)
	journal.position = Vector2(-352, 150)
	journal.pressed.connect(_events.bind(true))
	risk.value_changed.connect(_update_risk)
	risk.maxed_out.connect(_caught)
	_new_day(days.dzien)
	_update_risk(risk.wartosc, 0, "")
	if risk.zlapany:
		_caught()
	elif days.police.active:
		_open_inspection()
	elif days.events.active:
		_events()


func _events(journal := false) -> void:
	if journal and get_tree().paused:
		return
	var window := preload("res://Skrypty/Systems/event_window.gd").new()
	add_child(window)
	window.present(days, journal)


func _open_inspection() -> void:
	var window := preload("res://Skrypty/Systems/inspection.gd").new()
	add_child(window)
	window.start(days, risk)


func _caught() -> void:
	var previous := get_node_or_null("Arrest")
	if previous and not previous.is_queued_for_deletion():
		return
	var window := preload("res://Skrypty/Systems/police_window.gd").new()
	window.name = "Arrest"
	add_child(window)
	window.show_arrest()


func _open_police() -> void:
	if get_tree().paused:
		return
	var panel := preload("res://Skrypty/Systems/police_panel.gd").new()
	add_child(panel)
	panel.present(risk, COLORS)


func _show_summary(number: int) -> void:
	if risk.zlapany and risk.mozna_przegrac:
		return
	if risk.historia.is_empty() or risk.historia.back().dzien != number:
		return
	var report := preload("res://Skrypty/Systems/day_summary.gd").new()
	report.name = "DaySummary"
	add_child(report)
	report.tree_exited.connect(_sync_visibility, CONNECT_ONE_SHOT)
	hide()
	var data: Dictionary = risk.historia.back()
	report.present(data, risk.get_level_name(data.poziom), COLORS[data.poziom])


func _sync_visibility() -> void:
	var toolbar = get_parent()
	visible = not has_node("DaySummary") and toolbar.stats.visible and not toolbar.notice.visible


func _new_day(number: int) -> void:
	day_label.text = "Dzień %d" % number
	_update_clock()


func _process(delta: float) -> void:
	_update_clock()
	if critical_track and is_visible_in_tree():
		pulse_time = fmod(pulse_time + delta, PULSE_SECONDS)
		critical_track.shadow_color.a = 0.8 - 0.2 * cos(TAU * pulse_time / PULSE_SECONDS)


func _update_clock() -> void:
	var seconds := maxi(0, ceili(days.dlugosc_dnia - days.czas))
	if seconds != last_second:
		last_second = seconds
		clock.text = "%02d:%02d" % [floori(seconds / 60.0), seconds % 60]


func _update_risk(value, _change, _source) -> void:
	var level: int = risk.get_level(value)
	var tint: Color = COLORS[level]
	percent.text = ("%.1f%%" % value).replace(".", ",")
	var critical := level == COLORS.size() - 1
	percent.add_theme_color_override("font_color", UI.TEXT if critical else tint)
	var track := UI.box(UI.EDGE, UI.DEEP, 3)
	critical_track = track if critical else null
	if critical:
		track.shadow_color = Color("ff1010")
		track.shadow_size = 8
	else:
		pulse_time = 0.0
	bar.add_theme_stylebox_override("background", track)
	bar.value = value
	bar.add_theme_stylebox_override("fill", UI.box(tint, Color.TRANSPARENT, 2))
	bar.tooltip_text = "Globalne podejrzenia: %s" % risk.get_level_name(level)


func _draw() -> void:
	# Zegar z kwadratowych pikseli, jak ikony paska biura.
	draw_rect(Rect2(130, 9, 2, 40), UI.EDGE)
	for inset in [0, 3]:
		var color := UI.DEEP if inset == 0 else UI.PAPER
		for i in 3:
			var x := [8, 3, 0][i] as int
			var y := 8 - x
			draw_rect(Rect2(12 + x + inset, 12 + y + inset, 34 - 2 * (x + inset), 34 - 2 * (y + inset)), color)
	draw_rect(Rect2(27, 19, 4, 12), UI.DEEP)
	draw_rect(Rect2(29, 27, 9, 4), UI.DEEP)
	draw_rect(Rect2(27, 27, 4, 4), Color("e58332"))
