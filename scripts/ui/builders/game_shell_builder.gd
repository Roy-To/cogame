extends RefCounted

const TurnForecastBar = preload("res://scripts/ui/battle/turn_forecast_bar.gd")
const OverlayBuilder = preload("res://scripts/ui/builders/overlay_builder.gd")
const MobilePanelBuilder = preload("res://scripts/ui/builders/mobile_panel_builder.gd")
const MobileBattleBuilder = preload("res://scripts/ui/builders/mobile_battle_builder.gd")
const LandscapeHudBuilder = preload("res://scripts/ui/builders/landscape_hud_builder.gd")
const CardWidgets = preload("res://scripts/ui/builders/card_widgets.gd")
const UiWidgets = preload("res://scripts/ui/builders/ui_widgets.gd")
const UiStyles = preload("res://scripts/ui/builders/ui_styles.gd")

static func build_background(host) -> void:
	var base = ColorRect.new()
	base.color = host.BG_BASE
	base.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.add_child(base)

	var gradient_rect = TextureRect.new()
	gradient_rect.texture = host._gradient_texture(Vector2i(1600, 900), [host.BG_BASE, host.BG_DEEP, Color("1b3450")], GradientTexture2D.FILL_LINEAR, Vector2(0.0, 0.0), Vector2(1.0, 1.0))
	gradient_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	gradient_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gradient_rect.stretch_mode = TextureRect.STRETCH_SCALE
	gradient_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gradient_rect.modulate = Color(1, 1, 1, 0.95)
	host.add_child(gradient_rect)

	host.background_image_rect = TextureRect.new()
	host.background_image_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.background_image_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	host.background_image_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	host.background_image_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if host._pixel_art_prototype_enabled() else CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	host.background_image_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.background_image_rect.modulate = Color(1, 1, 1, 0.68 if host._pixel_art_prototype_enabled() else 0.42)
	host.add_child(host.background_image_rect)

	host.background_map_overlay_rect = TextureRect.new()
	host.background_map_overlay_rect.texture = host._load_image_texture("res://assets/images/ui/ui_map_texture.png")
	host.background_map_overlay_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.background_map_overlay_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	host.background_map_overlay_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	host.background_map_overlay_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.background_map_overlay_rect.modulate = Color(1, 1, 1, 0.16)
	host.background_map_overlay_rect.visible = false
	host.add_child(host.background_map_overlay_rect)

	host.background_scrim = ColorRect.new()
	host.background_scrim.color = Color(0.03, 0.06, 0.10, 0.42)
	host.background_scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.background_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(host.background_scrim)

	host.background_noise_rect = TextureRect.new()
	host.background_noise_rect.texture = host._load_image_texture("res://assets/images/ui/ui_noise_overlay.png")
	host.background_noise_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.background_noise_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	host.background_noise_rect.stretch_mode = TextureRect.STRETCH_SCALE
	host.background_noise_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.background_noise_rect.modulate = Color(1, 1, 1, 0.0 if host._pixel_art_prototype_enabled() else 0.08)
	host.add_child(host.background_noise_rect)

	var emblem = UiWidgets.make_emblem(host, Vector2(360, 360), host.SLOT_COLORS[0], Color("18314a"), host.GOLD)
	emblem.position = Vector2(980, -40)
	emblem.rotation = deg_to_rad(10.0)
	emblem.modulate = Color(0.85, 0.95, 1.0, 0.08)
	emblem.visible = not host._pixel_art_prototype_enabled()
	host.add_child(emblem)

	for item in [
		{"size": Vector2(420, 420), "base": Vector2(80, 80), "color": Color("4cccb4"), "speed": 0.14, "amplitude": 24.0, "phase": 0.2, "alpha": 0.18},
		{"size": Vector2(340, 340), "base": Vector2(1080, 460), "color": Color("f0bd61"), "speed": 0.11, "amplitude": 18.0, "phase": 1.4, "alpha": 0.14},
		{"size": Vector2(280, 280), "base": Vector2(860, 120), "color": Color("79a4ff"), "speed": 0.18, "amplitude": 20.0, "phase": 2.1, "alpha": 0.12}
	]:
		var glow = TextureRect.new()
		glow.texture = host._radial_glow_texture(Vector2i(int(item["size"].x), int(item["size"].y)), item["color"])
		glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		glow.stretch_mode = TextureRect.STRETCH_SCALE
		glow.custom_minimum_size = item["size"]
		glow.size = item["size"]
		glow.position = item["base"]
		glow.modulate = Color(1, 1, 1, item["alpha"])
		glow.visible = not host._pixel_art_prototype_enabled()
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		host.add_child(glow)
		host.ambient_nodes.append({
			"node": glow,
			"base": item["base"],
			"speed": item["speed"],
			"amplitude": item["amplitude"],
			"phase": item["phase"],
			"alpha": item["alpha"]
		})

