extends Node
## Локальное сохранение в user://save.json (autoload SaveManager).

const SAVE_PATH := "user://save.json"
const SAVE_TMP_PATH := "user://save.json.tmp"
const SAVE_BAK_PATH := "user://save.json.bak"
## Версия схемы сохранения. Растёт, когда меняется смысл старых полей.
const SAVE_VERSION := 2

## Значения по умолчанию: старое сохранение без новых ключей не ломает игру.
const DEFAULTS := {
	"save_version": SAVE_VERSION,
	"level": 1,
	"stars": 0,
	"level_stars": {},
	"stars_spent": 0,
	"home_stage": 1,
	"ny_stage": 0,
	"last_daily": "",
	"daily_day": 0,
	"player_name": "",
	"player_gender": "",
	"ny_reward": false,
	"pantry_claimed": [],
	"bonus_tools": {},
	"greenhouse_stage": 1,
	"beds_stage": 1,
	"ny_snow": true,
	"music_on": true,
	"sound_on": true,
	"awards_seen": [],
	"ad_day": "",
	"ad_count": 0,
}

var data: Dictionary = DEFAULTS.duplicate(true)

func _ready() -> void:
	# На компьютере держим вертикальный кадр телефона по центру, а не растягиваем вширь.
	if OS.get_name() in ["Windows", "Linux", "macOS"]:
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	load_game()

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH) or FileAccess.file_exists(SAVE_BAK_PATH)

func _read_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var text := f.get_as_text()
	f.close()
	if text.strip_edges().is_empty():
		return {}
	var parsed = JSON.parse_string(text)
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}

func load_game() -> void:
	var loaded := _read_dict(SAVE_PATH)
	if loaded.is_empty():
		# Основной файл пропал или повреждён: берём резервную копию.
		loaded = _read_dict(SAVE_BAK_PATH)
		if not loaded.is_empty():
			push_warning("SaveManager: save.json повреждён, восстановлено из копии")
	if loaded.is_empty():
		data = DEFAULTS.duplicate(true)
		return
	var old_version := int(loaded.get("save_version", 1))
	data = _merge_with_defaults(loaded)
	_migrate(old_version)
	data["save_version"] = SAVE_VERSION
	if old_version != SAVE_VERSION:
		save_game()

## Берёт сохранённое поверх умолчаний; защищает от смены типа (JSON отдаёт числа дробными).
func _merge_with_defaults(loaded: Dictionary) -> Dictionary:
	var result: Dictionary = DEFAULTS.duplicate(true)
	for k in loaded:
		var v = loaded[k]
		if not result.has(k):
			result[k] = v  # неизвестный ключ оставляем (play_level и пр.)
			continue
		var want := typeof(result[k])
		var got := typeof(v)
		if got == want:
			result[k] = v
		elif want == TYPE_INT and got == TYPE_FLOAT:
			result[k] = int(v)
		elif want == TYPE_FLOAT and got == TYPE_INT:
			result[k] = float(v)
	return result

## Пошаговые миграции старых версий (v1 -> v2 только добавляет поля, их даёт слияние с умолчаниями).
## Новые миграции дописывать сюда: if from_version < 3: ...
func _migrate(_from_version: int) -> void:
	pass

## Атомарная запись: сначала во временный файл, потом замена; прошлая версия остаётся копией.
func save_game() -> void:
	data["save_version"] = SAVE_VERSION
	var f := FileAccess.open(SAVE_TMP_PATH, FileAccess.WRITE)
	if f == null:
		push_error("SaveManager: не удалось записать временный файл")
		return
	f.store_string(JSON.stringify(data))
	f.flush()
	f.close()
	var dir := DirAccess.open("user://")
	if dir == null:
		return
	if FileAccess.file_exists(SAVE_PATH):
		if FileAccess.file_exists(SAVE_BAK_PATH):
			dir.remove("save.json.bak")
		dir.rename("save.json", "save.json.bak")
	var err := dir.rename("save.json.tmp", "save.json")
	if err != OK:
		push_error("SaveManager: не удалось заменить save.json (%d)" % err)

## Звёзды за уровни: всего, потрачено на дачу и событие, свободно.
func stars_total() -> int:
	var n := 0
	var ls: Dictionary = data.get("level_stars", {})
	for k in ls:
		n += int(ls[k])
	return n

func stars_free() -> int:
	return stars_total() - int(data.get("stars_spent", 0))

func spend_stars(n: int) -> bool:
	if stars_free() < n:
		return false
	data["stars_spent"] = int(data.get("stars_spent", 0)) + n
	save_game()
	return true

## Как Марина обращается: «внучок Иван» / «внучка Аня» или просто имя.
func player_name() -> String:
	return str(data.get("player_name", ""))

func is_girl() -> bool:
	return str(data.get("player_gender", "")) == "girl"

## «Молодец» или «Молодчинка» по выбору игрока.
func praise() -> String:
	return "Молодчинка" if is_girl() else "Молодец"

## «внучок Иван» / «внучка Аня»; без имени — просто «внучек».
func call_me() -> String:
	var n := player_name()
	if n == "":
		return "внучка" if is_girl() else "внучок"
	return ("внучка " if is_girl() else "внучок ") + n
