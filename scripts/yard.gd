extends Control
## Участок: теплица и грядки. Улучшаются за общие звёзды.

const BROWN := Color("4a2b12")
const HOME_SCENE := "res://scenes/home/home.tscn"

const SECTIONS := {
	"greenhouse": {
		"title": "Теплица",
		"key": "greenhouse_stage",
		"costs": [2, 4, 6, 8],
		"names": ["Ржавый каркас", "Остекление углов", "Полный купол", "Оборудованные полки", "Цветущая оранжерея"],
		"path": "res://assets/home/greenhouse_%d.png",
		"ratio": 697.0 / 727.0,
	},
	"beds": {
		"title": "Грядки",
		"key": "beds_stage",
		"costs": [1, 2, 3, 4],
		"names": ["Целина с сорняком", "Вскопанный чернозём", "Деревянные короба", "Зелёные всходы", "Изобильный урожай"],
		"path": "res://assets/home/bed_%d.png",
		"ratio": 0.0,
	},
}

var W := 540.0
var H := 1170.0
var tex_cache := {}
var views := {}
var stars_label: Label
var busy := false

func _ready() -> void:
	AudioManager.play_music("menu")
	var sz := get_viewport_rect().size
	W = sz.x
	H = sz.y
	_build()
	_refresh()

func _tex(path: String) -> Texture2D:
	if not tex_cache.has(path):
		tex_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return tex_cache[path]

func _stage(id: String) -> int:
	return clampi(int(SaveManager.data.get(SECTIONS[id]["key"], 1)), 1, 5)

func _rect(tex: Texture2D, r: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.position = r.position
	t.size = r.size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

func _button(path: String, r: Rect2, text: String, fs: int) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.flat = true
	b.position = r.position
	b.size = r.size
	var tr := TextureRect.new()
	tr.texture = _tex(path)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.size = r.size
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(tr)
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
	var bg := TextureRect.new()
	bg.texture = _tex("res://assets/backgrounds/level.png")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg)

	var plaque := _rect(_tex("res://assets/ui/plaque.png"), Rect2(W * 0.5 - 130, 8, 260, 62))
	plaque.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(plaque)
	var pl := Label.new()
	pl.text = "Мой участок"
	pl.set_anchors_preset(Control.PRESET_FULL_RECT)
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pl.add_theme_font_size_override("font_size", 24)
	pl.add_theme_color_override("font_color", Color("fff3d6"))
	plaque.add_child(pl)

	var back := Button.new()
	back.focus_mode = Control.FOCUS_NONE
	back.flat = true
	back.position = Vector2(8, 8)
	back.size = Vector2(56, 56)
	var bt := _rect(_tex("res://assets/ui/btn_back.png"), Rect2(0, 0, 56, 56))
	bt.stretch_mode = TextureRect.STRETCH_SCALE
	back.add_child(bt)
	back.pressed.connect(func(): get_tree().change_scene_to_file(HOME_SCENE))
	add_child(back)

	var sp := _rect(_tex("res://assets/ui/panel_small.png"), Rect2(W - 130, 14, 118, 46))
	sp.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(sp)
	stars_label = Label.new()
	stars_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	stars_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stars_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stars_label.add_theme_font_size_override("font_size", 20)
	stars_label.add_theme_color_override("font_color", BROWN)
	sp.add_child(stars_label)

	_make_section("greenhouse", Rect2(10, 84, W - 20, 470), 568)
	_make_section("beds", Rect2(60, 660, W - 120, 240), 920)

	var close := _button("res://assets/ui/btn_green.png", Rect2(W * 0.5 - 150, H - 88, 300, 72), "К даче", 24)
	close.pressed.connect(func(): get_tree().change_scene_to_file(HOME_SCENE))
	add_child(close)

