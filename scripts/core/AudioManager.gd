extends Node

## AudioStreamRandomizer SFX pool + Dedicated Cartoon Spoken Voice Player + Seamless BGM.

signal voice_spoken(caption: String)

const POOL_SIZE := 14

const VOICE_CAPTIONS: Dictionary = {
	"hurt": ["Ouch! That hurt!", "Ow! Watch it!", "Oh my gosh! Why?!", "Ow! My butt!", "Hey! Not the face!", "Yowza! Quit it!"],
	"big_hurt": ["WHOA! Mommy!", "Oh no! I'm flying!", "My head is spinning!", "Ahhh! Too hard!"],
	"grab": ["Hey! Put me down!", "Whoa, don't drop me!", "Hey! Let go!"],
	"tickle": ["Hehehe! That tickles!", "Hahaha! Stop!", "Teeheehee!"],
	"splat": ["Ew! In my eyes!", "I just took a bath!"],
	"zap": ["BZZZT! My hair!", "Whoa, shocking!"],
	"freeze": ["Brrr! Popsicle!"],
	"machine_chipper": ["Wait! Not the chipper!"],
	"machine_mixer": ["Weeee! So dizzy!"],
	"ko": ["Okay, you win!", "Whoa! New toy time!"],
	"fire": ["Hot! Hot! My pants!", "Toasted marshmallow!"],
	"saw": ["Hey! Watch my stitches!"],
	"laser": ["Whoa! Too bright!"],
	"tornado": ["Whoa! A tornado! Help!"],
	"water": ["Brrr! Totally soaked!"],
}

var _players: Array[AudioStreamPlayer] = []
var _pool_cursor: int = 0
var _voice_player: AudioStreamPlayer
var _bgm_player: AudioStreamPlayer

var _randomizers: Dictionary = {}
var _voice_groups: Dictionary = {}
var _last_voice_idx: Dictionary = {}
var _last_voice_ms: int = 0

var _coin_streams: Array[AudioStream] = []
var _coin_streak: int = 0
var _coin_reset_timer: float = 0.0
var _last_play_ms: Dictionary = {}


func _ready() -> void:
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_players.append(p)

	# Dedicated non-overlapping spoken cartoon voice channel so Buddy's funny lines are crystal clear!
	_voice_player = AudioStreamPlayer.new()
	_voice_player.bus = &"SFX"
	_voice_player.volume_db = 4.0
	add_child(_voice_player)

	# Sound effects groups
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
	# New v2.0 Guns, Machines & KO Fanfare SFX
	_register_group("pop_gun", ["res://assets/audio/pop_gun.wav"], 1.16)
	_register_group("zap_electric", ["res://assets/audio/zap_electric.wav"], 1.12)
	_register_group("plunger_thwock", ["res://assets/audio/plunger_thwock.wav"], 1.15)
	_register_group("rocket_whoosh", ["res://assets/audio/rocket_whoosh.wav"], 1.08)
	_register_group("rocket_boom", ["res://assets/audio/rocket_boom.wav"], 1.10)
	_register_group("chipper_rumble", ["res://assets/audio/chipper_rumble.wav"], 1.06)
	_register_group("mixer_spin", ["res://assets/audio/mixer_spin.wav"], 1.08)
	_register_group("ko_fanfare", ["res://assets/audio/ko_fanfare.wav"], 1.02)
	_register_group("mega_boom", ["res://assets/audio/mega_boom.wav"], 1.08)
	_register_group("flame_roar", ["res://assets/audio/flame_roar.wav"], 1.12)
	_register_group("saw_buzz", ["res://assets/audio/saw_buzz.wav"], 1.12)
	_register_group("mega_laser", ["res://assets/audio/mega_laser.wav"], 1.06)

	# 25 Hilarious Spoken Buddy Cartoon Voice Lines!
	_register_voices("hurt", [
		"res://assets/audio/voices/hurt_1.mp3",
		"res://assets/audio/voices/hurt_2.mp3",
		"res://assets/audio/voices/hurt_3.mp3",
		"res://assets/audio/voices/hurt_4.mp3",
		"res://assets/audio/voices/hurt_5.mp3",
		"res://assets/audio/voices/hurt_6.mp3",
	])
	_register_voices("big_hurt", [
		"res://assets/audio/voices/big_hurt_1.mp3",
		"res://assets/audio/voices/big_hurt_2.mp3",
		"res://assets/audio/voices/big_hurt_3.mp3",
		"res://assets/audio/voices/big_hurt_4.mp3",
	])
	_register_voices("grab", [
		"res://assets/audio/voices/grab_1.mp3",
		"res://assets/audio/voices/grab_2.mp3",
		"res://assets/audio/voices/grab_3.mp3",
	])
	_register_voices("tickle", [
		"res://assets/audio/voices/tickle_1.mp3",
		"res://assets/audio/voices/tickle_2.mp3",
		"res://assets/audio/voices/tickle_3.mp3",
	])
	_register_voices("splat", [
		"res://assets/audio/voices/splat_1.mp3",
		"res://assets/audio/voices/splat_2.mp3",
	])
	_register_voices("zap", [
		"res://assets/audio/voices/zap_1.mp3",
		"res://assets/audio/voices/zap_2.mp3",
	])
	_register_voices("freeze", ["res://assets/audio/voices/freeze_1.mp3"])
	_register_voices("machine_chipper", ["res://assets/audio/voices/machine_1.mp3"])
	_register_voices("machine_mixer", ["res://assets/audio/voices/machine_2.mp3"])
	_register_voices("ko", [
		"res://assets/audio/voices/ko_1.mp3",
		"res://assets/audio/voices/ko_2.mp3",
	])
	_register_voices("fire", [
		"res://assets/audio/voices/fire_1.mp3",
		"res://assets/audio/voices/fire_2.mp3",
	])
	_register_voices("saw", ["res://assets/audio/voices/saw_1.mp3"])
	_register_voices("laser", ["res://assets/audio/voices/laser_1.mp3"])
	_register_voices("tornado", ["res://assets/audio/voices/tornado_1.mp3"])
	_register_voices("water", ["res://assets/audio/voices/water_1.mp3"])

	for p in ["res://assets/audio/coin_1.wav", "res://assets/audio/coin_2.wav", "res://assets/audio/coin_3.wav"]:
		var st := load(p) as AudioStream
		if st != null:
			_coin_streams.append(st)

	# Background marimba/ukulele music loop (gentle so Buddy's voice stands out!)
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.bus = &"Music"
	_bgm_player.volume_db = -4.0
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


