extends Node
## godot --headless --path . res://tests/ad_test.tscn  (нужна отладочная сборка: работает тестовая реклама)
var fails := 0
func check(c: bool, m: String) -> void:
	print(("ok   " if c else "FAIL ") + m)
	if not c: fails += 1

func _find_btn(n: Node, part: String) -> Button:
	if n is Button:
		for c in n.get_children():
			if c is Label and part in (c as Label).text:
				return n
	for c in n.get_children():
		var r := _find_btn(c, part)
		if r != null: return r
	return null

func _ready() -> void:
	SaveManager.data["ad_day"] = ""
	SaveManager.data["ad_count"] = 0
	check(AdManager.enabled(), "тестовая реклама включена в отладке")
	var s = load("res://scenes/levels/level.tscn").instantiate()
	add_child(s)
	for i in 10: await get_tree().process_frame
	# 1. бустер за рекламу
	s.tools["water"] = 0
	s._refresh_tools()
	var lab: String = (s.tool_buttons["water"].get_meta("cnt") as Label).text
	check("рекламу" in lab, "при нуле бустеров на кнопке «+1 за рекламу»")
	s._on_tool("water")
	check(s.overlay != null, "открылось предложение")
	var yes := _find_btn(s.overlay, "Смотреть")
	check(yes != null, "кнопка «Смотреть» есть")
	yes.pressed.emit()
	await get_tree().create_timer(4.5).timeout
	check(int(s.tools["water"]) == 1, "после рекламы +1 бустер")
	check(int(SaveManager.data["ad_count"]) == 1, "засчитана 1 награда за сутки")
	# кулдаун
	check(not AdManager.ready_to_show(), "пауза между показами работает")
	AdManager._last_end = -999.0
	# 2. +5 ходов после поражения
	s.moves_left = 0
	s._end(false)
	for i in 5: await get_tree().process_frame
	var ba := _find_btn(s.overlay, "+5 ходов")
	check(ba != null, "в окне поражения есть «+5 ходов за рекламу»")
	ba.pressed.emit()
	await get_tree().create_timer(4.5).timeout
	check(s.moves_left == 5 and s.overlay == null and not s.busy, "дали 5 ходов, окно закрылось, игра продолжается")
	check(s.continued, "второй раз за попытку не предложат")
	# 3. дневной лимит
	SaveManager.data["ad_count"] = AdManager.DAILY_LIMIT
	AdManager._last_end = -999.0
	check(not AdManager.ready_to_show() and AdManager.daily_left() == 0, "дневной лимит останавливает рекламу")
	# 4. отказ не даёт награды
	SaveManager.data["ad_count"] = 0
	s.tools["shovel"] = 0
	s._refresh_tools()
	s._on_tool("shovel")
	var no := _find_btn(s.overlay, "Не надо")
	no.pressed.emit()
	await get_tree().process_frame
	check(int(s.tools["shovel"]) == 0 and s.overlay == null, "отказ: награды нет, окно закрылось")
	print("ИТОГ: ", "всё хорошо" if fails == 0 else "ошибок: %d" % fails)
	get_tree().quit()
