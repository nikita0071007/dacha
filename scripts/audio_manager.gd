extends Node
## Музыка и звуки. Файлы кладутся в res://assets/audio/ (ogg, mp3 или wav).
## Нет файла: тишина, ошибок нет.
## Музыка: menu, map, level, newyear. Звуки: match, swap, crate, weed, click, booster, water, win, lose, reward.

const DIR := "res://assets/audio/"
const EXTS := ["ogg", "mp3", "wav"]
const MUSIC_DB := -12.0
const SFX_DB := 2.0

var _music: AudioStreamPlayer
var _current := ""
var _cache := {}
var _sfx_pool: Array[AudioStreamPlayer] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music = AudioStreamPlayer.new()
	_music.volume_db = MUSIC_DB
	add_child(_music)
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.volume_db = SFX_DB
		add_child(p)
		_sfx_pool.append(p)
	get_tree().node_added.connect(_on_node_added)

func _on_node_added(n: Node) -> void:
	# Звук нажатия на любую кнопку без правок в сценах.
	if n is BaseButton:
		(n as BaseButton).pressed.connect(func(): sfx("click"))

func _load(name: String) -> AudioStream:
	if _cache.has(name):
		return _cache[name]
	var s: AudioStream = null
	for e in EXTS:
		var path := "%s%s.%s" % [DIR, name, e]
		if ResourceLoader.exists(path):
			s = load(path)
			break
	_cache[name] = s
	return s

func _on(key: String) -> bool:
	return bool(SaveManager.data.get(key, true))

## Фоновая музыка. Повторный вызов с тем же именем ничего не перезапускает.
func play_music(name: String) -> void:
	if name == _current and _music.playing:
		return
	_current = name
	var s := _load(name)
	if s == null:
		_music.stop()
		return
	if "loop" in s:
		s.loop = true
	_music.stream = s
	if _on("music_on"):
		_music.volume_db = -40.0
		_music.play()
		create_tween().tween_property(_music, "volume_db", MUSIC_DB, 0.8)

## Короткий звук. pitch можно повышать для цепочек.
func sfx(name: String, pitch := 1.0) -> void:
	if not _on("sound_on"):
		return
	var s := _load(name)
	if s == null:
		return
	for p in _sfx_pool:
		if not p.playing:
			p.stream = s
			p.pitch_scale = pitch
			p.play()
			return

## Вызывается после переключения «Музыка»/«Звук» в меню.
func refresh() -> void:
	if _on("music_on"):
		if _current != "" and not _music.playing:
			var keep := _current
			_current = ""
			play_music(keep)
	else:
		_music.stop()

## Приглушить музыку на время джингла победы или поражения.
func duck(seconds := 3.0) -> void:
	if not _music.playing:
		return
	var tw := create_tween()
	tw.tween_property(_music, "volume_db", MUSIC_DB - 14.0, 0.2)
	tw.tween_interval(seconds)
	tw.tween_property(_music, "volume_db", MUSIC_DB, 1.0)
