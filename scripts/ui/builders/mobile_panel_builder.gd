extends RefCounted

const LandscapeHudBuilder = preload("res://scripts/ui/builders/landscape_hud_builder.gd")
const UiWidgets = preload("res://scripts/ui/builders/ui_widgets.gd")
const UiStyles = preload("res://scripts/ui/builders/ui_styles.gd")

static func build_mobile_day_panel(host) -> void:
	host.mobile_day_panel = Control.new()
	host.mobile_day_panel.visible = false
	host.mobile_day_panel.custom_minimum_size = Vector2(0, 1000)
	host.mobile_day_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.main_shell.add_child(host.mobile_day_panel)

	host.mobile_day_home_map_rect = TextureRect.new()
	host.mobile_day_home_map_rect.anchor_right = 1.0
	host.mobile_day_home_map_rect.offset_bottom = 790
	host.mobile_day_home_map_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	host.mobile_day_home_map_rect.stretch_mode = TextureRect.STRETCH_SCALE
	host.mobile_day_home_map_rect.texture = host._load_image_texture(host.HOME_DAY_MAP_PATH)
	host.mobile_day_home_map_rect.modulate = Color(0.84, 0.86, 0.88, 0.84)
	host.mobile_day_home_map_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.mobile_day_home_map_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	host.mobile_day_panel.add_child(host.mobile_day_home_map_rect)

	host.mobile_day_map_rect = TextureRect.new()
	host.mobile_day_map_rect.anchor_right = 1.0
	host.mobile_day_map_rect.offset_bottom = 790
	host.mobile_day_map_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	host.mobile_day_map_rect.stretch_mode = TextureRect.STRETCH_SCALE
	host.mobile_day_map_rect.texture = host._load_image_texture(host.HOSPITAL_DAY_MAP_PATH)
	host.mobile_day_map_rect.modulate = Color(0.78, 0.86, 0.91, 0.82)
	host.mobile_day_map_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.mobile_day_map_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	host.mobile_day_panel.add_child(host.mobile_day_map_rect)

	for i in range(5):
		var button = Button.new()
		button.visible = false
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.z_index = 2
		button.pressed.connect(host._on_mobile_day_action_pressed.bind(i))
		UiStyles.style_day_landmark(host, button)
		host.mobile_day_panel.add_child(button)
		host.mobile_day_buttons.append(button)

	host.mobile_day_message_panel = PanelContainer.new()
	host.mobile_day_message_panel.anchor_left = 0.0
	host.mobile_day_message_panel.anchor_right = 1.0
	host.mobile_day_message_panel.offset_left = 0
	host.mobile_day_message_panel.offset_top = 792
	host.mobile_day_message_panel.offset_right = 0
	host.mobile_day_message_panel.offset_bottom = 1000
	UiStyles.apply_panel_style(host, host.mobile_day_message_panel, Color("0a2932", 0.92), Color("18d8e6"), 10)
	host.mobile_day_panel.add_child(host.mobile_day_message_panel)

	var message_box = VBoxContainer.new()
	message_box.add_theme_constant_override("separation", 8)
	host.mobile_day_message_panel.add_child(message_box)

	host.mobile_day_message_text = RichTextLabel.new()
	host.mobile_day_message_text.fit_content = false
	host.mobile_day_message_text.scroll_active = true
	host.mobile_day_message_text.bbcode_enabled = false
	host.mobile_day_message_text.custom_minimum_size = Vector2(0, 94)
	host.mobile_day_message_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.mobile_day_message_text.add_theme_font_size_override("normal_font_size", 22)
	host.mobile_day_message_text.modulate = host.TEXT_MAIN
	message_box.add_child(host.mobile_day_message_text)

	host.landscape_day_hud = LandscapeHudBuilder.build_landscape_pixel_hud(host, host.mobile_day_panel)
	host.mobile_day_panel.resized.connect(host._layout_mobile_day_actions)

