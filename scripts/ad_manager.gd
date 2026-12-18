extends Node
## Реклама за вознаграждение, только по желанию игрока (autoload AdManager).
## Игрок сам нажимает кнопку «за рекламу»; принудительной рекламы в игре нет.
##
## Подключение настоящей рекламы: плагин «Godot Yandex Ads (Android)» (autoload YandexAds).
## Без плагина (и в обычной сборке) AdManager молчит: кнопки с рекламой не показываются.
## В отладочной сборке на компьютере включается ТЕСТОВАЯ реклама-заглушка (3 секунды), чтобы проверить игру.

signal state_changed

## Тестовый блок Яндекса. ПЕРЕД ВЫПУСКОМ заменить на настоящий ID из кабинета Яндекс Рекламы.
const REWARDED_UNIT := "demo-rewarded-yandex"
const DAILY_LIMIT := 8       # сколько наград за рекламу в сутки (чтобы не ломать баланс)
const COOLDOWN_SEC := 40.0   # пауза между показами
const FAKE_SECONDS := 3

var _plugin: Node = null
var _loaded := false
var _loading := false
var _earned := false
var _cb: Callable
var _last_end := -999.0
var _fake := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_plugin = get_node_or_null("/root/YandexAds")
	# Автозагрузка YandexAds есть на всех платформах, но работает только на Android в сборке с плагином.
	if _plugin != null and _plugin.has_method("is_available") and not _plugin.is_available():
		_plugin = null
	if _plugin != null:
		# Игра семейная: просим Яндекс показывать только рекламу, подходящую для детской аудитории.
		if _plugin.has_method("set_age_restricted"):
			_plugin.set_age_restricted(true)
		_connect_plugin()
		_request()
	elif OS.is_debug_build() and OS.get_name() in ["Windows", "Linux", "macOS"]:
		_fake = true
		_loaded = true

## Есть ли вообще рекламный провайдер (плагин или тестовая заглушка).
func enabled() -> bool:
	return _plugin != null or _fake

func daily_left() -> int:
	var today := Time.get_date_string_from_system()
	if str(SaveManager.data.get("ad_day", "")) != today:
		return DAILY_LIMIT
	return maxi(0, DAILY_LIMIT - int(SaveManager.data.get("ad_count", 0)))

## Можно ли прямо сейчас предложить игроку рекламу.
func ready_to_show() -> bool:
	if not enabled() or not _loaded or daily_left() <= 0:
		return false
	return Time.get_ticks_msec() / 1000.0 - _last_end >= COOLDOWN_SEC

## Показать рекламу. on_reward вызывается один раз, только если игрок досмотрел.
func show_rewarded(on_reward: Callable) -> void:
	if not ready_to_show():
		return
	_cb = on_reward
	_earned = false
	_loaded = false
	state_changed.emit()
	if _fake:
		_show_fake()
	else:
		_plugin_show()

func _count_reward() -> void:
	var today := Time.get_date_string_from_system()
	if str(SaveManager.data.get("ad_day", "")) != today:
		SaveManager.data["ad_day"] = today
		SaveManager.data["ad_count"] = 0
	SaveManager.data["ad_count"] = int(SaveManager.data.get("ad_count", 0)) + 1
	SaveManager.save_game()

func _finish() -> void:
	_last_end = Time.get_ticks_msec() / 1000.0
	if _earned:
		_count_reward()
		var cb := _cb
		_cb = Callable()
		if cb.is_valid():
			cb.call()
	_earned = false
	if _fake:
		_loaded = true
	else:
		_request()
	state_changed.emit()

# ---------- Плагин Яндекса ----------
# Методы и сигналы сверены с исходниками плагина GodotYandexAds 1.1.0:
# load_rewarded(id), show_rewarded(id) -> bool, сигналы rewarded_loaded(id), rewarded_failed_to_load(id, code, message),
# rewarded_failed_to_show(id, message), rewarded_dismissed(id), rewarded_rewarded(id, type, amount).

func _request() -> void:
	if _plugin == null or _loading:
		return
	_loading = true
	for m in ["load_rewarded", "load_rewarded_video"]:
		if _plugin.has_method(m):
			_plugin.call(m, REWARDED_UNIT) if _arg_count(m) > 0 else _plugin.call(m)
			return
	_loading = false

func _plugin_show() -> void:
	for m in ["show_rewarded", "show_rewarded_video"]:
		if _plugin.has_method(m):
			var ok = _plugin.call(m, REWARDED_UNIT) if _arg_count(m) > 0 else _plugin.call(m)
			if ok is bool and not ok:
				_earned = false
				_finish()
			return
	_finish()

func _arg_count(m: String) -> int:
	for info in _plugin.get_method_list():
		if info["name"] == m:
			return (info["args"] as Array).size()
	return 0

func _connect_plugin() -> void:
	for sig in _plugin.get_signal_list():
		var n: String = sig["name"]
		if not n.begins_with("rewarded"):
			continue
		var cb: Callable
		if n.ends_with("failed_to_load"):
			cb = func(_a = null, _b = null, _c = null, _d = null): _loading = false; _loaded = false; state_changed.emit()
		elif n.ends_with("loaded"):
			cb = func(_a = null, _b = null, _c = null, _d = null): _loading = false; _loaded = true; state_changed.emit()
		elif n.ends_with("dismissed"):
			cb = func(_a = null, _b = null, _c = null, _d = null): _finish()
		elif n.ends_with("failed_to_show"):
			cb = func(_a = null, _b = null, _c = null, _d = null): _earned = false; _finish()
		elif n == "rewarded" or n.ends_with("_rewarded") or n.ends_with("reward"):
			cb = func(_a = null, _b = null, _c = null, _d = null): _earned = true
		else:
			continue
		_plugin.connect(n, cb)

# ---------- Тестовая заглушка (только отладка на ПК) ----------

func _show_fake() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.85)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var l := Label.new()
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 28)
	l.add_theme_color_override("font_color", Color.WHITE)
	dim.add_child(l)
	for i in range(FAKE_SECONDS, 0, -1):
		l.text = "ТЕСТОВАЯ РЕКЛАМА\n(только в отладке)\n\n%d" % i
		await get_tree().create_timer(1.0).timeout
	layer.queue_free()
	_earned = true
	_finish()
