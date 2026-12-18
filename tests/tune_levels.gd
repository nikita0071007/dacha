extends SceneTree
## Подбор ходов/целей/препятствий под целевой процент побед умелого бота.
## Запуск: godot --headless --script tests/tune_levels.gd -- <от> <до> [drop]
const BotTest := preload("res://tests/bot_test.gd")

func _target(n: int) -> int:
	if n <= 15: return 75
	if n <= 20: return 65
	if n <= 25: return 55
	return 50

func _variant(base: Dictionary, delta: int, scale: float, drop: int) -> Dictionary:
	var lvl: Dictionary = base.duplicate(true)
	lvl["moves"] = int(base["moves"]) + delta
	var left := {"weed": 0, "crate": 0}
	var dropped := {"weed": 0, "crate": 0}
	var kept: Array = []
	for o in lvl["obstacles"]:
		if dropped[o["type"]] < drop:
			dropped[o["type"]] += 1
		else:
			kept.append(o)
			left[o["type"]] += 1
	lvl["obstacles"] = kept
	var ng: Array = []
	for g in lvl["goals"]:
		if left.has(g["type"]):
			if left[g["type"]] == 0:
				continue
			g["count"] = mini(int(g["count"]), left[g["type"]])
		else:
			g["count"] = maxi(6, int(round(int(g["count"]) * scale)))
		ng.append(g)
	lvl["goals"] = ng
	return lvl

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var use_drop := args.size() > 2
	var bot = BotTest.new()
	for n in range(int(args[0]), int(args[1]) + 1):
		var f := FileAccess.open("res://data/levels/level_%03d.json" % n, FileAccess.READ)
		var base: Dictionary = JSON.parse_string(f.get_as_text())
		var found := false
		for drop in (range(0, 5) if use_drop else [0]):
			for scale in [1.0, 0.85, 0.7]:
				for delta in range(0, 9):
					var lvl := _variant(base, delta, scale, drop)
					var w := 0
					for i in 24:
						if bot._play(lvl, 5000 + i, true): w += 1
					var pct := w * 100 / 24
					if pct >= _target(n):
						print("ТЮН %d moves=%d scale=%.2f drop=%d win=%d%%" % [n, lvl["moves"], scale, drop, pct])
						found = true
						break
				if found: break
			if found: break
		if not found:
			print("ТЮН %d НЕ НАЙДЕНО" % n)
	quit()
