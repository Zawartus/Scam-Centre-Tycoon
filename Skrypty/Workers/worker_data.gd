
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
@export_range(0, 100) var hapiness: float = 50.0

# Specjalizacja decyduje o tym, którą umiejętność rozwija praktyka.
const SPECIALTIES := ["Opanowanie", "Komunikatywność", "Wszechstronność"]
# Karta oraz stare zapisy liczą XP w krokach pięciosekundowych.
const STEPS_PER_LEVEL := 12
var work_steps: int:
	get:
		return floori((work_seconds + 0.000001) / 5.0)
	set(value):
		work_seconds = float(value) * 5.0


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


# Przerwa automatyczna i przerwa z panelu biurka zachowują przydział.
const BREAK_ENERGY := 20.0
const RESUME_ENERGY := 80.0
@export_storage var auto_breaks_enabled := true
@export_storage var on_auto_break := false
var coffee_place := 0

const SECONDS_PER_LEVEL := 60
@export_range(0, 2) var specialty := 2
@export var work_seconds := 0.0
@export var scam_id := ""
@export var job_seconds := 0.0
@export var job_income := 0.0
@export var completed := 0
@export var mistakes := 0
@export var earned_total := 0
@export var last_payout := 0
@export var on_break := false  # Ręczna przerwa z zachowaniem stanowiska w panelu biurka.


func level() -> int:
	return 1 + floori((work_seconds + 0.000001) / SECONDS_PER_LEVEL)


func practice(seconds: float) -> void:
	var previous := level()
	work_seconds += seconds
	for _promotion in mini(100, level() - previous):
		praca_pod_presja = mini(100, praca_pod_presja + [2, 0, 1][specialty])
		sila_perswazji = mini(100, sila_perswazji + [0, 2, 1][specialty])


enum Personality { DRIVE, CALM, RESILIENCE, OPTIMISM, FOCUS }
const PERSONALITIES := ["Zapał", "Spokój", "Wytrwałość", "Optymizm", "Skupienie"]
const EFFECTS := ["+15% tempa, +20% zużycia energii", "−20% zużycia energii", "+50% regeneracji na przerwie", "+10 do komfortu przy biurku", "+10% tempa pracy"]
@export var personality: int = Personality.FOCUS


func character_text() -> String:
	return "%s   •   %s" % [PERSONALITIES[personality], EFFECTS[personality]]


func energy_use() -> float:
	var factor := 1.0
	if personality == Personality.DRIVE:
		factor = 1.20
	elif personality == Personality.CALM:
		factor = 0.80
	return factor * (station.drain() if station else 1.0)


# Potrzeby
@export_range(0, 100) var komfort: float = 0.0
@export_range(0, 100) var energy: float = 100.0

# Finanse
@export var salary: int = 100

# Praca
@export var is_hired: bool = false
@export var workplace_id: int = -1
# Wspólny zasób stanowiska. Kopia używana w prognozie też korzysta z jego parametrów.
const Gear = preload("res://Skrypty/station_gear.gd")
@export_storage var station: Gear
var travelling := false


func work_speed() -> float:
	return speed_at(station.speed() if station else 1.0)


func speed_at(pc_speed: float) -> float:
	var factor := 1.15 if personality == Personality.DRIVE else 1.0
	if personality == Personality.FOCUS:
		factor = 1.10
	return factor * pc_speed


func seconds_left(duration: float) -> float:
	return maxf(0.0, duration - job_seconds) / work_speed()


func has_workplace() -> bool:
	return workplace_id >= 0


func is_working() -> bool:
	return has_workplace() and not on_auto_break and not on_break


func working() -> bool:
	# Przydział jest ważny podczas marszu, ale komputer jeszcze nie pracuje.
	return is_working() and not travelling


func is_tired() -> bool:
	return energy < 30.0
