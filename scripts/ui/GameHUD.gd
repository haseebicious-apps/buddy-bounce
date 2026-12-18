class_name GameHUD
extends CanvasLayer

## v2.0 Kid-Friendly Responsive HUD for Phones (Portrait & Landscape) & Tablets:
## - Top Bar: Coins + Outfits + Rooms + Wash + Settings
## - Kick-the-Buddy KO Progress Bar (fills on hits/blasts -> Level Up & auto-unlocks machines/guns!)
## - Dedicated Big Circular GRAB HAND Button on bottom-right (outside the bottom menu!)
## - Generous Bottom 4-Tab Toy Dock with crisp icons + 1-word labels + tap-to-show hint toast!

signal toy_selected(toy_id: String)
signal wash_requested()
signal reset_room_requested()
signal buddy_count_cycled(new_count: int)

var _font: Font
var _root: Control
var _top_bar: PanelContainer
var _ko_panel: PanelContainer
var _ko_bar: ProgressBar
var _ko_level_lbl: Label
var _ko_next_lbl: Label
var _ko_next_icon: TextureRect
var _mission_panel: PanelContainer
var _mission_label: Label
var _mission_count_lbl: Label
var _mission_reward_icon: TextureRect
var _unlock_banner: PanelContainer
var _unlock_banner_icon: TextureRect
var _unlock_banner_title: Label
var _unlock_banner_btn: Button
var _unlock_banner_toy_id: String = ""
var _unlock_banner_tween: Tween
var _bottom_dock: PanelContainer
var _grab_btn: Button
var _hint_panel: PanelContainer
var _hint_label: Label
var _hint_tween: Tween

var _coin_label: Label
var _coin_icon: TextureRect
var _fps_label: Label
var _buddy_count_btn: Button
var _buddy_count: int = 1

var _tab_buttons: Array[Button] = []
var _toy_row: HBoxContainer
var _current_tab: int = 0
var _selected_toy: String = "grab"

# Modals
var _modal_backdrop: Control
var _modal_panel: PanelContainer
var _modal_content: VBoxContainer
var _modal_title: Label
var _modal_open: bool = false

# Parent 2-second press-and-hold gate state
var _parent_hold_active: bool = false
var _parent_hold_time: float = 0.0
var _parent_bar: ProgressBar
var _parent_btn: Button

# In-App Self-Updater UI references
var _upd_status_lbl: Label
var _upd_bar: ProgressBar
var _upd_action_btn: Button
var _upd_settings_btn: Button

var top_safe_inset: float = 156.0
var bottom_safe_inset: float = 208.0


func _ready() -> void:
	layer = 10
	_font = load("res://assets/fonts/Outfit-Bold.ttf") as Font

	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_build_top_bar()
	_build_ko_bar()
	_build_mission_bar()
	_build_bottom_dock()
	_build_grab_hand_button()
	_build_hint_toast()
	_build_unlock_banner()
	_build_fps_label()
	_build_modal_shell()

	SaveManager.coins_changed.connect(_on_coins_changed)
	SaveManager.unlock_changed.connect(_refresh_all_unlocks)
	SaveManager.prefs_changed.connect(_sync_fps_visibility)
	SaveManager.ko_progress_changed.connect(_on_ko_progress_changed)
	SaveManager.ko_level_up.connect(_on_ko_level_up_banner)
	SaveManager.mission_updated.connect(_on_mission_updated)
	SaveManager.mission_completed.connect(_on_mission_completed_banner)
	UpdateManager.update_available.connect(_on_update_available)
	UpdateManager.up_to_date.connect(_on_update_up_to_date)
	UpdateManager.check_failed.connect(_on_update_check_failed)
	UpdateManager.download_progress.connect(_on_update_download_progress)
	UpdateManager.download_finished.connect(_on_update_download_finished)
	UpdateManager.download_failed.connect(_on_update_download_failed)

	_on_coins_changed(SaveManager.coins)
	_on_ko_progress_changed(SaveManager.ko_progress, SaveManager.get_ko_max(), SaveManager.ko_level)
	_on_mission_updated(SaveManager.get_active_mission(), SaveManager.get_active_mission_progress())
	_select_tab(0)
	_update_grab_visual()
	_sync_fps_visibility()
	refresh_safe_layout()


func is_modal_open() -> bool:
	return _modal_open


func get_coin_target_pos() -> Vector2:
	if _coin_icon != null:
		return _coin_icon.get_global_rect().get_center()
	return Vector2(96, 64)


func is_point_over_hud(screen_pos: Vector2) -> bool:
	if _modal_open:
		return true
	if _top_bar != null and _top_bar.get_global_rect().grow(6.0).has_point(screen_pos):
		return true
	if _ko_panel != null and _ko_panel.get_global_rect().grow(4.0).has_point(screen_pos):
		return true
	if _mission_panel != null and _mission_panel.visible and _mission_panel.get_global_rect().grow(4.0).has_point(screen_pos):
		return true
	if _bottom_dock != null and _bottom_dock.get_global_rect().grow(6.0).has_point(screen_pos):
		return true
	if _grab_btn != null and _grab_btn.get_global_rect().grow(8.0).has_point(screen_pos):
		return true
	if _unlock_banner != null and _unlock_banner.visible and _unlock_banner.get_global_rect().grow(6.0).has_point(screen_pos):
		return true
	return false


