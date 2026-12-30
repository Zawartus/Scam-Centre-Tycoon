extends Control

signal break_requested(worker: WorkerData)
const UI = preload("res://Skrypty/ui_style.gd")
const Portrait = preload("res://Skrypty/Workers/portrait.gd")
const FOLDER = preload("res://Assety/Workers/Teczka.png")
const GRAY := Color("55595e")

var character_label: Label
var worker_data: WorkerData
var is_candidate := true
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
	# Region samej teczki, bez przezroczystych marginesów pliku źródłowego.
	draw_texture_rect_region(FOLDER, Rect2(0,0,640,404), Rect2(130,248,712,537))
	draw_rect(Rect2(218,74,1,290), Color("d3cbb6"))
	draw_rect(Rect2(235,163,365,1), Color("d3cbb6"))
	draw_rect(Rect2(235,260,365,1), Color("d3cbb6"))
	draw_rect(Rect2(44,84,154,154), Color("d6cfba"))
	draw_rect(Rect2(44,83,152,152), Color.WHITE)
	draw_rect(Rect2(44,83,152,152), Color("c9c4ae"), false, 1)
	draw_rect(Rect2(91,74,57,15), Color("dfcf98cf"))


func _ready() -> void:
	character_label = UI.label(self, "", 13, Color("824621"), true)
	character_label.position = Vector2(231, 42)
	character_label.size = Vector2(370, 25)
	character_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	character_label.add_theme_stylebox_override("normal", UI.box(Color("f3dfaf"), Color.TRANSPARENT, 4))
	UI.font($File, 13, Color("4a412f"), true)
	UI.font(name_worker, 25, UI.INK, true)
	UI.font($Work_position, 15, Color("21675f"), true)
	UI.font($Description, 14, GRAY)
	UI.font($Age, 14, GRAY)
	UI.font($Specialty, 15, Color("21675f"), true)
	UI.font($Level, 13, GRAY, true)
	UI.font(hire_text, 14, GRAY)
	UI.font(needs, 14, UI.INK, true)
	$H_level.text = "Morale"
	$H_level.tooltip_text = "Wpadki obniżają morale. Przerwa pomaga je odzyskać."
	for title in [$H_level, $Pressure_leve, $Persuasion_level]:
		UI.font(title, 14, UI.INK, true)
	_style_meter(h_bar, Color("dc715c"))
	_style_meter(pressure_level, Color("38997a"))
	_style_meter(persuasion_bar, Color("498cc1"))
	_style_meter($Experience, Color("b58034"))
	UI.button(hire_button, Color("206b5b"))
	UI.button(rest_button, Color("23665f"))
	UI.button(fire_button, Color("eedad0"), Color("923d36"))
	rest_button.tooltip_text = "Przerwa zachowuje biurko i postęp rozmowy. Ty decydujesz o powrocie."
	hire_button.pressed.connect(_on_hire_pressed)
	fire_button.pressed.connect(_on_fire_pressed)
	rest_button.pressed.connect(_on_rest_pressed)
	visibility_changed.connect(_update_actions)
	WorkerManager.worker_stats_changed.connect(_update_employee_stats)


func _style_meter(bar: ProgressBar, color: Color) -> void:
	bar.add_theme_stylebox_override("background", UI.box(Color("dedbcc"), Color.TRANSPARENT, 3))
	bar.add_theme_stylebox_override("fill", UI.box(color, Color.TRANSPARENT, 3))
	if bar != $Experience:
		UI.font(get_node(String(bar.name) + "Value"), 15, UI.INK, true)


func setup(worker: WorkerData, candidate: bool) -> void:
	worker_data = worker
	is_candidate = candidate
	$File.text = tr("KANDYDAT" if candidate else "PRACOWNIK") + "    /    %03d" % worker.employee_id
	name_worker.text = worker.employee_name
	character_label.text = worker.character_text()
	$Age.text = tr("%d • %s • Ryzyko %d%%") % [worker.age,worker.origin,worker.report_bias]
	$Age.tooltip_text = "Gdy morale spada poniżej 40, rośnie ryzyko zgłoszenia na koniec dnia."
	$Work_position.text = tr("Obsługa klienta" if worker.job == "Caller" else worker.job)
	$Work_position.text += tr("    •    %d zł / dzień") % worker.salary
	$Description.text = "„%s”" % tr(worker.description)
	$Specialty.text = WorkerData.SPECIALTIES[worker.specialty]
	portrait.texture = Portrait.new().make(worker)
	needs.visible = not candidate
	hire_text.visible = candidate
	hire_button.visible = candidate
	fire_button.visible = not candidate
	rest_button.visible = not candidate
	fire_button.tooltip_text = "Zwolnij: " + worker.employee_name
	_update_stats()
	_update_actions()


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
	var progress := floori(w.work_seconds) % WorkerData.SECONDS_PER_LEVEL
	$Level.text = tr("Poz. %d     %d / %d s") % [w.level(), progress, WorkerData.SECONDS_PER_LEVEL]
	$Experience.max_value = WorkerData.SECONDS_PER_LEVEL
	$Experience.value = progress
	if is_candidate:
		return
	$Age.text = tr("%d • %s • Ryzyko %d%%") % [w.age,w.origin,w.report_chance()]
	var scenario: ScamDefinition = ScamManager.economy.cases.get(w.scam_id)
	$Description.text = "%s  •  %.1f s  •  +%d zł   [C]" % [tr(scenario.display_name), scenario.duration_seconds / w.work_speed(), scenario.completion_bonus] if scenario else "Bez scamu    •    Przypisz w zakładce Scamy [C]"
	rest_button.text = "Zakończ przerwę" if w.on_break else "Daj przerwę"
	var status := tr("Pracuje przy biurku %d") % w.workplace_id
	if w.on_break:
		status = tr("Na przerwie")
		if w.has_workplace():
			status += tr("    •    Biurko %d zarezerwowane") % w.workplace_id
	elif not w.has_workplace():
		status = tr("Czeka na przydział biurka")
	elif w.walk_left > 0.0:
		status = tr("W drodze do biurka %d") % w.workplace_id
	elif w.energy < 30:
		status += tr("    •    Niska energia")
	needs.text = status + tr("\nEnergia %d   Komfort %d   Głód %d   Pragnienie %d   WC %d") % [w.energy,w.komfort,w.hunger,w.thirst,w.bladder]


func _update_actions() -> void:
	if not is_node_ready() or not worker_data or not is_candidate:
		return
	hire_button.disabled = WorkerManager.free_workers == 0
	var growth: String = ["+2 do pracy pod presją", "+2 do siły perswazji", "+1 do obu umiejętności"][worker_data.specialty]
	hire_text.text = tr("Awans: ") + tr(growth)
	if hire_button.disabled:
		hire_text.text += tr("\nBrak wolnych stanowisk. Postaw biurko.")
	hire_button.text = tr("Zatrudnij")
	var xp: int = ScamManager.economy.office.hire_reward()
	if not hire_button.disabled and xp > 0:
		hire_button.text += tr("    •    +%d XP biura") % xp


func _on_hire_pressed() -> void:
	if worker_data != null and is_candidate:
		WorkerManager.hire_worker(worker_data)


func _on_rest_pressed() -> void:
	if not is_candidate and worker_data != null:
		break_requested.emit(worker_data)


func _on_fire_pressed() -> void:
	if worker_data != null and not is_candidate:
		WorkerManager.fire_worker(worker_data)
