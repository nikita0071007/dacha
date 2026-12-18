extends SceneTree
## godot --headless --script tests/level_smoke.gd : грузит экран уровня, играет несколько ходов.

func _init() -> void:
	var sm = load("res://scripts/save_manager.gd").new()
	root.add_child(sm)
	sm.name = "SaveManager"
	var scene: PackedScene = load("res://scenes/levels/level.tscn")
	var lvl = scene.instantiate()
	root.add_child(lvl)
	await process_frame
	await process_frame
	var played := 0
	for r in BoardModel.ROWS:
		for c in BoardModel.COLS:
			for d in [Vector2i(1, 0), Vector2i(0, 1)]:
				var a := Vector2i(c, r)
				var b: Vector2i = a + d
				if lvl.model.is_tile(a) and lvl.model.is_tile(b) and played < 3 and not lvl.busy:
					var ok: bool = lvl.model.try_swap(a, b)
					if ok:
						lvl.model._swap_cells(a, b)  # откатить, сыграем через view
						lvl._try_swap(a, b)
						played += 1
						for i in 30:
							await create_timer(0.05).timeout
	print("сыграно ходов: ", played, " осталось ходов: ", lvl.moves_left)
	print("ИТОГ: экран уровня работает" if played > 0 else "ИТОГ: ход не найден")
	quit(0)
