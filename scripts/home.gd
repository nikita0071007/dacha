extends Control
## Экран «Моя дача»: дача обновляется за звёзды, заработанные на уровнях.

const BROWN := Color("4a2b12")
const LEVEL_SCENE := "res://scenes/levels/level.tscn"
const MENU_SCENE := "res://scenes/main/main_menu.tscn"
const NY_SCENE := "res://scenes/event/ny_event.tscn"
const STAGES := 5
const STAGE_NAMES := ["Заброшенная дача", "Порядок наведён", "Новая крыша", "Дом с уютом", "Дача мечты"]
## Сколько звёзд нужно, чтобы перейти со стадии N на N+1.
const STAGE_COSTS := [3, 5, 7, 9]
## Положение и высота слоя забора (доли высоты картинки) для каждой стадии.
const FENCE_Y := [0.7310, 0.7310, 0.7310, 0.7255, 0.7255]
const FENCE_H := [0.1583, 0.1583, 0.1583, 0.1637, 0.1637]

var stage := 1
var W := 540.0
var H := 1170.0
var bg_rect: TextureRect
var fence_rect: TextureRect
var stage_label: Label
var stars_label: Label
var upgrade_btn: Button
var upgrade_label: Label
var play_label: Label
var busy := false
var tex_cache := {}

func _ready() -> void:
	AudioManager.play_music("menu")
	var sz := get_viewport_rect().size
	W = sz.x
	H = sz.y
	stage = clampi(int(SaveManager.data.get("home_stage", 1)), 1, STAGES)
	_build()
	_refresh()

func _tex(path: String) -> Texture2D:
	if not tex_cache.has(path):
		tex_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return tex_cache[path]

func stars_total() -> int:
	return SaveManager.stars_total()

func stars_free() -> int:
	return SaveManager.stars_free()

func _geom() -> Dictionary:
	var s := H / 1472.0
	var iw := 697.0 * s
	return {"x": (W - iw) * 0.5, "w": iw}

func _make_bg(st: int) -> TextureRect:
	var t := TextureRect.new()
	t.texture = _tex("res://assets/home/home_%d.jpg" % st)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	var g := _geom()
	t.position = Vector2(g["x"], 0)
	t.size = Vector2(g["w"], H)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

func _make_fence(st: int) -> TextureRect:
	var t := TextureRect.new()
	t.texture = _tex("res://assets/home/fence_%d.png" % st)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	var g := _geom()
	t.position = Vector2(g["x"], FENCE_Y[st - 1] * H)
	t.size = Vector2(g["w"], FENCE_H[st - 1] * H)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t