func refresh_safe_layout() -> void:
	var vp_size := get_viewport().get_visible_rect().size
	var win_size := Vector2(DisplayServer.window_get_size())
	var safe_px := DisplayServer.get_display_safe_area()

	var top_pad := 16.0
	var bot_pad := 14.0
	var left_pad := 14.0
	var right_pad := 14.0

	if win_size.x > 1.0 and win_size.y > 1.0 and safe_px.size.x > 0 and safe_px.size.y > 0:
		var scale_x := vp_size.x / win_size.x
		var scale_y := vp_size.y / win_size.y
		top_pad = maxf(16.0, float(safe_px.position.y) * scale_y + 6.0)
		var bottom_cut := maxf(0.0, win_size.y - float(safe_px.position.y + safe_px.size.y))
		bot_pad = maxf(12.0, bottom_cut * scale_y + 8.0)
		left_pad = maxf(14.0, float(safe_px.position.x) * scale_x + 8.0)
		var right_cut := maxf(0.0, win_size.x - float(safe_px.position.x + safe_px.size.x))
		right_pad = maxf(14.0, right_cut * scale_x + 8.0)

	var usable_w := maxf(320.0, vp_size.x - left_pad - right_pad)
	var is_landscape := vp_size.x > vp_size.y

	# Top Bar
	var top_w := minf(usable_w, 980.0)
	var top_h := 76.0 if is_landscape else 82.0
	_top_bar.position = Vector2((vp_size.x - top_w) * 0.5, top_pad)
	_top_bar.size = Vector2(top_w, top_h)

	# KO Progress Bar slim strip cleanly centered right under top bar
	var ko_w := minf(top_w, 640.0)
	var ko_h := 46.0
	_ko_panel.position = Vector2((vp_size.x - ko_w) * 0.5, top_pad + top_h + 6.0)
	_ko_panel.size = Vector2(ko_w, ko_h)

	# Interactive Mission Pill right beneath KO Bar
	var m_bottom := _ko_panel.position.y + ko_h
	if _mission_panel != null:
		var mw := minf(top_w, 640.0)
		var mh := 44.0
		_mission_panel.position = Vector2((vp_size.x - mw) * 0.5, m_bottom + 5.0)
		_mission_panel.size = Vector2(mw, mh)
		if _mission_panel.visible:
			m_bottom += mh + 5.0

	if _unlock_banner != null:
		var ub_w := minf(usable_w - 28.0, 560.0)
		var ub_h := 124.0
		_unlock_banner.size = Vector2(ub_w, ub_h)
		_unlock_banner.position = Vector2((vp_size.x - ub_w) * 0.5, m_bottom + 10.0)

	# Bottom Dock + Dedicated Big Circular Grab Hand Button!
	var grab_sz := 116.0 if is_landscape else 108.0
	if is_landscape:
		# Generous wide bottom dock on landscape phones & tablets, big circular Grab button on right!
		var dock_h := 178.0
		var dock_w := clampf(usable_w - grab_sz - 28.0, 520.0, 920.0)
		var total_w := dock_w + 18.0 + grab_sz
		var start_x := (vp_size.x - total_w) * 0.5
		_bottom_dock.position = Vector2(start_x, vp_size.y - bot_pad - dock_h)
		_bottom_dock.size = Vector2(dock_w, dock_h)
		_grab_btn.position = Vector2(start_x + dock_w + 18.0, vp_size.y - bot_pad - grab_sz - 24.0)
		_grab_btn.size = Vector2(grab_sz, grab_sz)
		bottom_safe_inset = bot_pad + dock_h + 6.0
	else:
		# Portrait phone/tablet: full-width bottom dock + floating big circular Grab Hand right above bottom-right!
		var dock_h := 206.0
		var dock_w := minf(usable_w, 680.0)
		_bottom_dock.position = Vector2((vp_size.x - dock_w) * 0.5, vp_size.y - bot_pad - dock_h)
		_bottom_dock.size = Vector2(dock_w, dock_h)
		_grab_btn.position = Vector2(
			vp_size.x - right_pad - grab_sz - 4.0,
			_bottom_dock.position.y - grab_sz - 14.0
		)
		_grab_btn.size = Vector2(grab_sz, grab_sz)
		bottom_safe_inset = bot_pad + dock_h + 6.0

	# Hint toast centered right above bottom dock
	var hw := minf(usable_w - 40.0, 520.0)
	_hint_panel.size = Vector2(hw, 52.0)
	_hint_panel.position = Vector2((vp_size.x - hw) * 0.5, _bottom_dock.position.y - 62.0)

	_fps_label.position = Vector2(left_pad + 6.0, m_bottom + 6.0)
	top_safe_inset = m_bottom + 6.0


func _make_panel_style(bg: Color, border: Color, radius: int = 24, border_w: int = 4) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0.12, 0.08, 0.20, 0.26)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 4)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


func _style_icon_button(btn: Button, bg: Color, border: Color, radius: int = 18, border_w: int = 4) -> void:
	btn.add_theme_stylebox_override(&"normal", _make_panel_style(bg, border, radius, border_w))
	btn.add_theme_stylebox_override(&"hover", _make_panel_style(bg.lightened(0.08), border, radius, border_w))
	btn.add_theme_stylebox_override(&"pressed", _make_panel_style(bg.darkened(0.10), border, radius, border_w))
	btn.add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())
	if _font != null:
		btn.add_theme_font_override(&"font", _font)


func _build_top_bar() -> void:
	_top_bar = PanelContainer.new()
	_top_bar.add_theme_stylebox_override(&"panel",
		_make_panel_style(Color(1.0, 0.98, 0.94, 0.92), Color(0.22, 0.16, 0.28, 0.85), 26, 4))
	_root.add_child(_top_bar)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override(&"separation", 10)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_top_bar.add_child(hbox)

	# Coin Pill
	var coin_pill := PanelContainer.new()
	coin_pill.add_theme_stylebox_override(&"panel",
		_make_panel_style(Color(1.0, 0.90, 0.42, 1.0), Color(0.76, 0.46, 0.08, 1.0), 22, 4))
	coin_pill.custom_minimum_size = Vector2(142, 62)
	hbox.add_child(coin_pill)

	var ch := HBoxContainer.new()
	ch.add_theme_constant_override(&"separation", 6)
	ch.alignment = BoxContainer.ALIGNMENT_CENTER
	coin_pill.add_child(ch)

	_coin_icon = TextureRect.new()
	_coin_icon.texture = load("res://assets/sprites/toys/coin.png")
	_coin_icon.custom_minimum_size = Vector2(42, 42)
	_coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ch.add_child(_coin_icon)

	_coin_label = Label.new()
	_coin_label.text = "25"
	if _font != null:
		_coin_label.add_theme_font_override(&"font", _font)
	_coin_label.add_theme_font_size_override(&"font_size", 28)
	_coin_label.add_theme_color_override(&"font_color", Color(0.20, 0.12, 0.06))
	ch.add_child(_coin_label)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(spacer)

	# 1x / 2x / 3x Multi-Buddy Pill Button!
	_buddy_count_btn = Button.new()
	_buddy_count_btn.text = "1x"
	_buddy_count_btn.icon = load("res://assets/icons/icon_buddies.png")
	_buddy_count_btn.expand_icon = true
	_buddy_count_btn.custom_minimum_size = Vector2(92, 62)
	_style_icon_button(_buddy_count_btn, Color(1.0, 0.72, 0.24), Color(0.68, 0.34, 0.06), 20, 4)
	_buddy_count_btn.add_theme_font_size_override(&"font_size", 24)
	_buddy_count_btn.add_theme_color_override(&"font_color", Color(0.20, 0.10, 0.04))
	_buddy_count_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("unlock", -2.0, 40)
		_buddy_count = (_buddy_count % 3) + 1
		_buddy_count_btn.text = "%dx" % _buddy_count
		buddy_count_cycled.emit(_buddy_count)
		_show_hint("%d %s in the room!" % [_buddy_count, "Buddy" if _buddy_count == 1 else "Buddies"])
	)
	hbox.add_child(_buddy_count_btn)

	hbox.add_child(_make_hud_icon_btn("res://assets/icons/icon_outfits.png", func() -> void:
		AudioManager.play_sfx("ui_pop", -2.0, 40)
		_open_outfits_modal()
	))
	hbox.add_child(_make_hud_icon_btn("res://assets/icons/icon_rooms.png", func() -> void:
		AudioManager.play_sfx("ui_pop", -2.0, 40)
		_open_rooms_modal()
	))
	hbox.add_child(_make_hud_icon_btn("res://assets/icons/icon_wash.png", func() -> void:
		AudioManager.play_sfx("ui_pop", -2.0, 40)
		wash_requested.emit()
	))
	hbox.add_child(_make_hud_icon_btn("res://assets/icons/icon_settings.png", func() -> void:
		AudioManager.play_sfx("ui_pop", -2.0, 40)
		_open_settings_modal()
	))


