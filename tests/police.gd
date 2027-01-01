extends Node

var checks := 0
var failures := 0
var visits := 0


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func _ready() -> void:
	var police = Days.police
	Days.set_process(false)
	police.inspection.connect(func(): visits += 1)
	police.rng.seed = 1234
	var day := 0
	for tier in 5:
		var count := 0
		for ticket in 100:
			day += 1
			Suspicion.set_value(Suspicion.PROGI[tier])
			police.schedule(day)
			police.roll = ticket
			if police.check(day, 1.0, Suspicion, false):
				count += 1
				police.decide(0, Suspicion)
		check(count == [0, 0, 10, 20, 35][tier], "Prog %d" % tier)
	Days.reset()
	Suspicion.reset()
	Suspicion.set_value(78)
	police.roll = 0
	police.outcome = 69
	check(not police.check(1, 0.0, Suspicion, false), "Przed terminem")
	visits = 0
	Days.end_day()
	check(police.active and police.finish_after and Days.dzien == 1, "Wczesny koniec")
	Days.end_day()
	check(visits == 1, "Jedno okno")
	var saved = JSON.parse_string(JSON.stringify(Days.save_all()))
	Days.reset()
	check(Suspicion.wartosc == 0, "Reset podejrzen")
	check(Days.load_all(saved) and Suspicion.wartosc == 78, "Odtworzenie przed decyzja")
	check(police.check(1, 0, Suspicion, false) and police.finish_after, "Powrot do kontroli")
	check(police.decide(1, Suspicion).change == -2 and Suspicion.wartosc == 76, "Wyjasnienia")
	check(police.decide(1, Suspicion).is_empty(), "Podwojny wybor")
	check(not police.check(1, 1, Suspicion, true), "Raz dziennie")
	Days.end_day()
	check(Days.dzien == 2 and Suspicion.historia[0].zmiany["Kontrola policji"] == -2, "Raport")
	Suspicion.reduce(70)
	check(police.peak == 78 and police.first_day == 1 and police.records.size() == 1, "Trwala historia")
	saved = JSON.parse_string(JSON.stringify(Days.save()))
	Days.reset()
	Days.load_data(saved)
	check(police.records.size() == 1 and police.records[0].choice == 1, "JSON")
	for result in [[1, 70, 4], [2, 39, -5], [2, 40, 8], [0, 99, 1]]:
		day += 1
		Suspicion.set_value(80)
		police.schedule(day)
		police.roll = 0
		police.outcome = result[1]
		police.check(day, 1, Suspicion, false)
		check(police.decide(result[0], Suspicion).change == result[2], "Granica wyniku")
	day += 1
	police.schedule(day)
	police.roll = 0
	police.check(day, 1, Suspicion, false)
	police.deadline = 0
	check(police.decide(0, Suspicion).choice == 3, "Po czasie")
	check(police.records.back().change == 5, "Skutek braku reakcji")
	saved.police.records[0].choice = 99
	check(not police.load_data(saved.police, 2), "Uszkodzony wpis")
	print("Police: %d/%d" % [checks - failures, checks])
	await get_tree().create_timer(0.5).timeout
	get_tree().quit(1 if failures else 0)
