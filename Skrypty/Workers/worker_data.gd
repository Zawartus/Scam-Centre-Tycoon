
extends Resource
class_name WorkerData

# Pierwsza oferta nowej gry korzysta z portretu dostarczonego przez grafika.
const FIRST_PROFILE := {"name": "Henryk", "age": 91, "description": "Mam spore doświadczenie."}

# Dane osobowe
@export var employee_id: int = 0
@export_range(16,100) var age: int = 25
@export var origin: String = "Polska"
@export var employee_name: String = "Nowy pracownik"
@export var job: String = "Bez stanowiska"
@export_multiline var description: String = "Od dzieciaka marzylem zeby zostac pracownikem w 
 waszym call center!"

# Numer pola w worker_art.tres pozostaje stały po zatrudnieniu i wczytaniu.
@export_range(-1, 15) var portrait_slot := -1
@export var portrait: Texture2D


func has_first_profile() -> bool:
	return employee_id == 1 and employee_name == FIRST_PROFILE.name


#Umiejętności
@export_range(0, 100) var praca_pod_presja: int = 50
@export_range(0, 100) var sila_perswazji: int = 50
@export_range(0, 100) var hapiness: int = 50

# Specjalizacja decyduje o tym, którą umiejętność rozwija praktyka.
const SPECIALTIES := ["Opanowanie", "Komunikatywność", "Wszechstronność"]
const STEPS_PER_LEVEL := 12
@export_range(0, 2) var specialty := 2
@export var work_steps := 0

func level() -> int:
	return 1 + floori(float(work_steps) / STEPS_PER_LEVEL)


func _practice() -> void:
	work_steps += 1
	if work_steps % STEPS_PER_LEVEL == 0:
		praca_pod_presja = mini(100, praca_pod_presja + [2, 0, 1][specialty])
		sila_perswazji = mini(100, sila_perswazji + [0, 2, 1][specialty])


# Temperament opisuje zachowanie. Nie wpływa na XP ani na zużycie energii.
enum Temperament { SOCIAL, CALM, LIVELY }
const TRAITS := ["Gaduła", "Oaza spokoju", "Wulkan energii"]
const TRAIT_HINTS := [
	"Chętnie odpoczywa blisko innych na przerwie i zaczyna rozmowy.",
	"Najchętniej odpoczywa przy roślinach. Odpowiada na zagadnięcie.",
	"Żwawiej pisze i częściej się przeciąga. Czasem zaczyna rozmowę."
]
@export var temperament := Temperament.SOCIAL


# Taki sam wybór dla nowych osób i starszych zapisów, niezależnie od portretu.
static func default_temperament(id: int) -> Temperament:
	return posmod(id - 1, TRAITS.size()) as Temperament


# Potrzeby
@export_range(0, 100) var komfort: float = 0.0
@export_range(0, 100) var energy: float = 100.0

# Finanse
@export var salary: int = 100

# Praca
@export var is_hired: bool = false
@export var workplace_id: int = -1

# Przerwa automatyczna zachowuje przydział. Przerwa ręczna go usuwa.
const BREAK_ENERGY := 20.0
const RESUME_ENERGY := 80.0
var auto_breaks_enabled := true
var on_auto_break := false
# Numer w kolejce jest wyliczany z aktualnego układu biura. 1 oznacza obsługę.
var coffee_place := 0


func is_working() -> bool:
	return has_workplace() and not on_auto_break


func has_workplace() -> bool:
	return workplace_id >= 0


func is_tired() -> bool:
	return energy < 30.0


func advance_stats(at_work: bool) -> void:
	if at_work:
		_practice()
	energy = clampf(energy + (-2.0 if at_work else 3.0), 0.0, 100.0)

	var happiness_delta := 0
	if komfort >= 70.0:
		happiness_delta += 1
	elif komfort < 50.0:
		happiness_delta -= 1
	if is_tired():
		happiness_delta -= 1
	hapiness = clampi(hapiness + happiness_delta, 0, 100)
