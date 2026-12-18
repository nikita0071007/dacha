extends Control
## Экран уровня по макету 02. Логика поля в core/board_model.gd, здесь только вид и ввод.
## Иконки овощей берутся из res://assets/veg/<вид>.png, если файл есть, иначе рисуется временная плитка.

const KIND_COLORS: Array[Color] = [Color("e0402f"), Color("f08a24"), Color("f2c230"), Color("7fbf4a"), Color("8a2f63"), Color("3f9a3a")]
const KIND_LETTERS: Array[String] = ["Т", "М", "П", "К", "С", "О"]
const KIND_RU: Dictionary = {"tomato": "томат", "carrot": "морковь", "pepper": "перец", "cabbage": "капуста", "beet": "свёкла", "cucumber": "огурец"}
const WOOD := Color("8a5a2f")
const WOOD_DARK := Color("5f3a1c")
const CREAM := Color("fbf1d6")
const BROWN := Color("4a2b12")

var level_no := 1
var level: Dictionary = {}
var model := BoardModel.new()
var moves_left := 0
var continued := false   # «+5 ходов за рекламу» только один раз за попытку
var busy := false
var hint_timer: Timer
var hint_tweens: Array = []
var tool_mode := ""
var tools := {"water": 3, "shovel": 3, "secateurs": 3, "basket": 3}
var selected := Vector2i(-1, -1)
var drag_from := Vector2i(-1, -1)
var drag_start := Vector2.ZERO

var board: Control
var cell := 60.0
var cell_nodes: Array = []
var tile_nodes := {}
var moves_label: Label
var goals_box: HBoxContainer
var bubble_label: Label
var tool_buttons := {}
var overlay: Control
var tex_cache := {}

func _ready() -> void:
	var pl := int(SaveManager.data.get("play_level", 0))
	level_no = pl if pl > 0 else int(SaveManager.data.get("level", 1))
	level = _load_level(level_no)
	moves_left = int(level.get("moves", 25))
	var bonus: Dictionary = SaveManager.data.get("bonus_tools", {})
	for k in bonus:
		if tools.has(k):
			tools[k] = int(tools[k]) + int(bonus[k])
	SaveManager.data["bonus_tools"] = {}
	SaveManager.save_game()
	model.setup(level)
	_build_ui()
	_redraw()
	_update_hud()
	AudioManager.play_music("level")
	var who := SaveManager.player_name()
	say(("%s, меняйте" % who if who != "" else "Меняйте") + " соседние овощи местами — свайпом или двумя касаниями.")
	_start_hint_timer()

func _load_level(n: int) -> Dictionary:
	var path := "res://data/levels/level_%03d.json" % n
	if not FileAccess.file_exists(path):
		path = "res://data/levels/level_%03d.json" % (((n - 1) % 30) + 1)
	var f := FileAccess.open(path, FileAccess.READ)
	var parsed = JSON.parse_string(f.get_as_text())
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}

func _tex(path: String) -> Texture2D:
	if not tex_cache.has(path):
		tex_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return tex_cache[path]

# ---------- Сборка экрана ----------