static func build_game_root(host) -> void:
	host.game_root = MarginContainer.new()
	host.game_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.game_margin = host.game_root
	host.game_margin.add_theme_constant_override("margin_left", 24)
	host.game_margin.add_theme_constant_override("margin_top", 24)
	host.game_margin.add_theme_constant_override("margin_right", 24)
	host.game_margin.add_theme_constant_override("margin_bottom", 20)
	host.game_root.visible = false
	host.add_child(host.game_root)

	var game_frame = VBoxContainer.new()
	game_frame.add_theme_constant_override("separation", 16)
	game_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	game_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.game_root.add_child(game_frame)

	host.game_scroll = ScrollContainer.new()
	host.game_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.game_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.game_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	host.game_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	host.game_scroll.scroll_deadzone = int(host.TOUCH_SCROLL_THRESHOLD)
	game_frame.add_child(host.game_scroll)

	host.main_shell = VBoxContainer.new()
	host.main_shell.add_theme_constant_override("separation", 16)
	host.main_shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.game_scroll.add_child(host.main_shell)

	_build_header(host, game_frame)
	_build_columns(host)
	_build_run_status(host)
	_build_scene_panel(host)
	_build_action_panel(host)
	MobilePanelBuilder.build_mobile_day_panel(host)
	MobilePanelBuilder.build_mobile_adventure_panel(host)
	MobilePanelBuilder.build_mobile_night_panel(host)
	MobileBattleBuilder.build_mobile_battle_panel(host)

	_build_battle_and_log_panels(host)
	host.footer_label = Label.new()
	host.footer_label.modulate = host.TEXT_SOFT
	host.footer_label.add_theme_font_size_override("font_size", 12)
	host.footer_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.main_shell.add_child(host.footer_label)
	OverlayBuilder.build_deck_overlay(host)
	OverlayBuilder.build_relic_detail_popup(host)
	OverlayBuilder.build_backflow_alert(host)
	OverlayBuilder.build_book_completion_alert(host)
	host._apply_responsive_layout()

