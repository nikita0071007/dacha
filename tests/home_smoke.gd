extends Node
## godot --headless --path . res://tests/home_smoke.tscn : экран «Моя дача» и улучшение дачи за звёзды.

func _ready() -> void:
	SaveManager.data["level_stars"] = {"1": 2, "2": 2}
	SaveManager.data["stars_spent"] = 0
	SaveManager.data["home_stage"] = 1
	var h = load("res://scenes/home/home.tscn").instantiate()
	add_child(h)
	await get_tree().process_frame
	h._on_upgrade()
	await get_tree().create_timer(1.3).timeout
	var ok: bool = h.stage == 2 and int(SaveManager.data["stars_spent"]) == 3 and h.stars_free() == 1
	h._on_upgrade()
	await get_tree().create_timer(0.3).timeout
	ok = ok and h.stage == 2
	print("стадия: ", h.stage, ", звёзд свободно: ", h.stars_free())
	print("ИТОГ: всё хорошо" if ok else "ИТОГ: ОШИБКА")
	get_tree().quit(0)