func _build_ui() -> void:
	var size_v := get_viewport_rect().size
	var W := size_v.x
	var H := size_v.y

	var bg := TextureRect.new()
	bg.texture = _tex("res://assets/backgrounds/level.png")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg)

	# Табличка названия игры
	var title := _panel(Rect2(W * 0.5 - 150, 4, 300, 69), Color("a8703a"), WOOD_DARK, 16)
	_skin_stretch(title, "res://assets/ui/plaque.png")
	_label(title, "Бабушкина дача 2.0", 24, Color("fff3d6"))
	add_child(title)

	# Зелёная лента «Уровень N»
	var ribbon := _panel(Rect2(W * 0.5 - 120, 72, 240, 52), Color("4fa832"), Color("2e6e1d"), 22)
	_skin_stretch(ribbon, "res://assets/ui/ribbon.png")
	_label(ribbon, "Уровень %d" % level_no, 22, Color.WHITE)
	add_child(ribbon)

	# Кнопка назад
	var back := Button.new()
	back.focus_mode = Control.FOCUS_NONE
	back.flat = true
	back.position = Vector2(8, 6)
	back.size = Vector2(56, 56)
	var back_tex := _tex("res://assets/ui/btn_back.png")
	if back_tex != null:
		var bt := TextureRect.new()
		bt.texture = back_tex
		bt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bt.stretch_mode = TextureRect.STRETCH_SCALE
		bt.size = back.size
		bt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		back.add_child(bt)
	else:
		back.text = "←"
	back.pressed.connect(_on_back)
	add_child(back)

	# Панель целей и окошко ходов
	var panel_y := 130.0
	var goals_panel := _panel(Rect2(12, panel_y, W - 24 - 110, 80), CREAM, WOOD, 18)
	_skin_nine(goals_panel, "res://assets/ui/panel_wide.png", 12)
	add_child(goals_panel)
	var gl := Label.new()
	gl.text = "Собрать:"
	gl.position = Vector2(12, 24)
	gl.add_theme_font_size_override("font_size", 20)
	gl.add_theme_color_override("font_color", BROWN)
	goals_panel.add_child(gl)
	goals_box = HBoxContainer.new()
	goals_box.position = Vector2(104, 8)
	goals_box.size = Vector2(goals_panel.size.x - 110, 64)
	goals_box.add_theme_constant_override("separation", 6)
	goals_panel.add_child(goals_box)

	var moves_panel := _panel(Rect2(W - 12 - 98, panel_y, 98, 80), CREAM, WOOD, 18)
	_skin_nine(moves_panel, "res://assets/ui/panel_small.png", 12)
	add_child(moves_panel)
	var ml := Label.new()
	ml.text = "Ходы:"
	ml.position = Vector2(0, 6)
	ml.size = Vector2(98, 24)
	ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ml.add_theme_font_size_override("font_size", 18)
	ml.add_theme_color_override("font_color", BROWN)
	moves_panel.add_child(ml)
	moves_label = Label.new()
	moves_label.position = Vector2(0, 28)
	moves_label.size = Vector2(98, 48)
	moves_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	moves_label.add_theme_font_size_override("font_size", 38)
	moves_label.add_theme_color_override("font_color", BROWN)
	moves_panel.add_child(moves_label)

	# Поле в деревянной рамке
	var pad := 28.0
	var frame_w := W - 12
	cell = floor((frame_w - pad * 2) / BoardModel.COLS)
	var board_w := cell * BoardModel.COLS
	var board_h := cell * BoardModel.ROWS
	var frame := Control.new()
	frame.position = Vector2((W - (board_w + pad * 2)) * 0.5, 218)
	frame.size = Vector2(board_w + pad * 2, board_h + pad * 2)
	add_child(frame)
	var bgp := ColorRect.new()
	bgp.color = Color("ead9ad")
	bgp.position = Vector2(pad - 2, pad - 2)
	bgp.size = Vector2(board_w + 4, board_h + 4)
	bgp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(bgp)
	var fr_tex := _tex("res://assets/ui/board_frame9.png")
	if fr_tex != null:
		var np := NinePatchRect.new()
		np.texture = fr_tex
		np.patch_margin_left = 27
		np.patch_margin_right = 27
		np.patch_margin_top = 27
		np.patch_margin_bottom = 27
		np.size = frame.size
		np.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(np)
	board = Control.new()
	board.position = Vector2(pad, pad)
	board.size = Vector2(board_w, board_h)
	board.clip_contents = true
	board.gui_input.connect(_board_input)
	frame.add_child(board)
	var frame_bottom := frame.position.y + frame.size.y

	# Нижняя панель инструментов
	var tools_h := 96.0
	var tools_y := H - tools_h - 14.0
	var names := {"water": "Лейка", "shovel": "Лопата", "secateurs": "Секатор", "basket": "Корзина"}
	var tw := 96.0
	var gap := (W - 24 - 4 * tw) / 3.0
	var i := 0
	for key in ["water", "shovel", "secateurs", "basket"]:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.position = Vector2(12 + i * (tw + gap), tools_y)
		b.flat = true
		var bgt := TextureRect.new()
		bgt.texture = _tex("res://assets/ui/btn.png")
		bgt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bgt.stretch_mode = TextureRect.STRETCH_SCALE
		bgt.size = Vector2(tw, tools_h)
		bgt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(bgt)
		b.set_meta("bg", bgt)
		b.size = Vector2(tw, tools_h)
		b.pressed.connect(_on_tool.bind(key))
		add_child(b)
		tool_buttons[key] = b
		b.set_meta("name", names[key])
		var ic := TextureRect.new()
		ic.texture = _tex("res://assets/ui/tool_%s.png" % key)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.position = Vector2(tw * 0.5 - 28, 12)
		ic.size = Vector2(56, 50)
		b.add_child(ic)
		var cl := Label.new()
		cl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cl.position = Vector2(0, tools_h - 34)
		cl.size = Vector2(tw, 22)
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cl.add_theme_font_size_override("font_size", 13)
		cl.add_theme_color_override("font_color", Color.WHITE)
		cl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.5))
		cl.add_theme_constant_override("outline_size", 3)
		b.add_child(cl)
		b.set_meta("cnt", cl)
		i += 1
	_refresh_tools()

	# Сцена внизу: Марина с Мусей и Доней за столом, реплика в облачке
	var gtex := _tex("res://assets/sprites/group_table.png")
	var gw := 400.0
	var gh := gw * (570.0 / 540.0)
	var gy := H - gh
	if gtex != null:
		var grp := TextureRect.new()
		grp.texture = gtex
		grp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		grp.stretch_mode = TextureRect.STRETCH_SCALE
		grp.size = Vector2(gw, gh)
		grp.position = Vector2((W - gw) * 0.5, gy)
		grp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(grp)
		move_child(grp, 1)
	var cast_y := gy

	var bubble := _panel(Rect2(12, max(frame_bottom + 4, cast_y - 70), W - 24, 66), Color("fffaf0"), Color("e8cf98"), 18)
	_skin_nine(bubble, "res://assets/ui/panel_wide.png", 12)
	add_child(bubble)
	bubble_label = Label.new()
	bubble_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	bubble_label.offset_left = 20
	bubble_label.offset_right = -20
	bubble_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bubble_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bubble_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bubble_label.add_theme_font_size_override("font_size", 15)
	bubble_label.add_theme_color_override("font_color", BROWN)
	bubble.add_child(bubble_label)