func _make_hud_icon_btn(icon_path: String, cb: Callable) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(66, 62)
	btn.icon = load(icon_path)
	btn.expand_icon = true
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.flat = true
	btn.pressed.connect(cb)
	return btn


func _build_ko_bar() -> void:
	_ko_panel = PanelContainer.new()
	_ko_panel.add_theme_stylebox_override(&"panel",
		_make_panel_style(Color(0.20, 0.14, 0.30, 0.90), Color(1.0, 0.80, 0.24, 1.0), 22, 3))
	_root.add_child(_ko_panel)

	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 10)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	_ko_panel.add_child(h)

	_ko_level_lbl = Label.new()
	_ko_level_lbl.text = "KO LV 1"
	if _font != null:
		_ko_level_lbl.add_theme_font_override(&"font", _font)
	_ko_level_lbl.add_theme_font_size_override(&"font_size", 21)
	_ko_level_lbl.add_theme_color_override(&"font_color", Color(1.0, 0.88, 0.26))
	h.add_child(_ko_level_lbl)

	_ko_bar = ProgressBar.new()
	_ko_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ko_bar.custom_minimum_size = Vector2(180, 24)
	_ko_bar.show_percentage = false
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.12, 0.08, 0.20, 0.95)
	bg_sb.set_corner_radius_all(12)
	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = Color(1.0, 0.36, 0.24, 1.0)
	fill_sb.border_color = Color(1.0, 0.82, 0.30, 1.0)
	fill_sb.set_border_width_all(2)
	fill_sb.set_corner_radius_all(12)
	_ko_bar.add_theme_stylebox_override(&"background", bg_sb)
	_ko_bar.add_theme_stylebox_override(&"fill", fill_sb)
	h.add_child(_ko_bar)

	_ko_next_lbl = Label.new()
	_ko_next_lbl.text = "Next: Chipper"
	if _font != null:
		_ko_next_lbl.add_theme_font_override(&"font", _font)
	_ko_next_lbl.add_theme_font_size_override(&"font_size", 18)
	_ko_next_lbl.add_theme_color_override(&"font_color", Color(0.95, 0.96, 1.0))
	h.add_child(_ko_next_lbl)

	_ko_next_icon = TextureRect.new()
	_ko_next_icon.custom_minimum_size = Vector2(36, 36)
	_ko_next_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_ko_next_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h.add_child(_ko_next_icon)
	_update_next_unlock_icon()


func _update_next_unlock_icon() -> void:
	if _ko_next_icon == null:
		return
	for tid in GameData.KO_UNLOCK_ORDER:
		if not SaveManager.is_toy_unlocked(tid):
			var info := GameData.get_toy(tid)
			_ko_next_icon.texture = load(String(info["icon"]))
			if _ko_next_lbl != null:
				_ko_next_lbl.text = "Next: %s" % String(info["name"])
			return
	_ko_next_icon.texture = load("res://assets/sprites/toys/coin.png")
	if _ko_next_lbl != null:
		_ko_next_lbl.text = "+25c Bonus"


func _build_mission_bar() -> void:
	_mission_panel = PanelContainer.new()
	_mission_panel.add_theme_stylebox_override(&"panel",
		_make_panel_style(Color(0.14, 0.34, 0.58, 0.92), Color(0.45, 0.88, 1.0, 0.95), 20, 3))
	_root.add_child(_mission_panel)

	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 8)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	_mission_panel.add_child(h)

	var tag := Label.new()
	tag.text = "GOAL:"
	if _font != null:
		tag.add_theme_font_override(&"font", _font)
	tag.add_theme_font_size_override(&"font_size", 18)
	tag.add_theme_color_override(&"font_color", Color(1.0, 0.88, 0.28))
	h.add_child(tag)

	_mission_label = Label.new()
	_mission_label.text = "Punch or Shoot Buddy 5x"
	_mission_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _font != null:
		_mission_label.add_theme_font_override(&"font", _font)
	_mission_label.add_theme_font_size_override(&"font_size", 19)
	_mission_label.add_theme_color_override(&"font_color", Color.WHITE)
	h.add_child(_mission_label)

	_mission_count_lbl = Label.new()
	_mission_count_lbl.text = "0/5"
	if _font != null:
		_mission_count_lbl.add_theme_font_override(&"font", _font)
	_mission_count_lbl.add_theme_font_size_override(&"font_size", 19)
	_mission_count_lbl.add_theme_color_override(&"font_color", Color(0.46, 0.96, 0.56))
	h.add_child(_mission_count_lbl)

	_mission_reward_icon = TextureRect.new()
	_mission_reward_icon.custom_minimum_size = Vector2(32, 32)
	_mission_reward_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mission_reward_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h.add_child(_mission_reward_icon)


