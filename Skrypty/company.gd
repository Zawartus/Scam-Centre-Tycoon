extends RefCounted

const SITES := ["Mieszkanie", "Małe biuro", "Wynajęte piętro", "Biurowiec", "Luksusowa siedziba"]
const SIDE := [8, 10, 12, 14, 16]
const PRICE := [0, 3000, 15000, 60000, 200000]
const LEVEL := [1, 4, 8, 14, 20]
const RENT := [0, 160, 650, 1800, 4200]
const DIVISIONS := ["Obsługa", "Sprzedaż", "VIP"]
const CLOTHES := ["347f86", "eaa24d", "b45b88", "444d8b"]
const TASKS := [
	["Zatrudnij 3 osoby", 3, 250, 45],
	["Osiągnij 1000 zł sprzedaży w jeden dzień", 1000, 300, 65],
	["Zapewnij średni komfort 80 przez minutę", 60, 350, 80],
	["Zakończ 5 dni z rozmowami bez wpadki", 5, 800, 140],
	["Rozwiń pracownika do poziomu 10", 10, 450, 110],
	["Przenieś firmę do małego biura", 1, 500, 140],
	["Odblokuj 5 rozmów", 5, 1400, 200],
	["Uruchom 6 rodzajów pomieszczeń", 6, 2000, 260],
	["Przeprowadź 10 szkoleń", 10, 2800, 320],
	["Osiągnij 60 prestiżu", 60, 4500, 380],
	["Uzbieraj 100 000 zł", 100000, 8500, 500],
	["Wyposaż 6 biurek w PC poziomu 5", 6, 11000, 620],
	["Rozegraj wszystkie 15 rozmów z sukcesem", 15, 25000, 900]
]
var site := 0
var title := "Biuro pod Chmurką"
var owner := "Alex"
var look := 12
var outfit := 0
var wardrobe := 1
var loan := 0
var due := 0
var overdue := 0
var claims := 0
var clean_days := 0
var record_sales := 0
var talent_partial := 0
var training := 0
var comfort_time := 0.0
var mistake_today := false
var call_today := false
var night_shift := false
var warehouse := {}
var warnings: Array = []
var alert := 0
var costs := 0.0
var furniture := {}
var power := 0
var prestige := 0
var max_pcs := 0
var rooms := 0
var cooldown := 0.0
var owner_job := false
var talking_to := 0
var at_computer := false
var minutes := 0.0

const SAVED := ["site","title","owner","look","outfit","wardrobe","loan","due","overdue",
	"claims","talent_partial","clean_days","record_sales","training","comfort_time","mistake_today",
	"call_today","night_shift","warehouse","warnings","alert","costs","cooldown","owner_job","minutes"]


func snapshot() -> Dictionary:
	var data := {}
	for key in SAVED:
		data[key] = get(key)
	return data.duplicate(true)


func restore(data: Dictionary) -> void:
	for key in SAVED:
		var value = data[key]
		set(key, int(value) if get(key) is int else value)
	talking_to = 0
	at_computer = false


func has(kind: String) -> bool:
	return furniture.has(kind)


func electricity() -> int:
	return power * 3


func internet() -> int:
	return (site + 1) * 18 if power else 0


func supplies() -> int:
	return WorkerManager.employees.size() * 7 if has("food") or has("drink") else 0


func running_cost() -> int:
	return RENT[site] + electricity() + internet() + supplies()


func installment() -> int:
	return mini(loan, due)


func borrow(book) -> void:
	if loan or book.blocked():
		return
	var amount: int = 2000 * (site + 1)
	loan = roundi(amount * 1.10)
	due = ceili(loan / 10.0)
	book.balance += amount
	book.changed.emit()


func mail(message: String) -> void:
	warnings.push_front(message)
	if warnings.size() > 12:
		warnings.pop_back()


func measure(book) -> Array:
	var highest := 0
	for worker in WorkerManager.employees:
		highest = maxi(highest, worker.level())
	return [WorkerManager.employees.size(), maxi(record_sales, book.sales), floori(comfort_time),
		clean_days, highest, site, ScamManager.unlocked.size(), rooms, training, prestige,
		book.balance, max_pcs, ScamManager.unlocked.size()]


func claim(book, i: int) -> void:
	if i < 0 or i >= TASKS.size() or book.blocked() or claims & (1 << i):
		return
	var task: Array = TASKS[i]
	if measure(book)[i] < task[1]:
		return
	claims |= 1 << i
	book.add_bonus(task[2])
	book.grant_xp(task[3])
	if i in [3, 7, 11]:
		book.talents.record_work(book.talents.PER_POINT)
	if i == 2:
		mail("Nagroda za komfort • W katalogu jest teraz Złota palma.")


func close_day(book) -> int:
	record_sales = maxi(record_sales, book.sales)
	if call_today and not mistake_today:
		clean_days += 1
	elif mistake_today and clean_days < 5:
		clean_days = 0
	call_today = false
	mistake_today = false
	var bills := roundi(costs) + installment()
	loan -= installment()
	costs = 0.0
	if book.balance < bills:
		overdue += 1
		if overdue >= 3:
			var charge := mini(500, ceili((bills - book.balance) * 0.02))
			bills += charge
			mail("Dzień %d • Odsetki za ujemne saldo  %d zł" % [book.day, charge])
	else:
		overdue = 0
	if book.sales > 0 and not WorkerManager.employees.is_empty():
		book.grant_xp(45 + 24 * site + mini(120, floori(book.sales / 50.0)))
	return bills