func _panel(r: Rect2, fill: Color, border: Color, radius: int) -> Panel:
	var p := Panel.new()
	p.position = r.position
	p.size = r.size
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(4)
	s.set_corner_radius_all(radius)
	s.shadow_color = Color(0, 0, 0, 0.3)
	s.shadow_size = 5
	s.shadow_offset = Vector2(0, 3)
	p.add_theme_stylebox_override("panel", s)
	return p

func _skin_stretch(p: Panel, path: String) -> void:
	var t := _tex(path)
	if t == null:
		return
	p.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var tr := TextureRect.new()
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.texture = t
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(tr)

func _skin_nine(p: Panel, path: String, margin: int) -> void:
	var t := _tex(path)
	if t == null:
		return
	p.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var np := NinePatchRect.new()
	np.texture = t
	np.patch_margin_left = margin
	np.patch_margin_right = margin
	np.patch_margin_top = margin
	np.patch_margin_bottom = margin
	np.set_anchors_preset(Control.PRESET_FULL_RECT)
	np.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(np)

func _label(parent: Control, text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.35))
	l.add_theme_constant_override("outline_size", 3)
	parent.add_child(l)
	return l

# ---------- Отрисовка поля ----------

func _tile_node(kind: int, sz: float) -> Control:
	var path := "res://assets/veg/%s.png" % BoardModel.KIND_NAMES[kind]
	var t := _tex(path)
	if t != null:
		var tr := TextureRect.new()
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture = t
		tr.custom_minimum_size = Vector2(sz, sz)
		tr.size = Vector2(sz, sz)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return tr
	# Временная плитка, пока нет иконок овощей с макета
	var p := _panel(Rect2(Vector2.ZERO, Vector2(sz, sz)), KIND_COLORS[kind], KIND_COLORS[kind].darkened(0.4), int(sz * 0.3))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label(p, KIND_LETTERS[kind], int(sz * 0.5), Color.WHITE).mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

func _obstacle_node(type_id: int, hp: int, sz: float) -> Control:
	var key := "crate" if type_id == BoardModel.CRATE else "weed"
	var stage := "res://assets/veg/%s_hp%d.png" % [key, clampi(hp, 1, 3 if key == "crate" else 2)]
	var t := _tex(stage)
	if t == null:
		t = _tex("res://assets/veg/%s.png" % key)
	if t != null:
		var tr := TextureRect.new()
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture = t
		tr.custom_minimum_size = Vector2(sz, sz)
		tr.size = Vector2(sz, sz)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return tr
	var fill := Color("a8743a") if key == "crate" else Color("4a7a2a")
	var p := _panel(Rect2(Vector2.ZERO, Vector2(sz, sz)), fill, fill.darkened(0.45), 8)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label(p, ("ящик %d" if key == "crate" else "сорняк %d") % hp, int(sz * 0.2), Color.WHITE).mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