func _on_mission_updated(mission: Dictionary, progress: int) -> void:
	if _mission_panel == null:
		return
	if mission.is_empty():
		_mission_panel.visible = false
		return
	_mission_panel.visible = true
	_mission_label.text = String(mission["text"])
	_mission_count_lbl.text = "%d/%d" % [progress, int(mission["goal"])]
	var reward_id := String(mission["unlock"])
	var rinfo := GameData.get_toy(reward_id)
	if bool(rinfo.get("secret", false)):
		_mission_reward_icon.texture = load("res://assets/icons/icon_mystery.png")
	else:
		_mission_reward_icon.texture = load(String(rinfo["icon"]))


func _on_mission_completed_banner(_mission: Dictionary, unlocked_toy_id: String) -> void:
	if _unlock_banner == null or unlocked_toy_id == "":
		return
	var info := GameData.get_toy(unlocked_toy_id)
	_unlock_banner_toy_id = unlocked_toy_id
	_unlock_banner_icon.texture = load(String(info["icon"]))
	var prefix := "SECRET UNLOCKED" if bool(info.get("secret", false)) else "MISSION UNLOCKED"
	_unlock_banner_title.text = "%s: %s!" % [prefix, String(info["name"]).to_upper()]
	_unlock_banner_btn.visible = true
	_select_tab(int(info["tab"]))
	_show_unlock_banner_anim()


func _show_unlock_banner_anim() -> void:
	_unlock_banner.visible = true
	_unlock_banner.modulate.a = 1.0
	if _unlock_banner_tween != null and _unlock_banner_tween.is_valid():
		_unlock_banner_tween.kill()
	_unlock_banner_tween = create_tween()
	_unlock_banner_tween.tween_interval(4.8)
	_unlock_banner_tween.tween_property(_unlock_banner, "modulate:a", 0.0, 0.35)
	_unlock_banner_tween.tween_callback(func() -> void: _unlock_banner.visible = false)


func _build_unlock_banner() -> void:
	_unlock_banner = PanelContainer.new()
	_unlock_banner.add_theme_stylebox_override(&"panel",
		_make_panel_style(Color(1.0, 0.96, 0.78, 0.98), Color(1.0, 0.52, 0.08, 1.0), 26, 5))
	_unlock_banner.visible = false
	_root.add_child(_unlock_banner)

	var h := HBoxContainer.new()
	h.add_theme_constant_override(&"separation", 12)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	_unlock_banner.add_child(h)

	_unlock_banner_icon = TextureRect.new()
	_unlock_banner_icon.custom_minimum_size = Vector2(86, 86)
	_unlock_banner_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_unlock_banner_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	h.add_child(_unlock_banner_icon)

	var mid := VBoxContainer.new()
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(mid)

	_unlock_banner_title = Label.new()
	_unlock_banner_title.text = "NEW TOY UNLOCKED!"
	_unlock_banner_title.autowrap_mode = TextServer.AUTOWRAP_WORD
	if _font != null:
		_unlock_banner_title.add_theme_font_override(&"font", _font)
	_unlock_banner_title.add_theme_font_size_override(&"font_size", 24)
	_unlock_banner_title.add_theme_color_override(&"font_color", Color(0.24, 0.12, 0.06))
	mid.add_child(_unlock_banner_title)

	_unlock_banner_btn = Button.new()
	_unlock_banner_btn.text = "USE NOW!"
	_unlock_banner_btn.custom_minimum_size = Vector2(138, 68)
	_style_icon_button(_unlock_banner_btn, Color(0.26, 0.84, 0.42), Color(0.08, 0.48, 0.20), 20, 4)
	_unlock_banner_btn.add_theme_font_size_override(&"font_size", 22)
	_unlock_banner_btn.add_theme_color_override(&"font_color", Color.WHITE)
	_unlock_banner_btn.pressed.connect(func() -> void:
		_unlock_banner.visible = false
		if _unlock_banner_toy_id != "":
			var info := GameData.get_toy(_unlock_banner_toy_id)
			_select_tab(int(info["tab"]))
			_on_toy_pressed(_unlock_banner_toy_id)
	)
	h.add_child(_unlock_banner_btn)


func _on_ko_level_up_banner(new_level: int, unlocked_toy_id: String) -> void:
	if _unlock_banner == null:
		return
	_unlock_banner_toy_id = unlocked_toy_id
	if unlocked_toy_id != "":
		var info := GameData.get_toy(unlocked_toy_id)
		_unlock_banner_icon.texture = load(String(info["icon"]))
		_unlock_banner_title.text = "LV %d UNLOCKED: %s!" % [new_level, String(info["name"]).to_upper()]
		_unlock_banner_btn.visible = true
		# Auto-switch bottom dock to the newly unlocked tab so the kid immediately sees it!
		_select_tab(int(info["tab"]))
	else:
		_unlock_banner_icon.texture = load("res://assets/sprites/toys/coin.png")
		_unlock_banner_title.text = "KO LEVEL %d! +25 BONUS COINS!" % new_level
		_unlock_banner_btn.visible = false

	_show_unlock_banner_anim()


func _on_ko_progress_changed(current: float, max_val: float, level: int) -> void:
	if _ko_bar != null:
		_ko_bar.max_value = max_val
		_ko_bar.value = current
	if _ko_level_lbl != null:
		_ko_level_lbl.text = "KO LV %d" % level
	_update_next_unlock_icon()


func _build_grab_hand_button() -> void:
	_grab_btn = Button.new()
	_grab_btn.custom_minimum_size = Vector2(108, 108)
	_grab_btn.icon = load("res://assets/icons/btn_grab_hand.png")
	_grab_btn.expand_icon = true
	_grab_btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_grab_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_pop", -1.0, 40)
		_selected_toy = "grab"
		toy_selected.emit("grab")
		_update_grab_visual()
		_refresh_toy_buttons()
		_show_hint("GRAB & FLING Buddy or toss him in machines!")
	)
	_root.add_child(_grab_btn)


func _update_grab_visual() -> void:
	if _grab_btn == null:
		return
	var active := (_selected_toy == "grab")
	var bg := Color(0.28, 0.88, 1.0, 1.0) if active else Color(1.0, 0.96, 0.88, 0.92)
	var border := Color(1.0, 0.45, 0.10, 1.0) if active else Color(0.24, 0.18, 0.34, 0.90)
	_style_icon_button(_grab_btn, bg, border, 60, 6 if active else 4)