static func _build_header(host, game_frame: VBoxContainer) -> void:
	var header = PanelContainer.new()
	host.header_panel_node = header
	header.z_index = 10
	UiStyles.apply_panel_style(host, header, host.PANEL_BG, host.PANEL_EDGE, 24)
	game_frame.add_child(header)
	game_frame.move_child(header, 0)
	host.reveal_nodes.append(header)

	var header_box = VBoxContainer.new()
	header_box.add_theme_constant_override("separation", 12)
	header.add_child(header_box)

	host.header_top_row = BoxContainer.new()
	host.header_top_row.vertical = true
	host.header_top_row.add_theme_constant_override("separation", 12)
	header_box.add_child(host.header_top_row)

	var title_box = VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 4)
	host.header_top_row.add_child(title_box)

	var title = Label.new()
	host.app_title_label = title
	title.text = "Memory Night"
	title.add_theme_font_size_override("font_size", 32)
	title.modulate = host.TEXT_MAIN
	title_box.add_child(title)

	var subtitle = Label.new()
	host.app_subtitle_label = subtitle
	subtitle.text = "少女の昼と夢の夜を、7日で折り返していくカードローグライク。"
	subtitle.modulate = host.TEXT_MUTE
	subtitle.add_theme_font_size_override("font_size", 14)
	title_box.add_child(subtitle)

	host.header_blurb = Label.new()
	host.header_blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.header_blurb.modulate = host.TEXT_MAIN
	host.header_blurb.add_theme_font_size_override("font_size", 18)
	title_box.add_child(host.header_blurb)

	host.header_resource_flow = HFlowContainer.new()
	host.header_resource_flow.add_theme_constant_override("h_separation", 7)
	host.header_resource_flow.add_theme_constant_override("v_separation", 7)
	title_box.add_child(host.header_resource_flow)
	host.header_resource_values["hp"] = UiWidgets.make_header_resource_chip(host, host.header_resource_flow, "HP", host.RESOURCE_ICON_HP, host.RED)
	host.header_resource_values["mp"] = UiWidgets.make_header_resource_chip(host, host.header_resource_flow, "MP", host.RESOURCE_ICON_MP, host.TEAL)
	host.header_resource_values["energy"] = UiWidgets.make_header_resource_chip(host, host.header_resource_flow, "EN", host.RESOURCE_ICON_ENERGY, host.BLUE)
	host.header_resource_values["backflow"] = UiWidgets.make_header_resource_chip(host, host.header_resource_flow, "逆流", host.RESOURCE_ICON_BACKFLOW, Color("d98cc6"))
	host.header_resource_values["block"] = UiWidgets.make_header_resource_chip(host, host.header_resource_flow, "", host.RESOURCE_ICON_BLOCK, Color("65cce8"))
	host.header_resource_values["block"]["panel"].visible = false

	var header_right = BoxContainer.new()
	header_right.vertical = true
	host.header_controls = header_right
	header_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_right.add_theme_constant_override("separation", 10)
	host.header_top_row.add_child(header_right)

	var chip_flow = HFlowContainer.new()
	chip_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chip_flow.alignment = FlowContainer.ALIGNMENT_BEGIN
	chip_flow.add_theme_constant_override("h_separation", 8)
	chip_flow.add_theme_constant_override("v_separation", 8)
	header_right.add_child(chip_flow)

	host.slot_badge = UiWidgets.make_chip(host, chip_flow, "", host.SLOT_COLORS[0].darkened(0.75), host.SLOT_COLORS[0])
	host.slot_badge["panel"].visible = false
	host.phase_badge = UiWidgets.make_chip(host, chip_flow, "TITLE", Color("2b3550"), host.BLUE)
	host.loop_badge = UiWidgets.make_chip(host, chip_flow, "Loop 1 / Day 1", Color("352a22"), host.GOLD)
	host.distortion_badge = UiWidgets.make_distortion_badge(chip_flow)

	var button_row = HFlowContainer.new()
	button_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button_row.size_flags_stretch_ratio = 1.31
	button_row.alignment = FlowContainer.ALIGNMENT_BEGIN
	button_row.add_theme_constant_override("h_separation", 8)
	button_row.add_theme_constant_override("v_separation", 8)
	header_right.add_child(button_row)

	host.deck_button = Button.new()
	host.deck_button.text = "デッキ"
	host.deck_button.tooltip_text = "現在保有しているカードを見る"
	UiStyles.style_button(host, host.deck_button, "memory")
	host.deck_button.pressed.connect(host._on_deck_button_pressed)
	button_row.add_child(host.deck_button)

	host.discard_pile_button = Button.new()
	host.discard_pile_button.text = "捨て札 0"
	host.discard_pile_button.tooltip_text = "戦闘中の捨て札を見る"
	host.discard_pile_button.visible = false
	UiStyles.style_button(host, host.discard_pile_button, "neutral")
	host.discard_pile_button.pressed.connect(host._on_battle_pile_button_pressed.bind("discard"))
	button_row.add_child(host.discard_pile_button)

	host.exhaust_pile_button = Button.new()
	host.exhaust_pile_button.text = "廃棄札 0"
	host.exhaust_pile_button.tooltip_text = "この戦闘で廃棄されたカードを見る"
	host.exhaust_pile_button.visible = false
	UiStyles.style_button(host, host.exhaust_pile_button, "danger")
	host.exhaust_pile_button.pressed.connect(host._on_battle_pile_button_pressed.bind("exhaust"))
	button_row.add_child(host.exhaust_pile_button)

	host.title_button = Button.new()
	host.title_button.text = "タイトルへ"
	UiStyles.style_button(host, host.title_button, "neutral")
	host.title_button.pressed.connect(host._show_title_overlay)
	button_row.add_child(host.title_button)

	host.header_config_button = Button.new()
	host.header_config_button.text = "Config"
	host.header_config_button.tooltip_text = "音量・表示・演出設定を開く"
	UiStyles.style_button(host, host.header_config_button, "neutral")
	host.header_config_button.pressed.connect(host._show_config_panel)
	button_row.add_child(host.header_config_button)

	if host._debug_tools_available():
		host.debug_toggle_button = Button.new()
		host.debug_toggle_button.focus_mode = Control.FOCUS_NONE
		host.debug_toggle_button.pressed.connect(host._toggle_debug_mode)
		button_row.add_child(host.debug_toggle_button)

		host.debug_defeat_enemy_button = Button.new()
		host.debug_defeat_enemy_button.text = "敵を一撃で倒す"
		host.debug_defeat_enemy_button.tooltip_text = "DEBUG: 選択中の敵を一撃で倒す"
		host.debug_defeat_enemy_button.focus_mode = Control.FOCUS_NONE
		host.debug_defeat_enemy_button.visible = false
		UiStyles.style_button(host, host.debug_defeat_enemy_button, "danger")
		host.debug_defeat_enemy_button.pressed.connect(host._on_debug_defeat_enemy_pressed)
		button_row.add_child(host.debug_defeat_enemy_button)

	host.header_relic_section = VBoxContainer.new()
	host.header_relic_section.visible = true
	host.header_relic_section.add_theme_constant_override("separation", 6)
	header_box.add_child(host.header_relic_section)

	var relic_row = HBoxContainer.new()
	relic_row.add_theme_constant_override("separation", 10)
	host.header_relic_section.add_child(relic_row)

	var relic_heading = Label.new()
	relic_heading.text = "RELICS"
	relic_heading.custom_minimum_size = Vector2(58, 48)
	relic_heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	relic_heading.add_theme_font_size_override("font_size", 12)
	relic_heading.add_theme_color_override("font_color", host.GOLD)
	relic_row.add_child(relic_heading)

	var relic_scroll = ScrollContainer.new()
	relic_scroll.custom_minimum_size = Vector2(0, 62)
	relic_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	relic_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	relic_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	relic_row.add_child(relic_scroll)
	host.turn_forecast_bar = TurnForecastBar.new()
	relic_row.add_child(host.turn_forecast_bar)

	host.header_relic_flow = HBoxContainer.new()
	host.header_relic_flow.add_theme_constant_override("separation", 7)
	relic_scroll.add_child(host.header_relic_flow)

	host.header_relic_detail_label = Label.new()
	host.header_relic_detail_label.visible = false
	host.header_relic_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.header_relic_detail_label.add_theme_font_size_override("font_size", 13)
	host.header_relic_detail_label.add_theme_color_override("font_color", host.TEXT_MAIN)
	host.header_relic_section.add_child(host.header_relic_detail_label)