func _redraw() -> void:
	for n in board.get_children():
		n.queue_free()
	tile_nodes.clear()
	var inset := 3.0
	for r in BoardModel.ROWS:
		for c in BoardModel.COLS:
			var bg: Control
			var ttex := _tex("res://assets/ui/tile_light.png" if (r + c) % 2 == 0 else "res://assets/ui/tile_dark.png")
			if ttex != null:
				var tb := TextureRect.new()
				tb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tb.stretch_mode = TextureRect.STRETCH_SCALE
				tb.texture = ttex
				bg = tb
			else:
				var cr := ColorRect.new()
				cr.color = Color("f3e6c4") if (r + c) % 2 == 0 else Color("ead9ad")
				bg = cr
			bg.position = Vector2(c * cell, r * cell)
			bg.size = Vector2(cell, cell)
			bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			board.add_child(bg)
			var v: int = model.cells[r][c]
			var node: Control = null
			if v >= 0:
				node = _tile_node(v, cell - inset * 2)
			elif v <= BoardModel.CRATE:
				node = _obstacle_node(v, int(model.hp[r][c]), cell - inset * 2)
			if node != null:
				node.position = Vector2(c * cell + inset, r * cell + inset)
				board.add_child(node)
				tile_nodes[Vector2i(c, r)] = node
				if Vector2i(c, r) == selected:
					node.modulate = Color(1.3, 1.3, 0.8)
					node.scale = Vector2(1.08, 1.08)
					node.pivot_offset = node.size * 0.5

func _update_hud() -> void:
	moves_label.text = str(moves_left)
	for ch in goals_box.get_children():
		ch.queue_free()
	for key in model.goals:
		var n := int(model.goals[key])
		var holder := HBoxContainer.new()
		holder.add_theme_constant_override("separation", 3)
		var ic: Control
		var kidx := BoardModel.KIND_NAMES.find(key)
		if kidx >= 0:
			ic = _tile_node(kidx, 34)
		else:
			ic = _obstacle_node(BoardModel.WEED if key == "weed" else BoardModel.CRATE, 9, 34)
		ic.custom_minimum_size = Vector2(34, 34)
		holder.add_child(ic)
		var l := Label.new()
		l.text = "✓" if n <= 0 else str(n)
		l.add_theme_font_size_override("font_size", 22)
		l.add_theme_color_override("font_color", Color("2e6e1d") if n <= 0 else BROWN)
		holder.add_child(l)
		goals_box.add_child(holder)

func say(text: String) -> void:
	if bubble_label:
		bubble_label.text = text

# ---------- Ввод ----------

func _cell_at(pos: Vector2) -> Vector2i:
	var p := Vector2i(int(floor(pos.x / cell)), int(floor(pos.y / cell)))
	return p if model.in_bounds(p) else Vector2i(-1, -1)

func _board_input(ev: InputEvent) -> void:
	if busy or overlay != null:
		return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		_start_hint_timer()
		if ev.pressed:
			var p := _cell_at(ev.position)
			if p.x < 0:
				return
			if tool_mode != "":
				_use_tool(p)
				return
			drag_from = p
			drag_start = ev.position
		else:
			if drag_from.x >= 0:
				_tap(drag_from)
			drag_from = Vector2i(-1, -1)
	elif ev is InputEventMouseMotion and drag_from.x >= 0 and tool_mode == "":
		var d: Vector2 = ev.position - drag_start
		if d.length() > cell * 0.4:
			var dir := Vector2i.ZERO
			if abs(d.x) > abs(d.y):
				dir = Vector2i(1 if d.x > 0 else -1, 0)
			else:
				dir = Vector2i(0, 1 if d.y > 0 else -1)
			var a := drag_from
			drag_from = Vector2i(-1, -1)
			selected = Vector2i(-1, -1)
			_try_swap(a, a + dir)

func _start_hint_timer() -> void:
	_clear_hint()
	if hint_timer == null:
		hint_timer = Timer.new()
		hint_timer.one_shot = true
		hint_timer.timeout.connect(_show_hint)
		add_child(hint_timer)
	hint_timer.start(6.0)

func _clear_hint() -> void:
	for t in hint_tweens:
		if t and t.is_valid():
			t.kill()
	hint_tweens.clear()
	for k in tile_nodes:
		var n: Control = tile_nodes[k]
		if is_instance_valid(n):
			n.scale = Vector2.ONE

func _show_hint() -> void:
	if busy or overlay != null:
		return
	var h := model.find_hint()
	if h.is_empty():
		return
	for p in h:
		if tile_nodes.has(p):
			var n: Control = tile_nodes[p]
			n.pivot_offset = n.size * 0.5
			var tw := create_tween().set_loops()
			tw.tween_property(n, "scale", Vector2(1.14, 1.14), 0.4).set_trans(Tween.TRANS_SINE)
			tw.tween_property(n, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_SINE)
			hint_tweens.append(tw)

