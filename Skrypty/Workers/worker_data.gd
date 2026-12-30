
extends Resource
class_name WorkerData

#opisowe rzeczy
@export var employee_id: int = 0
@export_range(16,100) var age: int = 25
@export var origin: String = "Polska"
@export var employee_name: String = "Nowy pracownik"
@export var job: String = "Bez stanowiska"
@export_multiline var description: String = "Od dzieciaka marzylem zeby zostac pracownikem w 
 waszym call center!"

#portret pracownika
@export var portrait: Texture2D

#Umiejętności
@export_range(0, 100) var praca_pod_presja: int = 50
@export_range(0, 100) var sila_perswazji: int = 50
@export_range(0, 100) var hapiness: float = 50.0

# Specjalizacja decyduje o tym, którą umiejętność rozwija praktyka.
const SPECIALTIES := ["Opanowanie", "Komunikatywność", "Wszechstronność"]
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
@export var on_break := false
@export_storage var report_bias := 10
@export_storage var hunger := 0.0
@export_storage var thirst := 0.0
@export_storage var bladder := 0.0
@export_storage var division := 0
@export_storage var raise_at := 900
@export_storage var upset := 0.0
@export_storage var rapport := 0.0
@export_storage var buddy := 0
@export_storage var inspiration := 0.0
@export_storage var supervised := false
@export_storage var activity := ""
@export_storage var boost := 1.0
var visit: Sprite2D


func level() -> int:
	return 1 + floori(work_seconds / SECONDS_PER_LEVEL)


func practice(seconds: float) -> void:
	var previous := level()
	work_seconds += seconds
	if level() > previous:
		praca_pod_presja = mini(100, praca_pod_presja + [2, 0, 1][specialty])
		sila_perswazji = mini(100, sila_perswazji + [0, 2, 1][specialty])


enum Personality { DRIVE, CALM, RESILIENCE, OPTIMISM, FOCUS, LAZY }
const TRAITS := ["Zapał", "Spokój", "Wytrwałość", "Optymizm", "Skupienie", "Leń"]
const EFFECTS := ["+15% tempa, +20% zużycia energii", "−20% zużycia energii", "+50% regeneracji na przerwie", "+10 do komfortu przy biurku", "+10% tempa pracy", "−12% tempa, −25% zużycia energii"]
@export var personality: int = Personality.FOCUS


func character_text() -> String:
	return "%s   •   %s" % [tr(TRAITS[personality]), tr(EFFECTS[personality])]


func report_chance() -> int:
	if hapiness >= 40 or not is_hired:
		return 0
	return clampi(report_bias + floori((40.0 - hapiness) / 2.0), 0, 100)


func energy_use() -> float:
	var factor := 1.0
	if personality == Personality.DRIVE:
		factor = 1.20
	elif personality == Personality.CALM:
		factor = 0.80
	elif personality == Personality.LAZY:
		factor = 0.75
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
@export_storage var walk_left := 0.0


func work_speed() -> float:
	return speed_at(station.speed() if station else 1.0)


func speed_at(pc_speed: float) -> float:
	var factor := 1.15 if personality == Personality.DRIVE else 1.0
	if personality == Personality.FOCUS:
		factor = 1.10
	return factor * pc_speed * boost * (0.88 if personality == Personality.LAZY else 1.0)


func seconds_left(duration: float) -> float:
	return maxf(0.0, duration - job_seconds) / work_speed()


func has_workplace() -> bool:
	return workplace_id >= 0

func working() -> bool:
	return has_workplace() and not on_break and walk_left <= 0.0