func _img_button(path: String, r: Rect2, font_size: int) -> Button:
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
	bg_rect = _make_bg(stage)
	add_child(bg_rect)
	fence_rect = _make_fence(stage)
	add_child(fence_rect)
	_add_pet("cat", ["cat_sleep", "cat_play", "cat_wash"], 74.0)
	_add_pet("dog", ["dog_sleep", "dog_ball", "dog_sit"], W - 74.0)

	# Табличка заголовка
	var plaque := TextureRect.new()
	plaque.texture = _tex("res://assets/ui/plaque.png")
	plaque.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plaque.stretch_mode = TextureRect.STRETCH_SCALE
	plaque.position = Vector2(W * 0.5 - 130, 10)
	plaque.size = Vector2(260, 60)
	plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(plaque)
	var pl := Label.new()
	pl.text = "Моя дача"
	pl.set_anchors_preset(Control.PRESET_FULL_RECT)
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pl.add_theme_font_size_override("font_size", 26)
	pl.add_theme_color_override("font_color", Color("fff3d6"))
	pl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.35))
	pl.add_theme_constant_override("outline_size", 3)
	plaque.add_child(pl)

	# Кнопка назад в меню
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
	back.pressed.connect(func(): get_tree().change_scene_to_file(MENU_SCENE))
	add_child(back)

	# Панель со стадией и звёздами
	var info := TextureRect.new()
	info.texture = _tex("res://assets/ui/panel_wide.png")
	info.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	info.stretch_mode = TextureRect.STRETCH_SCALE
	info.position = Vector2(W * 0.5 - 150, 78)
	info.size = Vector2(300, 70)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(info)
	stage_label = Label.new()
	stage_label.position = Vector2(0, 6)
	stage_label.size = Vector2(300, 30)
	stage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage_label.add_theme_font_size_override("font_size", 19)
	stage_label.add_theme_color_override("font_color", BROWN)
	info.add_child(stage_label)
	var star := TextureRect.new()
	star.texture = _tex("res://assets/ui/star_gold.png")
	star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	star.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	star.position = Vector2(96, 36)
	star.size = Vector2(28, 28)
	info.add_child(star)
	stars_label = Label.new()
	stars_label.position = Vector2(128, 34)
	stars_label.size = Vector2(160, 30)
	stars_label.add_theme_font_size_override("font_size", 19)
	stars_label.add_theme_color_override("font_color", BROWN)
	info.add_child(stars_label)

	# Вход в событие «Вернём Новый год» и снег поверх экрана
	var ny := _img_button("res://assets/ui/btn_yellow.png", Rect2(W - 136, 14, 128, 46), 16)
	(ny.get_meta("label") as Label).text = "Новый год"
	ny.pressed.connect(func(): get_tree().change_scene_to_file(NY_SCENE))
	add_child(ny)
	var yard := _img_button("res://assets/ui/btn_green.png", Rect2(W - 136, 66, 128, 46), 16)
	(yard.get_meta("label") as Label).text = "Участок"
	yard.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/yard/yard.tscn"))
	add_child(yard)
	var pantry := _img_button("res://assets/ui/btn_yellow.png", Rect2(W - 136, 118, 128, 46), 16)
	(pantry.get_meta("label") as Label).text = "Заготовки"
	pantry.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/pantry/pantry.tscn"))
	add_child(pantry)
	var awards := _img_button("res://assets/ui/btn_green.png", Rect2(W - 136, 170, 128, 46), 16)
	(awards.get_meta("label") as Label).text = "Награды"
	awards.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/awards/awards.tscn"))
	add_child(awards)
	if AwardDefs.unseen_count() > 0:
		var dot := Label.new()
		dot.text = "!"
		dot.position = Vector2(W - 28, 158)
		dot.size = Vector2(26, 26)
		dot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		dot.add_theme_font_size_override("font_size", 18)
		dot.add_theme_color_override("font_color", Color.WHITE)
		var dsb := StyleBoxFlat.new()
		dsb.bg_color = Color("d63a2a")
		dsb.set_corner_radius_all(13)
		dsb.set_border_width_all(2)
		dsb.border_color = Color.WHITE
		dot.add_theme_stylebox_override("normal", dsb)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(dot)
	if (SaveManager.data.get("pantry_claimed", []) as Array).size() >= 7:
		var badge := TextureRect.new()
		badge.texture = load("res://assets/ui/panel_small.png")
		badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		badge.stretch_mode = TextureRect.STRETCH_SCALE
		badge.position = Vector2(W - 136, 224)
		badge.size = Vector2(128, 34)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(badge)
		var st := TextureRect.new()
		st.texture = load("res://assets/ui/star_gold.png")
		st.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		st.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		st.position = Vector2(6, 5)
		st.size = Vector2(24, 24)
		badge.add_child(st)
		var bl := Label.new()
		bl.text = "Кладовка 7/7"
		bl.position = Vector2(30, 0)
		bl.size = Vector2(96, 34)
		bl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bl.add_theme_font_size_override("font_size", 14)
		bl.add_theme_color_override("font_color", Color("4a2b12"))
		badge.add_child(bl)
	_daily_bonus(W, H)
	var snow := SnowLayer.new()
	add_child(snow)
	snow.build(W, H)

	# Нижние кнопки
	upgrade_btn = _img_button("res://assets/ui/btn_yellow.png", Rect2(W * 0.5 - 150, H - 172, 300, 76), 22)
	upgrade_btn.pressed.connect(_on_upgrade)
	add_child(upgrade_btn)
	upgrade_label = upgrade_btn.get_meta("label")
	var play := _img_button("res://assets/ui/btn_green.png", Rect2(W * 0.5 - 150, H - 90, 300, 76), 24)
	play.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/map/map.tscn"))
	add_child(play)
	play_label = play.get_meta("label")