func _register_voices(category: String, paths: Array[String]) -> void:
	var arr: Array[AudioStream] = []
	for p in paths:
		var st := load(p) as AudioStream
		if st != null:
			arr.append(st)
	if not arr.is_empty():
		_voice_groups[category] = arr


func _sync_buses() -> void:
	var sfx_idx := AudioServer.get_bus_index(&"SFX")
	var mus_idx := AudioServer.get_bus_index(&"Music")
	if sfx_idx >= 0:
		AudioServer.set_bus_mute(sfx_idx, SaveManager.mute_sfx)
	if mus_idx >= 0:
		AudioServer.set_bus_mute(mus_idx, SaveManager.mute_music)


func play_voice(category: String, interrupt: bool = false, min_gap_ms: int = 650) -> void:
	if SaveManager.mute_sfx or not _voice_groups.has(category):
		return
	var now := Time.get_ticks_msec()
	if not interrupt:
		if _voice_player.playing or (now - _last_voice_ms < min_gap_ms):
			return
	_last_voice_ms = now

	var arr: Array = _voice_groups[category]
	var idx := randi() % arr.size()
	if arr.size() > 1 and idx == int(_last_voice_idx.get(category, -1)):
		idx = (idx + 1) % arr.size()
	_last_voice_idx[category] = idx

	_voice_player.stream = arr[idx]
	_voice_player.pitch_scale = randf_range(1.06, 1.18) # Extra playful cartoon energy!
	_voice_player.play()
	if VOICE_CAPTIONS.has(category):
		var caps: Array = VOICE_CAPTIONS[category]
		voice_spoken.emit(String(caps[idx % caps.size()]))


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
	if now - int(_last_play_ms.get("_coin", 0)) < 45:
		return
	_last_play_ms["_coin"] = now

	var idx := mini(_coin_streak, _coin_streams.size() - 1)
	var p := _players[_pool_cursor]
	_pool_cursor = (_pool_cursor + 1) % POOL_SIZE
	p.stream = _coin_streams[idx]
	p.volume_db = -4.0
	p.pitch_scale = 1.0 + minf(float(_coin_streak) * 0.045, 0.36)
	p.play()
	_coin_streak = mini(_coin_streak + 1, 10)
	_coin_reset_timer = 0.85
