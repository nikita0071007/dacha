extends Control
## Событие «Вернём Новый год»: ёлку украшают за звёзды, заработанные на уровнях.

const BROWN := Color("4a2b12")
const HOME_SCENE := "res://scenes/home/home.tscn"
const STAGES := 5
const STAGE_IDS := ["tree_forgotten", "tree_start", "tree_lights", "tree_festive", "tree_dream"]
const STAGE_NAMES := ["Забытая ёлка", "Начало праздника", "Огни зажигаются", "Нарядная ёлка", "Ёлка мечты"]
## Цена перехода на стадию с индексом i (индекс 0 бесплатный).
const STAGE_COSTS := [0, 3, 6, 9, 12]
## Положение обрезанной картинки ёлки на исходном холсте 697×1472.
const TREE_ASPECT := 565.0 / 1059.0

var stage := 0
var W := 540.0
var H := 1170.0
var tree: TextureRect
var tree_next: TextureRect
var glow: TextureRect
var halo: TextureRect
var snow: SnowLayer
var stage_label: Label
var stars_label: Label
var bar: ProgressBar
var up_btn: Button
var up_label: Label
var snow_btn: Button
var busy := false
var tex_cache := {}

func _ready() -> void:
	AudioManager.play_music("newyear")
	var sz := get_viewport_rect().size
	W = sz.x
	H = sz.y
	stage = clampi(int(SaveManager.data.get("ny_stage", 0)), 0, STAGES - 1)
	_build()
	_refresh()

func _tex(path: String) -> Texture2D:
	if not tex_cache.has(path):
		tex_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return tex_cache[path]

func _tree_rect() -> Rect2:
	var h := H - 430.0
	var w := h * TREE_ASPECT
	return Rect2((W - w) * 0.5, 215.0, w, h)

func _make_tree(st: int) -> TextureRect:
	var t := TextureRect.new()
	t.texture = _tex("res://assets/event/tree_%d.png" % (st + 1))
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	var r := _tree_rect()
	t.position = r.position
	t.size = r.size
	t.pivot_offset = Vector2(r.size.x * 0.5, r.size.y * 0.95)
	t.self_modulate = Color(0.9, 0.94, 1.03)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

func _radial(c: Color, edge: Color) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, c)
	g.set_color(1, edge)
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 128
	gt.height = 128
	return gt

