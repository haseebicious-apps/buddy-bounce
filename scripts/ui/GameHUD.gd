class_name GameHUD
extends CanvasLayer

## Zero-reading, safe-area responsive kid-friendly HUD for phones & tablets (portrait & landscape).
## Features top action bar, 4-tab bottom toy dock, Outfits modal, Rooms modal,
## and Settings modal with a 2-second press-and-hold Parent Unlock Everything gate.

signal toy_selected(toy_id: String)
signal wash_requested()
signal reset_room_requested()

var _font: Font
var _root: Control
var _top_bar: PanelContainer
var _bottom_dock: PanelContainer
var _coin_label: Label
var _coin_icon: TextureRect
var _fps_label: Label

var _tab_buttons: Array[Button] = []
var _toy_row: HBoxContainer
var _current_tab: int = 0
var _selected_toy: String = "grab"
var _zero_g_active: bool = false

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

var top_safe_inset: float = 96.0
var bottom_safe_inset: float = 196.0


func _ready() -> void:
	layer = 10
	_font = load("res://assets/fonts/Outfit-Bold.ttf") as Font

	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_build_top_bar()
	_build_bottom_dock()
	_build_fps_label()
	_build_modal_shell()

	SaveManager.coins_changed.connect(_on_coins_changed)
	SaveManager.unlock_changed.connect(_refresh_toy_buttons)
	SaveManager.prefs_changed.connect(_sync_fps_visibility)

	_on_coins_changed(SaveManager.coins)
	_select_tab(0)
	_sync_fps_visibility()
	refresh_safe_layout()


func is_modal_open() -> bool:
	return _modal_open


func get_coin_target_pos() -> Vector2:
	if _coin_icon != null:
		return _coin_icon.get_global_rect().get_center()
	return Vector2(96, 64)


func set_zero_g_visual(enabled: bool) -> void:
	_zero_g_active = enabled
	_refresh_toy_buttons()


func is_point_over_hud(screen_pos: Vector2) -> bool:
	if _modal_open:
		return true
	if _top_bar != null and _top_bar.get_global_rect().grow(6.0).has_point(screen_pos):
		return true
	if _bottom_dock != null and _bottom_dock.get_global_rect().grow(6.0).has_point(screen_pos):
		return true
	return false


func refresh_safe_layout() -> void:
	var vp_size := get_viewport().get_visible_rect().size
	var win_size := Vector2(DisplayServer.window_get_size())
	var safe_px := DisplayServer.get_display_safe_area()

	var top_pad := 18.0
	var bot_pad := 16.0
	var left_pad := 14.0
	var right_pad := 14.0

	if win_size.x > 1.0 and win_size.y > 1.0 and safe_px.size.x > 0 and safe_px.size.y > 0:
		var scale_x := vp_size.x / win_size.x
		var scale_y := vp_size.y / win_size.y
		top_pad = maxf(18.0, float(safe_px.position.y) * scale_y + 8.0)
		var bottom_cut := maxf(0.0, win_size.y - float(safe_px.position.y + safe_px.size.y))
		bot_pad = maxf(14.0, bottom_cut * scale_y + 10.0)
		left_pad = maxf(14.0, float(safe_px.position.x) * scale_x + 10.0)
		var right_cut := maxf(0.0, win_size.x - float(safe_px.position.x + safe_px.size.x))
		right_pad = maxf(14.0, right_cut * scale_x + 10.0)

	# Clamp dock width cleanly so wide tablets & landscape phones look balanced!
	var usable_w := maxf(320.0, vp_size.x - left_pad - right_pad)
	var top_w := minf(usable_w, 860.0)
	var dock_w := minf(usable_w, 680.0)
	var is_landscape := vp_size.x > vp_size.y
	var dock_h := 164.0 if is_landscape else 192.0
	var top_h := 84.0

	_top_bar.position = Vector2((vp_size.x - top_w) * 0.5, top_pad)
	_top_bar.size = Vector2(top_w, top_h)

	_bottom_dock.position = Vector2((vp_size.x - dock_w) * 0.5, vp_size.y - bot_pad - dock_h)
	_bottom_dock.size = Vector2(dock_w, dock_h)

	_fps_label.position = Vector2(left_pad + 6.0, top_pad + top_h + 6.0)

	top_safe_inset = top_pad + top_h + 6.0
	bottom_safe_inset = bot_pad + dock_h + 6.0


func _make_panel_style(bg: Color, border: Color, radius: int = 24, border_w: int = 4) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0.12, 0.08, 0.20, 0.24)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 4)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _style_icon_button(btn: Button, bg: Color, border: Color, radius: int = 18) -> void:
	btn.add_theme_stylebox_override(&"normal", _make_panel_style(bg, border, radius, 4))
	btn.add_theme_stylebox_override(&"hover", _make_panel_style(bg.lightened(0.08), border, radius, 4))
	btn.add_theme_stylebox_override(&"pressed", _make_panel_style(bg.darkened(0.10), border, radius, 4))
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

	# Coin Pill (left)
	var coin_pill := PanelContainer.new()
	coin_pill.add_theme_stylebox_override(&"panel",
		_make_panel_style(Color(1.0, 0.90, 0.42, 1.0), Color(0.76, 0.46, 0.08, 1.0), 22, 4))
	coin_pill.custom_minimum_size = Vector2(142, 64)
	hbox.add_child(coin_pill)

	var ch := HBoxContainer.new()
	ch.add_theme_constant_override(&"separation", 6)
	ch.alignment = BoxContainer.ALIGNMENT_CENTER
	coin_pill.add_child(ch)

	_coin_icon = TextureRect.new()
	_coin_icon.texture = load("res://assets/sprites/toys/coin.png")
	_coin_icon.custom_minimum_size = Vector2(44, 44)
	_coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ch.add_child(_coin_icon)

	_coin_label = Label.new()
	_coin_label.text = "25"
	if _font != null:
		_coin_label.add_theme_font_override(&"font", _font)
	_coin_label.add_theme_font_size_override(&"font_size", 30)
	_coin_label.add_theme_color_override(&"font_color", Color(0.20, 0.12, 0.06))
	ch.add_child(_coin_label)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(spacer)

	# 4 Large colorful top-bar icon buttons (>= 66px touch targets!)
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
	btn.custom_minimum_size = Vector2(68, 66)
	btn.icon = load(icon_path)
	btn.expand_icon = true
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.flat = true
	btn.pressed.connect(cb)
	return btn


