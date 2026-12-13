extends RefCounted

const EnemyForecastBadge = preload("res://scripts/ui/battle/enemy_forecast_badge.gd")
const TurnForecastBar = preload("res://scripts/ui/battle/turn_forecast_bar.gd")
const LandscapeHudBuilder = preload("res://scripts/ui/builders/landscape_hud_builder.gd")
const CardWidgets = preload("res://scripts/ui/builders/card_widgets.gd")
const UiStyles = preload("res://scripts/ui/builders/ui_styles.gd")

static func build_mobile_battle_panel(host) -> void:
	host.mobile_battle_panel = Control.new()
	host.mobile_battle_panel.visible = false
	host.mobile_battle_panel.custom_minimum_size = Vector2(0, 940)
	host.mobile_battle_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.mobile_battle_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.main_shell.add_child(host.mobile_battle_panel)

	_build_enemy_buttons(host)
	_build_hand(host)
	_build_battle_controls(host)
	_build_player_status(host)
	_build_landscape_hud(host)

static func attach_mobile_enemy_visual(host, button: Button) -> Dictionary:
	var image = TextureRect.new()
	image.position = Vector2(44, 6)
	image.size = Vector2(168, 134)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(image)

	var status_column = VBoxContainer.new()
	status_column.position = Vector2(7, 8)
	status_column.size = Vector2(34, 132)
	status_column.add_theme_constant_override("separation", 2)
	status_column.mouse_filter = Control.MOUSE_FILTER_PASS
	button.add_child(status_column)
	var status_buttons = []
	for status_index in range(4):
		var status_button = Button.new()
		status_button.visible = false
		status_button.custom_minimum_size = Vector2(34, 31)
		status_button.focus_mode = Control.FOCUS_NONE
		status_button.mouse_filter = Control.MOUSE_FILTER_STOP
		status_button.expand_icon = true
		status_button.add_theme_constant_override("icon_max_width", 19)
		status_button.pressed.connect(host._on_mobile_enemy_status_pressed.bind(status_button))
		status_column.add_child(status_button)
		status_buttons.append(status_button)

	var name_label = Label.new()
	name_label.position = Vector2(6, 142)
	name_label.size = Vector2(208, 22)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 16)
	name_label.add_theme_color_override("font_color", host.TEXT_MAIN)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(name_label)

	var hp_bar = ProgressBar.new()
	hp_bar.position = Vector2(8, 166)
	hp_bar.size = Vector2(138, 20)
	hp_bar.show_percentage = false
	hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hp_background = StyleBoxFlat.new()
	hp_background.bg_color = Color("071019", 0.96)
	hp_background.set_corner_radius_all(5)
	hp_bar.add_theme_stylebox_override("background", hp_background)
	var hp_fill = StyleBoxFlat.new()
	hp_fill.bg_color = Color("bd4c50")
	hp_fill.set_corner_radius_all(5)
	hp_bar.add_theme_stylebox_override("fill", hp_fill)
	button.add_child(hp_bar)
	var forecast = EnemyForecastBadge.new(hp_bar)
	button.add_child(forecast)

	var hp_label = Label.new()
	hp_label.position = Vector2(8, 166)
	hp_label.size = Vector2(138, 20)
	hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_label.add_theme_font_size_override("font_size", 14)
	hp_label.add_theme_color_override("font_color", Color.WHITE)
	hp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(hp_label)

	var block_panel = Panel.new()
	block_panel.position = Vector2(149, 164)
	block_panel.size = Vector2(63, 24)
	block_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block_panel.visible = false
	host._apply_block_pill_style(block_panel)
	button.add_child(block_panel)

	var block_icon = TextureRect.new()
	block_icon.position = Vector2(3, 1)
	block_icon.size = Vector2(22, 22)
	block_icon.texture = host._load_image_texture(host.RESOURCE_ICON_BLOCK)
	block_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	block_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	block_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	block_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block_panel.add_child(block_icon)

	var block_label = Label.new()
	block_label.position = Vector2(26, 1)
	block_label.size = Vector2(35, 22)
	block_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	block_label.add_theme_font_size_override("font_size", 14)
	block_label.add_theme_color_override("font_color", Color.WHITE)
	block_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block_panel.add_child(block_label)

	var intent_icon = TextureRect.new()
	intent_icon.position = Vector2(25, 190)
	intent_icon.size = Vector2(28, 28)
	intent_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	intent_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	intent_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	intent_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(intent_icon)

	var intent_label = Label.new()
	intent_label.position = Vector2(57, 190)
	intent_label.size = Vector2(155, 29)
	intent_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intent_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	intent_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intent_label.add_theme_font_size_override("font_size", 14)
	intent_label.add_theme_color_override("font_color", host.GOLD)
	intent_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(intent_label)

	return {
		"image": image,
		"status_buttons": status_buttons,
		"name": name_label,
		"hp_bar": hp_bar,
		"forecast": forecast,
		"hp": hp_label,
		"block_panel": block_panel,
		"block_icon": block_icon,
		"block": block_label,
		"intent_icon": intent_icon,
		"intent": intent_label
	}

