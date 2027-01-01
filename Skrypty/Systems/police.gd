extends RefCounted

signal inspection

const CHANCES := [0, 0, 10, 20, 35]
const SECONDS := 15
const OPTIONS := [
	["Współpracuj", 100, 1, 1],
	["Złóż wyjaśnienia", 70, -2, 4],
	["Zaryzykuj", 40, -5, 8],
	["Brak odpowiedzi", 0, 5, 5],
]

var rng := RandomNumberGenerator.new()
var records := []
var first_day := 0
var peak := 0.0
var day := 0
var trigger := 0.0
var roll := 0
var outcome := 0
var checked := false
var active := false
var finish_after := false
var deadline := 0
var restored_seconds := -1.0
var enabled := true
var suspended_at := -1
var mail
var case_id := ""
var kind := 0
var variant_index := 0
const SCENES := [
	["Kontrola rutynowa", "Kto dziś otwierał biuro?", "Czy lista gości jest aktualna?", "Kto odpowiada za klucze?"],
	["Skarga sąsiadów", "Kiedy kończy się ostatnia zmiana?", "Kto przyjmuje gości na piętrze?", "Czy ustalono godziny ciszy?"],
	["Skarga klienta", "Kto przyjął reklamację?", "Czy klient otrzymał odpowiedź?", "Kiedy wpłynęło zgłoszenie?"],
	["Dokumentacja", "Który adres jest aktualny?", "Gdzie jest ostatni aneks?", "Kto zatwierdził korektę?"],
	["Rozmowa z zespołem", "Kto ustala godziny pracy?", "Czy zamiana była uzgodniona?", "Kiedy zmieniono grafik?"],
	["Anonimowy donos", "Kto odbiera przesyłki?", "Gdzie jest pokwitowanie?", "Kto prowadzi rejestr poczty?"],
	["Wizyta patrolu", "Co uruchomiło nocny alarm?", "Kto zamknął lokal?", "Kiedy ochrona sprawdziła biuro?"],
]


func faults() -> int:
	return records.filter(func(entry): return not entry.passed).size()


func _scenario() -> void:
	case_id = ""
	var count := faults()
	kind = (records.size() + count) % SCENES.size()
	variant_index = (day + count) % 3
	if mail:
		for file in mail.cases(self):
			if file.review == day and file.status == "W toku":
				case_id = file.id
				kind = file.kind
				break


func reset() -> void:
	records.clear()
	first_day = 0
	peak = 0.0
	day = 0
	active = false
	finish_after = false
	restored_seconds = -1.0
	suspended_at = -1
	checked = false


func observe(number: int, value: float) -> void:
	peak = maxf(peak, value)
	if first_day == 0 and value >= 25:
		first_day = number


func schedule(number: int) -> void:
	if number == day:
		return
	day = number
	trigger = rng.randf_range(0.1, 0.9)
	roll = rng.randi_range(0, 99)
	outcome = rng.randi_range(0, 99)
	checked = false
	finish_after = false
	restored_seconds = -1.0


func check(number: int, progress: float, risk: Node, ending: bool) -> bool:
	if active:
		return true
	if not enabled or (risk.zlapany and risk.mozna_przegrac):
		return false
	schedule(number)
	if checked or (restored_seconds < 0 and not ending and progress < trigger):
		return false
	checked = true
	if restored_seconds < 0 and roll >= CHANCES[risk.poziom]:
		return false
	active = true
	_scenario()
	suspended_at = -1
	finish_after = finish_after or ending
	deadline = Time.get_ticks_msec() + roundi((restored_seconds if restored_seconds >= 0 else SECONDS) * 1000)
	restored_seconds = -1.0
	inspection.emit()
	return true


func remaining() -> float:
	var now := suspended_at if suspended_at >= 0 else Time.get_ticks_msec()
	return maxf(0.0, (deadline - now) / 1000.0)


func suspend_clock(suspend: bool) -> void:
	if not active:
		return
	if suspend and suspended_at < 0:
		suspended_at = Time.get_ticks_msec()
	elif not suspend and suspended_at >= 0:
		deadline += Time.get_ticks_msec() - suspended_at
		suspended_at = -1


func decide(choice: int, risk: Node) -> Dictionary:
	if not active or suspended_at >= 0 or choice < 0 or choice >= OPTIONS.size():
		return {}
	if remaining() <= 0:
		choice = OPTIONS.size() - 1
	active = false
	var option: Array = OPTIONS[choice]
	var passed: bool = outcome < option[1]
	var points: int = option[2] if passed else option[3]
	var change: float = risk.add(points, "Kontrola policji", false)
	var record := {"day": day, "choice": choice, "passed": passed, "change": change}
	record.merge({"kind": kind, "variant": variant_index, "case_id": case_id})
	records.append(record)
	return record


# Zapisujemy wylosowany termin i wynik, aby wczytanie nie zmienialo szans.
func save() -> Dictionary:
	return {"records": records.duplicate(true), "first_day": first_day, "peak": peak,
		"day": day, "trigger": trigger, "roll": roll, "outcome": outcome,
		"checked": checked and not active, "pending": active or restored_seconds >= 0, "finish": finish_after,
		"seconds": remaining() if active else maxf(0, restored_seconds)}


func load_data(data: Variant, number: int) -> bool:
	if not data is Dictionary or not data.get("records") is Array:
		return false
	for key in ["day", "first_day", "peak", "trigger", "roll", "outcome", "seconds"]:
		if not _number(data.get(key)):
			return false
	for key in ["pending", "checked", "finish"]:
		if not data.get(key) is bool:
			return false
	if data.first_day < 0 or data.first_day > number or int(data.first_day) != data.first_day or data.peak < 0 or data.peak > 100:
		return false
	if data.day != number or data.trigger < 0 or data.trigger > 1 or data.seconds < 0 or data.seconds > SECONDS:
		return false
	if data.roll < 0 or data.roll >= 100 or data.outcome < 0 or data.outcome >= 100 or (data.pending and data.checked):
		return false
	var last := 0
	for entry in data.records:
		if not entry is Dictionary or not entry.get("case_id", "") is String:
			return false
		for key in ["kind", "variant"]:
			var index = entry.get(key, 0)
			if not _number(index) or int(index) != index or index < 0 or index >= (3 if key == "variant" else SCENES.size()):
				return false
		if not entry is Dictionary or not entry.get("passed") is bool or not _number(entry.get("change")):
			return false
		if not _number(entry.get("choice")) or entry.choice < 0 or entry.choice >= OPTIONS.size() or int(entry.choice) != entry.choice:
			return false
		if not _number(entry.get("day")) or int(entry.day) != entry.day or entry.day <= last or entry.day > number:
			return false
		last = int(entry.day)
	if last == number and not data.checked:
		return false
	records = data.records.duplicate(true)
	first_day = int(data.first_day)
	peak = float(data.peak)
	day = number
	trigger = float(data.trigger)
	roll = int(data.roll)
	outcome = int(data.outcome)
	active = false
	checked = data.checked
	finish_after = data.finish
	restored_seconds = float(data.seconds) if data.pending else -1.0
	return true


func _number(value: Variant) -> bool:
	return typeof(value) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(value))
