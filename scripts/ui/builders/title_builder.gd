extends RefCounted

const UiStyles = preload("res://scripts/ui/builders/ui_styles.gd")

static func build_title_overlay(host) -> void:
	host.title_overlay = ColorRect.new()
	host.title_overlay.color = Color(0.02, 0.03, 0.06, 0.18)
	host.title_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.title_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	host.add_child(host.title_overlay)

	host.title_layout = Control.new()
	host.title_layout.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.title_overlay.add_child(host.title_layout)

	host.title_version_label = Label.new()
	host.title_version_label.text = "Ver 1.00"
	host.title_version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	host.title_version_label.modulate = Color("f5f8fb")
	host.title_version_label.add_theme_font_size_override("font_size", 22)
	host.title_layout.add_child(host.title_version_label)

	host.title_logo_rect = TextureRect.new()
	host.title_logo_rect.texture = host._load_image_texture(host.TITLE_LOGO_PATH)
	host.title_logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	host.title_logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	host.title_logo_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	host.title_logo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.title_layout.add_child(host.title_logo_rect)

	host.title_button_row = BoxContainer.new()
	host.title_button_row.alignment = BoxContainer.ALIGNMENT_CENTER
	host.title_button_row.add_theme_constant_override("separation", 16)
	host.title_layout.add_child(host.title_button_row)

	host.title_status_label = Label.new()
	host.title_status_label.visible = false
	host.title_status_label.anchor_left = 0.0
	host.title_status_label.anchor_right = 1.0
	host.title_status_label.offset_left = 32
	host.title_status_label.offset_top = 856
	host.title_status_label.offset_right = -32
	host.title_status_label.offset_bottom = 890
	host.title_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.title_status_label.modulate = Color("e7f5ff")
	host.title_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.title_status_label.add_theme_color_override("font_outline_color", Color("081321"))
	host.title_status_label.add_theme_constant_override("outline_size", 5)
	host.title_status_label.add_theme_font_size_override("font_size", 14)
	host.title_layout.add_child(host.title_status_label)

	host.title_quick_new_button = _add_title_button(host, "New Game", "memory", host._start_single_new_game)
	host.title_quick_continue_button = _add_title_button(host, "Continue", "slot_1", host._start_slot.bind(host.SaveManagerClass.DEFAULT_SLOT, true))
	host.title_quick_config_button = _add_title_button(host, "Config", "neutral", host._show_config_panel)
	host.title_achievements_button = _add_title_button(host, "実績", "shop", host._show_achievements_panel)
	host.title_screen_view.bind_buttons(host, host.title_button_row)

	_build_tutorial_prompt(host)
	_build_run_mode_prompt(host)
	_build_delete_confirmation(host)
	host.slot_cards = []
	build_achievements_panel(host)
	host._apply_title_responsive_layout()

static func _add_title_button(host, caption: String, tone: String, action: Callable) -> Button:
	var button = Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(170, 61)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiStyles.style_button(host, button, tone)
	button.add_theme_font_size_override("font_size", 20)
	button.pressed.connect(action)
	host.title_button_row.add_child(button)
	return button