func _refresh() -> void:
	stage_label.text = "%s (%d из %d)" % [STAGE_NAMES[stage - 1], stage, STAGES]
	if stage < STAGES:
		var cost: int = STAGE_COSTS[stage - 1]
		stars_label.text = "%d, нужно %d" % [stars_free(), cost]
		upgrade_label.text = "Улучшить дачу"
		upgrade_btn.modulate = Color.WHITE if stars_free() >= cost else Color(0.65, 0.65, 0.65)
	else:
		stars_label.text = "%d" % stars_free()
		upgrade_label.text = "Всё готово!"
		upgrade_btn.modulate = Color(0.65, 0.65, 0.65)
	play_label.text = "Играть: уровень %d" % int(SaveManager.data.get("level", 1))

func _on_upgrade() -> void:
	if busy or stage >= STAGES:
		return
	var cost: int = STAGE_COSTS[stage - 1]
	if stars_free() < cost:
		stars_label.text = "Мало звёзд: нужно %d" % cost
		return
	busy = true
	SaveManager.spend_stars(cost)
	stage += 1
	SaveManager.data["home_stage"] = stage
	SaveManager.save_game()
	await _crossfade()
	_refresh()
	busy = false

func _crossfade() -> void:
	var new_bg := _make_bg(stage)
	new_bg.modulate.a = 0.0
	add_child(new_bg)
	move_child(new_bg, bg_rect.get_index() + 1)
	var new_fence := _make_fence(stage)
	new_fence.modulate.a = 0.0
	add_child(new_fence)
	move_child(new_fence, fence_rect.get_index() + 1)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(new_bg, "modulate:a", 1.0, 0.9)
	tw.tween_property(new_fence, "modulate:a", 1.0, 0.9)
	tw.tween_property(fence_rect, "modulate:a", 0.0, 0.9)
	_sparkles()
	await tw.finished
	bg_rect.queue_free()
	fence_rect.queue_free()
	bg_rect = new_bg
	fence_rect = new_fence

func _sparkles() -> void:
	for i in 24:
		var names := ["star", "spark", "petal", "leaf"]
		var t := _tex("res://assets/fx/fx_%s.png" % names[randi() % names.size()])
		if t == null:
			continue
		var tr := TextureRect.new()
		tr.texture = t
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var sz := randf_range(28.0, 56.0)
		tr.size = Vector2(sz, sz)
		tr.position = Vector2(randf_range(40.0, W - 40.0), randf_range(H * 0.45, H * 0.8))
		tr.z_index = 5
		tr.modulate.a = 0.0
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tr)
		var dur := randf_range(0.9, 1.4)
		var tw := create_tween().set_parallel(true)
		tw.tween_property(tr, "modulate:a", 1.0, 0.2).set_delay(randf() * 0.4)
		tw.tween_property(tr, "position:y", tr.position.y - randf_range(60.0, 140.0), dur)
		tw.tween_property(tr, "rotation", randf_range(-1.5, 1.5), dur)
		tw.tween_property(tr, "modulate:a", 0.0, 0.4).set_delay(dur - 0.4)
		tw.chain().tween_callback(tr.queue_free)


