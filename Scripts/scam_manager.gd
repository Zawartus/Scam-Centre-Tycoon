extends Node
## Autoload (Project Settings → Globals → Autoload, nazwa: ScamManager).

const MAX_ASSIGNED := 3

signal scam_unlocked(def: ScamDefinition)
signal scam_finished(def: ScamDefinition, reported: bool, payout: int, suspicion: int)

## id scamu -> true (do zapisu w save'ie)
var unlocked: Dictionary = {}

var economy := preload("res://Skrypty/economy.gd").new()
var money: int:
	get:
		return economy.balance


func is_unlocked(def: ScamDefinition) -> bool:
	return unlocked.has(def.id)


func available(def: ScamDefinition) -> bool:
	return not economy.blocked() and def.required_level <= economy.office_level() and not is_unlocked(def)


func assigned_count(id: String) -> int:
	var count := 0
	for person in WorkerManager.employees:
		if person.scam_id == id:
			count += 1
	return count


func assign(worker: WorkerData, id: String) -> bool:
	if economy.blocked() or not WorkerManager.employees.has(worker) or not worker.is_hired:
		return false
	if worker.scam_id == id:
		return true
	if not id.is_empty():
		if assigned_count(id) >= MAX_ASSIGNED:
			return false
		var def: ScamDefinition = economy.cases.get(id)
		if not def or not def.qualifies(worker) or not is_unlocked(def) or def.required_level > economy.office_level():
			return false
	worker.job_seconds = 0.0
	worker.job_income = 0.0
	worker.scam_id = id
	WorkerManager.worker_stats_changed.emit()
	economy.changed.emit()
	return true


## Pierwszy raz: interaktywna sekwencja. Zwraca ScamEncounter, którego słucha UI.
func start_encounter(def: ScamDefinition) -> ScamEncounter:
	if not def or not available(def) or def.steps.is_empty():
		return null
	var enc := ScamEncounter.new(def)
	enc.finished.connect(_on_encounter_finished.bind(def))
	return enc


func _on_encounter_finished(reported: bool, payout: int, suspicion: int, def: ScamDefinition) -> void:
	if not available(def):
		return
	economy.campaign.story.record(String(def.id),payout,economy.HEAT_REPORT if reported else ceili(suspicion / 10.0))
	if reported:
		economy.add_heat(economy.HEAT_REPORT)
		economy.changed.emit()
	else:
		unlocked[def.id] = true
		economy.add_bonus(payout)
		if def.required_level >= 8:
			economy.grant_xp(def.required_level * (10 if suspicion <= 10 else 6))
		scam_unlocked.emit(def)
	scam_finished.emit(def, reported, payout, suspicion)