static func _build_columns(host) -> void:
	host.content_row = HBoxContainer.new()
	host.content_row.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	host.content_row.add_theme_constant_override("separation", 16)
	host.main_shell.add_child(host.content_row)

	host.left_col = VBoxContainer.new()
	host.left_col.custom_minimum_size = Vector2(300, 0)
	host.left_col.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	host.left_col.add_theme_constant_override("separation", 16)
	host.content_row.add_child(host.left_col)

	host.center_col = VBoxContainer.new()
	host.center_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.center_col.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	host.center_col.add_theme_constant_override("separation", 16)
	host.content_row.add_child(host.center_col)

	host.right_col = VBoxContainer.new()
	host.right_col.custom_minimum_size = Vector2(340, 0)
	host.right_col.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	host.right_col.add_theme_constant_override("separation", 16)
	host.content_row.add_child(host.right_col)

static func _build_run_status(host) -> void:
	var player_panel = UiWidgets.make_panel(host, host.left_col, "Run Status", host.TEAL, 250)
	host.player_panel_node = player_panel["panel"]
	host.hp_metric = UiWidgets.make_metric_row(host, player_panel["body"], "HP", host.RED, true, 70)
	host.st_metric = UiWidgets.make_metric_row(host, player_panel["body"], "逆流値", Color("d98cc6"), true, 100)
	host.st_metric["row"].tooltip_text = host._st_tooltip_text()
	host.st_metric["value"].tooltip_text = host._st_tooltip_text()
	if host.st_metric["bar"] != null:
		host.st_metric["bar"].tooltip_text = host._st_tooltip_text()
	host.mp_value = UiWidgets.make_value_row(host, player_panel["body"], "MP", host.TEAL)
	host.touch_value = UiWidgets.make_value_row(host, player_panel["body"], "記憶接触", host.GOLD)
	host.energy_value = UiWidgets.make_value_row(host, player_panel["body"], "基礎Energy", host.BLUE)

	var route_panel = UiWidgets.make_panel(host, host.left_col, "Night Route", host.BLUE, 220)
	host.route_panel_node = route_panel["panel"]
	host.route_flow = HFlowContainer.new()
	host.route_flow.add_theme_constant_override("h_separation", 8)
	host.route_flow.add_theme_constant_override("v_separation", 8)
	route_panel["body"].add_child(host.route_flow)

	var memory_panel = UiWidgets.make_panel(host, host.left_col, "Relics / Memory", host.GOLD, 190)
	host.memory_panel_node = memory_panel["panel"]
	host.relics_text = UiWidgets.make_rich(host, memory_panel["body"], 68)
	host.relics_text.bbcode_enabled = true
	host.relics_text.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	host.flags_text = UiWidgets.make_rich(host, memory_panel["body"], 68)
	host.pending_text = UiWidgets.make_rich(host, memory_panel["body"], 56)