func _make_section(id: String, img_rect: Rect2, info_y: float) -> void:
	var v := {}
	v["img"] = _rect(null, img_rect)
	v["img"].pivot_offset = img_rect.size * 0.5
	add_child(v["img"])
	v["img2"] = _rect(null, img_rect)
	v["img2"].pivot_offset = img_rect.size * 0.5
	v["img2"].modulate.a = 0.0
	add_child(v["img2"])
	var panel := _rect(_tex("res://assets/ui/panel_wide.png"), Rect2(20, info_y, W - 40 - 170, 64))
	panel.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(panel)
	var lab := Label.new()
	lab.position = Vector2(0, 4)
	lab.size = panel.size - Vector2(0, 8)
	lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.add_theme_font_size_override("font_size", 16)
	lab.add_theme_color_override("font_color", BROWN)
	panel.add_child(lab)
	v["label"] = lab
	var btn := _button("res://assets/ui/btn_yellow.png", Rect2(W - 20 - 160, info_y, 160, 64), "", 17)
	btn.pressed.connect(_on_upgrade.bind(id))
	add_child(btn)
	v["btn"] = btn
	views[id] = v

func _refresh() -> void:
	stars_label.text = "★ %d" % SaveManager.stars_free()
	for id in SECTIONS:
		var s: Dictionary = SECTIONS[id]
		var st := _stage(id)
		var v: Dictionary = views[id]
		(v["img"] as TextureRect).texture = _tex(s["path"] % st)
		var costs: Array = s["costs"]
		var bl: Label = v["btn"].get_meta("label")
		var free := SaveManager.stars_free()
		if st >= 5:
			v["label"].text = "%s: %s (5 из 5)" % [s["title"], s["names"][4]]
			bl.text = "Готово!"
			v["btn"].modulate = Color(0.65, 0.65, 0.65)
		else:
			var c: int = costs[st - 1]
			v["label"].text = "%s: %s (%d из 5)" % [s["title"], s["names"][st - 1], st]
			bl.text = "Улучшить: %d зв." % c
			v["btn"].modulate = Color.WHITE if free >= c else Color(0.65, 0.65, 0.65)

func _on_upgrade(id: String) -> void:
	if busy:
		return
	var s: Dictionary = SECTIONS[id]
	var st := _stage(id)
	if st >= 5:
		return
	var c: int = s["costs"][st - 1]
	if SaveManager.stars_free() < c:
		views[id]["label"].text = "Не хватает звёзд: нужно %d" % c
		return
	busy = true
	SaveManager.spend_stars(c)
	SaveManager.data[s["key"]] = st + 1
	SaveManager.save_game()
	var v: Dictionary = views[id]
	var a: TextureRect = v["img"]
	var b: TextureRect = v["img2"]
	b.texture = _tex(s["path"] % (st + 1))
	b.modulate.a = 0.0
	b.scale = Vector2(0.96, 0.96)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(b, "modulate:a", 1.0, 0.5)
	tw.tween_property(b, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(a, "modulate:a", 0.0, 0.5)
	_sparkles(a.position + a.size * 0.5, a.size * 0.8)
	await tw.finished
	a.modulate.a = 1.0
	b.modulate.a = 0.0
	b.scale = Vector2.ONE
	busy = false
	_refresh()

func _sparkles(center: Vector2, area: Vector2) -> void:
	for i in 16:
		var names := ["star", "spark", "leaf", "petal"]
		var t := _tex("res://assets/fx/fx_%s.png" % names[randi() % names.size()])
		if t == null:
			continue
		var tr := _rect(t, Rect2(0, 0, 34, 34))
		tr.position = center + Vector2((randf() - 0.5) * area.x, (randf() - 0.5) * area.y)
		tr.z_index = 25
		tr.modulate.a = 0.0
		add_child(tr)
		var tw := create_tween().set_parallel(true)
		tw.tween_property(tr, "modulate:a", 1.0, 0.2).set_delay(randf() * 0.3)
		tw.tween_property(tr, "position:y", tr.position.y - 60.0, 1.0)
		tw.tween_property(tr, "modulate:a", 0.0, 0.4).set_delay(0.7)
		tw.chain().tween_callback(tr.queue_free)
