extends Control
## Заставка по макету 01: обложка + кнопки «Играть», «Продолжить», «Письмо от Никиты».

const LEVEL_SCENE := "res://scenes/home/home.tscn"
## Пробный текст письма. Никита заменит на свой.
const LETTER_TEXT := "Дорогая бабушка Марина!\n\nЭту игру я сделал для тебя. Спасибо, что всегда ждёшь меня на даче.\n\nТвой внук Никита"

const GREEN := Color("56b335")
const GREEN_BORDER := Color("8a5a2f")
const CREAM := Color("fbf1d6")
const BROWN := Color("4a2b12")

var _music_btn: Button
var _sound_btn: Button

func _ready() -> void:
	AudioManager.play_music("menu")
	var bg := TextureRect.new()
	bg.texture = load("res://assets/backgrounds/cover.png")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	box.offset_left = 50
	box.offset_right = -50
	box.offset_top = -420
	box.offset_bottom = -60
	box.add_theme_constant_override("separation", 16)
	add_child(box)

	var play := _make_button("Играть", GREEN, GREEN_BORDER, Color.WHITE, 40)
	play.custom_minimum_size.y = 90
	play.pressed.connect(_on_play)
	box.add_child(play)

	if SaveManager.has_save():
		var cont := _make_button("Продолжить", CREAM, GREEN_BORDER, BROWN, 26)
		cont.pressed.connect(_on_play)
		box.add_child(cont)

	if SaveManager.player_name() != "":
		var rename := _make_button("Сменить имя", CREAM, GREEN_BORDER, BROWN, 22)
		rename.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/intro/intro.tscn"))
		box.add_child(rename)

	var letter := _make_button("Письмо от Никиты", CREAM, GREEN_BORDER, BROWN, 26)
	letter.pressed.connect(_on_letter)
	box.add_child(letter)

	# Переключатели музыки и звука справа сверху (значки появятся с готовыми плитками).
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top.offset_left = -240
	top.offset_right = -16
	top.offset_top = 16
	top.offset_bottom = 76
	top.add_theme_constant_override("separation", 10)
	add_child(top)
	_music_btn = _make_icon_button()
	_music_btn.pressed.connect(func(): _toggle("music_on", _music_btn, "Музыка"))
	top.add_child(_music_btn)
	_sound_btn = _make_icon_button()
	_sound_btn.pressed.connect(func(): _toggle("sound_on", _sound_btn, "Звук"))
	top.add_child(_sound_btn)
	var snow_b := _make_button("Снег: да" if bool(SaveManager.data.get("ny_snow", true)) else "Снег: нет", CREAM, GREEN_BORDER, BROWN, 14)
	snow_b.custom_minimum_size = Vector2(72, 60)
	snow_b.pressed.connect(func():
		var on := not bool(SaveManager.data.get("ny_snow", true))
		SaveManager.data["ny_snow"] = on
		SaveManager.save_game()
		snow_b.text = "Снег: да" if on else "Снег: нет")
	top.add_child(snow_b)
	_refresh_toggle(_music_btn, "music_on", "Музыка")
	_refresh_toggle(_sound_btn, "sound_on", "Звук")

func _make_icon_button() -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.flat = true
	b.custom_minimum_size = Vector2(60, 60)
	var tr := TextureRect.new()
	tr.name = "Icon"
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(tr)
	return b

func _make_button(text: String, fill: Color, border: Color, font_color: Color, size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	UiStyle.style_button(b, fill, border, font_color, size)
	return b

func _toggle(key: String, btn: Button, label: String) -> void:
	SaveManager.data[key] = not SaveManager.data[key]
	SaveManager.save_game()
	AudioManager.refresh()
	_refresh_toggle(btn, key, label)

func _refresh_toggle(btn: Button, key: String, label: String) -> void:
	var on: bool = SaveManager.data[key]
	var kind := "music" if key == "music_on" else "sound"
	var path := "res://assets/ui/icon_%s_%s.png" % [kind, "on" if on else "off"]
	var icon := btn.get_node_or_null("Icon") as TextureRect
	if icon != null and ResourceLoader.exists(path):
		icon.texture = load(path)
	else:
		btn.text = label if on else label + " выкл."

func _on_play() -> void:
	if str(SaveManager.data.get("player_name", "")) == "":
		get_tree().change_scene_to_file("res://scenes/intro/intro.tscn")
	else:
		get_tree().change_scene_to_file(LEVEL_SCENE)

func _on_letter() -> void:
	var d := AcceptDialog.new()
	d.title = "Письмо от Никиты"
	d.dialog_text = LETTER_TEXT
	d.ok_button_text = "Закрыть"
	d.min_size = Vector2i(440, 260)
	add_child(d)
	d.popup_centered()
