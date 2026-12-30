extends RefCounted

# Nadawca, wiadomość, następnie dwie decyzje z wpływem na saldo, podejrzenia i morale.
const LETTERS := [
	["Haker", "Ktoś nazwał mnie w waszym biuletynie amatorem! Złożę pozew.", "Przeproś publicznie", -120,-4,2,"Zignoruj", 0,9,-3],
	["Telewizja", "Kręcimy serial o dziwnych biurach. Ile kosztuje dzień zdjęć?", "Wynajmij plan", 380,8,-4,"Odmów", 0,0,2],
	["Klub seniora", "Potrzebujemy nagród na turniej szachowy.", "Ufunduj puchar", -160,-6,4,"Wyślij kartkę", -10,0,1],
	["Związek zawodowy", "Ekipa prosi o dodatek za pracę w upał.", "Wypłać dodatek", -220,0,12,"Odrzuć wniosek", 0,5,-8],
	["Właściciel lokalu", "Na dachu przecieka rura. Oferuję zniżkę za hałas.", "Weź zniżkę", 240,0,-8,"Zamów naprawę", -70,0,6],
	["Dział reklamy", "Chcemy wasz szyld na miejskim tramwaju.", "Podpisz umowę", 450,10,3,"Odmów", 0,-1,0],
	["Księgowa", "Dokumenty z ostatniego kwartału wymagają korekty.", "Zleć poprawki", -170,-6,0,"Odłóż sprawę", 0,11,-2],
	["Sąsiedzi", "Ktoś gra na fortepianie po północy!", "Kup wyciszenie", -120,-4,2,"Rozdaj bilety", 140,7,1],
	["Radio", "Mamy czas antenowy dla waszego szefa.", "Wystąp na żywo", 200,6,5,"Oddaj czas fundacji", 0,-3,2],
	["Straż miejska", "Wasz neon przyciąga stado gołębi.", "Zmień neon", -85,-3,2,"Zostaw neon", 0,6,-2],
	["Były pracownik", "Chcę odebrać kubek i niewypłaconą premię.", "Oddaj premię", -150,-7,5,"Oddaj tylko kubek", 0,8,-4],
	["Deweloper", "Kupię zdjęcia waszego biura do katalogu.", "Sprzedaj zdjęcia", 330,5,-2,"Zachowaj prywatność", 0,0,4],
	["Szkoła", "Dzieci zbierają na wyjazd do planetarium.", "Wesprzyj wycieczkę", -110,-5,3,"Odmów", 0,0,0],
	["Kurier", "Zaginęła paczka z nowymi słuchawkami.", "Złóż reklamację", 95,2,-1,"Kup nowe", -70,0,4],
	["Straż pożarna", "Czas na próbny alarm. Przypominamy o przeglądzie.", "Zamów przegląd", -120,-3,1,"Zapłać karę", -240,4,-2],
	["Kawiarnia", "Oferujemy zapas kawy dla całej firmy.", "Zamów zapas", -130,0,8,"Przyjmij próbki", 0,1,1],
	["Tajemniczy inwestor", "Kupię miejsce w pierwszym rzędzie na zebraniu.", "Wpuść gościa", 500,13,-4,"Zamknij drzwi", 0,-2,2],
	["Ekipa sprzątająca", "W kanapie znaleźliśmy kopertę z gotówką.", "Oddaj zgubę", 0,-7,5,"Zatrzymaj kopertę", 275,9,-3],
	["Uczelnia", "Badamy komfort pracy. Możemy przyjść z kamerami?", "Zgódź się", 300,5,2,"Odmów", 0,-2,0],
	["Serwis", "Klawiatury klikają tak głośno, że sąsiedzi nagrali płytę.", "Wymień sprzęt", -190,-4,6,"Sprzedaj płytę", 180,6,-2],
	["Dostawca sieci", "Chcemy przetestować nowe łącze w waszym budynku.", "Udostępnij biuro", 230,4,-4,"Zachowaj spokój", 0,0,3],
	["Fundacja", "Zbieramy na rehabilitację bezdomnych kotów.", "Przekaż datek", -210,-9,6,"Udostępnij apel", 0,0,1],
	["Krytyk", "Piszę o najdziwniejszych firmach w mieście.", "Udziel wywiadu", 340,8,2,"Odmów", 0,-2,0],
	["Dział IT", "Po aktualizacji wszystkie drukarki mówią po łacinie.", "Opłać serwis", -90,0,6,"Zaproś turystów", 150,5,-3],
	["Inspekcja", "Dostaliśmy skargę na brak ergonomicznych podnóżków.", "Kup podnóżki", -165,-6,6,"Zakwestionuj skargę", 0,6,-6],
	["Schronisko", "Pilnie potrzebujemy ciepłych koców.", "Zamów koce", -145,-5,4,"Oddaj stare pledy", 0,-1,-1],
	["Zespół", "Chcemy wspólnie świętować rocznicę firmy.", "Urządź imprezę", -260,2,16,"Zamów tort", -60,0,3],
	["Poeta", "Napiszę hymn waszego biura. Chcę tylko dostępu do mikrofonu.", "Sprzedaj nagranie", 190,5,-5,"Opłać występ", -75,0,5],
	["Detektyw", "Szukam właściciela zaginionego poniedziałku.", "Przyjmij zlecenie", 470,12,0,"Odmów", 0,-2,0],
	["Operator", "Klient przypadkiem zapłacił dwa razy.", "Zwróć nadpłatę", 0,-6,3,"Przyjmij przelew", 220,10,-4],
	["Biblioteka", "Szukamy sponsora nocnego czytania.", "Wesprzyj akcję", -140,-5,5,"Wyślij zakładki", -15,-1,0],
	["Organizator targów", "Na stoisku brakuje ludzi do prezentacji niewidzialnych mebli.", "Wyślij zespół", 460,8,-7,"Daj im wolne", -50,0,6]
]
const ACTIONS := ["Darowizna", "Pralnia", "Policja", "Skarbówka"]
var story := preload("res://Skrypty/testimony.gd").new()
var calls := 0
var failures := 0
var turnover := 0
var reports := 0
var bribes := 0
var donations := 0
var resolved := 0
var debt_days := 0
var laundry := false
var cycle := 0.0
var tax_days := 0
var paid_day := 0
var freeplay := false
var ending := ""
var run_id := ""
var inbox: Array = []
var deck: Array = []
var earned: Array = []
var report: Array = []
var tutorial := false
const KEYS := ["calls","failures","turnover","reports","bribes","donations","resolved","debt_days",
	"laundry","cycle","tax_days","paid_day","freeplay","run_id","inbox","deck","earned","report","tutorial"]


