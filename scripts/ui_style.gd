class_name UiStyle
## Деревянный / зелёный стиль кнопок кодом (пока без готовых плиток из макета).

static func box(fill: Color, border: Color, radius := 28) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(5)
	s.set_corner_radius_all(radius)
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 6
	s.shadow_offset = Vector2(0, 4)
	s.content_margin_top = 14
	s.content_margin_bottom = 14
	return s

static func style_button(b: Button, fill: Color, border: Color, font_color: Color, font_size: int) -> void:
	b.add_theme_stylebox_override("normal", box(fill, border))
	b.add_theme_stylebox_override("hover", box(fill.lightened(0.08), border))
	b.add_theme_stylebox_override("pressed", box(fill.darkened(0.12), border))
	b.add_theme_color_override("font_color", font_color)
	b.add_theme_color_override("font_hover_color", font_color)
	b.add_theme_color_override("font_pressed_color", font_color)
	b.add_theme_font_size_override("font_size", font_size)