static func build_mobile_adventure_panel(host) -> void:
	host.mobile_adv_panel = PanelContainer.new()
	host.mobile_adv_panel.visible = false
	host.mobile_adv_panel.custom_minimum_size = Vector2(0, 390)
	host.mobile_adv_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiStyles.apply_panel_style(host, host.mobile_adv_panel, Color("0a2932", 0.94), Color("18d8e6"), 10)
	host.main_shell.add_child(host.mobile_adv_panel)

	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	host.mobile_adv_panel.add_child(box)
	host.landscape_adv_hud = LandscapeHudBuilder.build_landscape_pixel_hud(host, box)

	# Keep a single set of buttons and focus targets as the phone rotates.
	var columns = BoxContainer.new()
	columns.vertical = true
	columns.add_theme_constant_override("separation", 12)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(columns)
	var frame = PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(frame)
	var reading = VBoxContainer.new()
	reading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reading.size_flags_vertical = Control.SIZE_EXPAND_FILL
	reading.add_theme_constant_override("separation", 10)
	frame.add_child(reading)

	host.mobile_adv_title_label = Label.new()
	host.mobile_adv_title_label.modulate = Color("f4fbff")
	host.mobile_adv_title_label.add_theme_font_size_override("font_size", 25)
	host.mobile_adv_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reading.add_child(host.mobile_adv_title_label)

	host.mobile_adv_body_text = RichTextLabel.new()
	host.mobile_adv_body_text.fit_content = false
	host.mobile_adv_body_text.scroll_active = true
	host.mobile_adv_body_text.bbcode_enabled = false
	host.mobile_adv_body_text.custom_minimum_size = Vector2(0, 170)
	host.mobile_adv_body_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.mobile_adv_body_text.add_theme_font_size_override("normal_font_size", 22)
	host.mobile_adv_body_text.modulate = host.TEXT_MAIN
	reading.add_child(host.mobile_adv_body_text)
	host.mobile_event_choice_preview = UiWidgets.build_event_choice_preview(host, box, true)

	var space = Control.new()
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_child(space)

	var choice_box = VBoxContainer.new()
	choice_box.add_theme_constant_override("separation", 10)
	choice_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(choice_box)
	host.story_screen_view.columns = columns
	host.story_screen_view.reading = frame
	host.story_screen_view.space = space
	host.story_screen_view.choices = choice_box
	host.mobile_adv_choice_rows = []
	for _index in range(5):
		host.mobile_adv_choice_rows.append(UiWidgets.build_centerable_choice_row(choice_box))

	for i in range(5):
		var button = Button.new()
		button.visible = false
		button.custom_minimum_size = Vector2(0, 72)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.pressed.connect(host._on_mobile_adventure_choice_pressed.bind(i))
		UiStyles.style_button(host, button, "event")
		button.add_theme_font_size_override("font_size", 18)
		var row_data = host.mobile_adv_choice_rows[i]
		var row = row_data["row"]
		row.add_child(button)
		row.move_child(button, row.get_child_count() - 2)
		host.mobile_adv_choice_buttons.append(button)

static func build_mobile_night_panel(host) -> void:
	host.mobile_night_panel = Control.new()
	host.mobile_night_panel.visible = false
	host.mobile_night_panel.custom_minimum_size = Vector2(0, 1500)
	host.mobile_night_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.main_shell.add_child(host.mobile_night_panel)

	host.mobile_night_scroll = ScrollContainer.new()
	host.mobile_night_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.mobile_night_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	host.mobile_night_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	host.mobile_night_scroll.scroll_deadzone = int(host.TOUCH_SCROLL_THRESHOLD)
	host.mobile_night_scroll.gui_input.connect(host._on_mobile_night_scroll_gui_input.bind(host.mobile_night_scroll))
	host.mobile_night_panel.add_child(host.mobile_night_scroll)

	host.mobile_night_canvas = Control.new()
	host.mobile_night_canvas.custom_minimum_size = Vector2.ZERO
	host.mobile_night_scroll.add_child(host.mobile_night_canvas)

	for i in range(64):
		var line = Line2D.new()
		line.visible = false
		line.width = 2.0
		line.default_color = host.NIGHT_ROUTE_PASSED_COLOR
		line.z_index = 0
		host.mobile_night_canvas.add_child(line)
		host.mobile_night_lines.append(line)

	for i in range(32):
		var button = Button.new()
		button.visible = false
		button.custom_minimum_size = host.MOBILE_NIGHT_NODE_SIZE
		button.size = host.MOBILE_NIGHT_NODE_SIZE
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.z_index = 1
		button.pressed.connect(host._on_mobile_night_node_pressed.bind(i))
		button.gui_input.connect(host._on_mobile_night_scroll_gui_input.bind(button))
		host._apply_route_button_style(button, Color("f3a08a", 0.93), Color("ff7045"))
		host.mobile_night_canvas.add_child(button)
		host.mobile_night_buttons.append(button)
		var button_visual = UiWidgets.build_icon_button_content(host, button, host.MOBILE_NIGHT_NODE_ICON_SIZE, 0, host.TEXT_MAIN, Color(0, 0, 0, 0), host.MOBILE_NIGHT_NODE_ICON_TOP)
		button_visual["label"].visible = false
		host.mobile_night_button_visuals.append(button_visual)

	host.landscape_night_hud = LandscapeHudBuilder.build_landscape_pixel_hud(host, host.mobile_night_panel, true)
	host.mobile_night_panel.resized.connect(host._render_mobile_night_map)
	host.landscape_night_hud.panel.resized.connect(host._on_night_hud_resized, CONNECT_DEFERRED)
