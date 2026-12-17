extends Node

## AudioStreamRandomizer SFX pool + seamless BGM player with Master Limiter safety.

const POOL_SIZE := 14

var _players: Array[AudioStreamPlayer] = []
var _pool_cursor: int = 0
var _bgm_player: AudioStreamPlayer
var _randomizers: Dictionary = {}
var _coin_streams: Array[AudioStream] = []
var _coin_streak: int = 0
var _coin_reset_timer: float = 0.0
var _last_play_ms: Dictionary = {}


func _ready() -> void:
	# Create SFX player ring buffer
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_players.append(p)

	# Build AudioStreamRandomizer groups (±12–18% pitch shift + multiple streams)
	_register_group("thud_soft", ["res://assets/audio/thud_soft_1.wav", "res://assets/audio/thud_soft_2.wav"], 1.15)
	_register_group("thud_med", ["res://assets/audio/thud_med.wav", "res://assets/audio/thud_soft_2.wav"], 1.14)
	_register_group("thud_heavy", ["res://assets/audio/thud_heavy.wav", "res://assets/audio/thud_med.wav"], 1.12)
	_register_group("squeak", ["res://assets/audio/squeak_1.wav", "res://assets/audio/squeak_2.wav"], 1.18)
	_register_group("boing", ["res://assets/audio/boing_1.wav", "res://assets/audio/boing_2.wav"], 1.16)
	_register_group("splat_paint", ["res://assets/audio/splat_paint.wav"], 1.16)
	_register_group("splat_pie", ["res://assets/audio/splat_pie.wav"], 1.14)
	_register_group("splash", ["res://assets/audio/splash_water.wav"], 1.15)
	_register_group("pop", ["res://assets/audio/pop_bubble.wav"], 1.18)
	_register_group("ice_freeze", ["res://assets/audio/ice_freeze.wav"], 1.08)
	_register_group("ice_shatter", ["res://assets/audio/ice_shatter.wav"], 1.12)
	_register_group("giggle", ["res://assets/audio/giggle_1.wav", "res://assets/audio/giggle_2.wav", "res://assets/audio/xylo_happy.wav"], 1.15)
	_register_group("whistle", ["res://assets/audio/whoosh_whistle.wav"], 1.08)
	_register_group("tick", ["res://assets/audio/bomb_tick.wav"], 1.06)
	_register_group("bomb_pop", ["res://assets/audio/bomb_pop.wav"], 1.12)
	_register_group("wash", ["res://assets/audio/wash_bubbles.wav"], 1.08)
	_register_group("ui_pop", ["res://assets/audio/ui_pop.wav"], 1.12)
	_register_group("unlock", ["res://assets/audio/unlock_fanfare.wav"], 1.02)

	for p in ["res://assets/audio/coin_1.wav", "res://assets/audio/coin_2.wav", "res://assets/audio/coin_3.wav"]:
		var st := load(p) as AudioStream
		if st != null:
			_coin_streams.append(st)

	# Background marimba/ukulele music loop
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.bus = &"Music"
	var bgm := load("res://assets/audio/bgm_playroom.wav")
	if bgm is AudioStreamWAV:
		var wav: AudioStreamWAV = bgm.duplicate()
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
		_bgm_player.stream = wav
	elif bgm is AudioStream:
		_bgm_player.stream = bgm
	add_child(_bgm_player)

	SaveManager.prefs_changed.connect(_sync_buses)
	_sync_buses()
	if _bgm_player.stream != null:
		_bgm_player.play()


func _process(delta: float) -> void:
	if _coin_reset_timer > 0.0:
		_coin_reset_timer -= delta
		if _coin_reset_timer <= 0.0:
			_coin_streak = 0


func _register_group(key: String, paths: Array[String], pitch_shift: float) -> void:
	var rand := AudioStreamRandomizer.new()
	rand.random_pitch = pitch_shift
	rand.random_volume_offset_db = 1.5
	for p in paths:
		var st := load(p) as AudioStream
		if st != null:
			rand.add_stream(-1, st, 1.0)
	if rand.streams_count > 0:
		_randomizers[key] = rand


func _sync_buses() -> void:
	var sfx_idx := AudioServer.get_bus_index(&"SFX")
	var mus_idx := AudioServer.get_bus_index(&"Music")
	if sfx_idx >= 0:
		AudioServer.set_bus_mute(sfx_idx, SaveManager.mute_sfx)
	if mus_idx >= 0:
		AudioServer.set_bus_mute(mus_idx, SaveManager.mute_music)


func play_sfx(key: String, volume_db: float = 0.0, min_gap_ms: int = 35) -> void:
	if SaveManager.mute_sfx or not _randomizers.has(key):
		return
	var now := Time.get_ticks_msec()
	var prev := int(_last_play_ms.get(key, 0))
	if now - prev < min_gap_ms:
		return
	_last_play_ms[key] = now

	var p := _players[_pool_cursor]
	_pool_cursor = (_pool_cursor + 1) % POOL_SIZE
	p.stream = _randomizers[key]
	p.volume_db = volume_db
	p.pitch_scale = 1.0
	p.play()


func play_coin_pickup() -> void:
	if SaveManager.mute_sfx or _coin_streams.is_empty():
		return
	var now := Time.get_ticks_msec()
	if now - int(_last_play_ms.get("_coin", 0)) < 40:
		return
	_last_play_ms["_coin"] = now

	var idx := mini(_coin_streak, _coin_streams.size() - 1)
	var p := _players[_pool_cursor]
	_pool_cursor = (_pool_cursor + 1) % POOL_SIZE
	p.stream = _coin_streams[idx]
	p.volume_db = -3.0
	p.pitch_scale = 1.0 + minf(float(_coin_streak) * 0.045, 0.36)
	p.play()
	_coin_streak = mini(_coin_streak + 1, 10)
	_coin_reset_timer = 0.85
