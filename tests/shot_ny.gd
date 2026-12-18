extends Node
func _ready():
	var a := OS.get_cmdline_user_args()
	SaveManager.data["level_stars"] = {"1":3,"2":3,"3":3,"4":3,"5":3,"6":3,"7":3,"8":3}
	SaveManager.data["stars_spent"] = 0
	SaveManager.data["ny_stage"] = int(a[0])
	SaveManager.data["last_daily"] = Time.get_date_string_from_system()
	SaveManager.data["home_stage"] = 4
	var s = load(a[1]).instantiate()
	add_child(s)
	await get_tree().create_timer(2.0).timeout
	get_viewport().get_texture().get_image().save_png(a[2])
	get_tree().quit()