func _build_hint_toast() -> void:
	_hint_panel = PanelContainer.new()
	_hint_panel.add_theme_stylebox_override(&"panel",
		_make_panel_style(Color(0.18, 0.13, 0.28, 0.88), Color(1.0, 0.82, 0.26, 0.95), 20, 3))
	_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_panel.visible = false
	_root.add_child(_hint_panel)

	_hint_label = Label.new()
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if _font != null:
		_hint_label.add_theme_font_override(&"font", _font)
	_hint_label.add_theme_font_size_override(&"font_size", 22)
	_hint_label.add_theme_color_override(&"font_color", Color.WHITE)
	_hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_panel.add_child(_hint_label)


func _show_hint(msg: String) -> void:
	if _hint_panel == null or _hint_label == null:
		return
	_hint_label.text = msg
	_hint_panel.visible = true
	_hint_panel.modulate.a = 1.0
	if _hint_tween != null and _hint_tween.is_valid():
		_hint_tween.kill()
	_hint_tween = create_tween()
	_hint_tween.tween_interval(1.9)
	_hint_tween.tween_property(_hint_panel, "modulate:a", 0.0, 0.35)
	_hint_tween.tween_callback(func() -> void: _hint_panel.visible = false)


func _build_bottom_dock() -> void:
	_bottom_dock = PanelContainer.new()
	_bottom_dock.add_theme_stylebox_override(&"panel",
		_make_panel_style(Color(1.0, 0.98, 0.94, 0.95), Color(0.22, 0.16, 0.28, 0.92), 28, 4))
	_root.add_child(_bottom_dock)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override(&"separation", 6)
	_bottom_dock.add_child(vbox)

	# Row 1: 5 Category Tabs (including Tab 5: Secret "???" Super-Weapons!)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override(&"separation", 8)
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(tabs)

	_tab_buttons.clear()
	for i in range(GameData.TAB_ICONS.size()):
		var tb := Button.new()
		tb.custom_minimum_size = Vector2(64, 52)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.icon = load(GameData.TAB_ICONS[i])
		tb.expand_icon = true
		tb.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var idx := i
		tb.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_pop", -2.0, 40)
			_select_tab(idx)
		)
		tabs.add_child(tb)
		_tab_buttons.append(tb)

	# Row 2: 4 Big Toy/Gun/Machine Buttons with crisp icon + 1-word label
	_toy_row = HBoxContainer.new()
	_toy_row.add_theme_constant_override(&"separation", 10)
	_toy_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_toy_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(_toy_row)


func _select_tab(tab_idx: int) -> void:
	_current_tab = tab_idx
	for i in range(_tab_buttons.size()):
		var active := (i == _current_tab)
		var bg := Color(1.0, 0.84, 0.26, 1.0) if active else Color(0.92, 0.90, 0.96, 0.88)
		var border := Color(0.92, 0.42, 0.10, 1.0) if active else Color(0.66, 0.64, 0.74, 0.90)
		_style_icon_button(_tab_buttons[i], bg, border, 18)
	_refresh_toy_buttons()


func _refresh_all_unlocks() -> void:
	_refresh_toy_buttons()
	_update_next_unlock_icon()


func _refresh_toy_buttons() -> void:
	for c in _toy_row.get_children():
		c.queue_free()

	var list := GameData.get_toys_for_tab(_current_tab)
	for t in list:
		var tid: String = t["id"]
		var unlocked := SaveManager.is_toy_unlocked(tid)
		var is_secret := bool(t.get("secret", false))
		var is_sel := (tid == _selected_toy)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(96, 102)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var bg := Color(0.42, 0.88, 1.0, 1.0) if is_sel else (Color(0.98, 0.98, 1.0, 1.0) if unlocked else (Color(0.24, 0.18, 0.36, 0.96) if is_secret else Color(0.84, 0.82, 0.88, 0.95)))
		var border := Color(1.0, 0.45, 0.12, 1.0) if is_sel else (Color(1.0, 0.80, 0.24, 0.95) if (is_secret and not unlocked) else Color(0.26, 0.20, 0.34, 0.85))
		_style_icon_button(btn, bg, border, 20, 5 if is_sel else 4)

		var vb := VBoxContainer.new()
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override(&"separation", 1)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(vb)

		var ico := TextureRect.new()
		ico.texture = load("res://assets/icons/icon_mystery.png") if (is_secret and not unlocked) else load(String(t["icon"]))
		ico.custom_minimum_size = Vector2(68, 66)
		ico.size_flags_vertical = Control.SIZE_EXPAND_FILL
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not unlocked and not is_secret:
			ico.modulate = Color(0.62, 0.62, 0.70, 0.88)
		vb.add_child(ico)

		if unlocked:
			var nlbl := Label.new()
			nlbl.text = String(t["name"])
			nlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			if _font != null:
				nlbl.add_theme_font_override(&"font", _font)
			nlbl.add_theme_font_size_override(&"font_size", 18)
			nlbl.add_theme_color_override(&"font_color", Color(0.18, 0.12, 0.26))
			nlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			vb.add_child(nlbl)
		elif is_secret:
			var slbl := Label.new()
			slbl.text = "???"
			slbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			if _font != null:
				slbl.add_theme_font_override(&"font", _font)
			slbl.add_theme_font_size_override(&"font_size", 20)
			slbl.add_theme_color_override(&"font_color", Color(1.0, 0.88, 0.28))
			slbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			vb.add_child(slbl)
		else:
			var badge := HBoxContainer.new()
			badge.alignment = BoxContainer.ALIGNMENT_CENTER
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var lico := TextureRect.new()
			lico.texture = load("res://assets/icons/icon_lock.png")
			lico.custom_minimum_size = Vector2(20, 20)
			lico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			lico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			lico.mouse_filter = Control.MOUSE_FILTER_IGNORE
			badge.add_child(lico)
			var clbl := Label.new()
			clbl.text = str(int(t["cost"]))
			if _font != null:
				clbl.add_theme_font_override(&"font", _font)
			clbl.add_theme_font_size_override(&"font_size", 18)
			clbl.add_theme_color_override(&"font_color", Color(0.22, 0.14, 0.04))
			badge.add_child(clbl)
			vb.add_child(badge)

		btn.pressed.connect(func() -> void:
			_on_toy_pressed(tid)
		)
		_toy_row.add_child(btn)


