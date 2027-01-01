extends Node
# Uruchom jako osobna scene (F6). Test zmienia tylko stan w pamieci.
var checks := 0
var failures := 0
var events := []
var losses := 0


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func _on_end(day: int) -> void:
	events.append("end%d" % day)
	Days.end_day()


func _ready() -> void:
	Days.set_process(false)
	# Staly bilans 36 dni bez wplywu losowych kontroli.
	Days.police.enabled = false
	Days.day_started.connect(func(d): events.append("start%d" % d))
	Days.day_ended.connect(_on_end)
	Suspicion.day_processed.connect(func(data): events.append("processed%d" % data.dzien))
	Suspicion.maxed_out.connect(func(): losses += 1)
	await get_tree().process_frame
	await get_tree().process_frame
	check(events == ["start1"], "Pierwszy start")
	check(Days.dlugosc_dnia == 900.0, "Czas dnia")
	Days.set_paused(true)
	Days._process(900.0)
	check(Days.czas == 0 and Days.dzien == 1, "Pauza")
	Days.set_paused(false)
	Days.set_speed(2)
	Days._process(225.0)
	check(Days.get_progress() == 0.5, "Predkosc")
	check(is_equal_approx(Suspicion.get_projected_daily_change(), 1.1), "Prognoza")
	Days._process(225.0)
	check(events == ["start1", "processed1", "end1", "start2"], "Kolejnosc sygnalow")
	check(Suspicion.process_day_end(1).is_empty() and Suspicion.historia.size() == 1, "Duplikat")
	check(is_equal_approx(Suspicion.wartosc, 1.1), "Pierwszy dzien")
	Days.auto_koniec_dnia = false
	Days._process(900.0)
	check(Days.dzien == 2, "Wylaczony automat")
	Days.end_day()
	check(Days.dzien == 3 and is_equal_approx(Suspicion.wartosc, 2.3), "Reczny koniec")
	Days.auto_koniec_dnia = true
	for i in 4:
		Days.end_day()
	check(Days.is_week_end(), "Koniec tygodnia")
	Days.end_day()
	check(Days.get_weekday() == 1, "Nowy tydzien")
	for i in Suspicion.PROGI.size():
		Suspicion.set_value(Suspicion.PROGI[i])
		check(Suspicion.poziom == i, "Prog %d" % i)
	Suspicion.reset()
	Suspicion.set_value(99)
	Suspicion.set_daily_modifier("plus", 1.9, 1)
	Suspicion.set_daily_modifier("minus", -5, 1)
	check(is_equal_approx(Suspicion.get_projected_daily_change(), -2), "Bilans")
	var summary = Suspicion.process_day_end(1)
	check(Suspicion.wartosc == 97 and losses == 0, "Przejsciowe 100")
	check(summary.zmiany.minus == -5 and Suspicion.modyfikatory.is_empty(), "Zrodla i wygasanie")
	Suspicion.set_gain_multiplier("test", 0.5, 2)
	Suspicion.add(4)
	Suspicion.reduce(1)
	check(Suspicion.wartosc == 98, "Mnoznik tylko dodatnich zmian")
	var saved = JSON.parse_string(JSON.stringify([Days.save(), Suspicion.save()]))
	Suspicion.reset()
	Days.reset()
	Suspicion.load_data(saved[1])
	Days.load_data(saved[0])
	check(Days.dzien == 8 and Days.predkosc == 2 and Suspicion.wartosc == 98, "JSON")
	check(Suspicion.get_multiplier() == 0.5 and Suspicion.historia.size() == 1, "Historia i efekty")
	Suspicion.load_data({"wartosc": 22, "mnozniki": {"x": []}})
	Suspicion.load_data({"wartosc": 22, "historia": [null]})
	Days.load_data({"dzien": 1, "czas": []})
	check(Suspicion.wartosc == 98 and Days.dzien == 8, "Uszkodzony zapis")
	Days.load_data({})
	Suspicion.load_data({})
	check(Suspicion.wartosc == 98 and Days.dzien == 8, "Pusty zapis")
	Suspicion.process_day_end(2)
	Suspicion.process_day_end(3)
	check(Suspicion.get_multiplier() == 1 and saved[1].mnozniki.test[1] == 2, "Wygasanie po JSON")
	Suspicion.add(20)
	Suspicion.add(20)
	check(losses == 1 and Suspicion.wartosc == 100, "Jedna przegrana")
	Suspicion.reset()
	Suspicion.mozna_przegrac = false
	Suspicion.add(110)
	check(losses == 1, "Freeplay")
	Suspicion.reset()
	Days.reset()
	for i in 35:
		Days.end_day()
	check(is_equal_approx(Suspicion.wartosc, 98) and losses == 1, "Balans dnia 35")
	Days.end_day()
	check(losses == 2 and Suspicion.wartosc == 100, "Przegrana dnia 36 po resecie")
	check(Suspicion.get_daily_growth(60) == 6, "Limit wzrostu")
	print("Days/Suspicion: %d/%d" % [checks - failures, checks])
	get_tree().quit(1 if failures else 0)
