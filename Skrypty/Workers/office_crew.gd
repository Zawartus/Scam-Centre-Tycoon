extends RefCounted

# Trasy, kolejki i postacie obsługuje wyłącznie office_walks.gd.
# Kontroler przerw nie tworzy drugiego aktora i nie zwiększa liczników pracy.
func sync_breaks(game) -> void:
	if game.moving_furniture:
		return
	var changed := false
	for worker in WorkerManager.employees:
		if not worker.has_workplace() or not worker.auto_breaks_enabled or worker.on_break:
			continue
		if worker.on_auto_break and worker.energy >= WorkerData.RESUME_ENERGY - 0.000001:
			game._resume_work(worker, game.get_worker_workplace(worker))
			changed = true
		elif not worker.on_auto_break and worker.energy <= WorkerData.BREAK_ENERGY + 0.000001:
			var desk: Sprite2D = game.get_worker_workplace(worker)
			if desk:
				worker.on_auto_break = true
				game.walks.depart(worker, desk)
				changed = true
	if changed:
		game._refresh_comfort(true)
