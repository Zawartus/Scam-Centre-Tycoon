extends Control

const UI = preload("res://Skrypty/ui_style.gd")
const Portrait = preload("res://Skrypty/Workers/portrait.gd")
const Conditions = preload("res://Skrypty/office_conditions.gd")
var game
var hire: Button
var status: Label
var summary: Label
var wait := 0.0


func _label(caption: String, x: int, y: int, px: int, ink: Color, bold := false) -> Label:
	var item := UI.label(self, caption, px, ink, bold)
	item.position = Vector2(x, y)
	return item


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UI.PANEL)


func setup(scene) -> void:
	game = scene
	name = "Sprzątanie"
	var person := Conditions.profile()
	var card := Panel.new()
	add_child(card)
	card.size = Vector2(280, 364)
	card.add_theme_stylebox_override("panel", UI.box(UI.DEEP, UI.TILE, 8))
	var face := TextureRect.new()
	add_child(face)
	face.texture = Portrait.new().make(person)
	face.texture_filter = TEXTURE_FILTER_NEAREST
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.position = Vector2(80, 24)
	face.size = Vector2(120, 120)
	var title := _label(person.employee_name, 0, 157, 21, UI.TEXT, true)
	var pay := _label("Sprzątaczka    •    $%d / dzień" % WorkerManager.CLEANER_PAY, 0, 199, 15, UI.GOLD)
	var slot := _label("Nie zajmuje biurka", 0, 230, 14, UI.MUTED)
	for line in [title, pay, slot]:
		line.size.x = 280
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hire = UI.action(self, "", 232, 44)
	hire.position = Vector2(24, 292)
	hire.pressed.connect(_toggle)
	_label("Porządek w biurze", 312, 14, 22, UI.TEXT, true)
	status = _label("", 312, 63, 17, UI.MINT, true)
	summary = _label("", 312, 100, 15, UI.MUTED)
	_label("01     Kiedy zaczyna sprzątanie?", 312, 161, 15, UI.GOLD, true)
	_label("Od %d%% brudu. Irena wybiera najbrudniejsze biurko i czyści je do zera." % int(Conditions.CLEAN_AT), 312, 192, 15, UI.TEXT)
	_label("02     Jak brud wpływa na komfort?", 312, 243, 15, UI.GOLD, true)
	_label("Każde 5% brudu zabiera 1 punkt komfortu. Praca trwa podczas sprzątania.", 312, 274, 15, UI.TEXT)
	_label("Jednorazowo za $%d    •    Kliknij biurko i wybierz Warunki." % Conditions.CLEAN_PRICE, 312, 327, 14, UI.MUTED)
	visibility_changed.connect(_refresh)
	_refresh()


func _toggle() -> void:
	if not game.book.blocked():
		WorkerManager.set_cleaner(not WorkerManager.cleaner_hired)
		game.sfx.play(&"stamp" if WorkerManager.cleaner_hired else &"paper")
		_refresh()


func _process(delta: float) -> void:
	if is_visible_in_tree():
		wait -= delta
		if wait <= 0.0:
			_refresh()


func _refresh() -> void:
	wait = 0.25
	var hired: bool = WorkerManager.cleaner_hired
	var caption := "Zwolnij" if hired else "Zatrudnij"
	if hire.text != caption:
		hire.text = caption
		UI.button(hire, UI.TILE if hired else UI.MINT, UI.TEXT if hired else UI.DEEP)
	var service = game.conditions
	if not hired:
		status.text = "Sprzątaczka do wynajęcia"
	elif is_instance_valid(service.target):
		var action := "Sprząta" if service.cleaner.sweeping else "W drodze"
		status.text = "%s    •    Biurko %02d" % [action, service.target.workplace_id]
	else:
		status.text = "Na dyżurze    •    Czeka na zadanie"
	var count := 0
	var worst := 0.0
	for desk in game.placed_furniture:
		if game._is_workplace(desk):
			worst = maxf(worst, desk.dirt)
			if desk.dirt >= Conditions.CLEAN_AT:
				count += 1
	summary.text = "Biurka od %d%% brudu    %d      /      Najwięcej brudu    %d%%" % [int(Conditions.CLEAN_AT), count, floori(worst)]
