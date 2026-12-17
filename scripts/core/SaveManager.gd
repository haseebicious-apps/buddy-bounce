extends Node

## Persistent atomic JSON save manager (user://save_data.json) + Kick-the-Buddy KO Progress Bar.

signal coins_changed(new_coins: int)
signal unlock_changed()
signal room_changed(room_id: String)
signal outfit_changed(outfit_id: String)
signal prefs_changed()
signal ko_progress_changed(current: float, max_val: float, level: int)
signal ko_level_up(new_level: int, unlocked_toy_id: String)

const SAVE_PATH := "user://save_data.json"
const SAVE_TMP := "user://save_data.tmp"

var coins: int = 25
var ko_level: int = 1
var ko_progress: float = 0.0
var unlocked_toys: Array[String] = []
var unlocked_outfits: Array[String] = []
var selected_room: String = "playroom"
var selected_outfit: String = "default"
var mute_music: bool = false
var mute_sfx: bool = false
var show_fps: bool = false
var all_unlocked: bool = false

var _save_dirty := false
var _save_cooldown := 0.0


func _ready() -> void:
	_init_defaults()
	load_data()


func _process(delta: float) -> void:
	if _save_dirty:
		_save_cooldown -= delta
		if _save_cooldown <= 0.0:
			_save_dirty = false
			_write_atomic()


func _init_defaults() -> void:
	unlocked_toys.clear()
	for t in GameData.TOYS:
		if int(t["cost"]) == 0:
			unlocked_toys.append(String(t["id"]))
	unlocked_outfits.clear()
	for o in GameData.OUTFITS:
		if int(o["cost"]) == 0:
			unlocked_outfits.append(String(o["id"]))


func get_ko_max() -> float:
	# Generous fast-paced bar so kids unlock a crazy new machine/gun every 30-45 seconds!
	return 100.0 + float(mini(ko_level - 1, 10)) * 25.0


func add_ko_damage(amount: float) -> void:
	if amount <= 0.0:
		return
	var max_v := get_ko_max()
	ko_progress += amount
	if ko_progress >= max_v:
		ko_progress = 0.0
		ko_level += 1
		# Auto-unlock the next locked weapon or machine!
		var newly_unlocked := ""
		for tid in GameData.KO_UNLOCK_ORDER:
			if not unlocked_toys.has(tid):
				unlocked_toys.append(tid)
				newly_unlocked = tid
				break
		coins += 25
		coins_changed.emit(coins)
		unlock_changed.emit()
		ko_progress_changed.emit(ko_progress, get_ko_max(), ko_level)
		ko_level_up.emit(ko_level, newly_unlocked)
		_mark_dirty(true)
	else:
		ko_progress_changed.emit(ko_progress, max_v, ko_level)
		_mark_dirty(false)


func load_data() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var txt := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	coins = maxi(0, int(d.get("coins", 25)))
	ko_level = maxi(1, int(d.get("ko_level", 1)))
	ko_progress = clampf(float(d.get("ko_progress", 0.0)), 0.0, get_ko_max())
	selected_room = String(d.get("selected_room", "playroom"))
	selected_outfit = String(d.get("selected_outfit", "default"))
	mute_music = bool(d.get("mute_music", false))
	mute_sfx = bool(d.get("mute_sfx", false))
	show_fps = bool(d.get("show_fps", false))
	all_unlocked = bool(d.get("all_unlocked", false))

	var saved_toys: Variant = d.get("unlocked_toys", [])
	if typeof(saved_toys) == TYPE_ARRAY:
		for tid in saved_toys:
			var s := String(tid)
			if not unlocked_toys.has(s):
				unlocked_toys.append(s)

	var saved_outfits: Variant = d.get("unlocked_outfits", [])
	if typeof(saved_outfits) == TYPE_ARRAY:
		for oid in saved_outfits:
			var s := String(oid)
			if not unlocked_outfits.has(s):
				unlocked_outfits.append(s)


func _mark_dirty(immediate := false) -> void:
	if immediate:
		_save_dirty = false
		_write_atomic()
	else:
		_save_dirty = true
		_save_cooldown = 0.5


func _write_atomic() -> void:
	var payload := {
		"coins": coins,
		"ko_level": ko_level,
		"ko_progress": ko_progress,
		"unlocked_toys": unlocked_toys,
		"unlocked_outfits": unlocked_outfits,
		"selected_room": selected_room,
		"selected_outfit": selected_outfit,
		"mute_music": mute_music,
		"mute_sfx": mute_sfx,
		"show_fps": show_fps,
		"all_unlocked": all_unlocked,
	}
	var json_str := JSON.stringify(payload, "\t")
	var f := FileAccess.open(SAVE_TMP, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(json_str)
	f.flush()
	f.close()
	var abs_tmp := ProjectSettings.globalize_path(SAVE_TMP)
	var abs_dst := ProjectSettings.globalize_path(SAVE_PATH)
	DirAccess.rename_absolute(abs_tmp, abs_dst)


func add_coins(amount: int) -> void:
	if amount <= 0:
		return
	coins += amount
	coins_changed.emit(coins)
	_mark_dirty(false)


func is_toy_unlocked(toy_id: String) -> bool:
	if toy_id == "grab" or all_unlocked:
		return true
	return unlocked_toys.has(toy_id)


func try_unlock_toy(toy_id: String) -> bool:
	if is_toy_unlocked(toy_id):
		return true
	var info := GameData.get_toy(toy_id)
	var cost := int(info.get("cost", 0))
	if coins < cost:
		return false
	coins -= cost
	unlocked_toys.append(toy_id)
	coins_changed.emit(coins)
	unlock_changed.emit()
	_mark_dirty(true)
	return true


func is_outfit_unlocked(outfit_id: String) -> bool:
	if all_unlocked:
		return true
	return unlocked_outfits.has(outfit_id)


func try_unlock_outfit(outfit_id: String) -> bool:
	if is_outfit_unlocked(outfit_id):
		return true
	var info := GameData.get_outfit(outfit_id)
	var cost := int(info.get("cost", 0))
	if coins < cost:
		return false
	coins -= cost
	unlocked_outfits.append(outfit_id)
	coins_changed.emit(coins)
	unlock_changed.emit()
	_mark_dirty(true)
	return true


func set_room(room_id: String) -> void:
	selected_room = room_id
	room_changed.emit(room_id)
	_mark_dirty(true)


func set_outfit(outfit_id: String) -> void:
	selected_outfit = outfit_id
	outfit_changed.emit(outfit_id)
	_mark_dirty(true)


func set_all_unlocked(enabled: bool) -> void:
	all_unlocked = enabled
	unlock_changed.emit()
	prefs_changed.emit()
	_mark_dirty(true)


func set_mute_music(muted: bool) -> void:
	mute_music = muted
	prefs_changed.emit()
	_mark_dirty(true)


func set_mute_sfx(muted: bool) -> void:
	mute_sfx = muted
	prefs_changed.emit()
	_mark_dirty(true)


func set_show_fps(enabled: bool) -> void:
	show_fps = enabled
	prefs_changed.emit()
	_mark_dirty(true)
