extends SceneTree
# godot --headless --script res://tests/equipment_and_assignment.gd
# Zdarzenia myszy i klawiatury w głównej scenie. Zapis wyłącznie w pliku testu.

const Bubble = preload("res://Skrypty/Workers/need_bubble.gd")
const ART = preload("res://Assety/Workers/worker_art.tres")
var game
var manager
var catalog
var ui
var picker
var test_path: String
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)


func _finish() -> void:
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(test_path + suffix):
			DirAccess.remove_absolute(test_path + suffix)
	print("equipment_and_assignment: %d / %d OK" % [checks - failures, checks])
	quit(1 if failures else 0)


func _timeout() -> void:
	_check(false, "Przekroczony czas testu wyposażenia")
	_finish()


func _frames(count := 2) -> void:
	for i in count:
		await process_frame


func _push(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await _frames()


func _key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		await _push(event)


func _click(point: Vector2, which := MOUSE_BUTTON_LEFT) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	await _push(motion)
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = which
		event.position = point
		event.global_position = point
		event.pressed = down
		await _push(event)


func _hit(control: Control) -> void:
	await _click(control.get_global_transform_with_canvas() * (control.size / 2))


func _cell(index: int) -> void:
	await _hit(game.grid.get_child(index))


func _run() -> void:
	root.size = root.content_scale_size
	var folder := OS.get_environment("TEMP")
	if folder.is_empty():
		folder = ProjectSettings.globalize_path("user://")
	test_path = folder.path_join("sct_equipment_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()])
	create_timer(20.0).timeout.connect(_timeout)
	manager = root.get_node("WorkerManager")
	catalog = root.get_node("CatalogManager")
	change_scene_to_file("res://Sceny/Test.tscn")
	await scene_changed
	game = current_scene
	game.set_process(false)
	for candidate in manager.candidates:
		candidate.personality = WorkerData.Personality.FOCUS
	# Układ do testowania przejść i wyposażenia jest większy niż biuro startowe.
	game.book.add_bonus(25000)
	game.storage.path = test_path
	ui = game.workers
	picker = game.picker
	await _frames(5)
	_test_needs()
	await _toolbar_and_folder()
	await _equipment()
	await _assignment()
	await _restore()
	await _save_buttons()
	await _adjacent_desks()
	_finish()


func _has_polish_letters(font: FontFile) -> bool:
	# Własna mapa bitowa nie ma tablicy znaków TTF. Porównujemy wycinki atlasu.
	var size := Vector2i(font.fixed_size, 0)
	var atlas := font.get_texture_image(0, size, 0)
	var letters := "ĄĆĘŁŃÓŚŹŻąćęłńóśźż"
	var plain := "ACELNOSZZacelnoszz"
	for i in letters.length():
		var rect := Rect2i(font.get_glyph_uv_rect(0, size, letters.unicode_at(i)))
		var base := Rect2i(font.get_glyph_uv_rect(0, size, plain.unicode_at(i)))
		if not rect.has_area() or not base.has_area():
			return false
		var glyph := atlas.get_region(rect)
		if not glyph.get_used_rect().has_area() or glyph.get_data() == atlas.get_region(base).get_data():
			return false
	return true


func _test_needs() -> void:
	var bubble := Bubble.new()
	game.add_child(bubble)
	var worker := WorkerData.new()
	worker.employee_id = 1
	worker.workplace_id = 1
	worker.komfort = 50
	bubble.sync(worker)
	_check(not bubble.visible, "Zwykłe stanowisko zaczyna bez dymka")
	worker.work_steps = 5
	bubble.sync(worker)
	_check(bubble.kind == Bubble.Kind.COMFORT, "Okresowa wskazówka o komforcie")
	bubble.advance(2.5, false)
	bubble.sync(worker)
	_check(not bubble.visible, "Brak ponownej podpowiedzi w tym samym kroku")
	worker.komfort = 70
	bubble.sync(worker)
	_check(bubble.kind == Bubble.Kind.HEART, "Serce przy osiągnięciu 70 komfortu")
	bubble.advance(2.5, false)
	_check(not bubble.visible, "Serce znika po chwili")
	worker.komfort = 49
	bubble.sync(worker)
	bubble.advance(3.0, false)
	_check(bubble.visible and bubble.kind == Bubble.Kind.COMFORT, "Niski komfort utrzymuje ostrzeżenie")
	worker.hapiness = 39
	bubble.sync(worker)
	_check(bubble.kind == Bubble.Kind.MOOD, "Smutna buźka ma pierwszeństwo przed rośliną")
	worker.energy = 29
	bubble.sync(worker)
	bubble.advance(3.0, true)
	_check(bubble.visible and bubble.kind == Bubble.Kind.ENERGY and bubble.position.x > 0, "Zmęczenie ma pierwszeństwo i odbija się z biurkiem")
	_check(is_equal_approx(worker.energy, 29) and worker.work_steps == 5 and worker.hapiness == 39, "Animacja nie zmienia statystyk")
	worker.energy = 30
	worker.hapiness = 40
	worker.komfort = 50
	bubble.sync(worker)
	_check(not bubble.visible, "Ostrzeżenia znikają na granicach progów")
	worker.workplace_id = -1
	worker.energy = 5
	bubble.sync(worker)
	_check(not bubble.visible, "Na przerwie nie ma dymku")
	bubble.free()


func _test_art() -> void:
	var regions := []
	var draft = ART.duplicate(true)
	draft.portraits.resize(16)
	draft.poses.resize(4)
	draft.portraits.fill(null)
	for i in 16:
		var texture: AtlasTexture = draft.face(i)
		var fits := Rect2(Vector2.ZERO, ART.sheet.get_size()).encloses(texture.region)
		var overlaps := regions.any(func(other): return other.intersects(texture.region))
		_check(fits and not overlaps, "Oddzielne pole portretu %d" % i)
		regions.append(texture.region)
	var custom := preload("res://Assety/Workers/Gosc.png")
	draft.portraits[2] = custom
	draft.poses[1] = custom
	_check(draft.face(2) == custom and draft.face(3) != custom, "Podmiana portretu w zasobie")
	_check(draft.pose(1) == custom, "Podmiana klatki w zasobie")
	var list: VBoxContainer = ui.candidate_list
	var roster: VBoxContainer = list.get_node("../Scroll/Roster")
	var one = list.get_child(1)
	var two = list.get_child(2)
	_check(one.worker_data.portrait_slot != two.worker_data.portrait_slot, "Różne zdjęcia kandydatów")
	_check(roster.get_child(1).icon == one.portrait.texture, "Lista i karta pokazują to samo zdjęcie")
	await _hit(roster.get_child(1))
	_check(one.cover.visible and one.cover.caption == one.worker_data.employee_name, "Otwieranie właściwej teczki")
	await _hit(roster.get_child(2))
	_check(not one.cover.visible and two.cover.visible, "Zmiana osoby przerywa poprzednią animację")
	await create_timer(0.52).timeout
	_check(not two.cover.visible and not two.cover.is_processing(), "Otwarta teczka nie przelicza animacji")
	await _hit(roster.get_child(0))


func _toolbar_and_folder() -> void:
	var bar = game.toolbar
	await _hit(bar.gear)
	_check(bar.controls.visible, "Zębatka otwiera ściągę ze sterowania")
	bar.controls.hide()
	await _frames()
	game.camera.pan = Vector2(45, 80)
	await _hit(bar.dock.get_node("Reset"))
	_check(game.camera.pan == Vector2.ZERO, "Wyśrodkowanie kamery ikoną")
	await _hit(bar.links[1])
	_check(game.catalog.visible and not bar.dock.get_global_rect().intersects(
		game.catalog.get_node("PanelContainer").get_global_rect()), "Pasek i otwarty katalog")
	await _hit(bar.links[0])
	_check(not game.catalog.visible and not ui.visible, "Powrót do biura z paska")
	await _hit(bar.links[2])
	_check(ui.visible and not bar.dock.visible and not bar.stats.visible, "Teczki otwarte z paska")
	var card = ui.candidate_list.get_child(0)
	var first: WorkerData = manager.candidates[0]
	_check(first.employee_name == "Henryk" and first.age == 91, "Pierwszy kandydat w nowym biurze")
	_check(card.portrait.texture == preload("res://Assety/Workers/Gosc.png"), "Portret Henryka")
	_check(card.hire_button.disabled, "Bez biurka podpis jest zablokowany")
	_check(game.get_viewport_rect().encloses(ui.window_panel.get_global_rect()), "Teczka w granicach widoku")
	var font: FontFile = card.name_worker.get_theme_font("font")
	_check(_has_polish_letters(font), "Polskie znaki w kroju pikselowym")
	var legacy := WorkerData.new()
	legacy.employee_id = 1
	legacy.employee_name = "Jan Nowak"
	var painter = preload("res://Skrypty/Workers/portrait.gd").new()
	_check(painter.make(legacy) != card.portrait.texture, "Dawne ID 1 zachowuje własny wygląd")
	legacy.portrait = card.portrait.texture
	_check(painter.make(legacy) == legacy.portrait, "Jawnie podany portret ma pierwszeństwo")
	await _test_art()
	await _hit(ui.drag_handle.get_node("Close"))
	_check(not ui.visible and bar.dock.visible, "Zamknięcie teczki przywraca pasek")


func _equipment() -> void:
	await _key(KEY_B)
	var panel = game.catalog
	var cards: GridContainer = panel.furniture_list
	var scroll: ScrollContainer = cards.get_parent()
	_check(cards.get_child_count() == 6 and scroll.get_v_scroll_bar().visible, "Sześć kart w przewijanym katalogu")
	_check(game.get_viewport_rect().encloses(panel.get_node("PanelContainer").get_global_rect()), "Widoczny prawy brzeg katalogu")
	for item in cards.get_children():
		var title: Label = item.furniture_name
		var text_width := title.get_theme_font("font").get_string_size(
			title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, title.get_theme_font_size("font_size")).x
		_check(text_width <= title.size.x, "Pełna nazwa w katalogu — " + title.text)
	await _hit(cards.get_child(0).select_button)
	for index in [17, 48]:
		await _cell(index)
		await _cell(index)
	_check(manager.workplace_capacity == 2, "Dwa stanowiska")
	await _cell(57)
	await _hit(panel.categories.get_node("Electronics"))
	_check(game.object == null and catalog.selected_furniture == null, "Filtr nie zostawia poprzedniego podglądu")
	_check(cards.get_child_count() == 4 and cards.get_child(0).furniture_data.furniture_id == 3 and cards.get_child(1).furniture_data.furniture_id == 4, "Drukarka i ekspres w sekcji Sprzęt")
	await _hit(cards.get_child(0).icon)
	await _cell(9)
	_check(game.object.texture.get_size() == Vector2(30, 31), "Drukarka z oryginalnego PNG")
	await _key(KEY_R)
	await _cell(9)
	var printer = game.placed_furniture[2]
	_check(printer.flip_h and not game._is_workplace(printer), "Odbicie drukarki bez tworzenia stanowiska")
	await _hit(cards.get_child(1).select_button)
	await _cell(9)
	_check(not game.isValid and game.placed_furniture.size() == 3, "Kolizja z drukarką")
	await _cell(8)
	var coffee = game.placed_furniture[3]
	_check(coffee.texture.get_size() == Vector2(44, 46), "Ekspres z oryginalnego PNG")
	_check(manager.workplace_capacity == 2 and manager.free_workers == 2, "Sprzęt nie dodaje miejsc pracy")
	var left = game.placed_furniture[0]
	var right = game.placed_furniture[1]
	_check(game.calculate_comfort(left) == 60 and game.calculate_comfort(right) == 50, "Bonus ekspresu i neutralna drukarka")
	game.move_furniture(coffee)
	await _cell(56)
	_check(game.calculate_comfort(left) == 50 and game.calculate_comfort(right) == 60, "Bonus podąża za ekspresem")
	game.move_furniture(coffee)
	await _key(KEY_R)
	await _key(KEY_ESCAPE)
	_check(not coffee.flip_h and coffee.occupied_cells[0].get_index() == 56, "Anulowanie odbicia i przenoszenia")
	await _key(KEY_V)
	await _hit(ui.candidate_list.get_child(0).hire_button)
	await _hit(ui.candidate_list.get_child(1).hire_button)
	_check(manager.employees.size() == 2 and manager.free_workers == 0, "Pełny limit etatów")
	ui.tabs.current_tab = 1
	await _frames(3)


func _assignment() -> void:
	var first: WorkerData = manager.employees[0]
	var second: WorkerData = manager.employees[1]
	var a = ui.worker_list.get_child(0)
	var b = ui.worker_list.get_child(1)
	await _hit(a.rest_button)
	_check(picker.visible and picker.worker == first and not game.catalog.visible, "Przejście z karty do planu")
	_check(picker.desks.size() == 2 and picker.badges.get_child_count() == 2, "Dwa wolne biurka mimo braku wolnych etatów")
	await _cell(9)
	_check(not first.has_workplace() and picker.visible and game.object == null, "Drukarka nie przyjmuje pracownika")
	await _key(KEY_ESCAPE)
	_check(ui.visible and not first.has_workplace() and picker.worker == null, "Anulowanie wraca do karty")
	await _hit(a.rest_button)
	await _hit(picker.list.get_child(1))
	_check(first.workplace_id == 2 and first.komfort == 60 and ui.visible, "Przydział z listy i komfort")
	_check(a.rest_button.text == "Daj przerwę" and picker.desks.is_empty(), "Zmiana akcji i wyczyszczenie listy")
	for step in 240:
		game.walks.advance(0.05)
	var seated = game.placed_furniture[1].get_node("SeatedWorker")
	_check(a.portrait.texture == preload("res://Assety/Workers/Gosc.png"), "Ten sam portret po zatrudnieniu")
	_check(a.pressure_level.value == first.praca_pod_presja and a.persuasion_bar.value == first.sila_perswazji and a.h_bar.value == first.hapiness, "Paski pokazują właściwe statystyki")
	var old_phase: int = seated.phase
	await create_timer(0.35).timeout
	_check(old_phase != seated.phase and seated.frames.size() == 4, "Animacja zmienia klatki")
	_check(first.work_steps == 0 and is_equal_approx(first.energy, 100), "Animacja nie wykonuje kroku symulacji")
	first.energy = 30
	manager.worker_stats_changed.emit()
	_check(not seated.tired, "Próg zmęczenia przy 30")
	game.update_worker_stats()
	_check(seated.tired and a.needs.text.contains("Niska energia"), "Ostrzeżenie i karta zgodnie poniżej 30")
	_check(seated.bubble.kind == Bubble.Kind.ENERGY and seated.bubble.visible, "Krok statystyk pokazuje ostrzeżenie na biurku")
	var roster = ui.worker_list.get_node("../Scroll/Roster")
	_check(roster.get_child(0).text.contains("Mało energii"), "Status na liście")
	await _hit(roster.get_child(1))
	await _hit(b.rest_button)
	_check(picker.desks.size() == 1 and picker.desks[0].workplace_id == 1, "Tylko dostępne stanowisko")
	await _cell(48)
	_check(picker.visible and not second.has_workplace() and first.workplace_id == 2, "Zajęte biurko jest chronione")
	await _click(Vector2(400, 400), MOUSE_BUTTON_RIGHT)
	_check(not picker.visible and ui.visible and b.visible, "PPM zachowuje wybraną osobę")
	await _hit(b.rest_button)
	await _hit(picker.badges.get_child(0))
	_check(second.workplace_id == 1 and first.workplace_id == 2, "Przydział numerem na planie")
	await _hit(b.rest_button)
	var inactive = game.placed_furniture[0].get_node("SeatedWorker")
	_check(not inactive.bubble.visible and inactive.bubble.kind == Bubble.Kind.NONE, "Przerwa czyści dymek biurka")
	_check(not second.has_workplace() and not inactive.visible and not inactive.is_processing(), "Na przerwie animacja jest zatrzymana")
	await _hit(b.rest_button)
	await _cell(17)
	_check(second.workplace_id == 1 and manager.free_workers == 0, "Przydział przez klik na biurku")
	_check(game.grid.get_children().all(func(c): return c.hint == 0), "Po przydziale brak podświetleń")


func _restore() -> void:
	_check(game.storage.save_office(game) == OK, "Zapis sprzętów i animowanych stanowisk")
	var b = ui.worker_list.get_child(1)
	await _hit(b.rest_button)
	await _hit(b.rest_button)
	_check(picker.visible, "Wybór biurka przed odczytem")
	_check(game.storage.load_office(game) == OK, "Odczyt w trakcie wyboru")
	game.set_process(false)
	await _frames(3)
	_check(not picker.visible and picker.desks.is_empty() and picker.worker == null, "Brak starych referencji po odczycie")
	var printer = game.placed_furniture[2]
	var coffee = game.placed_furniture[3]
	_check(printer.furniture_data.furniture_id == 3 and printer.flip_h and printer.occupied_cells[0].get_index() == 9, "Odtworzona drukarka")
	_check(coffee.furniture_data.furniture_id == 4 and coffee.occupied_cells[0].get_index() == 56, "Odtworzony ekspres")
	var first = manager.employees[0]
	var desk = game.placed_furniture[1]
	_check(first.komfort == 60 and first.workplace_id == 2 and desk.get_node("SeatedWorker").tired, "Przydział i ostrzeżenie po wczytaniu")
	_check(ui.worker_list.get_child(0).portrait.texture == preload("res://Assety/Workers/Gosc.png"), "Ten sam portret po wczytaniu")
	var figure = desk.get_node("SeatedWorker")
	await _key(KEY_B)
	game.move_furniture(desk)
	var still: int = figure.phase
	await create_timer(0.35).timeout
	_check(figure.phase == still, "Podgląd przenoszenia wstrzymuje pisanie")
	await _key(KEY_ESCAPE)
	await create_timer(0.35).timeout
	_check(figure.phase != still, "Anulowanie ruchu wznawia animację")
	game.unassign_employee(desk)
	game.update_worker_stats()
	_check(is_equal_approx(first.energy, 31) and not first.is_tired(), "Przerwa pozwala przekroczyć próg 30")
	game.assign_employee(first, desk)
	for step in 240:
		game.walks.advance(0.05)
	_check(figure.visible and not figure.tired and not ui.worker_list.get_child(0).needs.text.contains("Niska energia"), "Po powrocie znika ostrzeżenie")
	game.remove_furniture(coffee)
	game.remove_furniture(printer)
	_check(first.komfort == 50 and manager.workplace_capacity == 2, "Usunięcie sprzętu przelicza komfort")
	await _key(KEY_V)
	var card = ui.worker_list.get_child(1)
	await _hit(card.rest_button)
	await _hit(card.rest_button)
	_check(picker.visible, "Ponowne otwarcie widoku po wczytaniu")
	manager.fire_worker(manager.employees[1])
	_check(not picker.visible and picker.worker == null and manager.free_workers == 1, "Zwolnienie przerywa przydzielanie")
	await _frames()


func _save_buttons() -> void:
	await _key(KEY_ESCAPE)
	var bar = game.toolbar
	await _hit(bar.load_button)
	_check(bar.dialog.visible and bar.loading, "Folder pyta o potwierdzenie odczytu")
	await _key(KEY_ENTER)
	await _frames(3)
	game.set_process(false)
	_check(not bar.dialog.visible and manager.employees.size() == 2, "Potwierdzenie przywraca zapisane osoby")
	await _hit(bar.save_button)
	_check(bar.dialog.visible and not bar.loading, "Dyskietka pyta o zastąpienie zapisu")
	await _key(KEY_ESCAPE)
	_check(not bar.dialog.visible and game.storage.exists(), "Anulowanie nie usuwa zapisu")


func _adjacent_desks() -> void:
	var left = game.placed_furniture[0]
	var right = game.placed_furniture[1]
	var a = left.get_node("SeatedWorker/NeedBubble")
	var b = right.get_node("SeatedWorker/NeedBubble")
	_check(not a.compact and not b.compact, "Zwykły rozmiar przy oddalonych biurkach")
	for worker in manager.employees:
		worker.energy = 20
	manager.notify_stats_changed()
	await _key(KEY_B)
	game.set_facing(left, true)
	game.set_facing(right, false)
	game.move_furniture(right)
	await _cell(18)
	await _frames()
	_check(a.compact and b.compact, "Dwa sąsiadujące biurka mają mniejsze dymki")
	var width: float = 26 * a.get_global_transform_with_canvas().get_scale().x
	var gap: float = absf(a.get_global_transform_with_canvas().origin.x - b.get_global_transform_with_canvas().origin.x)
	_check(gap > width, "Dymki przy przeciwnie ustawionych krzesłach nie nachodzą na siebie")
	game.unassign_employee(right)
	_check(not a.compact and not b.visible, "Po odejściu sąsiada wraca zwykły rozmiar")
