extends Node
func _ready():
	SaveManager.data["level_stars"] = {"1":3,"2":3,"3":3,"4":3,"5":3}
	SaveManager.data["stars_spent"] = 0
	SaveManager.data["ny_stage"] = 0
	var s = load("res://scenes/event/ny_event.tscn").instantiate()
	add_child(s)
	await get_tree().create_timer(0.3).timeout
	for i in 5:
		s._on_upgrade()
		await get_tree().create_timer(0.8).timeout
		print("stage ", s.stage, " free ", SaveManager.stars_free())
	var ok = s.stage == 4 and SaveManager.data["ny_stage"] == 4 and SaveManager.stars_free() == 15 - 3 - 6 - 9 + 0 + 0 or s.stage == 3
	print("ИТОГ: stage=", s.stage, " free=", SaveManager.stars_free())
	get_tree().quit()
