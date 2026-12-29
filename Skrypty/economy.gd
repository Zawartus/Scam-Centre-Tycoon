extends RefCounted

signal changed
signal fine_paid(amount: int)
const HEAT_CALL := 4
const HEAT_REPORT := 10
const HEAT_NIGHT := 12
const HEAT_LIMIT := 100
const HEAT_RESET := 40
const FINE := 150
var heat := 0
var fines := 0
signal completed(worker: WorkerData, amount: int)
signal day_closed(day_number: int, net: int, payroll: int)

const START := 1000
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


func night_rest() -> int:
	return NIGHT_REST + 4 * talents.ranks[5]


func payroll(seconds := 0.0) -> int:
	return roundi(accrued_wages + seconds * WorkerManager.get_total_daily_salary() / DAY_SECONDS)


# Ta sama funkcja obsługuje bieżącą pracę i kopię pracownika w prognozie.
func _simulate(w: WorkerData, seconds: float, live: bool) -> int:
	var scenario: ScamDefinition = cases.get(w.scam_id)
	var paid := 0
	var drain: float = EFFORT[pace] / 5.0 * w.energy_use()
	if w.on_break:
		var recovery := (3.0 + 3.0 * talents.ranks[6]) / 5.0
		if w.personality == WorkerData.Personality.RESILIENCE:
			recovery *= 1.5
		w.energy = minf(100.0, w.energy + recovery * seconds)
		w.hapiness = minf(100.0, w.hapiness + seconds / 5.0)
		return 0
	if not w.has_workplace():
		return 0
	var walking := minf(w.walk_left, seconds)
	w.walk_left -= walking
	seconds -= walking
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
				w.last_payout = roundi(w.job_income) + scenario.completion_bonus
				w.completed += 1
				paid += w.last_payout
				w.job_seconds = 0.0
				w.job_income = 0.0
				if live:
					add_heat(HEAT_CALL)
					completed.emit(w, w.last_payout)
		else:
			var whole := floori(w.job_income)
			w.job_income -= whole
			paid += whole
		seconds -= dt
	w.earned_total += paid
	return paid


func _fine_count(points: int) -> int:
	if points < HEAT_LIMIT:
		return 0
	return 1 + floori(float(points - HEAT_LIMIT) / (HEAT_LIMIT - HEAT_RESET))


func add_heat(points: int) -> void:
	heat += points
	var count := _fine_count(heat)
	if count > 0:
		var fee := count * FINE
		heat -= count * (HEAT_LIMIT - HEAT_RESET)
		balance -= fee
		fines += fee
		fine_paid.emit(fee)


func projected_net() -> int:
	var left := DAY_SECONDS - elapsed
	var net := sales + bonuses + resale - purchases - fines + recovery_income(ceili(left)) - payroll(left)
	var projected_heat := heat
	for worker in WorkerManager.employees:
		if worker.has_workplace():
			var copy := worker.duplicate() as WorkerData
			net += _simulate(copy, left, false)
			projected_heat += (copy.completed - worker.completed) * HEAT_CALL
	return net - _fine_count(projected_heat) * FINE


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
	while delta > 0.0:
		var dt := minf(delta, DAY_SECONDS - elapsed)
		var was := floori(elapsed)
		elapsed += dt
		delta -= dt
		var earned := recovery_income(floori(elapsed) - was)
		for worker in WorkerManager.employees:
			var previous := floori(worker.work_seconds)
			var paid := _simulate(worker, dt, true)
			work += floori(worker.work_seconds) - previous
			earned += paid
			if paid > 0 and not worker.scam_id.is_empty():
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
	heat = maxi(0, heat - HEAT_NIGHT)
	fines = 0
	history.append(net)
	if history.size() > 7:
		history.pop_front()
	for worker in WorkerManager.employees:
		if worker.on_break:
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
