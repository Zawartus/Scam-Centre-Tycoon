
extends Node

signal employees_changed
signal dismissed(worker: WorkerData)
signal worker_stats_changed

const CLEANER_PAY := 60
var cleaner_hired := false
var prestige := 0

# Dostępni kandydaci
var candidates: Array[WorkerData] = []

# Zatrudnieni pracownicy
var employees: Array[WorkerData] = []

# Unikalne ID dla każdego pracownika
var next_employee_id: int = 1

# Stanowisko jest rezerwowane przy zatrudnieniu, także przed przypisaniem.
var workplace_capacity: int = 0
var free_workers: int:
	get:
		return maxi(0, workplace_capacity - employees.size())


const FIRST_NAMES := [
	"Adam", "Kasia", "Marek", "Ola", "Bartek", "Ania", "Igor", "Ewa",
	"Kuba", "Ada", "Filip", "Zofia", "Maja", "Jan", "Iga", "Piotr"
]
const LAST_NAMES := [
	"Nowak", "Mazur", "Kruk", "Kaczmarek", "Wilk", "Dudek", "Zając", "Lis",
	"Wrona", "Musiał", "Kowal", "Wójcik", "Kowalik", "Sowa", "Kot", "Gajda"
]
const CITIES := ["Toruń", "Gdynia", "Lublin", "Opole", "Poznań", "Łódź", "Kraków", "Kielce"]
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	reset_team()


func set_cleaner(hired: bool) -> void:
	if cleaner_hired != hired:
		cleaner_hired = hired
		employees_changed.emit()


func reset_team() -> void:
	cleaner_hired = false
	prestige = 0
	candidates.clear()
	employees.clear()
	next_employee_id = 1
	workplace_capacity = 0
	# Losujemy osoby, zachowując trzy dotychczasowe oferty i ich stawki.
	candidates.append(_generate_candidate("Caller", 120))
	candidates.append(_generate_candidate("Caller", 100))
	candidates.append(_generate_candidate("Kierownik", 80))


func _new_worker(job: String, salary: int) -> WorkerData:
	var worker := WorkerData.new()
	worker.report_bias = _rng.randi_range(3, 18)
	worker.employee_id = next_employee_id
	worker.personality = _rng.randi_range(0, WorkerData.TRAITS.size() - 1)
	next_employee_id += 1
	worker.job = job
	worker.salary = salary
	return worker


func _generate_candidate(job: String, salary: int) -> WorkerData:
	var worker := _new_worker(job, salary)
	worker.employee_name = _available_name(worker.employee_id)
	worker.age = _rng.randi_range(20, 56)
	worker.origin = CITIES[_rng.randi_range(0, CITIES.size() - 1)]
	worker.praca_pod_presja = _rng.randi_range(40, 85)
	worker.sila_perswazji = _rng.randi_range(40, 85)
	worker.hapiness = _rng.randi_range(40, 65)

	var bonus := floori(prestige / 5.0)
	worker.praca_pod_presja = mini(100, worker.praca_pod_presja + bonus)
	worker.sila_perswazji = mini(100, worker.sila_perswazji + bonus)
	var difference := worker.praca_pod_presja - worker.sila_perswazji
	if difference >= 10:
		worker.specialty = 0
		worker.description = "Pod presją łatwiej mi się skupić."
	elif difference <= -10:
		worker.specialty = 1
		worker.description = "Lubię tłumaczyć trudne sprawy."
	else:
		worker.description = "Lubię różnorodne zadania."
	return worker


func _available_name(id: int) -> String:
	var used := {}
	for person in candidates + employees:
		used[person.employee_name] = true
	var count := FIRST_NAMES.size() * LAST_NAMES.size()
	var start := _rng.randi_range(0, count - 1)
	for offset in count:
		var index := (start + offset) % count
		var first: String = FIRST_NAMES[index % FIRST_NAMES.size()]
		var last: String = LAST_NAMES[floori(float(index) / FIRST_NAMES.size())]
		var full_name := first + " " + last
		if not used.has(full_name):
			return full_name
	return "Kandydat %d" % id


func add_candidate(employee_name: String, job: String, praca_pod_presja: int, salary: int) -> void:
	var worker := _new_worker(job, salary)
	worker.employee_name = employee_name
	worker.praca_pod_presja = praca_pod_presja
	candidates.append(worker)
	employees_changed.emit()


func hire_worker(worker: WorkerData) -> void:
	var index := candidates.find(worker)
	if index == -1:
		push_warning("Nie znaleziono kandydata!")
		return
	if free_workers <= 0:
		return

	candidates[index] = _generate_candidate(worker.job, worker.salary)
	worker.is_hired = true
	employees.append(worker)
	employees_changed.emit()


func fire_worker(worker: WorkerData, voluntary := false) -> void:
	if not employees.has(worker):
		return

	employees.erase(worker)
	worker.is_hired = false
	if not voluntary:
		dismissed.emit(worker)

	employees_changed.emit()


func get_total_daily_salary() -> int:
	var total: int = CLEANER_PAY if cleaner_hired else 0

	for worker in employees:
		total += worker.salary

	return total


func get_employee_by_id(id: int) -> WorkerData:
	for worker in employees:
		if worker.employee_id == id:
			return worker

	return null
