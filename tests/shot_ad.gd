extends Node
func _ready() -> void:
	var out := OS.get_cmdline_user_args()
	var s = load("res://scenes/levels/level.tscn").instantiate()
	add_child(s)
	for i in 15: await get_tree().process_frame
	s.tools["water"] = 0
	s._refresh_tools()
	s._on_tool("water")
	await get_tree().create_timer(0.5).timeout
	get_viewport().get_texture().get_image().save_png(out[0])
	s.overlay.queue_free(); s.overlay = null
	s.moves_left = 0
	s._end(false)
	await get_tree().create_timer(0.8).timeout
	get_viewport().get_texture().get_image().save_png(out[1])
	get_tree().quit()