func _img_button(path: String, r: Rect2, text: String, font_size: int) -> Button:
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
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.4))
	l.add_theme_constant_override("outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	b.set_meta("label", l)
	return b

func _build() -> void:
	# Ночной двор: тот же двор, затемнённый и подсиненный
	var g := H / 1472.0
	var bg := TextureRect.new()
	var own_bg := ResourceLoader.exists("res://assets/event/ny_bg.jpg")
	bg.texture = _tex("res://assets/event/ny_bg.jpg" if own_bg else "res://assets/home/home_5.jpg")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	if own_bg:
		var tsz := (bg.texture as Texture2D).get_size()
		var k := maxf(W / tsz.x, H / tsz.y)
		bg.size = tsz * k
		bg.position = Vector2((W - bg.size.x) * 0.5, (H - bg.size.y) * 0.5)
	else:
		bg.size = Vector2(697.0 * g, H)
		bg.position = Vector2((W - bg.size.x) * 0.5, 0)
	bg.modulate = Color.WHITE if own_bg else Color(0.26, 0.34, 0.6)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var tr := _tree_rect()
	# Тёплое свечение огней за ёлкой
	halo = TextureRect.new()
	halo.texture = _radial(Color(1.0, 0.78, 0.4, 0.55), Color(1.0, 0.78, 0.4, 0.0))
	halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	halo.stretch_mode = TextureRect.STRETCH_SCALE
	halo.size = Vector2(tr.size.x * 1.7, tr.size.y * 1.1)
	halo.position = tr.get_center() - halo.size * 0.5 + Vector2(0, 30)
	var hm := CanvasItemMaterial.new()
	hm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	halo.material = hm
	halo.modulate.a = 0.0
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(halo)
	# Тень на снегу под кадкой
	var sh := TextureRect.new()
	sh.texture = _radial(Color(0, 0, 0.05, 0.55), Color(0, 0, 0.05, 0.0))
	sh.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sh.stretch_mode = TextureRect.STRETCH_SCALE
	sh.size = Vector2(tr.size.x * 1.0, 90)
	sh.position = Vector2(tr.get_center().x - sh.size.x * 0.5, tr.end.y - 62)
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sh)
	tree = _make_tree(stage)
	add_child(tree)
	tree_next = _make_tree(stage)
	tree_next.modulate.a = 0.0
	add_child(tree_next)
	# Мягкое мерцание огоньков: добавочная копия ёлки с лёгкой пульсацией
	glow = _make_tree(stage)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = mat
	glow.modulate = Color(1, 1, 1, 0)
	add_child(glow)

	snow = SnowLayer.new()
	add_child(snow)
	snow.build(W, H)

	# Заголовок
	var plaque := TextureRect.new()
	plaque.texture = _tex("res://assets/ui/plaque.png")
	plaque.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plaque.stretch_mode = TextureRect.STRETCH_SCALE
	plaque.position = Vector2(W * 0.5 - 150, 10)
	plaque.size = Vector2(300, 66)
	plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(plaque)
	var pl := Label.new()
	pl.text = "Вернём Новый год"
	pl.set_anchors_preset(Control.PRESET_FULL_RECT)
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pl.add_theme_font_size_override("font_size", 24)
	pl.add_theme_color_override("font_color", Color("fff3d6"))
	pl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.35))
	pl.add_theme_constant_override("outline_size", 3)
	plaque.add_child(pl)

	var back := Button.new()
	back.focus_mode = Control.FOCUS_NONE
	back.flat = true
	back.position = Vector2(8, 8)
	back.size = Vector2(56, 56)
	var bt := TextureRect.new()
	bt.texture = _tex("res://assets/ui/btn_back.png")
	bt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bt.stretch_mode = TextureRect.STRETCH_SCALE
	bt.size = back.size
	bt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(bt)
	back.pressed.connect(func(): get_tree().change_scene_to_file(HOME_SCENE))
	add_child(back)

	# Кнопка «Снег» (экономия батареи)
	snow_btn = _img_button("res://assets/ui/btn_brown.png", Rect2(W - 112, 14, 104, 44), "", 16)
	snow_btn.pressed.connect(_toggle_snow)
	add_child(snow_btn)

	# Панель стадии, звёзд и прогресса
	var info := TextureRect.new()
	info.texture = _tex("res://assets/ui/panel_wide.png")
	info.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	info.stretch_mode = TextureRect.STRETCH_SCALE
	info.position = Vector2(W * 0.5 - 160, 84)
	info.size = Vector2(320, 82)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(info)
	stage_label = Label.new()
	stage_label.position = Vector2(0, 6)
	stage_label.size = Vector2(320, 28)
	stage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage_label.add_theme_font_size_override("font_size", 18)
	stage_label.add_theme_color_override("font_color", BROWN)
	info.add_child(stage_label)
	bar = ProgressBar.new()
	bar.position = Vector2(28, 38)
	bar.size = Vector2(264, 12)
	bar.show_percentage = false
	bar.min_value = 0
	bar.max_value = STAGES - 1
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("56b335")
	fill.set_corner_radius_all(6)
	var back_s := StyleBoxFlat.new()
	back_s.bg_color = Color("d9c79a")
	back_s.set_corner_radius_all(6)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", back_s)
	info.add_child(bar)
	var star := TextureRect.new()
	star.texture = _tex("res://assets/ui/star_gold.png")
	star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	star.position = Vector2(110, 50)
	star.size = Vector2(24, 24)
	info.add_child(star)
	stars_label = Label.new()
	stars_label.position = Vector2(138, 48)
	stars_label.size = Vector2(170, 26)
	stars_label.add_theme_font_size_override("font_size", 17)
	stars_label.add_theme_color_override("font_color", BROWN)
	info.add_child(stars_label)

	# Нижние кнопки
	up_btn = _img_button("res://assets/ui/btn_yellow.png", Rect2(W * 0.5 - 150, H - 172, 300, 76), "", 22)
	up_btn.pressed.connect(_on_upgrade)
	add_child(up_btn)
	up_label = up_btn.get_meta("label")
	var close := _img_button("res://assets/ui/btn_green.png", Rect2(W * 0.5 - 150, H - 90, 300, 76), "К дому", 24)
	close.pressed.connect(func(): get_tree().change_scene_to_file(HOME_SCENE))
	add_child(close)

