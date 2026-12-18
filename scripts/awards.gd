extends Control
## Экран «Награды»: шесть медалей за вехи, закрытые затемнены и подписаны условием.

const BROWN := Color("4a2b12")
const HOME_SCENE := "res://scenes/home/home.tscn"

var W := 540.0
var H := 1170.0
var say_label: Label
var tex_cache := {}

func _ready() -> void:
	AudioManager.play_music("menu")
	var sz := get_viewport_rect().size
	W = sz.x
	H = sz.y
	_build()
	var before := AwardDefs.unseen_count()
	AwardDefs.mark_all_seen()
	if before > 0:
		AudioManager.sfx("reward")
		say_label.text = "Новые награды! Так держать, %s!" % SaveManager.player_name() if SaveManager.player_name() != "" else "Новые награды! Так держать!"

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
	var plaque := _tr("res://assets/ui/plaque.png", Rect2(W * 0.5 - 120, 14, 240, 64))
	add_child(plaque)
	plaque.add_child(_lab("Награды", Rect2(0, 0, 240, 56), 26, Color("fff3d6")))
	var cp := _tr("res://assets/ui/panel_small.png", Rect2(W - 130, 14, 118, 46))
	add_child(cp)
	cp.add_child(_lab("%d / %d" % [AwardDefs.earned_count(), AwardDefs.list().size()], Rect2(0, 0, 118, 46), 18))
	# Две полки по три медали
	var defs := AwardDefs.list()
	for row in 2:
		var shelf_y := 110.0 + row * 300.0
		add_child(_tr("res://assets/ui/panel_wide.png", Rect2(14, shelf_y, W - 28, 280)))
		for col in 3:
			var d: Dictionary = defs[row * 3 + col]
			_add_medal(d, Rect2(14 + col * (W - 28) / 3.0, shelf_y, (W - 28) / 3.0, 280))
	var bp := _tr("res://assets/ui/panel_wide.png", Rect2(20, 720, W - 40, 150))
	add_child(bp)
	say_label = _lab("Нажми на медаль, чтобы узнать, как её получить.", Rect2(24, 8, bp.size.x - 48, bp.size.y - 16), 20)
	bp.add_child(say_label)
	if AwardDefs.earned_count() >= defs.size():
		add_child(_tr("res://assets/awards/crown.png", Rect2(W * 0.5 - 70, 870, 140, 100), true))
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

func _add_medal(d: Dictionary, cell: Rect2) -> void:
	var got := AwardDefs.earned(d["id"])
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.flat = true
	b.position = cell.position
	b.size = cell.size
	var icon := _tr("res://assets/awards/medal_%s.png" % d["id"], Rect2(cell.size.x * 0.5 - 62, 50, 124, 142), true)
	b.add_child(icon)
	if not got:
		icon.modulate = Color(0.28, 0.28, 0.3, 0.95)
		b.add_child(_tr("res://assets/ui/icon_lock.png", Rect2(cell.size.x * 0.5 - 22, 98, 44, 44), true))
	b.add_child(_lab(d["name"], Rect2(4, 196, cell.size.x - 8, 62), 16, BROWN if got else Color("7a6650")))
	b.pressed.connect(func():
		AudioManager.sfx("click")
		if got:
			say_label.text = "«%s»: получено!" % d["name"]
		else:
			say_label.text = "«%s»: %s." % [d["name"], d["hint"]])
	add_child(b)