func _on_toy_pressed(tid: String) -> void:
	var info := GameData.get_toy(tid)
	if not SaveManager.is_toy_unlocked(tid):
		if bool(info.get("secret", false)):
			AudioManager.play_sfx("thud_soft", -4.0, 60)
			_show_hint("SECRET WEAPON! Complete GOAL missions at the top to unlock!")
			return
		if SaveManager.try_unlock_toy(tid):
			AudioManager.play_sfx("unlock", 0.0, 60)
		else:
			AudioManager.play_sfx("thud_soft", -4.0, 60)
			_show_hint("Complete GOALS, fill KO Bar, or earn %d coins!" % int(info["cost"]))
			return

	AudioManager.play_sfx("ui_pop", -2.0, 40)
	_selected_toy = tid
	toy_selected.emit(tid)
	_update_grab_visual()
	_refresh_toy_buttons()
	_show_hint(String(info.get("hint", "")))


func _on_coins_changed(new_coins: int) -> void:
	if _coin_label != null:
		_coin_label.text = str(new_coins)


func _build_fps_label() -> void:
	_fps_label = Label.new()
	_fps_label.text = "60 FPS"
	if _font != null:
		_fps_label.add_theme_font_override(&"font", _font)
	_fps_label.add_theme_font_size_override(&"font_size", 22)
	_fps_label.add_theme_color_override(&"font_color", Color(0.22, 0.96, 0.44))
	_fps_label.add_theme_color_override(&"font_outline_color", Color(0.10, 0.08, 0.14))
	_fps_label.add_theme_constant_override(&"outline_size", 6)
	_fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fps_label)


func _sync_fps_visibility() -> void:
	if _fps_label != null:
		_fps_label.visible = SaveManager.show_fps


func _process(delta: float) -> void:
	if _fps_label != null and _fps_label.visible:
		_fps_label.text = "%d FPS" % Engine.get_frames_per_second()

	if _parent_hold_active and _parent_bar != null:
		_parent_hold_time += delta
		_parent_bar.value = clampf((_parent_hold_time / 2.0) * 100.0, 0.0, 100.0)
		if _parent_hold_time >= 2.0:
			_parent_hold_active = false
			_parent_hold_time = 0.0
			SaveManager.set_all_unlocked(not SaveManager.all_unlocked)
			AudioManager.play_sfx("unlock", 0.0, 50)
			_open_settings_modal()


# =============================================================================
# MODALS: OUTFITS, ROOMS, SETTINGS
# =============================================================================
func _build_modal_shell() -> void:
	_modal_backdrop = ColorRect.new()
	_modal_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.color = Color(0.08, 0.06, 0.16, 0.56)
	_modal_backdrop.visible = false
	_modal_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_modal_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.add_child(center)

	_modal_panel = PanelContainer.new()
	_modal_panel.custom_minimum_size = Vector2(560, 500)
	_modal_panel.add_theme_stylebox_override(&"panel",
		_make_panel_style(Color(1.0, 0.98, 0.94, 0.98), Color(0.24, 0.18, 0.34, 1.0), 30, 5))
	center.add_child(_modal_panel)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override(&"separation", 14)
	_modal_panel.add_child(outer)

	var header := HBoxContainer.new()
	outer.add_child(header)

	_modal_title = Label.new()
	_modal_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _font != null:
		_modal_title.add_theme_font_override(&"font", _font)
	_modal_title.add_theme_font_size_override(&"font_size", 34)
	_modal_title.add_theme_color_override(&"font_color", Color(0.22, 0.15, 0.30))
	header.add_child(_modal_title)

	var close_btn := Button.new()
	close_btn.text = "X"
	close_btn.custom_minimum_size = Vector2(64, 64)
	_style_icon_button(close_btn, Color(1.0, 0.42, 0.48), Color(0.55, 0.12, 0.18), 20)
	close_btn.add_theme_font_size_override(&"font_size", 28)
	close_btn.add_theme_color_override(&"font_color", Color.WHITE)
	close_btn.pressed.connect(_close_modal)
	header.add_child(close_btn)

	_modal_content = VBoxContainer.new()
	_modal_content.add_theme_constant_override(&"separation", 12)
	_modal_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(_modal_content)


func _open_modal(title: String) -> void:
	_parent_hold_active = false
	_parent_hold_time = 0.0
	_parent_bar = null
	_parent_btn = null
	_upd_status_lbl = null
	_upd_bar = null
	_upd_action_btn = null
	_upd_settings_btn = null
	_modal_title.text = title
	for c in _modal_content.get_children():
		c.queue_free()
	_modal_backdrop.visible = true
	_modal_open = true


func _close_modal() -> void:
	AudioManager.play_sfx("ui_pop", -2.0, 40)
	_parent_hold_active = false
	_modal_backdrop.visible = false
	_modal_open = false


func _open_outfits_modal() -> void:
	_open_modal("Buddy Outfits")
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override(&"h_separation", 12)
	grid.add_theme_constant_override(&"v_separation", 12)
	_modal_content.add_child(grid)

	for o in GameData.OUTFITS:
		var oid: String = o["id"]
		var unlocked := SaveManager.is_outfit_unlocked(oid)
		var equipped := (SaveManager.selected_outfit == oid)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(118, 128)
		var bg := Color(0.52, 0.94, 0.66) if equipped else (Color(0.96, 0.96, 1.0) if unlocked else Color(0.86, 0.84, 0.90))
		var border := Color(0.14, 0.62, 0.28) if equipped else Color(0.28, 0.22, 0.36)
		_style_icon_button(btn, bg, border, 20)

		var vb := VBoxContainer.new()
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(vb)

		var ico := TextureRect.new()
		ico.texture = load(String(o["icon"]))
		ico.custom_minimum_size = Vector2(78, 78)
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(ico)

		var lbl := Label.new()
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.text = "ON" if equipped else ("" if unlocked else str(int(o["cost"])) + "c")
		if _font != null:
			lbl.add_theme_font_override(&"font", _font)
		lbl.add_theme_font_size_override(&"font_size", 20)
		lbl.add_theme_color_override(&"font_color", Color(0.20, 0.14, 0.28))
		vb.add_child(lbl)

		btn.pressed.connect(func() -> void:
			if not SaveManager.is_outfit_unlocked(oid):
				if not SaveManager.try_unlock_outfit(oid):
					AudioManager.play_sfx("thud_soft", -4.0, 50)
					return
				AudioManager.play_sfx("unlock", 0.0, 50)
			else:
				AudioManager.play_sfx("ui_pop", -2.0, 40)
			SaveManager.set_outfit(oid)
			_open_outfits_modal()
		)
		grid.add_child(btn)