static func _build_enemy_buttons(host) -> void:
	var enemy_positions = [
		Vector2(0, 296), Vector2(240, 312), Vector2(480, 296),
		Vector2(120, 28), Vector2(360, 28)
	]
	for i in range(5):
		var button = Button.new()
		button.visible = false
		button.custom_minimum_size = Vector2(220, 230)
		button.size = Vector2(220, 230)
		button.position = enemy_positions[i]
		button.pressed.connect(host._on_mobile_battle_enemy_pressed.bind(i))
		UiStyles.style_battle_enemy_button(host, button, false, false)
		host.mobile_battle_panel.add_child(button)
		host.mobile_battle_enemy_buttons.append(button)
		host.mobile_battle_enemy_visuals.append(attach_mobile_enemy_visual(host, button))

static func _build_hand(host) -> void:
	host.mobile_battle_card_focus_scrim = ColorRect.new()
	host.mobile_battle_card_focus_scrim.visible = false
	host.mobile_battle_card_focus_scrim.color = Color(0, 0, 0, 0)
	host.mobile_battle_card_focus_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	host.mobile_battle_card_focus_scrim.z_index = 50
	host.mobile_battle_card_focus_scrim.gui_input.connect(host._on_mobile_battle_card_focus_scrim_gui_input)
	host.mobile_battle_panel.add_child(host.mobile_battle_card_focus_scrim)

	host.mobile_battle_drag_hint = Label.new()
	host.mobile_battle_drag_hint.position = Vector2(0, 590)
	host.mobile_battle_drag_hint.size = Vector2(720, 34)
	host.mobile_battle_drag_hint.text = "タップで拡大　｜　拡大したカードを敵／自分欄へドラッグ"
	host.mobile_battle_drag_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.mobile_battle_drag_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.mobile_battle_drag_hint.add_theme_font_size_override("font_size", 17)
	host.mobile_battle_drag_hint.add_theme_color_override("font_color", host.TEXT_MUTE)
	host.mobile_battle_drag_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.mobile_battle_panel.add_child(host.mobile_battle_drag_hint)

	for i in range(10):
		var button = Button.new()
		button.visible = false
		button.custom_minimum_size = Vector2(150, 200)
		button.size = Vector2(150, 200)
		button.pivot_offset = button.size * 0.5
		button.position = Vector2(0, 570)
		button.rotation_degrees = 0.0
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.gui_input.connect(host._on_mobile_battle_card_gui_input.bind(i))
		UiStyles.style_button(host, button, "attack")
		host.mobile_battle_panel.add_child(button)
		host.mobile_battle_card_buttons.append(button)
		host.mobile_battle_card_visuals.append(CardWidgets.attach_card_visual(button, true))

