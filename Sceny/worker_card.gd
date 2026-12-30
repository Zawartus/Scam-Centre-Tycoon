extends Control

signal task_requested(worker: WorkerData)
signal break_requested(worker: WorkerData)
signal auto_breaks_toggled(worker: WorkerData, enabled: bool)
signal assignment_requested(worker: WorkerData)
const FolderCover = preload("res://Sceny/Workers/folder_cover.gd")
const UI = preload("res://Skrypty/ui_style.gd")
const Portrait = preload("res://Skrypty/Workers/portrait.gd")
const FOLDER = preload("res://Assety/Workers/Teczka.png")
const BACK_FOLDER = preload("res://Assety/Workers/FIles.png")
const FOLDER_REGION := Rect2(130, 248, 712, 537)
const BLACK_BAR = preload("res://Assety/Bars/Czarnuch.png")
const BLUE_BAR = preload("res://Assety/Bars/Niebiski.png")
const GREEN_BAR = preload("res://Assety/Bars/Zielonuch.png")
const RED_BAR = preload("res://Assety/Bars/Czerwonuch.png")
const GRAY := Color("5e5543")

var worker_data: WorkerData
var is_candidate := true
var cover := FolderCover.new()
var auto_button: Button
var trait_badge: Label
var ability: Label
var contract: Button
var hiring_for := -1
@onready var portrait: TextureRect = $Portrait
@onready var name_worker: Label = $Name
@onready var needs: Label = $Needs
@onready var h_bar: ProgressBar = $H_bar
@onready var pressure_level: ProgressBar = $Pressure_level
@onready var persuasion_bar: ProgressBar = $Persuasion_bar
@onready var hire_button: Button = $HireButton
@onready var hire_text: Label = $HireText
@onready var fire_button: Button = $FireButton
@onready var rest_button: Button = $RestButton


func _draw() -> void:
	# Wszystkie warstwy korzystają z takiego samego wycinka oryginalnego płótna.
	for offset in [Vector2(88, -42), Vector2(44, -21)]:
		draw_texture_rect_region(BACK_FOLDER, Rect2(offset, FOLDER_REGION.size), FOLDER_REGION)
	draw_texture_rect_region(FOLDER, Rect2(Vector2.ZERO, FOLDER_REGION.size), FOLDER_REGION)
	if is_candidate:
		for x in range(348, 617, 8):
			draw_rect(Rect2(x, 490, 6, 4), Color("b9b49b"))


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	UI.font($File, 20, Color("4a412f"))
	UI.font(name_worker, 24, UI.INK)
	UI.font($Work_position, 20, UI.INK)
	UI.font($Description, 20, UI.INK)
	UI.font($Age, 20, UI.INK)
	UI.font($Specialty, 20, GRAY)
	UI.font($Level, 20, GRAY)
	UI.font(hire_text, 20, GRAY)
	UI.font(needs, 18, UI.INK)
	for title in [$H_level, $Pressure_leve, $Persuasion_level]:
		UI.font(title, 30, UI.INK)
	_style_meter(pressure_level, BLUE_BAR)
	_style_meter(persuasion_bar, GREEN_BAR)
	_style_meter(h_bar, RED_BAR)
	$Experience.add_theme_stylebox_override("background", UI.box(Color("dedbcc"), Color.TRANSPARENT, 0))
	$Experience.add_theme_stylebox_override("fill", UI.box(Color("a78a50"), Color.TRANSPARENT, 0))
	UI.button(hire_button, Color.TRANSPARENT, GRAY, 24)
	for state in ["normal", "disabled"]:
		hire_button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	hire_button.add_theme_stylebox_override("hover", UI.box(Color("e5ddc1")))
	hire_button.add_theme_stylebox_override("pressed", UI.box(Color("d6c6a0")))
	hire_button.add_theme_color_override("font_disabled_color", Color("8c846d"))
	UI.button(rest_button, UI.BLUE)
	UI.button(fire_button, Color("eedad0"), Color("923d36"))
	hire_button.pressed.connect(_on_hire_pressed)
	fire_button.pressed.connect(_on_fire_pressed)
	rest_button.pressed.connect(_on_rest_pressed)
	$Description.position.y = 403
	$Description.size.y = 72
	trait_badge = UI.label(self, "", 18, UI.INK)
	trait_badge.position = Vector2(36, 478)
	trait_badge.size = Vector2(225, 28)
	trait_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	trait_badge.mouse_filter = Control.MOUSE_FILTER_PASS
	auto_button = UI.action(self, "", 246, 36)
	auto_button.position = Vector2(104, -48)
	auto_button.pressed.connect(func():
		if worker_data and not is_candidate:
			auto_breaks_toggled.emit(worker_data, not worker_data.auto_breaks_enabled))
	ability = UI.label(self, "", 16, UI.INK)
	ability.position = Vector2(362, -46)
	ability.size = Vector2(426, 34)
	ability.mouse_filter = MOUSE_FILTER_PASS
	ability.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ability.add_theme_stylebox_override("normal", UI.box(UI.PAPER, GRAY, 4))
	contract = UI.action(self, "", 420, 34)
	contract.position = Vector2(36, 12)
	contract.pressed.connect(func():
		if not is_candidate and worker_data:
			task_requested.emit(worker_data))
	add_child(cover)
	visibility_changed.connect(_on_card_visibility_changed)
	WorkerManager.worker_stats_changed.connect(_update_employee_stats)


