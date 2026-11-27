extends Node
## Autoload (Project Settings → Globals → Autoload, nazwa: ScamManager).

signal scam_unlocked(def: ScamDefinition)
signal scam_finished(def: ScamDefinition, reported: bool, payout: int, suspicion: int)

## id scamu -> true (do zapisu w save'ie)
var unlocked: Dictionary = {}

var money: int = 0  # podmień na swój system pieniędzy


func is_unlocked(def: ScamDefinition) -> bool:
	return unlocked.has(def.id)


## Pierwszy raz: interaktywna sekwencja. Zwraca ScamEncounter, którego słucha UI.
func start_encounter(def: ScamDefinition) -> ScamEncounter:
	var enc := ScamEncounter.new(def)
	enc.finished.connect(_on_encounter_finished.bind(def))
	return enc


func _on_encounter_finished(reported: bool, payout: int, suspicion: int, def: ScamDefinition) -> void:
	if not reported:
		money += payout
		if not is_unlocked(def):
			unlocked[def.id] = true
			scam_unlocked.emit(def)
	scam_finished.emit(def, reported, payout, suspicion)