static func _build_battle_controls(host) -> void:
	host.mobile_battle_player_drop_zone = ColorRect.new()
	host.mobile_battle_player_drop_zone.color = Color(0, 0, 0, 0)
	host.mobile_battle_player_drop_zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.mobile_battle_player_drop_zone.tooltip_text = "防御・回復・パワーなど、自分対象のカードを自分側へドロップ"
	host.mobile_battle_panel.add_child(host.mobile_battle_player_drop_zone)
	host.mobile_battle_panel.move_child(host.mobile_battle_player_drop_zone, 0)

	host.mobile_battle_energy_label = Button.new()
	host.mobile_battle_energy_label.text = "0/0"
	host.mobile_battle_energy_label.icon = host._load_image_texture(host.RESOURCE_ICON_ENERGY)
	host.mobile_battle_energy_label.expand_icon = true
	host.mobile_battle_energy_label.tooltip_text = "現在のEN"
	host.mobile_battle_energy_label.size = Vector2(82, 58)
	host.mobile_battle_energy_label.custom_minimum_size = Vector2(82, 58)
	host.mobile_battle_energy_label.focus_mode = Control.FOCUS_NONE
	host.mobile_battle_energy_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.mobile_battle_energy_label.add_theme_constant_override("icon_max_width", 34)
	host.mobile_battle_energy_label.z_index = 80
	UiStyles.style_button(host, host.mobile_battle_energy_label, "locked")
	if host._pixel_art_prototype_enabled():
		host.mobile_battle_energy_label.add_theme_font_size_override("font_size", 16)
	host.mobile_battle_panel.add_child(host.mobile_battle_energy_label)

	host.mobile_battle_draw_pile_button = Button.new()
	host.mobile_battle_draw_pile_button.text = "0"
	host.mobile_battle_draw_pile_button.icon = host._load_image_texture(host.BATTLE_ICON_DRAW)
	host.mobile_battle_draw_pile_button.expand_icon = true
	host.mobile_battle_draw_pile_button.add_theme_constant_override("icon_max_width", 34)
	host.mobile_battle_draw_pile_button.tooltip_text = "現在の山札を見る"
	host.mobile_battle_draw_pile_button.size = Vector2(72, 58)
	host.mobile_battle_draw_pile_button.custom_minimum_size = Vector2(72, 58)
	host.mobile_battle_draw_pile_button.z_index = 80
	host.mobile_battle_draw_pile_button.pressed.connect(host._on_battle_pile_button_pressed.bind("draw"))
	UiStyles.style_button(host, host.mobile_battle_draw_pile_button, "memory")
	if host._pixel_art_prototype_enabled():
		host.mobile_battle_draw_pile_button.add_theme_font_size_override("font_size", 16)
	host.mobile_battle_panel.add_child(host.mobile_battle_draw_pile_button)

	host.mobile_battle_end_turn_button = Button.new()
	host.mobile_battle_end_turn_button.text = "ターン終了"
	host.mobile_battle_end_turn_button.icon = host._load_image_texture(host.BATTLE_ICON_END_TURN)
	host.mobile_battle_end_turn_button.expand_icon = true
	host.mobile_battle_end_turn_button.add_theme_constant_override("icon_max_width", 28)
	host.mobile_battle_end_turn_button.custom_minimum_size = Vector2(142, 58)
	host.mobile_battle_end_turn_button.size = Vector2(142, 58)
	host.mobile_battle_end_turn_button.z_index = 80
	host.mobile_battle_end_turn_button.pressed.connect(host._on_mobile_battle_end_turn_pressed)
	UiStyles.style_button(host, host.mobile_battle_end_turn_button, "neutral")
	if host._pixel_art_prototype_enabled():
		host.mobile_battle_end_turn_button.add_theme_font_size_override("font_size", 16)
	host.mobile_battle_panel.add_child(host.mobile_battle_end_turn_button)

	host.mobile_battle_discard_pile_button = Button.new()
	host.mobile_battle_discard_pile_button.text = "0"
	host.mobile_battle_discard_pile_button.icon = host._load_image_texture(host.BATTLE_ICON_DISCARD)
	host.mobile_battle_discard_pile_button.expand_icon = true
	host.mobile_battle_discard_pile_button.add_theme_constant_override("icon_max_width", 34)
	host.mobile_battle_discard_pile_button.tooltip_text = "現在の捨て札を見る"
	host.mobile_battle_discard_pile_button.size = Vector2(72, 58)
	host.mobile_battle_discard_pile_button.custom_minimum_size = Vector2(72, 58)
	host.mobile_battle_discard_pile_button.z_index = 80
	host.mobile_battle_discard_pile_button.pressed.connect(host._on_battle_pile_button_pressed.bind("discard"))
	UiStyles.style_button(host, host.mobile_battle_discard_pile_button, "neutral")
	if host._pixel_art_prototype_enabled():
		host.mobile_battle_discard_pile_button.add_theme_font_size_override("font_size", 16)
	host.mobile_battle_panel.add_child(host.mobile_battle_discard_pile_button)

	host.mobile_battle_exhaust_pile_button = Button.new()
	host.mobile_battle_exhaust_pile_button.text = "0"
	host.mobile_battle_exhaust_pile_button.icon = host._load_image_texture(host.BATTLE_ICON_EXHAUST)
	host.mobile_battle_exhaust_pile_button.expand_icon = true
	host.mobile_battle_exhaust_pile_button.add_theme_constant_override("icon_max_width", 34)
	host.mobile_battle_exhaust_pile_button.tooltip_text = "この戦闘の廃棄札を見る"
	host.mobile_battle_exhaust_pile_button.size = Vector2(72, 58)
	host.mobile_battle_exhaust_pile_button.custom_minimum_size = Vector2(72, 58)
	host.mobile_battle_exhaust_pile_button.z_index = 80
	host.mobile_battle_exhaust_pile_button.pressed.connect(host._on_battle_pile_button_pressed.bind("exhaust"))
	UiStyles.style_button(host, host.mobile_battle_exhaust_pile_button, "danger")
	if host._pixel_art_prototype_enabled():
		host.mobile_battle_exhaust_pile_button.add_theme_font_size_override("font_size", 16)
	host.mobile_battle_panel.add_child(host.mobile_battle_exhaust_pile_button)