## Похвала за каскады, как в «Кэнди Краш», плюс лёгкая тряска поля.
func _praise(combo: int, size: int) -> void:
	if combo < 2 and size < 4:
		return
	var words := ["Хорошо!", "Отлично!", "Чудесно!", "Невероятно!"]
	var w: String = words[clampi(combo - 2 if combo >= 2 else 0, 0, 3)]
	var l := Label.new()
	l.text = w
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(board.size.x, 80)
	l.position = board.position + Vector2(0, board.size.y * 0.4)
	l.pivot_offset = l.size * 0.5
	l.z_index = 30
	l.add_theme_font_size_override("font_size", 40 + 6 * mini(combo, 4))
	l.add_theme_color_override("font_color", Color("ffd34d"))
	l.add_theme_color_override("font_outline_color", Color("5a2a0a"))
	l.add_theme_constant_override("outline_size", 10)
	l.scale = Vector2(0.4, 0.4)
	l.modulate.a = 0.0
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(l, "modulate:a", 1.0, 0.12)
	tw.tween_property(l, "scale", Vector2(1.0, 1.0), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "position:y", l.position.y - 70.0, 0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.65)
	tw.chain().tween_callback(l.queue_free)
	if combo >= 3 or size >= 5:
		var p0 := board.position
		var sh := create_tween()
		for i in 4:
			sh.tween_property(board, "position", p0 + Vector2(randf_range(-5, 5), randf_range(-4, 4)), 0.035)
		sh.tween_property(board, "position", p0, 0.04)

func _tap(p: Vector2i) -> void:
	if selected.x < 0:
		if model.is_tile(p):
			selected = p
			_redraw()
		return
	if selected == p:
		selected = Vector2i(-1, -1)
		_redraw()
		return
	if abs(selected.x - p.x) + abs(selected.y - p.y) == 1:
		var a := selected
		selected = Vector2i(-1, -1)
		_try_swap(a, p)
	else:
		selected = p if model.is_tile(p) else Vector2i(-1, -1)
		_redraw()

func _cell_pos(p: Vector2i) -> Vector2:
	return Vector2(p.x * cell + 3.0, p.y * cell + 3.0)

func _anim_swap(a: Vector2i, b: Vector2i, back: bool) -> void:
	var na: Control = tile_nodes.get(a)
	var nb: Control = tile_nodes.get(b)
	if na == null or nb == null:
		return
	na.z_index = 2
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(na, "position", _cell_pos(b), 0.12)
	tw.tween_property(nb, "position", _cell_pos(a), 0.12)
	await tw.finished
	if back:
		var tw2 := create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw2.tween_property(na, "position", _cell_pos(a), 0.12)
		tw2.tween_property(nb, "position", _cell_pos(b), 0.12)
		await tw2.finished

func _snapshot() -> Dictionary:
	var d := {}
	for r in BoardModel.ROWS:
		for c in BoardModel.COLS:
			d[Vector2i(c, r)] = int(model.cells[r][c])
	return d

func _fx_path(n: String) -> String:
	return "res://assets/fx/fx_%s.png" % n

