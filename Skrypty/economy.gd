extends RefCounted

signal changed
signal mistake(worker: WorkerData, lost_morale: int, heat_gain: int)
const HEAT_MIN := 8
const HEAT_MAX := 16
const MORALE_LOSS := 15
const HEAT_REPORT := 10
const HEAT_NIGHT := 12
const HEAT_LIMIT := 100
const HEAT_RESET := 20
const BRIBE := 500
var jailed := false
var rng := RandomNumberGenerator.new()
var heat := 0
var fines := 0
signal completed(worker: WorkerData, amount: int)
signal day_closed(day_number: int, net: int, payroll: int)

const START := 750
const DAY_SECONDS := 60.0
const SPEEDS := ["Spokojnie", "Normalnie", "Sprint"]
const EFFORT := [1, 2, 4]
const RATE := [0.86, 1.0, 1.24]
const NIGHT_REST := 24

signal office_grew(amount: int, old_level: int)
const OfficeProgress = preload("res://Skrypty/office_progress.gd")
var office := OfficeProgress.new()
var cases: Dictionary = preload("res://Scripts/case_catalog.gd").build()
var talents := preload("res://Scripts/talent_progress.gd").new()
var balance := START
var day := 1
var elapsed := 0.0
var pace := 1
var sales := 0
var bonuses := 0
var purchases := 0
var resale := 0
var accrued_wages := 0.0
var history: Array[int] = []


func office_level() -> int:
	return office.level()


func sync_office(counts: Vector3i) -> void:
	var previous := office.level()
	var earned := office.sync(counts)
	if earned > 0:
		office_grew.emit(earned, previous)
	changed.emit()


func set_pace(index: int) -> void:
	if index >= 0 and index < SPEEDS.size():
		pace = index
		changed.emit()


func base_rate(worker: WorkerData) -> float:
	var skill := (worker.sila_perswazji + worker.praca_pod_presja) / 200.0
	var quality := 0.65 + worker.komfort * 0.004 + worker.hapiness * 0.003
	var focus := 0.6 + worker.energy * 0.004
	var ranks := talents.ranks
	var multiplier := 1.0 + 0.04 * ranks[0]
	if pace == 2:
		multiplier *= 1.0 + 0.15 * ranks[2]
	if worker.komfort >= 70:
		multiplier *= 1.0 + 0.15 * ranks[3]
	var extra := ranks[1] if worker.energy >= 60 else 0
	return ((10.0 + 15.0 * skill) * quality * focus * RATE[pace] * multiplier + extra) * worker.work_speed() / 5.0


func mistake_chance(w: WorkerData) -> float:
	var pressure := (100 - w.praca_pod_presja) * 0.001
	var fatigue := (100.0 - w.energy) * 0.001
	var morale := (100.0 - w.hapiness) * 0.0005
	var rush: float = [-0.03, 0.0, 0.06][pace]
	return clampf(0.05 + pressure + fatigue + morale + rush, 0.02, 0.36)


func night_rest() -> int:
	return NIGHT_REST + 4 * talents.ranks[5]


func payroll(seconds := 0.0) -> int:
	return roundi(accrued_wages + seconds * WorkerManager.get_total_daily_salary() / DAY_SECONDS)


# Ta sama funkcja obsługuje bieżącą pracę i kopię pracownika w prognozie.
func _simulate(w: WorkerData, seconds: float, live: bool) -> int:
	var scenario: ScamDefinition = cases.get(w.scam_id)
	var paid := 0
	var drain: float = EFFORT[pace] / 5.0 * w.energy_use()
	if not w.is_working():
		var recovery := (3.0 + 3.0 * talents.ranks[6]) / 5.0
		if w.personality == WorkerData.Personality.RESILIENCE:
			recovery *= 1.5
		w.energy = minf(100.0, w.energy + recovery * seconds)
		w.hapiness = minf(100.0, w.hapiness + seconds / 5.0)
		return 0
	# Decyduje koniec rzeczywistej trasy, także gdy gracz przestawił biurko.
	if live and w.travelling:
		return 0
	while seconds > 0.000001:
		# Przy zerowej energii nadal płynie czas pracy. Zmęczenie obniża przychód.
		var dt := minf(seconds, 1.0)
		if scenario:
			dt = minf(dt, w.seconds_left(scenario.duration_seconds))
		w.job_income += base_rate(w) * dt
		w.practice(dt)
		w.energy = maxf(0.0, w.energy - drain * dt)
		var mood := 1.0 if w.komfort >= 70 else (-1.0 if w.komfort < 50 else 0.0)
		if w.energy < 30:
			mood -= 1.0
		w.hapiness = clampf(w.hapiness + mood * dt / 5.0, 0.0, 100.0)
		if scenario:
			# Postęp w sekundach bazowych nie zmienia się przy wymianie sprzętu.
			w.job_seconds += dt * w.work_speed()
			if w.job_seconds >= scenario.duration_seconds - 0.000001:
				var payout := roundi(w.job_income) + scenario.completion_bonus
				var risk := mistake_chance(w)
				w.job_seconds = 0.0
				w.job_income = 0.0
				if not live:
					# Prognoza to wartość oczekiwana. Otwieranie panelu nie zużywa losowań.
					paid += roundi(payout * (1.0 - risk))
				elif rng.randf() < risk:
					w.last_payout = 0
					w.mistakes += 1
					var before := roundi(w.hapiness)
					w.hapiness = maxf(0.0, w.hapiness - MORALE_LOSS)
					var gain := add_heat(rng.randi_range(HEAT_MIN, HEAT_MAX))
					mistake.emit(w, before - roundi(w.hapiness), gain)
				else:
					w.last_payout = payout
					w.completed += 1
					paid += payout
					completed.emit(w, payout)
		else:
			var whole := floori(w.job_income)
			w.job_income -= whole
			paid += whole
		seconds -= dt
	w.earned_total += paid
	return paid