static func build_achievements_panel(host) -> void:
	host.achievements_overlay = ColorRect.new()
	host.achievements_overlay.color = Color(0.02, 0.03, 0.06, 0.88)
	host.achievements_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.achievements_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	host.achievements_overlay.visible = false
	host.achievements_overlay.z_index = 110
	host.title_layout.add_child(host.achievements_overlay)

	host.achievements_panel = PanelContainer.new()
	host.achievements_panel.anchor_left = 0.07
	host.achievements_panel.anchor_top = 0.06
	host.achievements_panel.anchor_right = 0.93
	host.achievements_panel.anchor_bottom = 0.94
	UiStyles.apply_panel_style(host, host.achievements_panel, Color("0d1928"), host.GOLD, 18)
	host.achievements_overlay.add_child(host.achievements_panel)

	var scroll = ScrollContainer.new()
	scroll.follow_focus = true
	host.menu_navigation.achievements_scroll = scroll
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	host.achievements_panel.add_child(scroll)

	var content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	scroll.add_child(content)

	var header = HBoxContainer.new()
	content.add_child(header)

	var heading = Label.new()
	heading.text = "実績"
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_theme_font_size_override("font_size", 30)
	heading.add_theme_color_override("font_color", host.TEXT_MAIN)
	header.add_child(heading)

	var close_button = Button.new()
	close_button.text = "閉じる"
	close_button.custom_minimum_size = Vector2(104, 42)
	UiStyles.style_button(host, close_button, "neutral")
	close_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	close_button.pressed.connect(host._hide_achievements_panel)
	header.add_child(close_button)

	host.achievements_progress_label = Label.new()
	host.achievements_progress_label.add_theme_color_override("font_color", host.GOLD)
	host.achievements_progress_label.add_theme_font_size_override("font_size", 18)
	content.add_child(host.achievements_progress_label)

	host.achievements_hint_status_label = Label.new()
	host.achievements_hint_status_label.add_theme_color_override("font_color", host.TEXT_SOFT)
	host.achievements_hint_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(host.achievements_hint_status_label)

	host.achievements_grid = GridContainer.new()
	host.achievements_grid.columns = 5
	host.achievements_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.achievements_grid.add_theme_constant_override("h_separation", 10)
	host.achievements_grid.add_theme_constant_override("v_separation", 10)
	content.add_child(host.achievements_grid)

	for index in range(host.ACHIEVEMENTS.size()):
		var achievement = host.ACHIEVEMENTS[index]
		var button = Button.new()
		button.custom_minimum_size = Vector2(142, 108)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.icon = host._load_image_texture(str(achievement.get("icon", "")))
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 48)
		button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.add_theme_font_size_override("font_size", 14)
		button.pressed.connect(host._on_achievement_pressed.bind(index))
		host.achievements_grid.add_child(button)
		host.achievement_buttons.append(button)

	var detail_panel = PanelContainer.new()
	detail_panel.custom_minimum_size = Vector2(0, 92)
	UiStyles.apply_panel_style(host, detail_panel, Color("111f31"), host.PANEL_EDGE, 10)
	content.add_child(detail_panel)

	host.achievements_detail_label = Label.new()
	host.achievements_detail_label.text = "アイコンを選ぶと詳細を表示します。"
	host.achievements_detail_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.achievements_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.achievements_detail_label.add_theme_color_override("font_color", host.TEXT_MAIN)
	detail_panel.add_child(host.achievements_detail_label)

static func _build_tutorial_prompt(host) -> void:
	host.tutorial_prompt_panel = PanelContainer.new()
	UiStyles.apply_panel_style(host, host.tutorial_prompt_panel, Color("101c2d"), host.GOLD, 14)
	host.tutorial_prompt_panel.visible = false
	host.tutorial_prompt_panel.anchor_left = 0.08
	host.tutorial_prompt_panel.anchor_right = 0.92
	host.tutorial_prompt_panel.offset_top = 988
	host.tutorial_prompt_panel.offset_bottom = 1118
	host.title_layout.add_child(host.tutorial_prompt_panel)

	var prompt_box = VBoxContainer.new()
	prompt_box.add_theme_constant_override("separation", 10)
	host.tutorial_prompt_panel.add_child(prompt_box)

	host.tutorial_prompt_label = Label.new()
	host.tutorial_prompt_label.text = "チュートリアルをプレイしますか。"
	host.tutorial_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.tutorial_prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.tutorial_prompt_label.modulate = host.TEXT_MAIN
	prompt_box.add_child(host.tutorial_prompt_label)

	var prompt_buttons = BoxContainer.new()
	prompt_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	prompt_buttons.add_theme_constant_override("separation", 8)
	prompt_box.add_child(prompt_buttons)

	var tutorial_yes = Button.new()
	tutorial_yes.text = "チュートリアルありで開始"
	tutorial_yes.custom_minimum_size = Vector2(180, 46)
	UiStyles.style_button(host, tutorial_yes, "memory")
	tutorial_yes.pressed.connect(host._start_pending_tutorial_choice.bind(true))
	prompt_buttons.add_child(tutorial_yes)

	var tutorial_no = Button.new()
	tutorial_no.text = "チュートリアルなしで開始"
	tutorial_no.custom_minimum_size = Vector2(180, 46)
	UiStyles.style_button(host, tutorial_no, "neutral")
	tutorial_no.pressed.connect(host._start_pending_tutorial_choice.bind(false))
	prompt_buttons.add_child(tutorial_no)
	host.title_screen_view.bind_buttons(host, prompt_buttons)