func _init() -> void:
	run_id = "%d-%d" % [Time.get_unix_time_from_system(), Time.get_ticks_usec()]


func snapshot() -> Dictionary:
	var data := {}
	for key in KEYS:
		data[key] = get(key)
	data["story"] = story.snapshot()
	return data.duplicate(true)


func valid(data) -> bool:
	if not data is Dictionary:
		return false
	if data.is_empty():
		return true
	if not data.has_all(KEYS) or not story.valid(data.get("story",{})):
		return false
	for key in KEYS:
		var value = data[key]
		match typeof(get(key)):
			TYPE_INT, TYPE_FLOAT:
				if not (value is int or value is float) or value < 0 or value > 9e12:
					return false
				if get(key) is int and value != int(value):
					return false
			TYPE_BOOL:
				if not value is bool:
					return false
			TYPE_STRING:
				if not value is String or value.length() > 512:
					return false
			TYPE_ARRAY:
				if key == "report":
					if not value is Array or value.size() not in [0,4]:
						return false
					for count in value:
						if not (count is int or count is float) or count < 0 or count > 9e12 or int(count) != count:
							return false
					continue
				if not value is Array or value.size() > LETTERS.size():
					return false
				for n in value:
					if not (n is int or n is float) or n != int(n) or n < 0 or n >= (9 if key == "earned" else LETTERS.size()):
						return false
	var seen := {}
	for id in data.inbox + data.deck:
		if seen.has(int(id)):
			return false
		seen[int(id)] = true
	return data.cycle < 30 and data.tax_days <= 3 and not data.run_id.is_empty()


