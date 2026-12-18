extends Control
## Кладовка «Заготовки»: коллекция банок, открываются за пройденные уровни.
## За каждую банку один раз выдаётся +1 случайный бустер на следующий уровень.

const BROWN := Color("4a2b12")
const HOME_SCENE := "res://scenes/home/home.tscn"
const KEYS := ["water", "shovel", "secateurs", "basket"]
const NAMES := {"water": "лейка", "shovel": "лопата", "secateurs": "секатор", "basket": "корзина"}
## id, спрайт, уровень для открытия, название, реплика
const JARS := [
	{"id": "pickles", "lvl": 3, "name": "Огурчики", "say": "Хрустящие, с укропом, к ужину самое то!"},
	{"id": "tomatoes", "lvl": 7, "name": "Помидоры", "say": "Бабушкины помидорчики, зимой как лето."},
	{"id": "barrel", "lvl": 12, "name": "Капуста", "say": "Квашеная капустка с клюквой, хрум-хрум!"},
	{"id": "salad", "lvl": 17, "name": "Ассорти", "say": "Всё с грядки в одной баночке."},
	{"id": "compote", "lvl": 22, "name": "Компот", "say": "Яблочный компот, как в детстве."},
	{"id": "jam", "lvl": 26, "name": "Варенье", "say": "Ложечка к чаю — и день удался."},
	{"id": "honey", "lvl": 30, "name": "Мёд", "say": "Золотой мёд — подарок к победе!"},
]

var W := 540.0
var H := 1170.0
var tex_cache := {}
var say_label: Label
var count_label: Label
var grid: Control

func _ready() -> void:
	AudioManager.play_music("menu")
	var sz := get_viewport_rect().size
	W = sz.x
	H = sz.y
	_build()
	_fill()

func _tex(path: String) -> Texture2D:
	if not tex_cache.has(path):
		tex_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return tex_cache[path]

func _tr(path: String, r: Rect2, keep := false) -> TextureRect:
	var t := TextureRect.new()
	t.texture = _tex(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED if keep else TextureRect.STRETCH_SCALE
	t.position = r.position
	t.size = r.size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

func _lab(text: String, r: Rect2, fs: int, col := BROWN) -> Label:
	var l := Label.new()
	l.text = text
	l.position = r.position
	l.size = r.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _build() -> void:
	var bg := TextureRect.new()
	bg.texture = _tex("res://assets/backgrounds/level.png")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg)
	var back := Button.new()
	back.focus_mode = Control.FOCUS_NONE
	back.flat = true
	back.position = Vector2(8, 8)
	back.size = Vector2(56, 56)
	back.add_child(_tr("res://assets/ui/btn_back.png", Rect2(0, 0, 56, 56)))
	back.pressed.connect(func(): get_tree().change_scene_to_file(HOME_SCENE))
	add_child(back)
	add_child(_tr("res://assets/pantry/sign.png", Rect2(W * 0.5 - 150, 14, 300, 120), true))
	# Полки
	for i in 2:
		var shelf := _tr("res://assets/ui/panel_wide.png", Rect2(14, 150 + i * 300, W - 28, 280))
		add_child(shelf)
	count_label = _lab("", Rect2(W - 130, 14, 118, 46), 18)
	var cp := _tr("res://assets/ui/panel_small.png", Rect2(W - 130, 14, 118, 46))
	add_child(cp)
	count_label.position = Vector2(0, 0)
	count_label.size = cp.size
	cp.add_child(count_label)
	grid = Control.new()
	grid.set_anchors_preset(Control.PRESET_FULL_RECT)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(grid)
	var bp := _tr("res://assets/ui/panel_wide.png", Rect2(20, 760, W - 40, 150))
	add_child(bp)
	say_label = _lab("Нажимайте на банки: открытые можно забрать.", Rect2(24, 8, bp.size.x - 48, bp.size.y - 16), 19)
	bp.add_child(say_label)
	var close := Button.new()
	close.focus_mode = Control.FOCUS_NONE
	close.flat = true
	close.position = Vector2(W * 0.5 - 150, H - 88)
	close.size = Vector2(300, 72)
	close.add_child(_tr("res://assets/ui/btn_green.png", Rect2(0, 0, 300, 72)))
	var cl := _lab("К даче", Rect2(0, 0, 300, 72), 24, Color.WHITE)
	cl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.4))
	cl.add_theme_constant_override("outline_size", 3)
	close.add_child(cl)
	close.pressed.connect(func(): get_tree().change_scene_to_file(HOME_SCENE))
	add_child(close)

func _done_level() -> int:
	return int(SaveManager.data.get("level", 1)) - 1

func _fill() -> void:
	for c in grid.get_children():
		c.queue_free()
	var claimed: Array = SaveManager.data.get("pantry_claimed", [])
	var opened := 0
	for i in JARS.size():
		var j: Dictionary = JARS[i]
		var unlocked: bool = _done_level() >= int(j["lvl"])
		if unlocked:
			opened += 1
		var row := 0 if i < 4 else 1
		var per := 4 if row == 0 else 3
		var idx := i if row == 0 else i - 4
		var cw := (W - 28) / float(per)
		var cx := 14 + cw * (idx + 0.5)
		var cy := 150.0 + row * 300.0
		var spr := _tr("res://assets/pantry/%s.png" % j["id"], Rect2(cx - 60, cy + 20, 120, 150), true)
		spr.pivot_offset = Vector2(60, 150)
		if not unlocked:
			spr.modulate = Color(0.25, 0.2, 0.18, 0.55)
		grid.add_child(spr)
		grid.add_child(_lab(str(j["name"]), Rect2(cx - cw * 0.5, cy + 176, cw, 26), 15))
		var is_claimed: bool = j["id"] in claimed
		var status := "Уровень %d" % int(j["lvl"]) if not unlocked else ("Получено" if is_claimed else "Забрать!")
		grid.add_child(_lab(status, Rect2(cx - cw * 0.5, cy + 202, cw, 26), 15, Color("2f7d2a") if (unlocked and not is_claimed) else BROWN))
		if not unlocked:
			grid.add_child(_tr("res://assets/ui/icon_lock.png", Rect2(cx - 20, cy + 70, 40, 40), true))
		elif not is_claimed:
			var tw := create_tween().set_loops()
			tw.tween_property(spr, "scale", Vector2(1.06, 1.06), 0.6).set_trans(Tween.TRANS_SINE)
			tw.tween_property(spr, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_SINE)
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.position = Vector2(cx - cw * 0.5, cy + 10)
		b.size = Vector2(cw, 220)
		b.pressed.connect(_tap.bind(i))
		grid.add_child(b)
	count_label.text = "%d / %d" % [opened, JARS.size()]

func _tap(i: int) -> void:
	var j: Dictionary = JARS[i]
	if _done_level() < int(j["lvl"]):
		say_label.text = "«%s» откроется после уровня %d." % [j["name"], int(j["lvl"])]
		return
	var claimed: Array = SaveManager.data.get("pantry_claimed", [])
	if j["id"] in claimed:
		say_label.text = str(j["say"])
		return
	var key: String = KEYS[randi() % KEYS.size()]
	var bonus: Dictionary = SaveManager.data.get("bonus_tools", {})
	bonus[key] = int(bonus.get(key, 0)) + 1
	SaveManager.data["bonus_tools"] = bonus
	AudioManager.sfx("reward")
	claimed.append(j["id"])
	SaveManager.data["pantry_claimed"] = claimed
	SaveManager.save_game()
	say_label.text = "Держи, %s! %s Подарок: %s +1." % [SaveManager.call_me(), j["say"], NAMES[key]]
	_fill()