static func _build_scene_panel(host) -> void:
	var scene_panel = UiWidgets.make_panel(host, host.center_col, "Current Scene", host.GOLD, 280)
	host.scene_panel_node = scene_panel["panel"]
	host.scene_panel_heading = scene_panel.heading
	host.battle_stage_box = VBoxContainer.new()
	host.battle_stage_box.visible = false
	host.battle_stage_box.add_theme_constant_override("separation", 10)
	scene_panel["body"].add_child(host.battle_stage_box)

	host.battle_stage_title_label = Label.new()
	host.battle_stage_title_label.modulate = host.TEXT_MAIN
	host.battle_stage_title_label.add_theme_font_size_override("font_size", 26)
	host.battle_stage_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.battle_stage_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.battle_stage_box.add_child(host.battle_stage_title_label)

	host.battle_stage_enemy_row = VBoxContainer.new()
	host.battle_stage_enemy_row.add_theme_constant_override("separation", 8)
	host.battle_stage_box.add_child(host.battle_stage_enemy_row)

	for row in ["back", "front"]:
		var lane = HBoxContainer.new()
		lane.alignment = BoxContainer.ALIGNMENT_CENTER
		lane.add_theme_constant_override("separation", 10)
		host.battle_stage_enemy_row.add_child(lane)
		var column_count = 2 if row == "back" else 3
		for column in range(column_count):
			var slot_index = host._enemy_slot_index(row, column)
			var slot_button = Button.new()
			slot_button.visible = false
			slot_button.expand_icon = true
			slot_button.custom_minimum_size = Vector2(120, 120)
			slot_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			slot_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
			slot_button.set_meta("slot_index", slot_index)
			slot_button.pressed.connect(host._on_enemy_slot_pressed.bind(slot_index))
			UiStyles.style_button(host, slot_button, "danger")
			lane.add_child(slot_button)
			host.battle_enemy_slots.append(slot_button)

	host.battle_stage_enemy_status_label = Label.new()
	host.battle_stage_enemy_status_label.modulate = host.TEXT_MAIN
	host.battle_stage_enemy_status_label.add_theme_font_size_override("font_size", 14)
	host.battle_stage_enemy_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.battle_stage_enemy_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.battle_stage_box.add_child(host.battle_stage_enemy_status_label)

	host.battle_stage_intent_label = Label.new()
	host.battle_stage_intent_label.modulate = host.GOLD
	host.battle_stage_intent_label.add_theme_font_size_override("font_size", 15)
	host.battle_stage_intent_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.battle_stage_intent_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.battle_stage_box.add_child(host.battle_stage_intent_label)

	host.battle_stage_player_status_label = Label.new()
	host.battle_stage_player_status_label.modulate = host.TEXT_MUTE
	host.battle_stage_player_status_label.add_theme_font_size_override("font_size", 14)
	host.battle_stage_player_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.battle_stage_player_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.battle_stage_player_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.battle_stage_box.add_child(host.battle_stage_player_status_label)

	host.battle_stage_piles_label = Label.new()
	host.battle_stage_piles_label.modulate = host.TEXT_SOFT
	host.battle_stage_piles_label.add_theme_font_size_override("font_size", 14)
	host.battle_stage_piles_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.battle_stage_piles_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	host.battle_stage_piles_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.battle_stage_box.add_child(host.battle_stage_piles_label)

	host.battle_stage_debug_label = Label.new()
	host.battle_stage_debug_label.visible = false
	host.battle_stage_debug_label.modulate = host.TEXT_MUTE
	host.battle_stage_debug_label.add_theme_font_size_override("font_size", 11)
	host.battle_stage_debug_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.battle_stage_box.add_child(host.battle_stage_debug_label)

	host.protagonist_image_rect = TextureRect.new()
	host.protagonist_image_rect.custom_minimum_size = Vector2(0, 180)
	host.protagonist_image_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	host.protagonist_image_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	host.protagonist_image_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.protagonist_image_rect.visible = false
	scene_panel["body"].add_child(host.protagonist_image_rect)

	host.scene_title_label = Label.new()
	host.scene_title_label.modulate = host.TEXT_MAIN
	host.scene_title_label.add_theme_font_size_override("font_size", 28)
	host.scene_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scene_panel["body"].add_child(host.scene_title_label)

	host.scene_detail_text = Label.new()
	host.scene_detail_text.modulate = host.TEXT_MUTE
	host.scene_detail_text.add_theme_font_size_override("font_size", 13)
	host.scene_detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scene_panel["body"].add_child(host.scene_detail_text)

	host.scene_body_text = UiWidgets.make_rich(host, scene_panel["body"], 220)
	host.scene_body_text.scroll_active = true
	host.desktop_event_choice_preview = UiWidgets.build_event_choice_preview(host, scene_panel["body"], false)

