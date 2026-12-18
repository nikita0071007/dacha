extends Node
## Скриншот экранов: godot --path . res://tests/shot.tscn -- <сцена> <файл.png>

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var scene_path: String = args[0] if args.size() > 0 else "res://scenes/main/main_menu.tscn"
	var out: String = args[1] if args.size() > 1 else "/tmp/shot.png"
	if args.size() > 3:
		SaveManager.data["level"] = int(args[3])
		SaveManager.data["home_stage"] = int(args[3])
		SaveManager.data["level_stars"] = {"1": 3, "2": 3, "3": 3, "4": 3, "5": 3}
	SaveManager.data["last_daily"] = Time.get_date_string_from_system()
	SaveManager.data["pantry_claimed"] = ["pickles", "tomatoes"]
	var s = load(scene_path).instantiate()
	add_child(s)
	for i in 20:
		await get_tree().process_frame
	if args.size() > 2 and args[2] in ["win", "lose"] and s.has_method("_end"):
		s._end(args[2] == "win")
	await get_tree().create_timer(0.8).timeout
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit(0)