static func _build_player_status(host) -> void:
	host.mobile_battle_player_hp_bar = ProgressBar.new()
	host.mobile_battle_player_hp_bar.show_percentage = false
	host.mobile_battle_player_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiStyles.apply_progress_style(host, host.mobile_battle_player_hp_bar, Color("bd4c50"))
	host.mobile_battle_panel.add_child(host.mobile_battle_player_hp_bar)

	host.mobile_battle_player_hp_label = Label.new()
	host.mobile_battle_player_hp_label.text = "HP 0 / 0"
	host.mobile_battle_player_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.mobile_battle_player_hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.mobile_battle_player_hp_label.add_theme_font_size_override("font_size", 14)
	host.mobile_battle_player_hp_label.add_theme_color_override("font_color", Color.WHITE)
	host.mobile_battle_player_hp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.mobile_battle_player_hp_label.z_index = 2
	host.mobile_battle_panel.add_child(host.mobile_battle_player_hp_label)

	host.mobile_battle_player_block_panel = Panel.new()
	host.mobile_battle_player_block_panel.visible = false
	host.mobile_battle_player_block_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.mobile_battle_player_block_panel.z_index = 3
	host._apply_block_pill_style(host.mobile_battle_player_block_panel)
	host.mobile_battle_panel.add_child(host.mobile_battle_player_block_panel)

	var player_block_icon = TextureRect.new()
	player_block_icon.position = Vector2(4, 2)
	player_block_icon.size = Vector2(22, 22)
	player_block_icon.texture = host._load_image_texture(host.RESOURCE_ICON_BLOCK)
	player_block_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	player_block_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	player_block_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	player_block_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.mobile_battle_player_block_panel.add_child(player_block_icon)

	host.mobile_battle_player_block_label = Label.new()
	host.mobile_battle_player_block_label.position = Vector2(27, 1)
	host.mobile_battle_player_block_label.size = Vector2(43, 24)
	host.mobile_battle_player_block_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.mobile_battle_player_block_label.add_theme_font_size_override("font_size", 14)
	host.mobile_battle_player_block_label.add_theme_color_override("font_color", Color("e4faff"))
	host.mobile_battle_player_block_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.mobile_battle_player_block_panel.add_child(host.mobile_battle_player_block_label)

	host.mobile_battle_status_flow = HBoxContainer.new()
	host.mobile_battle_status_flow.alignment = BoxContainer.ALIGNMENT_CENTER
	host.mobile_battle_status_flow.add_theme_constant_override("separation", 4)
	host.mobile_battle_status_flow.z_index = 90
	host.mobile_battle_panel.add_child(host.mobile_battle_status_flow)
	for status_index in range(8):
		var status_button = Button.new()
		status_button.visible = false
		status_button.custom_minimum_size = Vector2(42, 42)
		status_button.focus_mode = Control.FOCUS_NONE
		status_button.expand_icon = true
		status_button.add_theme_constant_override("icon_max_width", 26)
		status_button.pressed.connect(host._on_mobile_battle_status_pressed.bind(status_index))
		host.mobile_battle_status_flow.add_child(status_button)
		host.mobile_battle_status_buttons.append(status_button)

	host.mobile_battle_status_detail_panel = PanelContainer.new()
	host.mobile_battle_status_detail_panel.visible = false
	host.mobile_battle_status_detail_panel.z_index = 180
	UiStyles.apply_panel_style(host, host.mobile_battle_status_detail_panel, Color("101b29", 0.98), host.GOLD, 12)
	host.mobile_battle_panel.add_child(host.mobile_battle_status_detail_panel)
	host.mobile_battle_status_detail_label = Label.new()
	host.mobile_battle_status_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.mobile_battle_status_detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.mobile_battle_status_detail_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.mobile_battle_status_detail_label.add_theme_font_size_override("font_size", 14)
	host.mobile_battle_status_detail_label.add_theme_color_override("font_color", host.TEXT_MAIN)
	host.mobile_battle_status_detail_panel.add_child(host.mobile_battle_status_detail_label)