static func _build_action_panel(host) -> void:
	var action_panel = UiWidgets.make_panel(host, host.center_col, "", host.TEAL, 260)
	host.action_panel_node = action_panel["panel"]
	host.landscape_action_hud = LandscapeHudBuilder.build_landscape_pixel_hud(host, action_panel["body"])
	host.action_header_label = Label.new()
	host.action_header_label.modulate = host.TEXT_MAIN
	host.action_header_label.add_theme_font_size_override("font_size", 20)
	action_panel["body"].add_child(host.action_header_label)

	host.action_hint_label = Label.new()
	host.action_hint_label.modulate = host.TEXT_MUTE
	host.action_hint_label.add_theme_font_size_override("font_size", 13)
	host.action_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	action_panel["body"].add_child(host.action_hint_label)

	host.battle_hand_dock = BoxContainer.new()
	host.battle_hand_dock.vertical = true
	host.battle_hand_dock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.battle_hand_dock.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.battle_hand_dock.add_theme_constant_override("separation", 12)
	action_panel["body"].add_child(host.battle_hand_dock)

	host.battle_hand_left_rail = HBoxContainer.new()
	host.battle_hand_left_rail.custom_minimum_size = Vector2(0, 56)
	host.battle_hand_left_rail.add_theme_constant_override("separation", 8)

	host.battle_energy_label = Button.new()
	host.battle_energy_label.text = "0/0"
	host.battle_energy_label.icon = host._load_image_texture(host.RESOURCE_ICON_ENERGY)
	host.battle_energy_label.expand_icon = true
	host.battle_energy_label.tooltip_text = "現在のEN"
	host.battle_energy_label.custom_minimum_size = Vector2(92, 52)
	host.battle_energy_label.focus_mode = Control.FOCUS_NONE
	host.battle_energy_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.battle_energy_label.add_theme_constant_override("icon_max_width", 32)
	UiStyles.style_button(host, host.battle_energy_label, "locked")
	host.battle_hand_left_rail.add_child(host.battle_energy_label)

	host.battle_draw_pile_button = Button.new()
	host.battle_draw_pile_button.text = "0"
	host.battle_draw_pile_button.icon = host._load_image_texture(host.BATTLE_ICON_DRAW)
	host.battle_draw_pile_button.expand_icon = true
	host.battle_draw_pile_button.add_theme_constant_override("icon_max_width", 32)
	host.battle_draw_pile_button.custom_minimum_size = Vector2(76, 52)
	host.battle_draw_pile_button.tooltip_text = "現在の山札を見る"
	host.battle_draw_pile_button.pressed.connect(host._on_battle_pile_button_pressed.bind("draw"))
	UiStyles.style_button(host, host.battle_draw_pile_button, "memory")
	host.battle_hand_left_rail.add_child(host.battle_draw_pile_button)

	host.action_scroll = ScrollContainer.new()
	host.action_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.action_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.action_scroll.custom_minimum_size = Vector2(0, 210)
	host.battle_hand_dock.add_child(host.action_scroll)

	host.action_grid = GridContainer.new()
	host.action_grid.columns = 3
	host.action_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.action_grid.add_theme_constant_override("h_separation", 10)
	host.action_grid.add_theme_constant_override("v_separation", 10)
	host.action_scroll.add_child(host.action_grid)

	host.battle_hand_right_rail = VBoxContainer.new()
	host.battle_hand_right_rail.custom_minimum_size = Vector2(142, 110)
	host.battle_hand_right_rail.add_theme_constant_override("separation", 7)

	host.battle_end_turn_button = Button.new()
	host.battle_end_turn_button.text = "ターン終了"
	host.battle_end_turn_button.icon = host._load_image_texture(host.BATTLE_ICON_END_TURN)
	host.battle_end_turn_button.expand_icon = true
	host.battle_end_turn_button.add_theme_constant_override("icon_max_width", 30)
	host.battle_end_turn_button.custom_minimum_size = Vector2(142, 52)
	host.battle_end_turn_button.pressed.connect(host._on_mobile_battle_end_turn_pressed)
	UiStyles.style_button(host, host.battle_end_turn_button, "neutral")
	host.battle_hand_right_rail.add_child(host.battle_end_turn_button)
	var battle_hand_right_pile_row = HBoxContainer.new()
	battle_hand_right_pile_row.add_theme_constant_override("separation", 7)
	host.battle_hand_right_rail.add_child(battle_hand_right_pile_row)

	host.battle_discard_pile_button = Button.new()
	host.battle_discard_pile_button.text = "0"
	host.battle_discard_pile_button.icon = host._load_image_texture(host.BATTLE_ICON_DISCARD)
	host.battle_discard_pile_button.expand_icon = true
	host.battle_discard_pile_button.add_theme_constant_override("icon_max_width", 32)
	host.battle_discard_pile_button.custom_minimum_size = Vector2(76, 52)
	host.battle_discard_pile_button.tooltip_text = "現在の捨て札を見る"
	host.battle_discard_pile_button.pressed.connect(host._on_battle_pile_button_pressed.bind("discard"))
	UiStyles.style_button(host, host.battle_discard_pile_button, "neutral")
	battle_hand_right_pile_row.add_child(host.battle_discard_pile_button)

	host.battle_exhaust_pile_button = Button.new()
	host.battle_exhaust_pile_button.text = "0"
	host.battle_exhaust_pile_button.icon = host._load_image_texture(host.BATTLE_ICON_EXHAUST)
	host.battle_exhaust_pile_button.expand_icon = true
	host.battle_exhaust_pile_button.add_theme_constant_override("icon_max_width", 32)
	host.battle_exhaust_pile_button.custom_minimum_size = Vector2(76, 52)
	host.battle_exhaust_pile_button.tooltip_text = "この戦闘の廃棄札を見る"
	host.battle_exhaust_pile_button.pressed.connect(host._on_battle_pile_button_pressed.bind("exhaust"))
	UiStyles.style_button(host, host.battle_exhaust_pile_button, "danger")
	battle_hand_right_pile_row.add_child(host.battle_exhaust_pile_button)

	host.battle_hand_control_row = BoxContainer.new()
	host.battle_hand_control_row.add_theme_constant_override("separation", 8)
	host.battle_hand_control_row.add_child(host.battle_hand_left_rail)
	var battle_hand_control_spacer = Control.new()
	battle_hand_control_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	battle_hand_control_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.battle_hand_control_row.add_child(battle_hand_control_spacer)
	host.battle_hand_control_row.add_child(host.battle_hand_right_rail)
	host.battle_hand_dock.add_child(host.battle_hand_control_row)
	host.action_choice_rows = [
		UiWidgets.build_centerable_choice_row(host.action_grid),
		UiWidgets.build_centerable_choice_row(host.action_grid),
		UiWidgets.build_centerable_choice_row(host.action_grid),
		UiWidgets.build_centerable_choice_row(host.action_grid)
	]
	host.rest_choice_rows = [
		UiWidgets.build_centerable_choice_row(host.action_grid),
		UiWidgets.build_centerable_choice_row(host.action_grid)
	]
	host.action_card_reward_layout = UiWidgets.build_card_reward_layout(host.action_grid)

	for i in range(18):
		var button = Button.new()
		button.visible = false
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.expand_icon = true
		button.custom_minimum_size = Vector2(0, 90)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(host._on_action_pressed.bind(i))
		button.mouse_entered.connect(host.story_preview.enter.bind(i, false))
		button.mouse_exited.connect(host.story_preview.leave.bind(i, false))
		button.focus_entered.connect(host.story_preview.enter.bind(i, true))
		button.focus_exited.connect(host.story_preview.leave.bind(i, true))
		UiStyles.style_button(host, button, "neutral")
		host.action_grid.add_child(button)
		host.action_buttons.append(button)
		host.action_card_visuals.append(CardWidgets.attach_card_visual(button, false))
		host.action_icon_label_visuals.append(CardWidgets.attach_action_icon_label_visual(host, button))

	host.action_panel_node.reparent(host.main_shell, false)
	host.main_shell.move_child(host.action_panel_node, 1)