## Ежедневный бонус: календарь на 7 дней. Пропуск дня сбрасывает серию на день 1.
const DAILY_NAMES := {"water": "Лейка", "shovel": "Лопата", "secateurs": "Секатор", "basket": "Корзина"}
const DAILY_KEYS := ["water", "shovel", "secateurs", "basket"]

func _daily_day() -> int:
	var today := Time.get_date_string_from_system()
	var last := str(SaveManager.data.get("last_daily", ""))
	if last == today:
		return 0
	if last == "":
		return 1
	var diff := int((Time.get_unix_time_from_datetime_string(today + "T00:00:00") - Time.get_unix_time_from_datetime_string(last + "T00:00:00")) / 86400.0)
	if diff == 1:
		return (int(SaveManager.data.get("daily_day", 0)) % 7) + 1
	return 1

func _daily_reward(day: int, picks: Array) -> Dictionary:
	match day:
		1: return {"water": 1}
		2: return {"shovel": 1}
		3: return {"secateurs": 1}
		4: return {"basket": 1}
		5:
			var r := {}
			for k in picks:
				r[k] = int(r.get(k, 0)) + 1
			return r
		6: return {"shovel": 2}
	return {"water": 1, "shovel": 1, "secateurs": 1, "basket": 1}

func _daily_bonus(W: float, H: float) -> void:
	var day := _daily_day()
	if day == 0:
		return
	var picks := [DAILY_KEYS[randi() % 4], DAILY_KEYS[randi() % 4]]
	var today := Time.get_date_string_from_system()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.z_index = 40
	add_child(dim)
	var bw := 500.0
	var bh := 700.0
	var box := TextureRect.new()
	box.texture = load("res://assets/ui/win_panel.png")
	box.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	box.stretch_mode = TextureRect.STRETCH_SCALE
	box.size = Vector2(bw, bh)
	box.position = Vector2((W - bw) * 0.5, (H - bh) * 0.5)
	dim.add_child(box)
	var head := Label.new()
	head.text = "Ежедневный бонус"
	head.position = Vector2(0, 10)
	head.size = Vector2(bw, 44)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_font_size_override("font_size", 24)
	head.add_theme_color_override("font_color", Color("fff3d6"))
	box.add_child(head)
	var sub := Label.new()
	sub.text = "Заходи каждый день, %s, и получай подарки!" % SaveManager.call_me()
	sub.position = Vector2(30, 66)
	sub.size = Vector2(bw - 60, 30)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 16)
	sub.add_theme_color_override("font_color", Color("4a2b12"))
	box.add_child(sub)
	var cw := 134.0
	var ch := 150.0
	for d in range(1, 8):
		var wide := d == 7
		var r: Rect2
		if wide:
			r = Rect2(36, 110 + 2 * (ch + 14), bw - 72, ch)
		else:
			r = Rect2(36 + ((d - 1) % 3) * (cw + 12), 110 + ((d - 1) / 3) * (ch + 14), cw, ch)
		var cell := TextureRect.new()
		cell.texture = load("res://assets/ui/panel_small.png")
		cell.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cell.stretch_mode = TextureRect.STRETCH_SCALE
		cell.position = r.position
		cell.size = r.size
		if d < day:
			cell.self_modulate = Color(0.6, 0.6, 0.6)
		elif d == day:
			cell.self_modulate = Color(1.2, 1.1, 0.7)
		box.add_child(cell)
		var dl := Label.new()
		dl.text = "День %d%s" % [d, " — суперприз!" if wide else ""]
		dl.position = Vector2(0, 6)
		dl.size = Vector2(r.size.x, 24)
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dl.add_theme_font_size_override("font_size", 15)
		dl.add_theme_color_override("font_color", Color("4a2b12"))
		cell.add_child(dl)
		var rw := _daily_reward(d, picks)
		var keys: Array = rw.keys()
		if wide:
			var bk := TextureRect.new()
			bk.texture = load("res://assets/ui/daily_basket.png")
			bk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			bk.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			bk.position = Vector2(r.size.x * 0.5 - 150, 28)
			bk.size = Vector2(100, 100)
			cell.add_child(bk)
		var n := keys.size()
		for j in n:
			var ic := TextureRect.new()
			ic.texture = load("res://assets/ui/tool_%s.png" % {"water": "water", "shovel": "shovel", "secateurs": "secateurs", "basket": "basket"}[keys[j]])
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			var isz := 56.0 if not wide else 64.0
			var span := (r.size.x - 40.0) if not wide else (r.size.x - 200.0)
			var step := minf(isz + 4.0, span / float(maxi(1, n)))
			var x0 := (r.size.x - step * n) * 0.5 + (0.0 if not wide else 50.0)
			ic.position = Vector2(x0 + j * step, 40 if not wide else 52)
			ic.size = Vector2(isz, isz)
			cell.add_child(ic)
		var txt := Label.new()
		var amount := 0
		for k in rw:
			amount += int(rw[k])
		if keys.size() == 1:
			txt.text = "%s ×%d" % [DAILY_NAMES[keys[0]], amount]
		else:
			txt.text = "%d бустера" % amount if amount < 5 else "%d бустеров" % amount
		txt.position = Vector2(0, r.size.y - 36)
		txt.size = Vector2(r.size.x, 26)
		txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		txt.add_theme_font_size_override("font_size", 15)
		txt.add_theme_color_override("font_color", Color("4a2b12"))
		cell.add_child(txt)
	var b := _img_button("res://assets/ui/btn_green.png", Rect2(bw * 0.5 - 130, bh - 78, 260, 62), 22)
	(b.get_meta("label") as Label).text = "Забрать подарок"
	box.add_child(b)
	b.pressed.connect(func():
		var bonus: Dictionary = SaveManager.data.get("bonus_tools", {})
		var rw := _daily_reward(day, picks)
		for k in rw:
			bonus[k] = int(bonus.get(k, 0)) + int(rw[k])
		SaveManager.data["bonus_tools"] = bonus
		AudioManager.sfx("reward")
		SaveManager.data["last_daily"] = today
		SaveManager.data["daily_day"] = day
		SaveManager.save_game()
		dim.queue_free())

