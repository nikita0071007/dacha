extends SceneTree
## godot --headless --script tests/save_test.gd
var fails := 0
func check(c: bool, m: String) -> void:
	print(("ok   " if c else "FAIL ") + m)
	if not c: fails += 1

func _w(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE); f.store_string(text); f.close()

func _init() -> void:
	var SM = load("res://scripts/save_manager.gd").new()
	var d := DirAccess.open("user://")
	for n in ["save.json", "save.json.bak", "save.json.tmp"]:
		if FileAccess.file_exists("user://" + n): d.remove(n)
	# 1. Старое сохранение без новых ключей, числа дробные
	_w("user://save.json", '{"level": 5.0, "stars_spent": 2.0, "level_stars": {"1": 3.0}, "player_name": "Аня", "play_level": 4}')
	SM.load_game()
	check(SM.data["level"] == 5 and typeof(SM.data["level"]) == TYPE_INT, "старое сохранение: уровень 5, тип int")
	check(SM.data["player_name"] == "Аня", "имя сохранилось")
	check(SM.data.has("awards_seen") and SM.data["ny_snow"] == true, "новые ключи добавлены по умолчанию")
	check(SM.data.has("play_level"), "неизвестный ключ не потерян")
	check(FileAccess.file_exists("user://save.json"), "после миграции сохранено")
	# 2. Копия
	SM.data["level"] = 7; SM.save_game()
	SM.data["level"] = 8; SM.save_game()
	check(FileAccess.file_exists("user://save.json.bak"), "есть резервная копия")
	# 3. Битый основной файл -> копия
	_w("user://save.json", "{ битый json ")
	SM.data = SM.DEFAULTS.duplicate(true)
	SM.load_game()
	check(SM.data["level"] == 7, "битый файл: восстановлено из копии (уровень 7)")
	# 4. Всё пусто -> умолчания
	for n in ["save.json", "save.json.bak"]:
		if FileAccess.file_exists("user://" + n): d.remove(n)
	SM.data = {"level": 99}
	SM.load_game()
	check(SM.data["level"] == 1 and not SM.has_save(), "нет файлов: чистый старт")
	print("ИТОГ: ", "всё хорошо" if fails == 0 else "ошибок: %d" % fails)
	quit()