func restore(data: Dictionary) -> void:
	var source: Dictionary = data if not data.is_empty() else get_script().new().snapshot()
	ending = ""
	story.restore(source.get("story",{}))
	for key in KEYS:
		var value = source[key]
		if value is Array:
			value = value.map(func(n): return int(n))
		set(key, int(value) if get(key) is int else value)


func reduce(book, points: int) -> void:
	book.heat = maxi(0,book.heat - points)
	book.company.alert = mini(book.company.alert, floori(book.heat / 25.0))


func tick(book, seconds: float) -> void:
	if not laundry or book.blocked():
		return
	cycle += seconds
	if cycle >= 30.0:
		cycle -= 30.0
		if book.heat > 0 and book.balance >= 25:
			book.balance -= 25
			book.purchases += 25
			reduce(book,3)


func price(book, action: int) -> int:
	return [100 * (1 + book.company.site), 0 if laundry else 1500, book.bribe(), 240 * (1 + book.company.site)][action]


func allowed(book, action: int) -> bool:
	if action < 0 or action >= ACTIONS.size() or book.blocked() or ending or price(book,action) > book.balance:
		return false
	match action:
		0: return book.heat > 0 and paid_day != book.day
		1: return not laundry
		2: return book.heat > 0
		3: return tax_days == 0
	return false


func pay(book, action: int) -> bool:
	if not allowed(book, action):
		return false
	var fee := price(book,action)
	book.balance -= fee
	if action < 2:
		book.purchases += fee
	else:
		book.fines += fee
		bribes += 1
	match action:
		0:
			donations += 1
			paid_day = book.day
			reduce(book,12)
		1:
			laundry = true
		2:
			reduce(book,40)
		3:
			tax_days = 3
			reduce(book,8)
	book.changed.emit()
	return true


func deliver() -> void:
	if deck.is_empty():
		for i in LETTERS.size():
			if i not in inbox:
				deck.append(i)
		deck.shuffle()
	if deck.is_empty():
		return
	inbox.append(deck.pop_back())


func reply(book, id: int, choice: int) -> bool:
	if book.blocked() or ending or id not in inbox or choice not in [0,1]:
		return false
	var letter: Array = LETTERS[id]
	var slot := 2 + choice * 4
	var cash: int = letter[slot+1]
	if cash < 0 and book.balance < -cash:
		return false
	inbox.erase(id)
	resolved += 1
	var risk: int = letter[slot+2]
	if risk > 0:
		story.chaos += risk
		book.add_heat(risk)
	else:
		reduce(book,-risk)
	for w in WorkerManager.employees:
		w.hapiness = clampf(w.hapiness + letter[slot+3],0,100)
	book.company.mail("%s   •   %s   %+d zł" % [tr(letter[0]),tr(letter[slot]),cash])
	if cash < 0:
		book.purchase(-cash)
	else:
		book.add_bonus(cash)
	WorkerManager.worker_stats_changed.emit()
	return true


func daily(book) -> void:
	var pressure := 0 if tax_days else int(book.HEAT_DAY)
	tax_days = maxi(0,tax_days - 1)
	var unhappy := 0
	var alerts := 0
	for worker in WorkerManager.employees:
		if worker.hapiness < 40:
			unhappy += 1
			if book.rng.randf() * 100 < worker.report_chance():
				alerts += 1
				book.company.mail(tr("%s • Zgłoszenie pracownika") % worker.employee_name)
	story.chaos += alerts * 5
	reports += alerts
	var gain := pressure + mini(10,unhappy * 2) + alerts * 5
	if not book.blocked():
		gain = book.add_heat(gain)
	report = [book.day,gain,unhappy,alerts]
	deliver()
	debt_days = debt_days + 1 if book.balance < 0 else 0
	if debt_days in [1,2]:
		book.company.mail("Gang • Spłać dług do końca trzeciego dnia na minusie!")


func check_result(book) -> void:
	if book.blocked() or ending:
		return
	if debt_days >= 3:
		ending = "gang"
	elif not freeplay and book.office_level() >= 25 and ScamManager.unlocked.size() == book.cases.size():
		ending = "won"


func score(book) -> int:
	return story.impact() + book.office_level()*1000 + ScamManager.unlocked.size()*400 + calls*5 + maxi(0, floori((book.balance-book.company.loan)/100.0))
