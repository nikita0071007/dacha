extends Control
## Знакомство при первом запуске: Марина спрашивает, внучек или внучка, и как зовут.

const BROWN := Color("4a2b12")
const FONT_PATH := "res://assets/fonts/Neucha.ttf"
var font: Font
const NEXT_SCENE := "res://scenes/home/home.tscn"

var W := 540.0
var H := 1170.0
var gender := ""
var name_edit: LineEdit
var boy_btn: Button
var girl_btn: Button
var go_btn: Button
var hint: Label
var tex_cache := {}

func _ready() -> void:
	AudioManager.play_music("menu")
	var sz := get_viewport_rect().size
	W = sz.x
	H = sz.y
	if ResourceLoader.exists(FONT_PATH):
		font = load(FONT_PATH)
	gender = str(SaveManager.data.get("player_gender", ""))
	_build()
	_update()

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
	if font:
		l.add_theme_font_override("font", font)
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
	add_child(_tr("res://assets/sprites/pose_win.png", Rect2(W * 0.5 - 205, 330 + 38 - 362, 410, 362), true))  # сидят за рамкой, обрез спрятан

	var panel := _tr("res://assets/ui/win_panel.png", Rect2(W * 0.5 - 200, 330, 400, 600))
	add_child(panel)
	var q := Label.new()
	q.text = "Здравствуй!\nЯ бабушка Марина.\nА кто ты — внучек или внучка?"
	q.position = Vector2(30, 80)
	q.size = Vector2(340, 96)
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	q.add_theme_font_override("font", font)
	q.add_theme_font_size_override("font_size", 25)
	q.add_theme_color_override("font_color", BROWN)
	panel.add_child(q)
	q.custom_minimum_size = Vector2(340, 96)
	q.size = Vector2(340, 96)
	boy_btn = _btn("res://assets/ui/btn_brown.png", Rect2(30, 190, 160, 64), "Внучок", 26)
	boy_btn.pressed.connect(func(): _set_gender("boy"))
	panel.add_child(boy_btn)
	girl_btn = _btn("res://assets/ui/btn_brown.png", Rect2(210, 190, 160, 64), "Внучка", 26)
	girl_btn.pressed.connect(func(): _set_gender("girl"))
	panel.add_child(girl_btn)
	var q2 := Label.new()
	q2.text = "Как тебя зовут?"
	q2.position = Vector2(30, 268)
	q2.size = Vector2(340, 36)
	q2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q2.add_theme_font_override("font", font)
	q2.add_theme_font_size_override("font_size", 25)
	q2.add_theme_color_override("font_color", BROWN)
	panel.add_child(q2)
	name_edit = LineEdit.new()
	name_edit.position = Vector2(50, 312)
	name_edit.size = Vector2(300, 56)
	name_edit.max_length = 14
	name_edit.placeholder_text = "Твоё имя"
	name_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_edit.add_theme_font_override("font", font)
	name_edit.add_theme_font_size_override("font_size", 26)
	name_edit.add_theme_color_override("font_color", BROWN)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("fff3d6")
	sb.border_color = Color("8a5a2b")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	name_edit.add_theme_stylebox_override("normal", sb)
	name_edit.add_theme_stylebox_override("focus", sb)
	name_edit.add_theme_color_override("font_placeholder_color", Color("b49a78"))
	name_edit.text = str(SaveManager.data.get("player_name", ""))
	name_edit.text_changed.connect(func(_t): _update())
	panel.add_child(name_edit)
	hint = Label.new()
	hint.position = Vector2(30, 384)
	hint.size = Vector2(340, 50)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_override("font", font)
	hint.add_theme_font_size_override("font_size", 19)
	hint.add_theme_color_override("font_color", BROWN)
	panel.add_child(hint)
	go_btn = _btn("res://assets/ui/btn_green.png", Rect2(70, 480, 260, 72), "Давай играть!", 28)
	go_btn.pressed.connect(_done)
	panel.add_child(go_btn)

func _set_gender(g: String) -> void:
	gender = g
	_update()

func _update() -> void:
	boy_btn.modulate = Color(1.2, 1.15, 0.8) if gender == "boy" else Color(0.75, 0.75, 0.75)
	girl_btn.modulate = Color(1.2, 1.15, 0.8) if gender == "girl" else Color(0.75, 0.75, 0.75)
	var nm := name_edit.text.strip_edges()
	var ok := gender != "" and nm != ""
	go_btn.modulate = Color.WHITE if ok else Color(0.6, 0.6, 0.6)
	if ok:
		hint.text = "Очень приятно, %s!" % nm
	else:
		hint.text = "Выбери, кто ты, и напиши имя."

func _done() -> void:
	var nm := name_edit.text.strip_edges()
	if gender == "" or nm == "":
		return
	SaveManager.data["player_gender"] = gender
	SaveManager.data["player_name"] = nm
	SaveManager.save_game()
	get_tree().change_scene_to_file(NEXT_SCENE)
