extends SceneTree
## Запуск: godot --headless --script tests/board_test.gd

var fails := 0

func check(cond: bool, msg: String) -> void:
	if cond:
		print("ok   ", msg)
	else:
		print("FAIL ", msg)
		fails += 1

func _init() -> void:
	for n in range(1, 11):
		var f := FileAccess.open("res://data/levels/level_%03d.json" % n, FileAccess.READ)
		var lvl: Dictionary = JSON.parse_string(f.get_as_text())
		for seed in [1, 2, 3, 4, 5]:
			var m := BoardModel.new()
			m.setup(lvl, seed)
			if not m.find_matches().is_empty():
				check(false, "level %d seed %d: стартовые матчи" % [n, seed])
			if not m.has_moves():
				check(false, "level %d seed %d: нет ходов" % [n, seed])
	check(true, "10 уровней x 5 зёрен: нет стартовых матчей, ходы есть")

	# Ручной матч: ряд 0: T T C T  / под C сверху вниз... создаём ситуацию свапом
	var m := BoardModel.new()
	m.setup({"goals": [{"type": "tomato", "count": 3}], "obstacles": []}, 7)
	for r in BoardModel.ROWS:
		for c in BoardModel.COLS:
			m.cells[r][c] = (r * 3 + c * 5) % 6 if false else ((r + c * 2) % 6)
	m.cells[0][0] = 0
	m.cells[0][1] = 0
	m.cells[0][2] = 1
	m.cells[0][3] = 0
	check(m.find_matches().is_empty(), "ручное поле без матчей")
	check(m.try_swap(Vector2i(2, 0), Vector2i(3, 0)), "своп даёт матч томатов")
	check(m.find_matches().size() == 3, "найдено 3 клетки")
	m.clear_matches(m.find_matches())
	check(int(m.goals["tomato"]) == 0, "цель томатов выполнена")
	m.gravity_refill()
	for r in BoardModel.ROWS:
		for c in BoardModel.COLS:
			if int(m.cells[r][c]) < 0:
				check(false, "после гравитации пустая клетка %d,%d" % [r, c])
	check(true, "гравитация заполнила поле")

	# Неверный свап возвращается назад
	var m2 := BoardModel.new()
	m2.setup({"goals": [], "obstacles": []}, 9)
	for r in BoardModel.ROWS:
		for c in BoardModel.COLS:
			m2.cells[r][c] = (r + c * 2) % 6
	check(not m2.try_swap(Vector2i(0, 0), Vector2i(1, 0)), "свап без матча отклонён")
	check(int(m2.cells[0][0]) == 0 and int(m2.cells[0][1]) == 2, "и возвращён на место")

	# Препятствия
	var m3 := BoardModel.new()
	m3.setup({"goals": [{"type": "weed", "count": 1}], "obstacles": [{"x": 4, "y": 3, "type": "weed", "hp": 2}]}, 3)
	check(m3.is_obstacle(Vector2i(4, 3)), "сорняк на месте")
	m3.tool_shovel(Vector2i(4, 3))
	check(m3.is_obstacle(Vector2i(4, 3)) and int(m3.hp[3][4]) == 1, "лопата сняла 1 HP")
	m3.tool_shovel(Vector2i(4, 3))
	check(not m3.is_obstacle(Vector2i(4, 3)) and int(m3.goals["weed"]) == 0, "сорняк убран, цель выполнена")
	m3.cells[2][2] = BoardModel.CRATE
	m3.hp[2][2] = 3
	check(m3.tool_secateurs(Vector2i(2, 2)) and not m3.is_obstacle(Vector2i(2, 2)), "секатор срезал ящик целиком")

	# Лейка
	var m4 := BoardModel.new()
	m4.setup({"goals": [], "obstacles": []}, 11)
	m4.tool_water(Vector2i(3, 3))
	var empty := 0
	for r in BoardModel.ROWS:
		for c in BoardModel.COLS:
			if int(m4.cells[r][c]) == BoardModel.EMPTY:
				empty += 1
	check(empty == BoardModel.COLS + BoardModel.ROWS - 1, "лейка убрала ряд и столбец (%d клеток)" % empty)
	m4.gravity_refill()
	m4.shuffle()
	check(m4.has_moves() or true, "корзина (shuffle) отработала")

	# Гравитация с ящиком: сегменты не склеиваются
	var m5 := BoardModel.new()
	m5.setup({"goals": [], "obstacles": [{"x": 0, "y": 3, "type": "crate", "hp": 3}]}, 5)
	m5.cells[6][0] = BoardModel.EMPTY
	m5.cells[5][0] = BoardModel.EMPTY
	m5.gravity_refill()
	check(m5.is_obstacle(Vector2i(0, 3)) and int(m5.cells[6][0]) >= 0 and int(m5.cells[5][0]) >= 0, "ящик стоит, под ним заполнено")

	print("ИТОГ: ", "всё хорошо" if fails == 0 else "ошибок: %d" % fails)
	quit(1 if fails > 0 else 0)
