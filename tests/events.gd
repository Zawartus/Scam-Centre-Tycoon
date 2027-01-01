extends Node

const DEMO := {
	"parcel": {"tier": 3, "title": "List z przyszłości", "once": true,
		"body": "Listonosz przyniósł kopertę z jutrzejszą datą. Na odwrocie widnieje Twój podpis. Co robisz?",
		"options": [
			{"text": "Odłóż kopertę do jutra", "hint": "Niskie ryzyko", "delta": 0, "result": "Koperta czeka w sejfie.", "next": "return"},
			{"text": "Zapytaj listonosza", "hint": "Umiarkowane ryzyko", "delta": 1, "result": "Listonosz powiadomił centralę."},
			{"text": "Pokaż list w telewizji", "hint": "Wysokie ryzyko", "delta": 5, "result": "Pod biurem pojawili się reporterzy."}]},
	"return": {"tier": 0, "followup": true, "title": "Druga koperta", "body": "W środku jest kolejna koperta.",
		"options": [{"text": "Otwórz", "result": "To zaproszenie na wczorajsze spotkanie."}]},
	"coffee": {"tier": 0, "title": "Przerwa na kawę", "body": "Ekspres odmawia współpracy.",
		"options": [{"text": "Zaparz herbatę", "result": "Czajnik uratował poranek."}]},
	"garden": {"tier": 1, "title": "Zielone biuro", "body": "Sąsiadka rozdaje sadzonki.",
		"options": [{"text": "Przyjmij paprotkę", "result": "Biuro zdobyło sympatię sąsiadów.", "delta": -1}]},
	"press": {"tier": 2, "title": "Wizyta reportera", "body": "Lokalna gazeta pyta o biuro.",
		"options": [{"text": "Udziel wywiadu", "result": "Artykuł trafił na pierwszą stronę.", "delta": 2}]}
}

var checks := 0


func check(ok: bool) -> void:
	checks += 1
	if not ok:
		push_error("Events check %d" % checks)
		get_tree().quit(1)


func _ready() -> void:
	Days.set_process(false)
	await get_tree().process_frame
	var e = Days.events
	e.catalog = DEMO
	e.rng.seed = 123
	Days.reset()
	check(e.selected.is_empty())
	var hits := 0
	for d in range(2, 10002):
		e.schedule(d, 1, 0)
		if e.selected != "":
			hits += 1
	check(hits > 3300 and hits < 3700)
	Days.reset()
	Days.end_day()
	e.selected = "parcel"
	check(not e.check(0, false))
	Days.end_day()
	check(e.active and e.finish_after and Days.dzien == 2)
	var state = JSON.parse_string(JSON.stringify(Days.save_all()))
	Days.reset()
	check(Days.load_all(state) and e.active and e.selected == "parcel")
	check(e.decide(0, Suspicion).day == 2 and e.decide(0, Suspicion).is_empty())
	check(not e.check(1, true))
	Days.end_day()
	check(e.selected == "return" and not e.eligible("parcel", 1, 0))
	check(e.check(1, false))
	e.decide(0, Suspicion)
	check(not e.eligible("return", 1, 0))
	state = JSON.parse_string(JSON.stringify(Days.save_all()))
	check(Days.load_all(state) and e.history.size() == 2)
	state.events.history[0].option = 55
	check(not Days.load_all(state) and e.history.size() == 2)
	e.schedule(10, 1, 0)
	check(e.eligible("return", 1, 0))
	Days.reset()
	Days.end_day()
	Suspicion.set_value(99)
	e.selected = "parcel"
	e.check(1, false)
	e.decide(2, Suspicion)
	check(Suspicion.zlapany)
	state = Days.save_all()
	state.version = 1
	state.erase("events")
	check(Days.load_all(state) and e.history.is_empty())
	print("Events: %d checks, %d/10000" % [checks, hits])
	await get_tree().create_timer(0.7).timeout
	get_tree().quit()