func _open_rooms_modal() -> void:
	_open_modal("Choose Room")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 14)
	grid.add_theme_constant_override(&"v_separation", 14)
	_modal_content.add_child(grid)

	for r in GameData.ROOMS:
		var rid: String = r["id"]
		var active := (SaveManager.selected_room == rid)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(246, 178)
		_style_icon_button(btn, Color(0.54, 0.92, 0.68) if active else Color(0.96, 0.96, 1.0),
			Color(0.14, 0.62, 0.28) if active else Color(0.28, 0.22, 0.36), 22)

		var vb := VBoxContainer.new()
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(vb)

		var prev := TextureRect.new()
		prev.texture = load(String(r["bg"]))
		prev.custom_minimum_size = Vector2(214, 118)
		prev.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		prev.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		prev.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(prev)

		var lbl := Label.new()
		lbl.text = String(r["name"])
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if _font != null:
			lbl.add_theme_font_override(&"font", _font)
		lbl.add_theme_font_size_override(&"font_size", 22)
		lbl.add_theme_color_override(&"font_color", Color(0.20, 0.14, 0.28))
		vb.add_child(lbl)

		btn.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_pop", -1.0, 40)
			SaveManager.set_room(rid)
			_close_modal()
		)
		grid.add_child(btn)


func _open_settings_modal() -> void:
	_open_modal("Settings")

	_add_toggle_row("Music", not SaveManager.mute_music, func(on: bool) -> void:
		SaveManager.set_mute_music(not on)
		AudioManager.play_sfx("ui_pop", -2.0, 40)
		_open_settings_modal()
	)
	_add_toggle_row("Voices & SFX", not SaveManager.mute_sfx, func(on: bool) -> void:
		SaveManager.set_mute_sfx(not on)
		AudioManager.play_sfx("ui_pop", -2.0, 40)
		_open_settings_modal()
	)
	_add_toggle_row("FPS Counter", SaveManager.show_fps, func(on: bool) -> void:
		SaveManager.set_show_fps(on)
		AudioManager.play_sfx("ui_pop", -2.0, 40)
		_open_settings_modal()
	)

	var reset_btn := Button.new()
	reset_btn.text = "Reset Room & Buddy"
	reset_btn.custom_minimum_size = Vector2(0, 58)
	_style_icon_button(reset_btn, Color(0.38, 0.78, 1.0), Color(0.12, 0.36, 0.62), 18)
	reset_btn.add_theme_font_size_override(&"font_size", 22)
	reset_btn.add_theme_color_override(&"font_color", Color.WHITE)
	reset_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_pop", -1.0, 40)
		reset_room_requested.emit()
		_close_modal()
	)
	_modal_content.add_child(reset_btn)

	var fresh_btn := Button.new()
	fresh_btn.text = "New Game (Reset Unlocks & Missions)"
	fresh_btn.custom_minimum_size = Vector2(0, 56)
	_style_icon_button(fresh_btn, Color(0.95, 0.48, 0.42), Color(0.58, 0.16, 0.14), 18)
	fresh_btn.add_theme_font_size_override(&"font_size", 20)
	fresh_btn.add_theme_color_override(&"font_color", Color.WHITE)
	fresh_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_pop", -1.0, 40)
		SaveManager.reset_progression()
		_selected_toy = "grab"
		toy_selected.emit("grab")
		_select_tab(0)
		_update_grab_visual()
		reset_room_requested.emit()
		_close_modal()
	)
	_modal_content.add_child(fresh_btn)

	_upd_settings_btn = Button.new()
	_upd_settings_btn.text = "Check for Updates (v%s)" % UpdateManager.current_version
	_upd_settings_btn.custom_minimum_size = Vector2(0, 56)
	_style_icon_button(_upd_settings_btn, Color(0.32, 0.78, 0.48), Color(0.10, 0.46, 0.22), 18)
	_upd_settings_btn.add_theme_font_size_override(&"font_size", 21)
	_upd_settings_btn.add_theme_color_override(&"font_color", Color.WHITE)
	_upd_settings_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_pop", -1.0, 40)
		_upd_settings_btn.text = "Checking GitHub..."
		_upd_settings_btn.disabled = true
		UpdateManager.check_for_updates(true)
	)
	_modal_content.add_child(_upd_settings_btn)

	var parent_box := VBoxContainer.new()
	parent_box.add_theme_constant_override(&"separation", 6)
	_modal_content.add_child(parent_box)

	_parent_btn = Button.new()
	_parent_btn.text = "Parents: Hold 2s to Lock Normal Mode" if SaveManager.all_unlocked else "Parents: Hold 2s to Unlock All Toys"
	_parent_btn.custom_minimum_size = Vector2(0, 62)
	_style_icon_button(_parent_btn, Color(1.0, 0.80, 0.34), Color(0.68, 0.42, 0.08), 18)
	_parent_btn.add_theme_font_size_override(&"font_size", 21)
	_parent_btn.add_theme_color_override(&"font_color", Color(0.24, 0.14, 0.04))
	_parent_btn.button_down.connect(func() -> void:
		_parent_hold_active = true
		_parent_hold_time = 0.0
	)
	_parent_btn.button_up.connect(func() -> void:
		_parent_hold_active = false
		_parent_hold_time = 0.0
		if _parent_bar != null:
			_parent_bar.value = 0.0
	)
	parent_box.add_child(_parent_btn)

	_parent_bar = ProgressBar.new()
	_parent_bar.custom_minimum_size = Vector2(0, 14)
	_parent_bar.show_percentage = false
	_parent_bar.min_value = 0.0
	_parent_bar.max_value = 100.0
	_parent_bar.value = 0.0
	parent_box.add_child(_parent_bar)