func _process(_dt: float) -> void:
	if glow == null:
		return
	if stage >= 2:
		var t := Time.get_ticks_msec() / 1000.0
		glow.modulate.a = 0.08 + 0.07 * sin(t * 2.4) + 0.03 * sin(t * 5.1)
		halo.modulate.a = (0.18 + 0.05 * sin(t * 2.4)) * (0.6 + 0.1 * stage)
	else:
		glow.modulate.a = 0.0
		halo.modulate.a = 0.0

func _refresh() -> void:
	stage_label.text = "%d из %d: %s" % [stage + 1, STAGES, STAGE_NAMES[stage]]
	bar.value = stage
	snow_btn.get_meta("label").text = "Снег: да" if bool(SaveManager.data.get("ny_snow", true)) else "Снег: нет"
	var free := SaveManager.stars_free()
	if stage < STAGES - 1:
		var cost: int = STAGE_COSTS[stage + 1]
		stars_label.text = "%d, нужно %d" % [free, cost]
		up_label.text = "Украсить: %d зв." % cost
		up_btn.modulate = Color.WHITE if free >= cost else Color(0.65, 0.65, 0.65)
	else:
		stars_label.text = "%d" % free
		if bool(SaveManager.data.get("ny_reward", false)):
			up_label.text = "Ёлка украшена!"
			up_btn.modulate = Color(0.65, 0.65, 0.65)
		else:
			up_label.text = "Забрать подарок!"
			up_btn.modulate = Color.WHITE
	if glow:
		glow.texture = _tex("res://assets/event/tree_%d.png" % (stage + 1))

func _toggle_snow() -> void:
	var on := not bool(SaveManager.data.get("ny_snow", true))
	SaveManager.data["ny_snow"] = on
	SaveManager.save_game()
	snow.set_enabled(on)
	_refresh()

func _on_upgrade() -> void:
	if busy:
		return
	if stage >= STAGES - 1:
		if not bool(SaveManager.data.get("ny_reward", false)):
			var bonus: Dictionary = SaveManager.data.get("bonus_tools", {})
			for k in ["water", "shovel", "secateurs", "basket"]:
				bonus[k] = int(bonus.get(k, 0)) + 1
			SaveManager.data["bonus_tools"] = bonus
			SaveManager.data["ny_reward"] = true
			AudioManager.sfx("reward")
			SaveManager.save_game()
			stars_label.text = "Подарок: по +1 каждого бустера!"
			_sparkles()
			_refresh()
		return
	var cost: int = STAGE_COSTS[stage + 1]
	if SaveManager.stars_free() < cost:
		stars_label.text = "Мало звёзд: нужно %d" % cost
		return
	busy = true
	SaveManager.spend_stars(cost)
	stage += 1
	SaveManager.data["ny_stage"] = stage
	SaveManager.save_game()
	await _crossfade()
	_refresh()
	busy = false

func _crossfade() -> void:
	tree_next.texture = _tex("res://assets/event/tree_%d.png" % (stage + 1))
	tree_next.modulate.a = 0.0
	tree_next.scale = Vector2(0.96, 0.96)
	glow.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(tree_next, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE)
	tw.tween_property(tree_next, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(tree, "modulate:a", 0.0, 0.45)
	_sparkles()
	await tw.finished
	tree.texture = tree_next.texture
	tree.modulate.a = 1.0
	tree_next.modulate.a = 0.0

func _sparkles() -> void:
	var r := _tree_rect()
	for i in 22:
		var names := ["star", "spark", "spark", "petal"]
		var t := _tex("res://assets/fx/fx_%s.png" % names[randi() % names.size()])
		if t == null:
			continue
		var tr := TextureRect.new()
		tr.texture = t
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var sz := randf_range(26.0, 54.0)
		tr.size = Vector2(sz, sz)
		tr.position = Vector2(r.position.x + randf() * r.size.x, r.position.y + randf() * r.size.y * 0.9)
		tr.z_index = 25
		tr.modulate.a = 0.0
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tr)
		var dur := randf_range(0.8, 1.3)
		var tw := create_tween().set_parallel(true)
		tw.tween_property(tr, "modulate:a", 1.0, 0.2).set_delay(randf() * 0.4)
		tw.tween_property(tr, "position:y", tr.position.y - randf_range(30.0, 90.0), dur)
		tw.tween_property(tr, "rotation", randf_range(-1.2, 1.2), dur)
		tw.tween_property(tr, "modulate:a", 0.0, 0.4).set_delay(dur - 0.4)
		tw.chain().tween_callback(tr.queue_free)
