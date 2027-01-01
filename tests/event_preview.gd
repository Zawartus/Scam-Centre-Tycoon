extends Node

func _ready() -> void:
	Days.set_process(false)
	await get_tree().process_frame
	await get_tree().process_frame
	var e = Days.events
	e.catalog = preload("res://tests/events.gd").DEMO
	Days.police.enabled = false
	for id in ["coffee", "garden", "press", "parcel"]:
		Days.end_day()
		var hud = get_node("../HUD/Toolbar/DayHUD")
		hud.get_node("DaySummary").queue_free()
		await get_tree().process_frame
		e.selected = id
		e.check(1, false)
		if id != "parcel":
			var panel = hud.get_child(-1)
			panel._choose(0)
			panel._continue()
			await get_tree().process_frame
