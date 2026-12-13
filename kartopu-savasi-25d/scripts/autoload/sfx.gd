extends Node
## Ses yöneticisi. Ses dosyaları tools/gen_audio.py ile sentezlenir (assets/audio).

const POOL := 12

var _players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _music: AudioStreamPlayer
var _next := 0
## Hikâye seslendirmesi: kendi kanalında ("Ses") çalar; kanalın ses yüksekliği ölçülür,
## konuşanın ağzı bu ölçüye göre açılıp kapanır.
var _voice: AudioStreamPlayer
var _voice_bus := -1
var _spectrum: AudioEffectSpectrumAnalyzerInstance
## Ortam sesleri (rüzgâr, uzaktan çocuk sesleri): ad -> oynatıcı
var _amb: Dictionary = {}
var _duck_tw: Tween
const MUSIC_DB := -9.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.volume_db = MUSIC_DB
	add_child(_music)
	_music.finished.connect(func(): if GameState.music_on and _music.stream: _music.play())
	_voice_bus = AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(_voice_bus, "Ses")
	AudioServer.set_bus_send(_voice_bus, "Master")
	var an := AudioEffectSpectrumAnalyzer.new()
	an.buffer_length = 0.1
	AudioServer.add_bus_effect(_voice_bus, an)
	_voice = AudioStreamPlayer.new()
	_voice.bus = "Ses"
	# Oyun mola verince konuşma da durur
	_voice.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_voice)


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


## Seslendirilmiş bir repliği çalar; süresini (sn) döndürür. Ses efektleri kapalıysa çalmaz.
func play_voice(path: String) -> float:
	var st: AudioStream = load(path) if ResourceLoader.exists(path) else null
	if st == null:
		return 0.0
	if st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = false
	if GameState.sfx_on:
		_voice.stream = st
		_voice.play()
	return st.get_length()


func stop_voice() -> void:
	_voice.stop()


## Konuşma sırasında müzik ve ortam sesleri kısılır (konuşma net duyulsun), sonra geri açılır
func duck(on: bool) -> void:
	if _duck_tw:
		_duck_tw.kill()
	_duck_tw = create_tween().set_parallel(true)
	_duck_tw.tween_property(_music, "volume_db", MUSIC_DB - 10.0 if on else MUSIC_DB, 0.25 if on else 0.8)


## Konuşmanın o anki şiddeti (0..1): ağız oynatma ve konuşma çubukları için
func voice_level() -> float:
	if not _voice.playing:
		return 0.0
	if _spectrum == null:
		_spectrum = AudioServer.get_bus_effect_instance(_voice_bus, 0) as AudioEffectSpectrumAnalyzerInstance
		if _spectrum == null:
			return 0.0
	var m := _spectrum.get_magnitude_for_frequency_range(90.0, 3500.0).length()
	if m <= 0.0:
		return 0.0
	return clampf((linear_to_db(m) + 50.0) / 34.0, 0.0, 1.0)


## Ortam sesini (döngü) açar ya da yumuşakça kısar. Ses efektleri kapalıysa çalmaz.
func ambience(sound_name: String, on: bool, volume_db := -8.0, fade := 1.2) -> void:
	var p: AudioStreamPlayer = _amb.get(sound_name)
	if on:
		if not GameState.sfx_on:
			return
		if p == null:
			p = AudioStreamPlayer.new()
			p.process_mode = Node.PROCESS_MODE_PAUSABLE
			add_child(p)
			_amb[sound_name] = p
			p.stream = _stream(sound_name)
		if not p.playing:
			p.volume_db = -40.0
			p.play()
		create_tween().tween_property(p, "volume_db", volume_db, fade)
	elif p != null and p.playing:
		var tw := create_tween()
		tw.tween_property(p, "volume_db", -40.0, fade)
		tw.tween_callback(p.stop)


## Bütün ortam seslerini kısar
func stop_ambience(fade := 1.0) -> void:
	for k in _amb.keys():
		ambience(k, false, 0.0, fade)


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