func _burst(center: Vector2, names: Array, count: int, size: float) -> void:
	for i in count:
		var t := _tex(_fx_path(names[randi() % names.size()]))
		if t == null:
			continue
		var tr := TextureRect.new()
		tr.texture = t
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.size = Vector2(size, size)
		tr.pivot_offset = tr.size * 0.5
		tr.position = center - tr.size * 0.5
		tr.z_index = 5
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.rotation = randf_range(-0.6, 0.6)
		add_child(tr)
		var ang := randf() * TAU
		var dist := randf_range(24.0, 62.0)
		var target := tr.position + Vector2(cos(ang), sin(ang)) * dist + Vector2(0, 14)
		var dur := randf_range(0.35, 0.55)
		var tw := create_tween().set_parallel(true)
		tw.tween_property(tr, "position", target, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(tr, "rotation", tr.rotation + randf_range(-2.0, 2.0), dur)
		tw.tween_property(tr, "scale", Vector2(0.3, 0.3), dur).set_delay(dur * 0.3)
		tw.tween_property(tr, "modulate:a", 0.0, dur * 0.6).set_delay(dur * 0.4)
		tw.chain().tween_callback(tr.queue_free)

func _fx_cleared(before: Dictionary, tile_fx: Array) -> void:
	var origin := board.global_position - global_position
	for pp in before:
		var was: int = before[pp]
		if was == BoardModel.EMPTY:
			continue
		var now: int = int(model.cells[pp.y][pp.x])
		if now != BoardModel.EMPTY:
			continue
		var center: Vector2 = origin + Vector2(pp.x * cell + cell * 0.5, pp.y * cell + cell * 0.5)
		if was >= 0:
			_burst(center, tile_fx, 3, cell * 0.5)
		elif was == BoardModel.CRATE:
			AudioManager.sfx("crate")
			_burst(center, ["wood", "wood", "dust"], 5, cell * 0.55)
		elif was == BoardModel.WEED:
			AudioManager.sfx("weed")
			_burst(center, ["dirt", "leaf", "dirt"], 5, cell * 0.5)

func _pop(m: Dictionary) -> void:
	var tw := create_tween().set_parallel(true)
	var any := false
	for pp in m:
		var n: Control = tile_nodes.get(pp)
		if n == null:
			continue
		any = true
		n.pivot_offset = n.size * 0.5
		tw.tween_property(n, "scale", Vector2(1.25, 1.25), 0.06)
		tw.chain().tween_property(n, "scale", Vector2.ZERO, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(n, "modulate:a", 0.0, 0.14).set_delay(0.06)
	if any:
		await tw.finished

func _fall() -> void:
	var moves := model.gravity_refill()
	_redraw()
	var longest := 0.0
	var tw := create_tween().set_parallel(true)
	for mv in moves:
		var n: Control = tile_nodes.get(Vector2i(int(mv[0]), int(mv[2])))
		if n == null:
			continue
		var dist := float(int(mv[2]) - int(mv[1]))
		n.position.y = float(int(mv[1])) * cell + 3.0
		var dur := 0.10 + 0.06 * dist
		longest = maxf(longest, dur)
		tw.tween_property(n, "position:y", float(int(mv[2])) * cell + 3.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if longest > 0.0:
		await tw.finished
	await get_tree().create_timer(0.05).timeout

func _try_swap(a: Vector2i, b: Vector2i) -> void:
	if not model.in_bounds(b):
		_redraw()
		return
	busy = true
	if not model.try_swap(a, b):
		say("Так не получится: нужен ряд из трёх одинаковых овощей.")
		if model.is_tile(a) and model.is_tile(b):
			await _anim_swap(a, b, true)
		_redraw()
		busy = false
		return
	AudioManager.sfx("swap")
	await _anim_swap(a, b, false)
	_redraw()
	moves_left -= 1
	_update_hud()
	await _resolve()
	_after_turn()

func _resolve() -> void:
	var combo := 0
	while true:
		var m := model.find_matches()
		if m.is_empty():
			break
		combo += 1
		_praise(combo, m.size())
		AudioManager.sfx("match", minf(1.0 + 0.06 * (combo - 1), 1.4))
		await _pop(m)
		var before := _snapshot()
		model.clear_matches(m)
		_fx_cleared(before, ["spark", "leaf", "star"])
		_redraw()
		_update_hud()
		await get_tree().create_timer(0.08).timeout
		await _fall()
	if combo >= 3:
		say("Вот это урожай! Каскад из %d!" % combo)
	if not model.goals_done() and not model.has_moves():
		model.shuffle()
		_redraw()
		say("Ходов не осталось, я перемешала грядки.")

func _after_turn() -> void:
	_update_hud()
	busy = false
	_start_hint_timer()
	if model.goals_done():
		_end(true)
	elif moves_left <= 0:
		_end(false)
	elif moves_left <= 5:
		say("Осталось совсем немного ходов, старайся!")

# ---------- Инструменты ----------

func _refresh_tools() -> void:
	for key in tool_buttons:
		var b: Button = tool_buttons[key]
		var ad_offer: bool = int(tools[key]) <= 0 and AdManager.ready_to_show()
		(b.get_meta("cnt") as Label).text = "+1 за рекламу" if ad_offer else "%s × %d" % [b.get_meta("name"), int(tools[key])]
		var active: bool = tool_mode == str(key)
		var bgt: TextureRect = b.get_meta("bg")
		bgt.texture = _tex("res://assets/ui/btn_active.png" if active else "res://assets/ui/btn.png")
		b.modulate = Color(0.6, 0.6, 0.6) if (int(tools[key]) <= 0 and not ad_offer) else Color.WHITE
		b.disabled = int(tools[key]) <= 0 and not ad_offer

func _on_tool(key: String) -> void:
	if busy or overlay != null:
		return
	if int(tools[key]) <= 0:
		if AdManager.ready_to_show():
			_ad_offer("Бустеры кончились. Посмотри рекламу и получи ещё один?", "Бустер +1", func():
				tools[key] += 1
				_refresh_tools()
				say("Держи бустер, %s!" % SaveManager.player_name() if SaveManager.player_name() != "" else "Держи бустер!"))
		return
	if key == "basket":
		tools[key] -= 1
		AudioManager.sfx("booster")
		model.shuffle()
		selected = Vector2i(-1, -1)
		_redraw()
		_refresh_tools()
		say("Перемешала грядки!")
		return
	tool_mode = "" if tool_mode == key else key
	_refresh_tools()
	var hints := {"water": "Лейка: коснись клетки, и уйдут её ряд и столбец.", "shovel": "Лопата: коснись одного овоща или препятствия.", "secateurs": "Секатор: коснись сорняка или ящика."}
	say(hints[key] if tool_mode != "" else "Меняйте соседние овощи местами.")

func _use_tool(p: Vector2i) -> void:
	var key := tool_mode
	var before_tool := _snapshot()
	match key:
		"water":
			model.tool_water(p)
		"shovel":
			if not (model.is_tile(p) or model.is_obstacle(p)):
				return
			model.tool_shovel(p)
		"secateurs":
			if not model.tool_secateurs(p):
				say("Секатор работает только на сорняках и ящиках.")
				return
	tools[key] -= 1
	tool_mode = ""
	_refresh_tools()
	AudioManager.sfx("water" if key == "water" else "booster")
	busy = true
	_fx_cleared(before_tool, ["drop", "spark"] if key == "water" else ["dust", "spark"])
	_redraw()
	_update_hud()
	await get_tree().create_timer(0.15).timeout
	await _fall()
	await _resolve()
	_after_turn()

# ---------- Конец уровня ----------

func _end(win: bool) -> void:
	busy = true
	AudioManager.duck(4.0)
	AudioManager.sfx("win" if win else "lose")
	if win:
		SaveManager.data["level"] = maxi(int(SaveManager.data.get("level", 1)), level_no + 1)
		SaveManager.data["play_level"] = level_no + 1
		SaveManager.save_game()
	overlay = ColorRect.new()
	(overlay as ColorRect).color = Color(0, 0, 0, 0.55)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	var W := get_viewport_rect().size.x
	var H := get_viewport_rect().size.y
	var bw := 340.0
	var bh := bw * (464.0 / 400.0)
	var box := _panel(Rect2(W * 0.5 - bw * 0.5, H * 0.5 - bh * 0.5, bw, bh), CREAM, WOOD, 24)
	_skin_stretch(box, "res://assets/ui/win_panel.png")
	var pose := TextureRect.new()
	pose.texture = _tex("res://assets/sprites/pose_win.png" if win else "res://assets/sprites/pose_lose.png")
	pose.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pose.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pose.size = Vector2(340, 300)
	pose.position = Vector2(W * 0.5 - 170, box.position.y + 34 - 300)  # выглядывают из-за рамки
	pose.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(pose)
	overlay.add_child(box)
	var head := _label(box, "Победа!" if win else "Ходы кончились", 21, Color("fff3d6"))
	head.anchor_bottom = 0.0
	head.offset_top = 8
	head.offset_bottom = 54
	if win and ResourceLoader.exists("res://assets/ui/banner_win.png"):
		# Красная лента «ПОБЕДА!» поверх верхней планки панели
		head.visible = false
		var bn := TextureRect.new()
		bn.texture = _tex("res://assets/ui/banner_win.png")
		bn.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bn.stretch_mode = TextureRect.STRETCH_SCALE
		bn.size = Vector2(bw + 40, (bw + 40) * 225.0 / 800.0)
		bn.position = Vector2(-20, -bn.size.y * 0.42)
		bn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(bn)
		bn.scale = Vector2(0.4, 0.4)
		bn.pivot_offset = bn.size * 0.5
		var btw := create_tween()
		btw.tween_property(bn, "scale", Vector2(1.08, 1.08), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		btw.tween_property(bn, "scale", Vector2.ONE, 0.12)
	if win:
		var left := float(moves_left) / float(maxi(1, int(level.get("moves", 30))))
		var stars := 3 if left >= 0.4 else (2 if left >= 0.2 else 1)
		var ls: Dictionary = SaveManager.data.get("level_stars", {})
		ls[str(level_no)] = maxi(int(ls.get(str(level_no), 0)), stars)
		SaveManager.data["level_stars"] = ls
		SaveManager.save_game()
		for i in 3:
			var st := TextureRect.new()
			st.texture = _tex("res://assets/ui/star_gold.png" if i < stars else "res://assets/ui/star_gray.png")
			st.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			st.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			st.size = Vector2(60, 60)
			st.pivot_offset = Vector2(30, 30)
			st.position = Vector2(bw * 0.5 - 100 + i * 70, 62)
			st.scale = Vector2.ZERO
			st.mouse_filter = Control.MOUSE_FILTER_IGNORE
			box.add_child(st)
			var stw := create_tween()
			stw.tween_property(st, "scale", Vector2.ONE, 0.35).set_delay(0.25 + i * 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var msg := _label(box, ("%s, %s! Урожай собран, Марина довольна." % [SaveManager.praise(), SaveManager.player_name()] if SaveManager.player_name() != "" else "Грядки очищены, урожай собран! Марина довольна.") if win else "Не хватило ходов. Попробуем ещё раз?", 22, BROWN)
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.offset_left = 36
	msg.offset_right = -36
	msg.offset_top = 128 if win else 70
	msg.offset_bottom = -170
	msg.add_theme_font_size_override("font_size", 20 if win else 22)
	msg.add_theme_constant_override("outline_size", 0)
	if win and AwardDefs.unseen_count() > 0:
		msg.text += "\nНовая награда ждёт тебя на даче!"
		msg.add_theme_font_size_override("font_size", 18)
	if not win and not continued and AdManager.ready_to_show():
		var ba := _img_button("res://assets/ui/btn_green.png", "+5 ходов за рекламу", Rect2((bw - 290) * 0.5, bh - 246, 290, 62), 20)
		ba.pressed.connect(func():
			AdManager.show_rewarded(func():
				continued = true
				moves_left += 5
				if overlay != null:
					overlay.queue_free()
					overlay = null
				busy = false
				_update_hud()
				_refresh_tools()
				say("Держи ещё пять ходов!")
				_start_hint_timer()))
		box.add_child(ba)
		msg.offset_bottom = -258
		msg.offset_top = 66
	var b1 := _img_button("res://assets/ui/btn_green.png" if win else "res://assets/ui/btn_yellow.png", "Дальше" if win else "Ещё раз", Rect2((bw - 260) * 0.5, bh - 170, 260, 70), 28)
	b1.pressed.connect(func(): get_tree().reload_current_scene())
	box.add_child(b1)
	var b2 := _img_button("res://assets/ui/btn_brown.png", "В меню", Rect2((bw - 220) * 0.5, bh - 92, 220, 60), 22)
	b2.pressed.connect(_on_back)
	box.add_child(b2)

func _img_button(path: String, text: String, r: Rect2, font_size: int) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.flat = true
	b.position = r.position
	b.size = r.size
	var t := _tex(path)
	if t != null:
		var tr := TextureRect.new()
		tr.texture = t
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_SCALE
		tr.size = r.size
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(tr)
	var l := _label(b, text, font_size, Color.WHITE)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

func _on_back() -> void:
	get_tree().change_scene_to_file("res://scenes/home/home.tscn")

## Предложение рекламы: всегда по желанию, можно отказаться.
func _ad_offer(text: String, reward_text: String, on_reward: Callable) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	overlay = dim
	var W := get_viewport_rect().size.x
	var H := get_viewport_rect().size.y
	var bw := 340.0
	var bh := 330.0
	var box := _panel(Rect2(W * 0.5 - bw * 0.5, H * 0.5 - bh * 0.5, bw, bh), CREAM, WOOD, 24)
	_skin_stretch(box, "res://assets/ui/win_panel.png")
	dim.add_child(box)
	var head := _label(box, reward_text, 21, Color("fff3d6"))
	head.anchor_bottom = 0.0
	head.offset_top = 8
	head.offset_bottom = 54
	var msg := _label(box, text, 21, BROWN)
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.offset_left = 36
	msg.offset_right = -36
	msg.offset_top = 74
	msg.offset_bottom = -150
	msg.add_theme_constant_override("outline_size", 0)
	var yes := _img_button("res://assets/ui/btn_green.png", "Смотреть", Rect2((bw - 240) * 0.5, bh - 150, 240, 62), 24)
	yes.pressed.connect(func():
		dim.queue_free()
		overlay = null
		AdManager.show_rewarded(on_reward))
	box.add_child(yes)
	var no := _img_button("res://assets/ui/btn_brown.png", "Не надо", Rect2((bw - 200) * 0.5, bh - 80, 200, 54), 20)
	no.pressed.connect(func():
		dim.queue_free()
		overlay = null)
	box.add_child(no)
