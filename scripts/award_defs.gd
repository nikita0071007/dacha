class_name AwardDefs
extends RefCounted
## Награды-медали: за вехи в игре. Условия считаются по сохранению, отдельно ничего не хранится,
## кроме списка «уже видел» (awards_seen).

static func list() -> Array:
	return [
		{"id": "cabbage", "name": "Начинающий огородник", "hint": "Пройди 5 уровней"},
		{"id": "carrot", "name": "Опытный огородник", "hint": "Пройди 10 уровней"},
		{"id": "tomato", "name": "Мастер урожая", "hint": "Пройди 20 уровней"},
		{"id": "pickles", "name": "Кладовка полная", "hint": "Собери все 7 банок в «Заготовках»"},
		{"id": "ornament", "name": "Ёлка наряжена", "hint": "Укрась ёлку до конца в событии «Новый год»"},
		{"id": "house", "name": "Дача мечты", "hint": "Улучши дачу до последней стадии"},
	]

static func earned(id: String) -> bool:
	var d: Dictionary = SaveManager.data
	var done_levels := int(d.get("level", 1)) - 1
	match id:
		"cabbage": return done_levels >= 5
		"carrot": return done_levels >= 10
		"tomato": return done_levels >= 20
		"pickles": return (d.get("pantry_claimed", []) as Array).size() >= 7
		"ornament": return int(d.get("ny_stage", 0)) >= 4
		"house": return int(d.get("home_stage", 1)) >= 5
	return false

static func earned_count() -> int:
	var n := 0
	for a in list():
		if earned(a["id"]):
			n += 1
	return n

static func unseen_count() -> int:
	var seen: Array = SaveManager.data.get("awards_seen", [])
	var n := 0
	for a in list():
		if earned(a["id"]) and not (a["id"] in seen):
			n += 1
	return n

static func mark_all_seen() -> void:
	var seen: Array = SaveManager.data.get("awards_seen", [])
	var changed := false
	for a in list():
		if earned(a["id"]) and not (a["id"] in seen):
			seen.append(a["id"])
			changed = true
	if changed:
		SaveManager.data["awards_seen"] = seen
		SaveManager.save_game()