## Муся и Доня на траве у забора: касание меняет позу.
const PET_BASE_Y := 1036.0
const PET_SCALE := 0.42

func _add_pet(kind: String, poses: Array, cx: float) -> void:
	var tr := TextureRect.new()
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_STOP
	tr.set_meta("idx", randi() % poses.size())
	_pet_pose(tr, poses, cx)
	add_child(tr)
	tr.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_pet_tap(tr, poses, cx)
		elif ev is InputEventScreenTouch and ev.pressed:
			_pet_tap(tr, poses, cx))

func _pet_pose(tr: TextureRect, poses: Array, cx: float) -> void:
	var tex := _tex("res://assets/pets/%s.png" % poses[int(tr.get_meta("idx"))])
	if tex == null:
		return
	tr.texture = tex
	var sz := Vector2(tex.get_width(), tex.get_height()) * PET_SCALE
	tr.size = sz
	tr.position = Vector2(cx - sz.x * 0.5, PET_BASE_Y - sz.y)
	tr.pivot_offset = Vector2(sz.x * 0.5, sz.y)

func _pet_tap(tr: TextureRect, poses: Array, cx: float) -> void:
	tr.set_meta("idx", (int(tr.get_meta("idx")) + 1) % poses.size())
	_pet_pose(tr, poses, cx)
	var tw := create_tween()
	tw.tween_property(tr, "scale", Vector2(1.12, 0.88), 0.07)
	tw.tween_property(tr, "scale", Vector2(0.94, 1.1), 0.1)
	tw.tween_property(tr, "scale", Vector2.ONE, 0.12)
