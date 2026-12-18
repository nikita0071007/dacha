class_name SnowLayer
extends Control
## Два слоя падающего снега (дальний и ближний). Включается настройкой SaveManager.data["ny_snow"].

var far: GPUParticles2D
var near: GPUParticles2D

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 20

func build(w: float, h: float) -> void:
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	size = Vector2(w, h)
	far = _layer(w, h, 45, Vector2(0.25, 0.45), 55.0, 14.0, 0.6)
	near = _layer(w, h, 24, Vector2(0.5, 0.9), 105.0, 28.0, 0.9)
	set_enabled(bool(SaveManager.data.get("ny_snow", true)))

func set_enabled(on: bool) -> void:
	visible = on
	if far:
		far.emitting = on
	if near:
		near.emitting = on

func _layer(w: float, h: float, amount: int, scale_range: Vector2, fall: float, sway: float, alpha: float) -> GPUParticles2D:
	var p := GPUParticles2D.new()
	p.texture = load("res://assets/fx/snow.png")
	p.position = Vector2(w * 0.5, -12)
	p.amount = amount
	p.lifetime = (h + 40.0) / fall
	p.preprocess = p.lifetime
	p.visibility_rect = Rect2(-w, -40, w * 2, h + 120)
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(w * 0.55, 6.0, 1.0)
	m.direction = Vector3(0.12, 1.0, 0.0)
	m.spread = 16.0
	m.initial_velocity_min = fall * 0.85
	m.initial_velocity_max = fall * 1.15
	m.gravity = Vector3(0.0, 0.0, 0.0)
	m.turbulence_enabled = true
	m.turbulence_noise_strength = sway * 0.08
	m.scale_min = scale_range.x
	m.scale_max = scale_range.y
	m.color = Color(1.0, 0.99, 0.96, alpha)
	p.process_material = m
	add_child(p)
	return p