static func _build_run_mode_prompt(host) -> void:
	host.run_mode_prompt_panel = PanelContainer.new()
	UiStyles.apply_panel_style(host, host.run_mode_prompt_panel, Color("101c2d"), host.GOLD, 14)
	host.run_mode_prompt_panel.visible = false
	host.run_mode_prompt_panel.anchor_left = 0.08
	host.run_mode_prompt_panel.anchor_right = 0.92
	host.run_mode_prompt_panel.offset_top = 988
	host.run_mode_prompt_panel.offset_bottom = 1188
	host.title_layout.add_child(host.run_mode_prompt_panel)

	var mode_box = VBoxContainer.new()
	mode_box.add_theme_constant_override("separation", 10)
	host.run_mode_prompt_panel.add_child(mode_box)

	host.run_mode_prompt_label = Label.new()
	host.run_mode_prompt_label.text = "プレイモードを選択してください。"
	host.run_mode_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.run_mode_prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.run_mode_prompt_label.modulate = host.TEXT_MAIN
	mode_box.add_child(host.run_mode_prompt_label)

	var mode_buttons = BoxContainer.new()
	mode_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	mode_buttons.add_theme_constant_override("separation", 8)
	mode_box.add_child(mode_buttons)

	var normal_button = Button.new()
	normal_button.text = "Normal（推奨）\n短い夜・敵HP軽減・翌日全回復"
	normal_button.tooltip_text = "短い夜ルート。通常の敵のHPは15%低くなります。2日目のボス戦はさらに5%軽減。敵の攻撃は標準で、翌日はHPが全回復します。"
	normal_button.custom_minimum_size = Vector2(260, 64)
	normal_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyles.style_button(host, normal_button, "memory")
	normal_button.pressed.connect(host._start_pending_run_mode.bind("normal"))
	mode_buttons.add_child(normal_button)

	var hard_button = Button.new()
	hard_button.text = "Hard（長い夜）\n敵攻撃+10%・傷を25%持越し"
	hard_button.tooltip_text = "敵の攻撃+10%。夜の減少HPを25%翌日に持ち越します。"
	hard_button.custom_minimum_size = Vector2(260, 64)
	hard_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyles.style_button(host, hard_button, "danger")
	hard_button.pressed.connect(host._start_pending_run_mode.bind("hard"))
	mode_buttons.add_child(hard_button)

	var mode_cancel_button = Button.new()
	mode_cancel_button.text = "キャンセル"
	mode_cancel_button.custom_minimum_size = Vector2(120, 64)
	mode_cancel_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiStyles.style_button(host, mode_cancel_button, "neutral")
	mode_cancel_button.pressed.connect(host._cancel_run_mode_prompt)
	mode_buttons.add_child(mode_cancel_button)
	host.title_screen_view.bind_buttons(host, mode_buttons)

static func _build_delete_confirmation(host) -> void:
	host.delete_confirm_panel = PanelContainer.new()
	UiStyles.apply_panel_style(host, host.delete_confirm_panel, Color("1b1720"), host.RED, 14)
	host.delete_confirm_panel.visible = false
	host.delete_confirm_panel.anchor_left = 0.08
	host.delete_confirm_panel.anchor_right = 0.92
	host.delete_confirm_panel.offset_top = 988
	host.delete_confirm_panel.offset_bottom = 1118
	host.title_layout.add_child(host.delete_confirm_panel)

	var delete_box = VBoxContainer.new()
	delete_box.add_theme_constant_override("separation", 10)
	host.delete_confirm_panel.add_child(delete_box)

	host.delete_confirm_label = Label.new()
	host.delete_confirm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.delete_confirm_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.delete_confirm_label.modulate = host.TEXT_MAIN
	delete_box.add_child(host.delete_confirm_label)

	var delete_buttons = BoxContainer.new()
	delete_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	delete_buttons.add_theme_constant_override("separation", 8)
	delete_box.add_child(delete_buttons)

	var delete_confirm_button = Button.new()
	delete_confirm_button.text = "削除する"
	delete_confirm_button.custom_minimum_size = Vector2(140, 46)
	UiStyles.style_button(host, delete_confirm_button, "danger")
	delete_confirm_button.pressed.connect(host._confirm_delete_slot)
	delete_buttons.add_child(delete_confirm_button)

	var delete_cancel_button = Button.new()
	delete_cancel_button.text = "キャンセル"
	delete_cancel_button.custom_minimum_size = Vector2(140, 46)
	UiStyles.style_button(host, delete_cancel_button, "neutral")
	delete_cancel_button.pressed.connect(host._cancel_delete_slot)
	delete_buttons.add_child(delete_cancel_button)
	host.title_screen_view.bind_buttons(host, delete_buttons)
