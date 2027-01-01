extends "res://Skrypty/Systems/police_window.gd"

const STATUS := ["Czysto", "Zauważony", "Obserwowany", "Śledztwo", "Krytyczny"]
var card: Panel
var file: Panel
var police


func present(risk: Node, colors: Array) -> void:
	layer = 38
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_node("/root/Days").hold(self)
	var shade := ColorRect.new()
	add_child(shade)
	shade.color = Color("030e29b5")
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	police = get_node("/root/Days").police
	card = _box(shade, Rect2(0, 0, 812, 504), UI.BLUE)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	_badge(card)
	_label(card, "Zainteresowanie policji", 84, 16, UI.TEXT, 40)
	var close := UI.action(card, "X", 44, 42)
	close.position = Vector2(748, 18)
	close.pressed.connect(queue_free)
	var level: int = risk.get_level(risk.wartosc)
	var tint: Color = colors[level]
	var main := _box(card, Rect2(20, 82, 772, 126), UI.PANEL)
	_label(main, STATUS[level].to_upper(), 20, 14, tint.lightened(0.25), 40)
	_right(main, _percent(risk.wartosc), 14, UI.TEXT, 40)
	var track := _box(main, Rect2(20, 72, 732, 22), UI.DEEP)
	_rect(track, Rect2(3, 3, roundf(726 * risk.get_ratio()), 16), tint)
	for threshold in risk.PROGI.slice(1):
		var x := 3 + roundi(726 * threshold / risk.MAKS)
		_rect(track, Rect2(x, 0, 3, 22), UI.DEEP)
		_label(main, "%d%%" % threshold, x + 3, 98, UI.SKY)
	var forecast := _box(card, Rect2(20, 220, 380, 72), UI.TILE)
	_label(forecast, "Prognoza na koniec dnia", 16, 9, UI.MUTED)
	var change: float = risk.get_projected_daily_change()
	_label(forecast, _percent(risk.wartosc + change) + ("   (%+.1f p.p.)" % change).replace(".", ","), 16, 39, UI.GOLD)
	var chance := _box(card, Rect2(412, 220, 380, 72), UI.TILE)
	_label(chance, "Ryzyko kontroli", 16, 9, UI.MUTED)
	var odds := "%d%% dziennie" % police.CHANCES[level]
	if police.checked:
		odds = "Po losowaniu"
	_label(chance, odds, 16, 39, UI.GOLD)
	var open_file := UI.action(chance, "Kartoteka", 152, 40)
	open_file.position = Vector2(214, 16)
	open_file.pressed.connect(_toggle_file)
	var history := _box(card, Rect2(20, 304, 380, 138), UI.PANEL)
	_label(history, "Ostatnie dni", 16, 12, UI.GOLD)
	if risk.historia.is_empty():
		_label(history, "Brak zakończonych dni", 16, 60, UI.MUTED)
	for i in mini(3, risk.historia.size()):
		var entry: Dictionary = risk.historia[-1 - i]
		_label(history, "Dzień %d" % entry.dzien, 16, 46 + i * 27, UI.TEXT)
		_right(history, _percent(entry.wartosc_koniec), 46 + i * 27, UI.MUTED)
	var effects := _box(card, Rect2(412, 304, 380, 138), UI.PANEL)
	_label(effects, "Aktywne efekty", 16, 12, UI.GOLD)
	var scroll := ScrollContainer.new()
	effects.add_child(scroll)
	scroll.position = Vector2(16, 44)
	scroll.size = Vector2(348, 84)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var rows := VBoxContainer.new()
	scroll.add_child(rows)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for group in [risk.modyfikatory, risk.mnozniki]:
		for id in group:
			var effect: Array = group[id]
			var row := UI.row(rows)
			var title := UI.label(row, str(id).capitalize(), 20, UI.TEXT)
			title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			title.mouse_filter = Control.MOUSE_FILTER_PASS
			title.tooltip_text = title.text
			var amount := ("x%s" if is_same(group, risk.mnozniki) else "%+.1f") % effect[0]
			var duration := "stały" if effect[1] == -1 else "%d dni" % effect[1]
			UI.label(row, amount.replace(".", ",") + "  " + duration, 20, UI.MUTED)
	if rows.get_child_count() == 0:
		UI.label(rows, "Brak aktywnych efektów", 20, UI.MUTED)
	var note := "Przy 100% podejrzeń przegrywasz." if risk.mozna_przegrac else "Gra swobodna bez zatrzymania."
	_label(card, note, 24, 458, UI.TEXT)
	_right(card, "Esc   Zamknij", 458, UI.MUTED)