func blocked() -> bool:
	return heat >= HEAT_LIMIT or jailed


func add_heat(points: int) -> int:
	var gain := clampi(points, 0, HEAT_LIMIT - heat)
	heat += gain
	return gain


func pay_bribe() -> bool:
	if jailed or heat < HEAT_LIMIT or balance < BRIBE:
		return false
	balance -= BRIBE
	fines += BRIBE
	heat = HEAT_RESET
	changed.emit()
	return true


func refuse_bribe() -> void:
	if heat >= HEAT_LIMIT and not jailed:
		jailed = true
		changed.emit()


func projected_net() -> int:
	var left := DAY_SECONDS - elapsed
	var net := sales + bonuses + resale - purchases - fines + recovery_income(ceili(left)) - payroll(left)
	for worker in WorkerManager.employees:
		if worker.has_workplace():
			var copy := worker.duplicate() as WorkerData
			net += _simulate(copy, left, false)
	return net


func purchase(price: int) -> bool:
	if price < 0 or price > balance:
		return false
	balance -= price
	purchases += price
	changed.emit()
	return true


func sell_price(price: int) -> int:
	return roundi(price * 0.6)


func sell(price: int) -> void:
	var refund := sell_price(price)
	resale += refund
	balance += refund
	changed.emit()


func add_bonus(amount: int) -> void:
	bonuses += amount
	balance += amount
	changed.emit()


func recovery_income(seconds := 1) -> int:
	# Bez stanowisk właściciel dorabia tylko do ceny pierwszego biurka.
	if WorkerManager.workplace_capacity == 0:
		for item in CatalogManager.furniture_list:
			if item.worker_slots > 0:
				return clampi(item.price - balance, 0, 5 * seconds)
	return 0


func advance(delta: float) -> void:
	var work := 0
	var refresh := false
	while delta > 0.0 and not blocked():
		var dt := minf(minf(delta, 1.0), DAY_SECONDS - elapsed)
		var was := floori(elapsed)
		elapsed += dt
		delta -= dt
		var earned := recovery_income(floori(elapsed) - was)
		for worker in WorkerManager.employees:
			var previous := floori(worker.work_seconds)
			var mistakes: int = worker.mistakes
			var paid := _simulate(worker, dt, true)
			work += floori(worker.work_seconds) - previous
			earned += paid
			if worker.mistakes != mistakes or (paid > 0 and not worker.scam_id.is_empty()):
				refresh = true
		accrued_wages += dt * WorkerManager.get_total_daily_salary() / DAY_SECONDS
		sales += earned
		balance += earned
		refresh = refresh or floori(elapsed) != was
		if elapsed >= DAY_SECONDS:
			_close_day()
	if work > 0:
		talents.record_work(work)
	if refresh:
		changed.emit()
		WorkerManager.worker_stats_changed.emit()


func _close_day() -> void:
	var wages := payroll()
	balance -= wages
	var net := sales + bonuses + resale - purchases - fines - wages
	if not blocked():
		heat = maxi(0, heat - HEAT_NIGHT)
	fines = 0
	history.append(net)
	if history.size() > 7:
		history.pop_front()
	for worker in WorkerManager.employees:
		if worker.on_break or worker.on_auto_break:
			worker.energy = minf(100.0, worker.energy + night_rest())
	day += 1
	elapsed = 0.0
	sales = 0
	bonuses = 0
	purchases = 0
	resale = 0
	accrued_wages = 0.0
	day_closed.emit(day - 1, net, wages)


func snapshot() -> Dictionary:
	return {
		"office": office.snapshot(), "talents": talents.snapshot(), "heat": heat, "fines": fines,
		"balance": balance, "day": day, "elapsed": elapsed, "pace": pace,
		"sales": sales, "bonuses": bonuses, "purchases": purchases,
		"resale": resale, "accrued_wages": accrued_wages, "history": history.duplicate()
	}


func restore(data: Dictionary) -> void:
	jailed = false
	office.restore(data.office)
	heat = int(data.get("heat", 0))
	fines = int(data.get("fines", 0))
	talents.restore(data.talents)
	balance = int(data.balance)
	day = int(data.day)
	elapsed = float(data.elapsed)
	pace = int(data.pace)
	sales = int(data.sales)
	bonuses = int(data.bonuses)
	purchases = int(data.purchases)
	resale = int(data.resale)
	accrued_wages = float(data.accrued_wages)
	history.clear()
	for value in data.history:
		history.append(int(value))
	changed.emit()
