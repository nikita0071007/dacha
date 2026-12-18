extends SceneTree
## Бот проходит уровни. Запуск: godot --headless --script tests/bot_test.gd -- <от> <до> <игр>
## random = случайные допустимые ходы (нижняя граница), greedy = лучший ход по прогрессу целей (опытный игрок).

func _clone(m: BoardModel) -> BoardModel:
	var c := BoardModel.new()
	c.cells = m.cells.duplicate(true)
	c.hp = m.hp.duplicate(true)
	c.goals = m.goals.duplicate(true)
	c.rng.state = m.rng.state
	return c

func _legal(m: BoardModel) -> Array:
	var res: Array = []
	for y in BoardModel.ROWS:
		for x in BoardModel.COLS:
			for d in [Vector2i(1, 0), Vector2i(0, 1)]:
				var a := Vector2i(x, y)
				var b: Vector2i = a + d
				if not m.in_bounds(b) or not m.is_tile(a) or not m.is_tile(b):
					continue
				m._swap_cells(a, b)
				var ok := not m.find_matches().is_empty()
				m._swap_cells(a, b)
				if ok:
					res.append([a, b])
	return res

func _apply(m: BoardModel, a: Vector2i, b: Vector2i) -> void:
	m.try_swap(a, b)
	while true:
		var mt := m.find_matches()
		if mt.is_empty():
			break
		m.clear_matches(mt)
		m.gravity_refill()

func _left(m: BoardModel) -> int:
	var s := 0
	for k in m.goals:
		s += int(m.goals[k])
	return s

func _play(lvl: Dictionary, seed_value: int, greedy: bool) -> bool:
	var m := BoardModel.new()
	m.setup(lvl, seed_value)
	var moves := int(lvl.get("moves", 20))
	var pick := RandomNumberGenerator.new()
	pick.seed = seed_value + 99
	while moves > 0 and not m.goals_done():
		var opts := _legal(m)
		if opts.is_empty():
			m.shuffle()
			continue
		var best: Array = opts[pick.randi() % opts.size()]
		if greedy:
			var bs := 1 << 30
			for o in opts:
				var c := _clone(m)
				_apply(c, o[0], o[1])
				var sc := _left(c) * 10 - _count_obst(c)
				if sc < bs:
					bs = sc
					best = o
		_apply(m, best[0], best[1])
		moves -= 1
		if not m.goals_done() and not m.has_moves():
			m.shuffle()
	return m.goals_done()

func _count_obst(m: BoardModel) -> int:
	return 0

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var from := int(args[0]); var to := int(args[1]); var games := int(args[2])
	for n in range(from, to + 1):
		var f := FileAccess.open("res://data/levels/level_%03d.json" % n, FileAccess.READ)
		var lvl: Dictionary = JSON.parse_string(f.get_as_text())
		var rw := 0
		var gw := 0
		for g in games:
			if _play(lvl, 1000 + g, false): rw += 1
			if _play(lvl, 1000 + g, true): gw += 1
		print("БОТ уровень %2d: ходов %2d | случайный %3d%% | умелый %3d%%" % [n, int(lvl["moves"]), rw * 100 / games, gw * 100 / games])
	quit()