func _on_card_visibility_changed() -> void:
	if not worker_data or not is_visible_in_tree():
		cover.finish()
		return
	_update_actions()
	_update_employee_stats()
	cover.open_file(worker_data)


func _style_meter(bar: ProgressBar, texture: Texture2D) -> void:
	bar.texture_filter = TEXTURE_FILTER_NEAREST
	for state in ["background", "fill"]:
		var style := StyleBoxTexture.new()
		style.texture = texture if state == "fill" else BLACK_BAR
		style.set_content_margin_all(0)
		bar.add_theme_stylebox_override(state, style)
	UI.font(get_node(String(bar.name) + "Value"), 20, GRAY)


func setup(worker: WorkerData, candidate: bool) -> void:
	worker_data = worker
	is_candidate = candidate
	contract.disabled = candidate
	UI.button(contract, UI.PANEL, UI.TEXT, 16)
	contract.add_theme_stylebox_override("disabled", UI.box(UI.PAPER, GRAY, 4))
	contract.add_theme_color_override("font_disabled_color", UI.INK)
	queue_redraw()
	$File.text = ("KANDYDAT" if candidate else "PRACOWNIK") + "  /  %03d" % worker.employee_id
	name_worker.text = worker.employee_name
	var age_unit := "lata" if worker.age % 10 in [2,3,4] and worker.age % 100 not in [12,13,14] else "lat"
	$Age.text = "%d %s  /  %s" % [worker.age, age_unit, worker.origin]
	$Work_position.text = "Obsługa klienta" if worker.job == "Caller" else worker.job
	$Description.text = "„%s”" % worker.description
	$Specialty.text = WorkerData.SPECIALTIES[worker.specialty]
	var colors := [Color("f4d2ad"), Color("c2dcca"), Color("ccdcf3")]
	trait_badge.add_theme_stylebox_override("normal", UI.box(colors[worker.temperament], GRAY, 3, 1))
	trait_badge.text = WorkerData.TRAITS[worker.temperament]
	trait_badge.tooltip_text = WorkerData.TRAIT_HINTS[worker.temperament]
	ability.text = worker.character_text()
	ability.tooltip_text = "Cecha wpływa na pracę. Temperament pod zdjęciem wpływa na animacje."
	portrait.texture = Portrait.new().make(worker)
	needs.visible = not candidate
	hire_text.visible = candidate
	hire_button.visible = candidate
	fire_button.visible = not candidate
	rest_button.visible = not candidate
	auto_button.visible = not candidate
	fire_button.tooltip_text = "Zwolnij: " + worker.employee_name
	_update_stats()
	_update_actions()
	if is_visible_in_tree():
		cover.open_file(worker)


func _update_employee_stats() -> void:
	if not is_candidate and worker_data:
		_update_stats()


