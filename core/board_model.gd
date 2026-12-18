class_name BoardModel
extends RefCounted
## Чистая модель поля 8x7 (без нод): матчи, гравитация, препятствия, инструменты.

const COLS := 8
const ROWS := 7
const KIND_NAMES: Array[String] = ["tomato", "carrot", "pepper", "cabbage", "beet", "cucumber"]
const EMPTY := -1
const CRATE := -2
const WEED := -3
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var cells: Array = []   # cells[row][col]: вид овоща 0..5, EMPTY, CRATE или WEED
var hp: Array = []      # hp[row][col]: прочность препятствия
var goals: Dictionary = {}   # ключ ("tomato", "weed", "crate") -> сколько осталось
var rng := RandomNumberGenerator.new()

func setup(level: Dictionary, seed_value: int = 0) -> void:
	if seed_value != 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	goals.clear()
	for g in level.get("goals", []):
		goals[String(g["type"])] = int(g["count"])
	cells = []
	hp = []
	for r in ROWS:
		var row: Array = []
		var hrow: Array = []
		for c in COLS:
			row.append(EMPTY)
			hrow.append(0)
		cells.append(row)
		hp.append(hrow)
	for o in level.get("obstacles", []):
		var t: int = CRATE if String(o["type"]) == "crate" else WEED
		var x := int(o["x"])
		var y := int(o["y"])
		if x < 0 or x >= COLS or y < 0 or y >= ROWS:
			continue
		cells[y][x] = t
		hp[y][x] = int(o.get("hp", 3 if t == CRATE else 2))
	_fill_initial()
	var tries := 0
	while not has_moves() and tries < 50:
		shuffle()
		tries += 1

func in_bounds(p: Vector2i) -> bool:
	return p.x >= 0 and p.x < COLS and p.y >= 0 and p.y < ROWS

func is_tile(p: Vector2i) -> bool:
	return in_bounds(p) and int(cells[p.y][p.x]) >= 0

func is_obstacle(p: Vector2i) -> bool:
	return in_bounds(p) and int(cells[p.y][p.x]) <= CRATE

func _fill_initial() -> void:
	for r in ROWS:
		for c in COLS:
			if cells[r][c] != EMPTY:
				continue
			var k := rng.randi_range(0, KIND_NAMES.size() - 1)
			var guard := 0
			while guard < 20 and _would_match(r, c, k):
				k = rng.randi_range(0, KIND_NAMES.size() - 1)
				guard += 1
			cells[r][c] = k

func _would_match(r: int, c: int, k: int) -> bool:
	if c >= 2 and cells[r][c - 1] == k and cells[r][c - 2] == k:
		return true
	if r >= 2 and cells[r - 1][c] == k and cells[r - 2][c] == k:
		return true
	return false

## Все клетки, входящие в ряды из трёх и более одинаковых овощей.
func find_matches() -> Dictionary:
	var m := {}
	for r in ROWS:
		var c := 0
		while c < COLS:
			var k: int = cells[r][c]
			if k < 0:
				c += 1
				continue
			var e := c
			while e + 1 < COLS and cells[r][e + 1] == k:
				e += 1
			if e - c >= 2:
				for x in range(c, e + 1):
					m[Vector2i(x, r)] = true
			c = e + 1
	for c2 in COLS:
		var r2 := 0
		while r2 < ROWS:
			var k2: int = cells[r2][c2]
			if k2 < 0:
				r2 += 1
				continue
			var e2 := r2
			while e2 + 1 < ROWS and cells[e2 + 1][c2] == k2:
				e2 += 1
			if e2 - r2 >= 2:
				for y in range(r2, e2 + 1):
					m[Vector2i(c2, y)] = true
			r2 = e2 + 1
	return m

func _swap_cells(a: Vector2i, b: Vector2i) -> void:
	var t = cells[a.y][a.x]
	cells[a.y][a.x] = cells[b.y][b.x]
	cells[b.y][b.x] = t

## Меняет соседние овощи местами. Если матча нет, возвращает всё назад и даёт false.
func try_swap(a: Vector2i, b: Vector2i) -> bool:
	if not is_tile(a) or not is_tile(b):
		return false
	if abs(a.x - b.x) + abs(a.y - b.y) != 1:
		return false
	_swap_cells(a, b)
	if find_matches().is_empty():
		_swap_cells(a, b)
		return false
	return true

func _count_goal(key: String) -> void:
	if goals.has(key):
		goals[key] = maxi(0, int(goals[key]) - 1)

## Убирает найденные матчи, считает цели, бьёт соседние препятствия.
func clear_matches(m: Dictionary) -> void:
	var hit := {}
	for p in m:
		var v: Vector2i = p
		var k: int = cells[v.y][v.x]
		if k >= 0:
			_count_goal(KIND_NAMES[k])
		cells[v.y][v.x] = EMPTY
		for d in DIRS:
			var q: Vector2i = v + d
			if is_obstacle(q):
				hit[q] = true
	for q in hit:
		damage(q, 1)

