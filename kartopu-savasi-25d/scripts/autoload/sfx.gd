extends Node
## Ses yöneticisi. Ses dosyaları tools/gen_audio.py ile sentezlenir (assets/audio).

const POOL := 12

var _players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _music: AudioStreamPlayer
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.volume_db = -9.0
	add_child(_music)
	_music.finished.connect(func(): if GameState.music_on and _music.stream: _music.play())


func _stream(sound_name: String) -> AudioStream:
	if not _streams.has(sound_name):
		var st: AudioStream = null
		for ext in ["wav", "ogg"]:
			var path := "res://assets/audio/%s.%s" % [sound_name, ext]
			if ResourceLoader.exists(path):
				st = load(path)
				break
		if st is AudioStreamOggVorbis:
			(st as AudioStreamOggVorbis).loop = true
		_streams[sound_name] = st
	return _streams[sound_name]


func play(sound_name: String, pitch_var := 0.08, volume_db := 0.0) -> void:
	if not GameState.sfx_on:
		return
	var s := _stream(sound_name)
	if s == null:
		return
	var p := _players[_next]
	_next = (_next + 1) % POOL
	p.stream = s
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.volume_db = volume_db
	p.play()


## Belirli bir perdede çal (piyano/ksilofon notaları için)
func play_pitch(sound_name: String, pitch: float, volume_db := 0.0) -> void:
	play(sound_name, 0.0, volume_db)
	var p := _players[(_next - 1 + POOL) % POOL]
	if p.stream == _stream(sound_name):
		p.pitch_scale = pitch


func play_music(track: String) -> void:
	var s := _stream(track)
	if s == null:
		return
	if _music.stream == s and _music.playing:
		return
	_music.stream = s
	if GameState.music_on:
		_music.play()


## Müziği durdurur (hikâye sahnelerinde sessiz, gergin anlar için)
func stop_music() -> void:
	_music.stop()
	_music.stream = null


func set_music_enabled(on: bool) -> void:
	GameState.music_on = on
	if on:
		if _music.stream != null and not _music.playing:
			_music.play()
	else:
		_music.stop()