func _toggle_file() -> void:
	if not file:
		_build_file()
	card.visible = not card.visible
	file.visible = not card.visible


func _build_file() -> void:
	file = _box(card.get_parent(), Rect2(0, 0, 812, 504), UI.BLUE)
	file.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	_badge(file)
	_label(file, "Kartoteka policyjna", 84, 16, UI.TEXT, 40)
	var back := UI.action(file, "Wróć", 104, 42)
	back.position = Vector2(688, 18)
	back.pressed.connect(_toggle_file)
	var stats := _box(file, Rect2(20, 82, 772, 106), UI.PANEL)
	var first := "Dzień %d" % police.first_day if police.first_day else "Brak"
	var passed: int = police.records.filter(func(entry): return entry.passed).size()
	_label(stats, "Pierwsze zainteresowanie", 16, 12, UI.MUTED)
	_right(stats, first, 12, UI.TEXT)
	_label(stats, "Najwyższe podejrzenia", 16, 42, UI.MUTED)
	_right(stats, _percent(police.peak), 42, UI.GOLD)
	_label(stats, "Kontrole: %d" % police.records.size(), 16, 72, UI.TEXT)
	_right(stats, "Bez zastrzeżeń: %d    Uchybienia: %d" % [passed, police.records.size() - passed], 72, UI.TEXT)
	var mail = get_node("/root/Days").mail
	var cases: Array = mail.cases(police)
	var ongoing := cases.filter(func(item): return item.status == "W toku").size()
	var warnings := 0
	for id in mail.messages:
		if id.begins_with("notice"):
			warnings += 1
	_label(file, "Aktywne sprawy: %d" % ongoing, 24, 202, UI.GOLD)
	_right(file, "Ostrzeżenia: %d" % warnings, 202, UI.GOLD)
	var scroll := ScrollContainer.new()
	file.add_child(scroll)
	scroll.position = Vector2(20, 236)
	scroll.size = Vector2(772, 218)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	cases.reverse()
	for item in cases:
		var line := _box(rows, Rect2(), UI.PANEL)
		line.custom_minimum_size.y = 48
		_label(line, "%02d/%d   %s" % [item.kind + 1, item.review - 2, item.title], 14, 12, UI.TEXT)
		_right(line, "Dzień %d · %s" % [item.review, item.status], 12, UI.GOLD if item.status == "W toku" else UI.MUTED)
	UI.label(rows, "Historia kontroli", 20, UI.GOLD)
	if police.records.is_empty():
		UI.label(rows, "Nie przeprowadzono jeszcze żadnej kontroli.", 20, UI.TEXT)
	for i in range(police.records.size() - 1, -1, -1):
		var entry: Dictionary = police.records[i]
		var row := _box(rows, Rect2(), UI.TILE)
		row.custom_minimum_size.y = 78
		var scenario: Array = police.SCENES[int(entry.get("kind", 0))]
		_label(row, scenario[0] + " · " + scenario[1 + int(entry.get("variant", 0))] if entry.has("kind") else "Kontrola policji", 14, 43, UI.MUTED)
		_label(row, "Dzień %d" % entry.day, 14, 12, UI.MUTED)
		_label(row, police.OPTIONS[int(entry.choice)][0], 150, 12, UI.TEXT)
		_label(row, "Bez zastrzeżeń" if entry.passed else "Uchybienia", 402, 12, Color("75ff8e") if entry.passed else UI.GOLD)
		_label(row, ("%+.1f p.p." % entry.change).replace(".", ","), 624, 12, UI.TEXT)
	_label(file, "Spadek podejrzeń nie usuwa wpisów.", 24, 464, UI.MUTED)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if file and file.visible:
			_toggle_file()
		else:
			queue_free()