func _update_stats() -> void:
	var w := worker_data
	h_bar.value = w.hapiness
	pressure_level.value = w.praca_pod_presja
	persuasion_bar.value = w.sila_perswazji
	for bar in [h_bar, pressure_level, persuasion_bar]:
		get_node(String(bar.name) + "Value").text = str(int(bar.value))
	var progress := w.work_steps % WorkerData.STEPS_PER_LEVEL
	$Level.text = "Poz. %d     %d / %d XP" % [w.level(), progress, WorkerData.STEPS_PER_LEVEL]
	$Experience.max_value = WorkerData.STEPS_PER_LEVEL
	$Experience.value = progress
	if is_candidate:
		return
	rest_button.text = "Daj przerwę" if w.has_workplace() else "Wybierz biurko"
	rest_button.tooltip_text = "Odłącz od biurka i rozpocznij przerwę" if w.has_workplace() else "Wybierz wolne stanowisko na planie biura"
	var status := "Pracuje przy biurku %d" % w.workplace_id if w.has_workplace() else "Odpoczywa"
	var enabled := w.auto_breaks_enabled
	var caption := "Automatyczne przerwy  " + ("WŁ." if enabled else "WYŁ.")
	if auto_button.text != caption:
		auto_button.text = caption
		UI.button(auto_button, Color("30665d") if enabled else UI.TILE, UI.TEXT, 18)
	auto_button.tooltip_text = "Przerwa przy %d energii, powrót przy %d. Biurko pozostaje zajęte." % [
		WorkerData.BREAK_ENERGY, WorkerData.RESUME_ENERGY]
	if w.travelling:
		status = "W drodze do biurka %d" % w.workplace_id
	if w.on_auto_break or w.on_break:
		status = "Przerwa • biurko %d" % w.workplace_id
		if w.on_auto_break:
			auto_button.tooltip_text += "\nWyłącz, żeby od razu wrócić do pracy."
		rest_button.text = "Odłącz od biurka"
		rest_button.tooltip_text = "Kontynuuj przerwę bez automatycznego powrotu do biurka"
	if w.coffee_place > 1:
		status = "Kolejka do kawy • %d" % w.coffee_place
	elif w.coffee_place == 1:
		status = "Czas na kawę"
	if w.on_auto_break:
		status += "  /  Powrót przy %d" % WorkerData.RESUME_ENERGY
	elif w.is_tired():
		status += "  •  Niska energia"
	needs.add_theme_color_override("font_color", Color("9b402c") if w.is_tired() else UI.INK)
	var job: ScamDefinition = ScamManager.economy.cases.get(w.scam_id)
	var task := job.display_name if job else "Zwykła obsługa"
	contract.text = "$%d / dzień  •  %s   [C] →" % [w.salary, task]
	contract.tooltip_text = "Kliknij, aby wybrać zadanie dla tej osoby."
	if job:
		contract.tooltip_text += "\n%.1f s   •   Premia $%d" % [job.duration_seconds / w.work_speed(), job.completion_bonus]
	needs.tooltip_text = "%s\nZarobiono $%d   •   Ukończone %d   •   Wpadki %d" % [
		task, w.earned_total, w.completed, w.mistakes]
	needs.mouse_filter = MOUSE_FILTER_PASS
	needs.text = status + "\nEnergia  %d/100     Komfort  %d/100" % [roundi(w.energy), roundi(w.komfort)]


func _update_actions() -> void:
	if not is_node_ready() or not worker_data or not is_candidate:
		return
	hire_button.disabled = WorkerManager.free_workers == 0
	var growth: String = ["+2 do pracy pod presją", "+2 do siły perswazji", "+1 do obu umiejętności"][worker_data.specialty]
	hire_text.text = "Po awansie  " + growth
	if hire_button.disabled:
		hire_text.text += "\nBrak etatów. Postaw biurko."
	hire_button.text = "Zatrudnij do biurka %02d" % hiring_for if hiring_for > 0 else "Podpisz i zatrudnij"
	var xp: int = ScamManager.economy.office.hire_reward()
	contract.text = "Pensja  $%d / dzień" % worker_data.salary
	if xp > 0:
		contract.text += "   •   +%d XP biura" % xp
	hire_button.tooltip_text = "Rozwój biura   +%d XP" % xp


func _on_hire_pressed() -> void:
	if worker_data != null and is_candidate:
		WorkerManager.hire_worker(worker_data)


func _on_rest_pressed() -> void:
	if is_candidate or not worker_data or not WorkerManager.employees.has(worker_data):
		return
	if worker_data.has_workplace():
		break_requested.emit(worker_data)
	else:
		assignment_requested.emit(worker_data)


func _on_fire_pressed() -> void:
	if worker_data != null and not is_candidate:
		WorkerManager.fire_worker(worker_data)
