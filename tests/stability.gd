extends Node

var checks := 0
var failures := 0
var arrests := 0


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func snapshot() -> Dictionary:
	return JSON.parse_string(JSON.stringify(Days.save_all()))


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Days.set_process(false)
	Suspicion.maxed_out.connect(func(): arrests += 1)
	await get_tree().process_frame
	var mail = Days.mail
	var police = Days.police
	mail.seed()
	mail.answer("noise", 1)
	Days.end_day()
	Levels.gain_experience(120)
	Suspicion.set_value(76)
	Suspicion.set_daily_modifier("effect", 1.0, 3)
	Suspicion.set_daily_modifier("effect", 7, 0)
	Suspicion.set_gain_multiplier("invalid", 2, -2)
	check(Suspicion.modyfikatory.effect == [1.0, 3] and Suspicion.mnozniki.is_empty(), "Czas efektow")
	var saved := snapshot()
	Days.reset()
	check(Levels.level == 1 and Levels.today == 0 and Levels.experience_total == 0, "Reset XP")
	check(Suspicion.wartosc == 0 and Suspicion.historia.is_empty() and Suspicion.modyfikatory.is_empty(), "Reset ryzyka")
	check(police.records.is_empty() and police.peak == 0 and mail.history.is_empty(), "Reset historii")
	Days.end_day()
	check(is_equal_approx(Suspicion.wartosc, 1.1) and Days.dzien == 2, "Drugi start")
	check(Days.load_all(saved), "Wczytanie stanu")
	check(Days.dzien == 2 and Levels.today == 120 and Suspicion.wartosc == 76, "Spojnosc")
	check(mail.day == 2 and mail.history.size() == 1 and mail.needs_reply("warning"), "Bez powtornych decyzji")
	check(Days.load_all(saved) and mail.history.size() == 1, "Powtorne wczytanie")
	for key in ["days", "levels", "mail", "risk"]:
		var broken := saved.duplicate(true)
		broken[key] = null
		check(not Days.load_all(broken) and snapshot() == saved, "Atomowosc " + key)
	var invalid := saved.duplicate(true)
	invalid.levels.today = 5000
	check(not Days.load_all(invalid) and Levels.today == 120, "XP ponad sume")
	invalid = saved.duplicate(true)
	invalid.mail.day += 1
	check(not Days.load_all(invalid), "Niezgodne dni")
	invalid = saved.duplicate(true)
	invalid.risk.historia[0].erase("poziom")
	check(not Days.load_all(invalid), "Brak pola historii")
	invalid = saved.duplicate(true)
	invalid.risk.erase("historia")
	check(not Days.load_all(invalid) and snapshot() == saved, "Brak historii w pelnym zapisie")
	var copy: String = mail.send_copy("noise")
	check(mail.answer(copy, 0) and mail.history.size() == 2, "Powtarzalny szablon")
	check(Days.load_all(snapshot()) and mail.messages[copy].answer == 0, "Zapis kopii")
	Days.reset()
	Suspicion.add(100)
	var loss := snapshot()
	check(arrests == 1 and Suspicion.zlapany, "Przegrana")
	Days.reset()
	check(Days.load_all(loss) and arrests == 2 and Suspicion.zlapany, "Przegrana po odczycie")
	Days.end_day()
	check(Days.dzien == 1 and arrests == 2, "Blokada po przegranej")
	loss.risk.mozna_przegrac = false
	check(Days.load_all(loss) and not Suspicion.zlapany and arrests == 2, "Freeplay przy 100")
	police.enabled = false
	for i in 1000:
		Days.end_day()
	check(Days.dzien == 1001 and Suspicion.historia.size() == 1000 and arrests == 2, "1000 dni")
	var long_save := snapshot()
	Days.reset()
	check(Days.load_all(long_save) and mail.day == 1001 and Suspicion.historia.size() == 1000, "1000 dni JSON")
	police.enabled = true
	Days.reset()
	Suspicion.set_value(80)
	police.roll = 0
	police.outcome = 69
	Days.end_day()
	check(police.active, "Kontrola bez HUD")
	police.suspend_clock(true)
	var seconds: float = police.remaining()
	await get_tree().create_timer(0.12).timeout
	check(police.remaining() == seconds and police.decide(1, Suspicion).is_empty(), "Zawieszenie zegara")
	police.suspend_clock(false)
	check(police.decide(1, Suspicion).change == -2, "Wznowienie zegara")
	var result := snapshot()
	Days.reset()
	check(Days.load_all(result) and not police.active and police.records.size() == 1, "Po decyzji")
	Days.end_day()
	check(Days.dzien == 2 and police.records.size() == 1, "Jedno rozliczenie")
	var first := Node.new()
	var second := Node.new()
	add_child(first)
	add_child(second)
	Days.hold(first)
	Days.hold(second)
	Days.release(first)
	check(get_tree().paused, "Drugie okno")
	second.free()
	check(not get_tree().paused, "Zwolnienie ostatniego okna")
	get_tree().paused = true
	Days.hold(first)
	Days.release(first)
	check(get_tree().paused, "Zachowanie zewnetrznej pauzy")
	get_tree().paused = false
	print("Stability: %d/%d" % [checks - failures, checks])
	await get_tree().create_timer(0.5).timeout
	get_tree().quit(1 if failures else 0)
