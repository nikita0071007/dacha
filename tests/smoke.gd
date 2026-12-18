extends Node
## godot --headless --path . res://tests/smoke.tscn : грузит экран уровня и играет ходы.

func _ready() -> void:
	var lvl = load("res://scenes/levels/level.tscn").instantiate()
	add_child(lvl)
	await get_tree().process_frame
	await get_tree().process_frame
	var played := 0
	for r in BoardModel.ROWS:
		for c in BoardModel.COLS:
			for d in [Vector2i(1, 0), Vector2i(0, 1)]:
				var a := Vector2i(c, r)
				var b: Vector2i = a + d
				if played >= 3 or lvl.busy or not (lvl.model.is_tile(a) and lvl.model.is_tile(b)):
					continue
				if lvl.model.try_swap(a, b):
					lvl.model.try_swap(a, b) if false else lvl.model._swap_cells(a, b)
					lvl._try_swap(a, b)
					played += 1
					for i in 40:
						await get_tree().create_timer(0.05).timeout
	lvl._on_tool("basket")
	lvl._use_tool_test() if lvl.has_method("_use_tool_test") else null
	for i in 80:
		await get_tree().create_timer(0.05).timeout
	var cnt := 0
	for r in BoardModel.ROWS:
		for c in BoardModel.COLS:
			if lvl.model.cells[r][c] != BoardModel.EMPTY:
				cnt += 1
	print("занято клеток: ", cnt, ", узлов: ", lvl.tile_nodes.size(), ", busy: ", lvl.busy, ", матчей нет: ", lvl.model.find_matches().is_empty())
	print("сыграно ходов: ", played, ", осталось ходов: ", lvl.moves_left)
	print("ИТОГ: экран уровня работает" if played > 0 else "ИТОГ: ход не найден")
	get_tree().quit(0)
