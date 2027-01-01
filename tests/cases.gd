extends Node

var checks := 0
var failures := 0


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func _ready() -> void:
	Days.set_process(false)
	await get_tree().process_frame
	var mail = Days.mail
	var police = Days.police
	var letters := 0
	for data in mail.TEMPLATES.DATA.values():
		if data.get("letter", false):
			letters += 1
	check(letters == 15 and mail.TEMPLATES.DATA.size() == 35, "Katalog")
	for i in 7:
		Days.reset()
		mail.seed()
		mail.answer("noise", 0)
		var id := "story%d" % i
		mail.send(id)
		check(mail.answer(id, 0), "Odpowiedz")
		Days.end_day()
		check(mail.messages.has("reply%d" % i) and mail.cases(police).is_empty(), "Polubownie")
		var copy: String = mail.send_copy(id)
		mail.answer(copy, 1)
		Days.end_day()
		check(mail.cases(police)[0].kind == i, "Pismo")
		Days.end_day()
		Days.end_day()
		Suspicion.set_value(80)
		police.roll = 19
		police.outcome = 70
		Days.end_day()
		check(police.active and police.kind == i and police.case_id != "", "Kontrola")
		var state = JSON.parse_string(JSON.stringify(Days.save_all()))
		var question: int = police.variant_index
		Days.reset()
		check(Days.load_all(state) and police.active and police.kind == i and police.variant_index == question, "Wczytanie")
		check(police.decide(1, Suspicion).change == 4 and mail.cases(police)[0].status == "Kontrola", "Wynik")
		Days.end_day()
		check(mail.messages.has("notice0") and police.faults() == 1, "Ostrzezenie")
	Days.reset()
	mail.seed()
	for i in 11:
		Days.end_day()
	check(mail.cases(police)[0].status == "Umorzona", "Umorzenie")
	check(not mail.messages.has("story2"), "Blokada poziomu")
	Levels.gain_experience(100)
	for i in 4:
		Days.end_day()
	check(mail.messages.has("story2"), "Odblokowanie")
	print("Cases: %d/%d" % [checks - failures, checks])
	await get_tree().create_timer(0.6).timeout
	get_tree().quit(1 if failures else 0)