func _build_bottom_dock() -> void:
	_bottom_dock = PanelContainer.new()
	_bottom_dock.add_theme_stylebox_override(&"panel",
		_make_panel_style(Color(1.0, 0.98, 0.94, 0.94), Color(0.22, 0.16, 0.28, 0.90), 28, 4))
	_root.add_child(_bottom_dock)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override(&"separation", 8)
	_bottom_dock.add_child(vbox)

	# Row 1: 4 Category Tabs
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override(&"separation", 10)
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(tabs)

	_tab_buttons.clear()
	for i in range(4):
		var tb := Button.new()
		tb.custom_minimum_size = Vector2(72, 54)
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

	# Row 2: 4 Toy Buttons for selected tab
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


func _refresh_toy_buttons() -> void:
	for c in _toy_row.get_children():
		c.queue_free()

	var list := GameData.get_toys_for_tab(_current_tab)
	for t in list:
		var tid: String = t["id"]
		var unlocked := SaveManager.is_toy_unlocked(tid)
		var is_sel := (tid == _selected_toy) or (tid == "zerog" and _zero_g_active)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(90, 96)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var bg := Color(0.42, 0.88, 1.0, 1.0) if is_sel else (Color(0.98, 0.98, 1.0, 1.0) if unlocked else Color(0.84, 0.82, 0.88, 0.95))
		var border := Color(1.0, 0.45, 0.12, 1.0) if is_sel else Color(0.26, 0.20, 0.34, 0.85)
		_style_icon_button(btn, bg, border, 20)

		var vb := VBoxContainer.new()
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(vb)

		var ico := TextureRect.new()
		ico.texture = load(String(t["icon"]))
		ico.custom_minimum_size = Vector2(68, 68)
		ico.size_flags_vertical = Control.SIZE_EXPAND_FILL
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not unlocked:
			ico.modulate = Color(0.65, 0.65, 0.72, 0.88)
		vb.add_child(ico)

		if not unlocked:
			var badge := HBoxContainer.new()
			badge.alignment = BoxContainer.ALIGNMENT_CENTER
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var lico := TextureRect.new()
			lico.texture = load("res://assets/icons/icon_lock.png")
			lico.custom_minimum_size = Vector2(22, 22)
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
	if not SaveManager.is_toy_unlocked(tid):
		if SaveManager.try_unlock_toy(tid):
			AudioManager.play_sfx("unlock", 0.0, 60)
		else:
			AudioManager.play_sfx("thud_soft", -4.0, 60)
			return

	AudioManager.play_sfx("ui_pop", -2.0, 40)
	if tid != "zerog":
		_selected_toy = tid
	toy_selected.emit(tid)
	_refresh_toy_buttons()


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

	# 2-second press-and-hold Parent Gate for Unlock Everything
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
	_modal_panel.custom_minimum_size = Vector2(560, 520)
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
	_add_toggle_row("Sound Effects", not SaveManager.mute_sfx, func(on: bool) -> void:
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
	reset_btn.custom_minimum_size = Vector2(0, 64)
	_style_icon_button(reset_btn, Color(0.38, 0.78, 1.0), Color(0.12, 0.36, 0.62), 18)
	reset_btn.add_theme_font_size_override(&"font_size", 24)
	reset_btn.add_theme_color_override(&"font_color", Color.WHITE)
	reset_btn.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_pop", -1.0, 40)
		reset_room_requested.emit()
		_close_modal()
	)
	_modal_content.add_child(reset_btn)

	# Discreet Parent Gate: Hold 2 seconds to Unlock Everything
	var parent_box := VBoxContainer.new()
	parent_box.add_theme_constant_override(&"separation", 6)
	_modal_content.add_child(parent_box)

	_parent_btn = Button.new()
	_parent_btn.text = "Parents: Hold 2s to Lock Normal Mode" if SaveManager.all_unlocked else "Parents: Hold 2s to Unlock All Toys"
	_parent_btn.custom_minimum_size = Vector2(0, 64)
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
	btn.custom_minimum_size = Vector2(124, 58)
	_style_icon_button(btn, Color(0.36, 0.84, 0.46) if is_on else Color(0.84, 0.82, 0.88),
		Color(0.12, 0.50, 0.22) if is_on else Color(0.50, 0.48, 0.56), 18)
	btn.add_theme_font_size_override(&"font_size", 24)
	btn.add_theme_color_override(&"font_color", Color.WHITE if is_on else Color(0.32, 0.28, 0.38))
	btn.pressed.connect(func() -> void:
		cb.call(not is_on)
	)
	row.add_child(btn)
