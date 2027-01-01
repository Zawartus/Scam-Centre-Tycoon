extends Node

var failures := 0
var checks := 0


func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func _ready() -> void:
	var days = get_node("/root/Days")
	var mail = days.mail
	mail.seed()
	mail.seed()
	check(mail.unread(0) == 2 and mail.unread(1) == 1, "Dwie skrzynki")
	mail.read("welcome")
	check(mail.unread() == 2, "Odczyt")
	mail.archive("welcome")
	check(mail.messages.welcome.archived, "Archiwum")
	mail.archive("welcome")
	check(not mail.messages.welcome.archived, "Przywracanie")
	mail.archive("noise")
	check(not mail.messages.noise.archived, "Ochrona decyzji")
	check(not mail.answer("noise", -2) and not mail.answer("noise", 3), "Bledna odpowiedz")
	check(mail.answer("noise", 0) and mail.messages.has("agreement"), "Natychmiastowy e-mail")
	check(not mail.answer("noise", 1) and mail.history.size() == 1, "Jedna decyzja")
	days.reset()
	mail.seed()
	check(mail.answer("noise", 1) and not mail.messages.has("warning"), "List czeka")
	var state = JSON.parse_string(JSON.stringify(mail.save()))
	mail.reset()
	check(mail.load_data(state) and mail.history.size() == 1, "Zapis JSON")
	days.end_day()
	check(mail.messages.warning.day == 2 and mail.pending.is_empty(), "Doreczenie")
	check(mail.answer("warning", 0) and mail.messages.has("agreement"), "Mediacja")
	days.reset()
	mail.seed()
	days.end_day()
	check(mail.due_today() == 1 and mail.needs_reply("noise"), "Termin wlacznie")
	days.end_day()
	check(mail.messages.noise.answer == -2 and mail.messages.warning.day == 3, "Brak odpowiedzi")
	days.end_day()
	days.end_day()
	check(mail.messages.inspection.day == 5 and mail.history.size() == 2, "Lancuch pism")
	check(not mail.send("inspection") and not mail.send("unknown"), "Duplikaty")
	state.history = [null]
	check(not mail.load_data(state) and mail.day == 5, "Odrzucenie uszkodzonej historii")
	print("Mail: %d/%d" % [checks - failures, checks])
	get_tree().quit(1 if failures else 0)