func _add_toggle_row(label_text: String, is_on: bool, cb: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	_modal_content.add_child(row)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _font != null:
		lbl.add_theme_font_override(&"font", _font)
	lbl.add_theme_font_size_override(&"font_size", 26)
	lbl.add_theme_color_override(&"font_color", Color(0.22, 0.16, 0.30))
	row.add_child(lbl)

	var btn := Button.new()
	btn.text = "ON" if is_on else "OFF"
	btn.custom_minimum_size = Vector2(124, 56)
	_style_icon_button(btn, Color(0.36, 0.84, 0.46) if is_on else Color(0.84, 0.82, 0.88),
		Color(0.12, 0.50, 0.22) if is_on else Color(0.50, 0.48, 0.56), 18)
	btn.add_theme_font_size_override(&"font_size", 24)
	btn.add_theme_color_override(&"font_color", Color.WHITE if is_on else Color(0.32, 0.28, 0.38))
	btn.pressed.connect(func() -> void:
		cb.call(not is_on)
	)
	row.add_child(btn)


# =============================================================================
# IN-APP SELF-UPDATER MODAL (DIRECT APK DOWNLOAD -> NATIVE ANDROID INSTALLER)
# =============================================================================
func _on_update_available(latest_ver: String, notes: String, size_mb: float) -> void:
	_open_modal("Update Ready! (v%s)" % latest_ver)

	var info_lbl := Label.new()
	var sz_txt := "%.1f MB" % size_mb if size_mb > 0.1 else "ARM64 APK"
	info_lbl.text = "A new version of Buddy Bounce is ready!\nInstalled: v%s  ->  New: v%s (%s)" % [
		UpdateManager.current_version, latest_ver, sz_txt
	]
	info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	if _font != null:
		info_lbl.add_theme_font_override(&"font", _font)
	info_lbl.add_theme_font_size_override(&"font_size", 22)
	info_lbl.add_theme_color_override(&"font_color", Color(0.22, 0.16, 0.30))
	_modal_content.add_child(info_lbl)

	if notes != "":
		var notes_lbl := Label.new()
		notes_lbl.text = notes
		notes_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
		if _font != null:
			notes_lbl.add_theme_font_override(&"font", _font)
		notes_lbl.add_theme_font_size_override(&"font_size", 18)
		notes_lbl.add_theme_color_override(&"font_color", Color(0.36, 0.30, 0.44))
		_modal_content.add_child(notes_lbl)

	_upd_status_lbl = Label.new()
	_upd_status_lbl.text = "Downloads directly in-app and opens Android Installer."
	_upd_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	if _font != null:
		_upd_status_lbl.add_theme_font_override(&"font", _font)
	_upd_status_lbl.add_theme_font_size_override(&"font_size", 19)
	_upd_status_lbl.add_theme_color_override(&"font_color", Color(0.16, 0.44, 0.68))
	_modal_content.add_child(_upd_status_lbl)

	_upd_bar = ProgressBar.new()
	_upd_bar.custom_minimum_size = Vector2(0, 26)
	_upd_bar.min_value = 0.0
	_upd_bar.max_value = 100.0
	_upd_bar.value = 0.0
	_upd_bar.visible = false
	_modal_content.add_child(_upd_bar)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override(&"separation", 12)
	_modal_content.add_child(btn_row)

	_upd_action_btn = Button.new()
	_upd_action_btn.text = "Download & Install"
	_upd_action_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_upd_action_btn.custom_minimum_size = Vector2(0, 68)
	_style_icon_button(_upd_action_btn, Color(0.24, 0.82, 0.42), Color(0.08, 0.48, 0.20), 20)
	_upd_action_btn.add_theme_font_size_override(&"font_size", 24)
	_upd_action_btn.add_theme_color_override(&"font_color", Color.WHITE)
	_upd_action_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_pop", -1.0, 40)
		_upd_action_btn.disabled = true
		_upd_action_btn.text = "Downloading..."
		_upd_bar.visible = true
		_upd_bar.value = 0.0
		_upd_status_lbl.text = "Downloading APK..."
		UpdateManager.start_download_and_install()
	)
	btn_row.add_child(_upd_action_btn)

	var later_btn := Button.new()
	later_btn.text = "Later"
	later_btn.custom_minimum_size = Vector2(130, 68)
	_style_icon_button(later_btn, Color(0.84, 0.82, 0.88), Color(0.48, 0.46, 0.56), 20)
	later_btn.add_theme_font_size_override(&"font_size", 22)
	later_btn.add_theme_color_override(&"font_color", Color(0.24, 0.20, 0.30))
	later_btn.pressed.connect(func() -> void:
		UpdateManager.cancel_download()
		_close_modal()
	)
	btn_row.add_child(later_btn)


func _on_update_up_to_date(ver: String) -> void:
	if is_instance_valid(_upd_settings_btn):
		_upd_settings_btn.disabled = false
		_upd_settings_btn.text = "Up to Date! (v%s)" % ver
	_show_hint("Buddy Bounce v%s is up to date!" % ver)


func _on_update_check_failed(reason: String) -> void:
	if is_instance_valid(_upd_settings_btn):
		_upd_settings_btn.disabled = false
		_upd_settings_btn.text = "Check for Updates (v%s)" % UpdateManager.current_version
	_show_hint(reason)


func _on_update_download_progress(got: int, total: int) -> void:
	if is_instance_valid(_upd_bar) and is_instance_valid(_upd_status_lbl):
		var got_mb := float(got) / (1024.0 * 1024.0)
		if total > 0:
			var pct := clampf(float(got) / float(total) * 100.0, 0.0, 100.0)
			var tot_mb := float(total) / (1024.0 * 1024.0)
			_upd_bar.value = pct
			_upd_status_lbl.text = "Downloading: %d%% (%.1f / %.1f MB)" % [int(pct), got_mb, tot_mb]
		else:
			_upd_status_lbl.text = "Downloading: %.1f MB..." % got_mb


func _on_update_download_finished(apk_path: String) -> void:
	if is_instance_valid(_upd_bar):
		_upd_bar.value = 100.0
	if is_instance_valid(_upd_status_lbl):
		_upd_status_lbl.text = "Opening Android Installer..."
	if is_instance_valid(_upd_action_btn):
		_upd_action_btn.disabled = false
		_upd_action_btn.text = "Install Now"
		for conn in _upd_action_btn.pressed.get_connections():
			_upd_action_btn.pressed.disconnect(conn["callable"])
		_upd_action_btn.pressed.connect(func() -> void:
			UpdateManager.prompt_android_installer(apk_path)
		)


func _on_update_download_failed(reason: String) -> void:
	if is_instance_valid(_upd_status_lbl):
		_upd_status_lbl.text = reason
	if is_instance_valid(_upd_action_btn):
		_upd_action_btn.disabled = false
		_upd_action_btn.text = "Retry Download"
