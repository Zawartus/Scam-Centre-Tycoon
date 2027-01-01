extends Node
# Osobna scena testowa. Nie uruchamia rozmow ani nie zapisuje biura.
var checks := 0
var failures := 0


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func _ready() -> void:
	var levels = get_node("/root/Levels")
	var rewards := [10, 20, 40, 70, 100]
	for difficulty in rewards.size():
		check(levels.record_result(true, difficulty) == rewards[difficulty], "Gracz")
		check(levels.record_result(true, difficulty, true) * 2 == rewards[difficulty], "Pracownik")
		check(levels.record_result(false, difficulty) == 0, "Porazka gracza")
		check(levels.record_result(false, difficulty, true) == 0, "Porazka pracownika")
	check(levels.experience_total == 360 and levels.today == 360, "Suma")
	check(levels.level == 3 and levels.experience == 110 and levels.experience_required == 200, "Nadwyzka")
	var saved = JSON.parse_string(JSON.stringify(levels.save()))
	levels.reset()
	levels.load_data(saved)
	check(levels.experience_total == 360 and levels.today == 360, "JSON")
	get_node("/root/Days").end_day()
	check(levels.last_day_xp == 360 and levels.today == 0 and levels.experience_total == 360, "Koniec dnia")
	levels.reset()
	levels.gain_experience(257512)
	check(levels.level == 101 and levels.experience == 12 and levels.experience_required == 5100, "100 awansow")
	levels.reset()
	levels.gain_experience(100)
	check(levels.level == 2 and levels.experience == 0, "Dokladny prog")
	print("Levels: %d/%d" % [checks - failures, checks])
	get_tree().quit(1 if failures else 0)
