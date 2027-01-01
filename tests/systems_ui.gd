extends Node

var checks := 0
var failures := 0


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Days.set_process(false)
	await get_tree().process_frame
	await get_tree().process_frame
	var toolbar = get_node("../HUD/Toolbar")
	var hud = toolbar.get_node("DayHUD")
	var inbox = toolbar.get_node("Inbox")
	var xp = toolbar.stats.get_node("LevelHUD")
	Days.reset()
	Days.police.enabled = false
	for i in 10:
		inbox._open()
		check(get_tree().paused and inbox.shade.visible, "Otwarcie poczty")
		inbox._close()
		check(not get_tree().paused, "Zamkniecie poczty")
		hud._open_police()
		var panel = hud.get_child(-1)
		panel._toggle_file()
		check(get_tree().paused, "Kartoteka")
		panel.queue_free()
		await get_tree().process_frame
		check(not get_tree().paused, "Powrot z kartoteki")
	Levels.gain_experience(20)
	Levels.gain_experience(30)
	check(xp.pending_xp == 50, "Laczne XP")
	hud.get_node("EndDay").pressed.emit()
	check(Days.dzien == 2 and get_tree().paused, "Podsumowanie")
	hud.get_node("DaySummary").queue_free()
	await get_tree().process_frame
	hud.get_node("EndDay").pressed.emit()
	check(Days.dzien == 2 and inbox.shade.visible, "Termin odpowiedzi")
	inbox._urgent()
	check(inbox.selected == "noise", "Pilna wiadomosc")
	inbox._close()
	Days._process(Days.dlugosc_dnia)
	check(Days.dzien == 3 and Days.mail.messages.noise.answer == -2, "Uplyw terminu")
	Days.reset()
	await get_tree().process_frame
	check(not get_tree().paused and xp.pending_xp == 0 and hud.visible, "Reset podsumowania")
	Suspicion.add(100)
	var loss := Days.save_all()
	check(hud.has_node("Arrest") and get_tree().paused, "Aresztowanie")
	Days.reset()
	await get_tree().process_frame
	check(not hud.has_node("Arrest") and not get_tree().paused, "Nowa gra")
	check(Days.load_all(loss) and get_tree().paused and hud.has_node("Arrest"), "Odtworzenie porazki")
	loss.risk.mozna_przegrac = false
	check(Days.load_all(loss), "Wczytanie freeplay")
	await get_tree().process_frame
	check(not get_tree().paused and not hud.has_node("Arrest"), "Freeplay")
	Days.reset()
	Days.police.enabled = true
	Days.mail.send("case4")
	Days.mail.start_day(2)
	inbox._open()
	inbox._switch(true, 0)
	inbox._select("case4")
	check(inbox.selected == "case4", "Pismo z terminem")
	inbox._close()
	hud._open_police()
	var file_panel = hud.get_child(-1)
	file_panel._toggle_file()
	check(file_panel.file.visible, "Kartoteka z aktywna sprawa")
	file_panel.queue_free()
	await get_tree().process_frame
	Suspicion.set_value(80)
	Days.police.roll = 0
	Days._process(899)
	var visit = hud.get_child(-1)
	check(Days.police.active and get_tree().paused, "Okno kontroli")
	visit._decide(0)
	check(visit.decided and Days.police.records.size() == 1, "Protokol")
	visit._continue()
	await get_tree().process_frame
	check(not get_tree().paused, "Powrot po kontroli")
	print("Systems UI: %d/%d" % [checks - failures, checks])
	await get_tree().create_timer(0.7).timeout
	get_tree().quit(1 if failures else 0)