static func _build_battle_and_log_panels(host) -> void:
	var battle_panel = UiWidgets.make_panel(host, host.right_col, "Deck / Battle", host.RED, 260)
	host.battle_panel_node = battle_panel["panel"]
	host.battle_panel_heading = battle_panel.heading
	host.battle_enemy_image_rect = TextureRect.new()
	host.battle_enemy_image_rect.custom_minimum_size = Vector2(0, 150)
	host.battle_enemy_image_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	host.battle_enemy_image_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	host.battle_enemy_image_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.battle_enemy_image_rect.visible = false
	battle_panel["body"].add_child(host.battle_enemy_image_rect)

	host.battle_title_label = Label.new()
	host.battle_title_label.modulate = host.TEXT_MAIN
	host.battle_title_label.add_theme_font_size_override("font_size", 22)
	host.battle_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	battle_panel["body"].add_child(host.battle_title_label)

	host.battle_intent_label = Label.new()
	host.battle_intent_label.modulate = host.TEXT_MUTE
	host.battle_intent_label.add_theme_font_size_override("font_size", 13)
	host.battle_intent_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	battle_panel["body"].add_child(host.battle_intent_label)

	host.battle_text = UiWidgets.make_rich(host, battle_panel["body"], 220)

	var log_panel = UiWidgets.make_panel(host, host.right_col, "Recent Log", Color("77b6ff"), 280)
	host.log_panel_node = log_panel["panel"]
	host.log_text = UiWidgets.make_rich(host, log_panel["body"], 280)
	host.log_text.scroll_active = true
	host.log_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