func damage(p: Vector2i, amount: int) -> void:
	if not is_obstacle(p):
		return
	hp[p.y][p.x] = int(hp[p.y][p.x]) - amount
	if int(hp[p.y][p.x]) <= 0:
		_count_goal("weed" if cells[p.y][p.x] == WEED else "crate")
		cells[p.y][p.x] = EMPTY
		hp[p.y][p.x] = 0

## Овощи падают вниз, пустое сверху заполняется новыми. Препятствия не двигаются.
## Возвращает список движений [столбец, строка_откуда, строка_куда] для анимации (новые овощи падают с отрицательных строк).
func gravity_refill() -> Array:
	var moves: Array = []
	for c in COLS:
		var r := ROWS - 1
		while r >= 0:
			if int(cells[r][c]) <= CRATE:
				r -= 1
				continue
			var bottom := r
			var top := r
			while top - 1 >= 0 and int(cells[top - 1][c]) > CRATE:
				top -= 1
			var tiles: Array = []
			var from_ys: Array = []
			for y in range(bottom, top - 1, -1):
				if int(cells[y][c]) >= 0:
					tiles.append(cells[y][c])
					from_ys.append(y)
			var y2 := bottom
			for i in tiles.size():
				cells[y2][c] = tiles[i]
				if from_ys[i] != y2:
					moves.append([c, from_ys[i], y2])
				y2 -= 1
			var fill_bottom := y2
			while y2 >= top:
				cells[y2][c] = rng.randi_range(0, KIND_NAMES.size() - 1)
				moves.append([c, top - 1 - (fill_bottom - y2), y2])
				y2 -= 1
			r = top - 1
	return moves

func has_moves() -> bool:
	for r in ROWS:
		for c in COLS:
			var a := Vector2i(c, r)
			if not is_tile(a):
				continue
			for b in [Vector2i(c + 1, r), Vector2i(c, r + 1)]:
				if not is_tile(b):
					continue
				_swap_cells(a, b)
				var ok := not find_matches().is_empty()
				_swap_cells(a, b)
				if ok:
					return true
	return false

## Возвращает пару клеток, обмен которых даёт ряд, или пустой массив.
func find_hint() -> Array:
	for r in ROWS:
		for c in COLS:
			var a := Vector2i(c, r)
			if not is_tile(a):
				continue
			for b in [Vector2i(c + 1, r), Vector2i(c, r + 1)]:
				if not is_tile(b):
					continue
				_swap_cells(a, b)
				var ok := not find_matches().is_empty()
				_swap_cells(a, b)
				if ok:
					return [a, b]
	return []

## Перемешивает овощи на месте (корзина или тупик).
func shuffle() -> void:
	var positions: Array[Vector2i] = []
	var kinds: Array = []
	for r in ROWS:
		for c in COLS:
			if int(cells[r][c]) >= 0:
				positions.append(Vector2i(c, r))
				kinds.append(cells[r][c])
	for attempt in 60:
		for i in range(kinds.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var t = kinds[i]
			kinds[i] = kinds[j]
			kinds[j] = t
		for i in positions.size():
			cells[positions[i].y][positions[i].x] = kinds[i]
		if find_matches().is_empty() and has_moves():
			return

# ---------- Инструменты ----------

## Лейка: убирает весь ряд и весь столбец выбранной клетки.
func tool_water(p: Vector2i) -> void:
	if not in_bounds(p):
		return
	var line := {}
	for c in COLS:
		line[Vector2i(c, p.y)] = true
	for r in ROWS:
		line[Vector2i(p.x, r)] = true
	var hit := {}
	for q in line:
		var v: Vector2i = q
		if is_tile(v):
			_count_goal(KIND_NAMES[int(cells[v.y][v.x])])
			cells[v.y][v.x] = EMPTY
		elif is_obstacle(v):
			hit[v] = true
	for q in hit:
		damage(q, 1)

## Лопата: убирает одну фишку или бьёт препятствие.
func tool_shovel(p: Vector2i) -> void:
	if is_tile(p):
		_count_goal(KIND_NAMES[int(cells[p.y][p.x])])
		cells[p.y][p.x] = EMPTY
	elif is_obstacle(p):
		damage(p, 1)

## Секатор: полностью срезает одно препятствие (сорняк или ящик).
func tool_secateurs(p: Vector2i) -> bool:
	if not is_obstacle(p):
		return false
	damage(p, int(hp[p.y][p.x]))
	return true

func goals_done() -> bool:
	for k in goals:
		if int(goals[k]) > 0:
			return false
	return true
