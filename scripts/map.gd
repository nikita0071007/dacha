extends Control
## Карта уровней: 3 страницы по 10 площадок вдоль тропинки (снизу вверх).

const BROWN := Color("4a2b12")
const HOME_SCENE := "res://scenes/home/home.tscn"
const LEVEL_SCENE := "res://scenes/levels/level.tscn"
const TOTAL := 30
const PER_PAGE := 10
## Центры площадок на исходной картинке 756×1344 (снизу вверх).
const PADS := [Vector2(376, 1235), Vector2(526, 1095), Vector2(285, 975), Vector2(520, 855), Vector2(376, 745),
	Vector2(243, 642), Vector2(468, 545), Vector2(272, 448), Vector2(483, 350), Vector2(302, 268)]

var W := 540.0
var H := 1170.0
var page := 0
var content: Control
var page_label: Label
var tex_cache := {}
var prev_btn: Button
var next_btn: Button

func _ready() -> void:
	AudioManager.play_music("map")
	var sz := get_viewport_rect().size
	W = sz.x
	H = sz.y
	var cur := int(SaveManager.data.get("level", 1))
	page = clampi((mini(cur, TOTAL) - 1) / PER_PAGE, 0, TOTAL / PER_PAGE - 1)
	_build()
	_show_page()

func _tex(path: String) -> Texture2D:
	if not tex_cache.has(path):
		tex_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return tex_cache[path]

func _tr(path: String, r: Rect2, stretch := TextureRect.STRETCH_SCALE) -> TextureRect:
	var t := TextureRect.new()
	t.texture = _tex(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = stretch
	t.position = r.position
	t.size = r.size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

func _btn(path: String, r: Rect2, text: String, fs: int) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.flat = true
	b.position = r.position
	b.size = r.size
	b.add_child(_tr(path, Rect2(Vector2.ZERO, r.size)))
	var l := Label.new()
	l.text = text
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.4))
	l.add_theme_constant_override("outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	b.set_meta("label", l)
	return b

func _build() -> void:
	var sc := H / 1344.0
	var iw := 756.0 * sc
	add_child(_tr("res://assets/map/map_bg.jpg", Rect2((W - iw) * 0.5, 0, iw, H)))
	content = Control.new()
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(content)

	var plaque := _tr("res://assets/ui/plaque.png", Rect2(W * 0.5 - 120, 8, 240, 58))
	add_child(plaque)
	page_label = Label.new()
	page_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	page_label.add_theme_font_size_override("font_size", 22)
	page_label.add_theme_color_override("font_color", Color("fff3d6"))
	plaque.add_child(page_label)

	var back := Button.new()
	back.focus_mode = Control.FOCUS_NONE
	back.flat = true
	back.position = Vector2(8, 8)
	back.size = Vector2(56, 56)
	back.add_child(_tr("res://assets/ui/btn_back.png", Rect2(0, 0, 56, 56)))
	back.pressed.connect(func(): get_tree().change_scene_to_file(HOME_SCENE))
	add_child(back)

	prev_btn = _btn("res://assets/ui/btn_brown.png", Rect2(16, H - 76, 120, 56), "< Назад", 18)
	prev_btn.pressed.connect(func(): _go(-1))
	add_child(prev_btn)
	next_btn = _btn("res://assets/ui/btn_brown.png", Rect2(W - 136, H - 76, 120, 56), "Далее >", 18)
	next_btn.pressed.connect(func(): _go(1))
	add_child(next_btn)

func _go(d: int) -> void:
	page = clampi(page + d, 0, TOTAL / PER_PAGE - 1)
	_show_page()

func _show_page() -> void:
	for c in content.get_children():
		c.queue_free()
	var first := page * PER_PAGE + 1
	page_label.text = "Уровни %d–%d" % [first, first + PER_PAGE - 1]
	prev_btn.visible = page > 0
	next_btn.visible = page < TOTAL / PER_PAGE - 1
	var cur := int(SaveManager.data.get("level", 1))
	var ls: Dictionary = SaveManager.data.get("level_stars", {})
	var sc := H / 1344.0
	var ox := (W - 756.0 * sc) * 0.5
	var d := 100.0 * sc
	for i in PER_PAGE:
		var n := first + i
		var c: Vector2 = PADS[i] * sc + Vector2(ox, 0)
		var state := 0 if n < cur else (1 if n == cur else 2)
		var path: String = ["res://assets/map/pad_open.png", "res://assets/map/pad_current.png", "res://assets/map/pad_locked.png"][state]
		var pad := _tr(path, Rect2(c - Vector2(d, d) * 0.5, Vector2(d, d)))
		pad.pivot_offset = Vector2(d, d) * 0.5
		content.add_child(pad)
		if state == 1:
			var tw := create_tween().set_loops()
			tw.tween_property(pad, "scale", Vector2(1.1, 1.1), 0.7).set_trans(Tween.TRANS_SINE)
			tw.tween_property(pad, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)
		if state < 2:
			var l := Label.new()
			l.text = str(n)
			l.position = c - Vector2(d, d) * 0.5
			l.size = Vector2(d, d)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.add_theme_font_size_override("font_size", 30)
			l.add_theme_color_override("font_color", BROWN)
			l.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.6))
			l.add_theme_constant_override("outline_size", 4)
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			content.add_child(l)
		if state == 0:
			var st := int(ls.get(str(n), 0))
			for k in 3:
				var s := _tr("res://assets/ui/star_gold.png" if k < st else "res://assets/ui/star_gray.png", Rect2(c.x - 24 + k * 16, c.y + d * 0.5 - 6, 16, 16), TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
				content.add_child(s)
		if state < 2:
			var b := Button.new()
			b.flat = true
			b.focus_mode = Control.FOCUS_NONE
			b.position = c - Vector2(d, d) * 0.5
			b.size = Vector2(d, d)
			b.pressed.connect(_play.bind(n))
			content.add_child(b)

func _play(n: int) -> void:
	SaveManager.data["play_level"] = n
	SaveManager.save_game()
	get_tree().change_scene_to_file(LEVEL_SCENE)