static func _build_landscape_hud(host) -> void:
	host.landscape_battle_bottom_dock = PanelContainer.new()
	host.landscape_battle_bottom_dock.visible = false
	host.landscape_battle_bottom_dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.landscape_battle_bottom_dock.z_index = -2
	UiStyles.apply_panel_style(host, host.landscape_battle_bottom_dock, Color("07111a", 0.96), Color("827f74"), 8)
	host.mobile_battle_panel.add_child(host.landscape_battle_bottom_dock)
	host.mobile_battle_panel.move_child(host.landscape_battle_bottom_dock, 1)
	host.landscape_battle_bottom_dock.z_index = 0

	host.landscape_battle_top_bar = PanelContainer.new()
	host.landscape_battle_top_bar.visible = false
	host.landscape_battle_top_bar.z_index = 120
	UiStyles.apply_panel_style(host, host.landscape_battle_top_bar, Color("07111a", 0.96), Color("827f74"), 8)
	var battle_hud_style = host.landscape_battle_top_bar.get_theme_stylebox("panel").duplicate()
	battle_hud_style.content_margin_left = 10
	battle_hud_style.content_margin_right = 10
	battle_hud_style.content_margin_top = 7
	battle_hud_style.content_margin_bottom = 7
	host.landscape_battle_top_bar.add_theme_stylebox_override("panel", battle_hud_style)
	host.mobile_battle_panel.add_child(host.landscape_battle_top_bar)
	var landscape_header_box = VBoxContainer.new()
	landscape_header_box.add_theme_constant_override("separation", 4)
	host.landscape_battle_top_bar.add_child(landscape_header_box)
	var landscape_top_row = HBoxContainer.new()
	landscape_top_row.add_theme_constant_override("separation", 16)
	landscape_header_box.add_child(landscape_top_row)
	host.landscape_battle_title_label = Label.new()
	host.landscape_battle_title_label.visible = false
	host.landscape_battle_title_label.custom_minimum_size = Vector2(0, 0)
	host.landscape_battle_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.landscape_battle_title_label.add_theme_font_size_override("font_size", 20)
	host.landscape_battle_title_label.add_theme_color_override("font_color", host.TEXT_MAIN)
	landscape_top_row.add_child(host.landscape_battle_title_label)
	var landscape_resource_row = HBoxContainer.new()
	landscape_resource_row.add_theme_constant_override("separation", 14)
	landscape_resource_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	landscape_top_row.add_child(landscape_resource_row)
	host.landscape_battle_resource_values["hp"] = LandscapeHudBuilder.make_landscape_battle_resource(host, landscape_resource_row, host.RESOURCE_ICON_HP, Color("de6b5b"), host._resource_tooltip_text("hp"))
	host.landscape_battle_resource_values["mp"] = LandscapeHudBuilder.make_landscape_battle_resource(host, landscape_resource_row, host.RESOURCE_ICON_MP, Color("75d9c8"), host._resource_tooltip_text("mp"))
	host.landscape_battle_resource_values["backflow"] = LandscapeHudBuilder.make_landscape_battle_resource(host, landscape_resource_row, host.RESOURCE_ICON_BACKFLOW, Color("c68ab8"), host._resource_tooltip_text("backflow"))
	host.landscape_battle_resource_values["count"] = LandscapeHudBuilder.make_landscape_battle_resource(host, landscape_resource_row, host.RESOURCE_ICON_ENERGY, Color("b8b3a5"), host._resource_tooltip_text("backflow_count"))
	host.landscape_battle_resource_label = Label.new()
	host.landscape_battle_resource_label.visible = false
	host.landscape_battle_resource_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.landscape_battle_resource_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.landscape_battle_resource_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.landscape_battle_resource_label.add_theme_font_size_override("font_size", 18)
	host.landscape_battle_resource_label.add_theme_color_override("font_color", host.TEXT_MAIN)
	landscape_top_row.add_child(host.landscape_battle_resource_label)
	host.landscape_battle_meta_label = Label.new()
	host.landscape_battle_meta_label.visible = true
	host.landscape_battle_meta_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.landscape_battle_meta_label.add_theme_font_size_override("font_size", 16)
	host.landscape_battle_meta_label.add_theme_color_override("font_color", host.TEXT_MUTE)
	landscape_top_row.add_child(host.landscape_battle_meta_label)
	host.landscape_battle_distortion_icon = LandscapeHudBuilder.make_landscape_distortion_icon(landscape_top_row, 38)
	landscape_top_row.move_child(host.landscape_battle_distortion_icon, host.landscape_battle_meta_label.get_index())
	var landscape_deck_button = Button.new()
	landscape_deck_button.text = "デッキ"
	landscape_deck_button.tooltip_text = "現在保有しているカードを見る"
	landscape_deck_button.custom_minimum_size = Vector2(66, 38)
	landscape_deck_button.pressed.connect(host._on_deck_button_pressed)
	UiStyles.style_button(host, landscape_deck_button, "memory")
	landscape_deck_button.add_theme_font_size_override("font_size", 14)
	landscape_top_row.add_child(landscape_deck_button)
	if host._debug_tools_available():
		host.landscape_debug_defeat_enemy_button = Button.new()
		host.landscape_debug_defeat_enemy_button.text = "敵を一撃で倒す"
		host.landscape_debug_defeat_enemy_button.tooltip_text = "DEBUG: 選択中の敵を一撃で倒す"
		host.landscape_debug_defeat_enemy_button.custom_minimum_size = Vector2(154, 38)
		host.landscape_debug_defeat_enemy_button.focus_mode = Control.FOCUS_NONE
		host.landscape_debug_defeat_enemy_button.pressed.connect(host._on_debug_defeat_enemy_pressed)
		UiStyles.style_button(host, host.landscape_debug_defeat_enemy_button, "danger")
		host.landscape_debug_defeat_enemy_button.add_theme_font_size_override("font_size", 15)
		landscape_top_row.add_child(host.landscape_debug_defeat_enemy_button)
	var landscape_config_button = Button.new()
	landscape_config_button.text = "⚙"
	landscape_config_button.tooltip_text = "設定"
	landscape_config_button.custom_minimum_size = Vector2(52, 38)
	landscape_config_button.pressed.connect(host._show_config_panel)
	UiStyles.style_button(host, landscape_config_button, "neutral")
	landscape_config_button.add_theme_font_size_override("font_size", 24)
	landscape_config_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	landscape_top_row.add_child(landscape_config_button)
	var landscape_title_button = Button.new()
	landscape_title_button.text = "↩"
	landscape_title_button.tooltip_text = "タイトルへ"
	landscape_title_button.custom_minimum_size = Vector2(42, 38)
	landscape_title_button.pressed.connect(host._show_title_overlay)
	UiStyles.style_button(host, landscape_title_button, "neutral")
	landscape_title_button.add_theme_font_size_override("font_size", 19)
	landscape_title_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	landscape_top_row.add_child(landscape_title_button)
	var lower_row = HBoxContainer.new()
	landscape_header_box.add_child(lower_row)
	host.landscape_battle_relic_flow = LandscapeHudBuilder.make_landscape_relic_strip(host, lower_row, 0, 48)
	host.pixel_turn_forecast_bar = TurnForecastBar.new()
	lower_row.add_child(host.pixel_turn_forecast_bar)
	host.mobile_battle_panel.resized.connect(host._layout_mobile_battle_elements)
