extends RefCounted

const UiStyles = preload("res://scripts/ui/builders/ui_styles.gd")

static func build_config_panel(host) -> void:
	host.config_overlay = ColorRect.new()
	host.config_overlay.color = Color(0.02, 0.03, 0.06, 0.72)
	host.config_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.config_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	host.config_overlay.visible = false
	host.config_overlay.z_index = 100
	host.add_child(host.config_overlay)

	host.config_panel = PanelContainer.new()
	host.config_panel.anchor_left = 0.06
	host.config_panel.anchor_top = 0.05
	host.config_panel.anchor_right = 0.94
	host.config_panel.anchor_bottom = 0.95
	UiStyles.apply_panel_style(host, host.config_panel, Color("0d1928"), host.TEAL, 18)
	host.config_overlay.add_child(host.config_panel)

	var frame = VBoxContainer.new()
	frame.add_theme_constant_override("separation", 16)
	host.config_panel.add_child(frame)
	var config_scroll = ScrollContainer.new()
	config_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	config_scroll.follow_focus = true
	host.menu_navigation.config_scroll = config_scroll
	config_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	config_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	frame.add_child(config_scroll)

	var margin = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_bottom", 24)
	config_scroll.add_child(margin)

	_build_skip_confirmation(host)
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	margin.add_child(box)

	var title = Label.new()
	title.text = "Config"
	title.modulate = host.TEXT_MAIN
	title.add_theme_font_size_override("font_size", 30)
	box.add_child(title)

	var description = Label.new()
	description.text = "表示と演出、音声再生に使う音量を設定します。\nSE音量は操作・戦闘・記憶演出の効果音へ反映されます。"
	description.modulate = host.TEXT_MUTE
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size", 14)
	box.add_child(description)

	_build_audio_controls(host, box)
	_build_display_controls(host, box)
	_build_history_and_tutorial(host, box)
	host.config_status_label = Label.new()
	host.config_status_label.modulate = host.TEXT_MUTE
	host.config_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.config_status_label.text = "設定は user://settings.json に保存されます。"
	box.add_child(host.config_status_label)

	var button_row = GridContainer.new()
	button_row.columns = 3
	button_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button_row.add_theme_constant_override("h_separation", 12)
	button_row.add_theme_constant_override("v_separation", 12)
	box.add_child(button_row)

	var reset_button = Button.new()
	reset_button.text = "初期値に戻す"
	reset_button.custom_minimum_size = Vector2(180, 52)
	UiStyles.style_button(host, reset_button, "neutral")
	reset_button.pressed.connect(host._reset_config_defaults)
	button_row.add_child(reset_button)

	var save_button = Button.new()
	save_button.text = "保存して閉じる"
	save_button.custom_minimum_size = Vector2(210, 52)
	UiStyles.style_button(host, save_button, "memory")
	save_button.pressed.connect(host._save_and_close_config)
	button_row.add_child(save_button)

	var diagnostic_button = Button.new()
	diagnostic_button.text = "診断ZIPを出力"
	diagnostic_button.custom_minimum_size = Vector2(210, 52)
	diagnostic_button.tooltip_text = "保存データや物語本文を含まない、動作環境・集計値・直近操作の診断ZIPを作成する。"
	UiStyles.style_button(host, diagnostic_button, "neutral")
	diagnostic_button.pressed.connect(host._export_diagnostic_bundle)
	button_row.add_child(diagnostic_button)

	var discard = Button.new()
	discard.text = "保存せず戻る"
	discard.visible = false
	UiStyles.style_button(host, discard, "neutral")
	discard.pressed.connect(host.menu_navigation.cancel_config)
	button_row.add_child(discard)
	host.config_screen_view.bind(host, frame, box, button_row, discard)

static func make_config_slider_row(host, parent: VBoxContainer, label_text: String, default_value: float) -> Dictionary:
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var label = Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(120, 0)
	label.modulate = host.TEXT_MAIN
	row.add_child(label)
	var slider = HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.value = default_value
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(240, 36)
	row.add_child(slider)
	var value_label = Label.new()
	value_label.text = "%d" % int(default_value)
	value_label.custom_minimum_size = Vector2(48, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.modulate = host.TEXT_SOFT
	row.add_child(value_label)
	return {"slider": slider, "value": value_label}

static func make_config_option_row(host, parent: VBoxContainer, label_text: String, items: Array) -> OptionButton:
	var row = BoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var label = Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(180, 0)
	label.modulate = host.TEXT_MAIN
	row.add_child(label)
	var option = OptionButton.new()
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	option.custom_minimum_size = Vector2(260, 44)
	for item_variant in items:
		var item = host._ensure_dict(item_variant)
		option.add_item(str(item.get("label", "Option")))
		option.set_item_metadata(option.item_count - 1, item.get("value"))
	row.add_child(option)
	return option

static func _build_skip_confirmation(host) -> void:
	host.config_tutorial_skip_confirm_panel = PanelContainer.new()
	host.config_tutorial_skip_confirm_panel.visible = false
	host.config_tutorial_skip_confirm_panel.anchor_left = 0.1
	host.config_tutorial_skip_confirm_panel.anchor_top = 0.34
	host.config_tutorial_skip_confirm_panel.anchor_right = 0.9
	host.config_tutorial_skip_confirm_panel.anchor_bottom = 0.66
	UiStyles.apply_panel_style(host, host.config_tutorial_skip_confirm_panel, Color("101c2d"), host.GOLD, 18)
	host.config_overlay.add_child(host.config_tutorial_skip_confirm_panel)

	var skip_confirm_margin = MarginContainer.new()
	skip_confirm_margin.add_theme_constant_override("margin_left", 24)
	skip_confirm_margin.add_theme_constant_override("margin_top", 24)
	skip_confirm_margin.add_theme_constant_override("margin_right", 24)
	skip_confirm_margin.add_theme_constant_override("margin_bottom", 24)
	host.config_tutorial_skip_confirm_panel.add_child(skip_confirm_margin)

	var skip_confirm_box = VBoxContainer.new()
	skip_confirm_box.alignment = BoxContainer.ALIGNMENT_CENTER
	skip_confirm_box.add_theme_constant_override("separation", 20)
	skip_confirm_margin.add_child(skip_confirm_box)

	host.config_tutorial_skip_confirm_label = Label.new()
	host.config_tutorial_skip_confirm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.config_tutorial_skip_confirm_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.config_tutorial_skip_confirm_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.config_tutorial_skip_confirm_label.modulate = host.TEXT_MAIN
	skip_confirm_box.add_child(host.config_tutorial_skip_confirm_label)

	var skip_confirm_buttons = HBoxContainer.new()
	skip_confirm_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	skip_confirm_buttons.add_theme_constant_override("separation", 12)
	skip_confirm_box.add_child(skip_confirm_buttons)

	var skip_confirm_ok = Button.new()
	host.config_tutorial_confirm_button = skip_confirm_ok
	skip_confirm_ok.text = "OK"
	skip_confirm_ok.custom_minimum_size = Vector2(150, 50)
	UiStyles.style_button(host, skip_confirm_ok, "memory")
	skip_confirm_ok.pressed.connect(host._confirm_tutorial_change)
	skip_confirm_buttons.add_child(skip_confirm_ok)

	var skip_confirm_cancel = Button.new()
	host.config_tutorial_cancel_button = skip_confirm_cancel
	skip_confirm_cancel.text = "キャンセル"
	skip_confirm_cancel.custom_minimum_size = Vector2(150, 50)
	UiStyles.style_button(host, skip_confirm_cancel, "neutral")
	skip_confirm_cancel.pressed.connect(host._cancel_skip_tutorial_new_game)
	skip_confirm_buttons.add_child(skip_confirm_cancel)

static func _add_heading(host, box: VBoxContainer, caption: String) -> void:
	var heading = Label.new()
	heading.text = caption
	heading.modulate = host.GOLD
	heading.add_theme_font_size_override("font_size", 19)
	box.add_child(heading)

static func _build_audio_controls(host, box: VBoxContainer) -> void:
	_add_heading(host, box, "Audio")

	var master_row = make_config_slider_row(host, box, "Master", 80.0)
	host.config_master_slider = master_row["slider"]
	host.config_master_value = master_row["value"]
	var bgm_row = make_config_slider_row(host, box, "BGM", 70.0)
	host.config_bgm_slider = bgm_row["slider"]
	host.config_bgm_value = bgm_row["value"]
	var se_row = make_config_slider_row(host, box, "SE", 80.0)
	host.config_se_slider = se_row["slider"]
	host.config_se_value = se_row["value"]
	for slider in [host.config_master_slider, host.config_bgm_slider, host.config_se_slider]:
		slider.value_changed.connect(host._on_config_slider_changed)

static func _build_display_controls(host, box: VBoxContainer) -> void:
	_add_heading(host, box, "Display / Motion")

	host.config_fullscreen_option = make_config_option_row(host, box, "表示モード", [
		{"label": "ウィンドウ", "value": false},
		{"label": "フルスクリーン", "value": true}
	])
	host.config_window_size_option = make_config_option_row(host, box, "ウィンドウサイズ", [
		{"label": "横 1280 × 720（標準）", "value": "1280x720"},
		{"label": "横 1600 × 900", "value": "1600x900"},
		{"label": "横 1920 × 1080", "value": "1920x1080"},
		{"label": "縦 540 × 960", "value": "540x960"},
		{"label": "縦 720 × 1280", "value": "720x1280"},
		{"label": "縦 900 × 1600", "value": "900x1600"}
	])
	host.config_animation_option = make_config_option_row(host, box, "演出速度", [
		{"label": "ゆっくり", "value": 0.75},
		{"label": "標準", "value": 1.0},
		{"label": "速い", "value": 1.5},
		{"label": "最速", "value": 2.0},
		{"label": "演出なし", "value": 0.0}
	])
	host.config_repeat_run_assist_option = make_config_option_row(host, box, "既読イベント", [
		{"label": "既読を短縮する", "value": true},
		{"label": "すべて通常表示", "value": false}
	])
	host.config_text_scale_option = make_config_option_row(host, box, "文字サイズ", [
		{"label": "100%（標準）", "value": 1.0},
		{"label": "115%", "value": 1.15},
		{"label": "130%", "value": 1.3}
	])
	host.config_high_contrast_option = make_config_option_row(host, box, "高コントラスト", [
		{"label": "標準", "value": false},
		{"label": "文字を強調", "value": true}
	])
	host.config_reduced_motion_option = make_config_option_row(host, box, "演出軽減", [
		{"label": "標準", "value": false},
		{"label": "揺れ・点滅を抑える", "value": true}
	])
	for option in [host.config_fullscreen_option, host.config_window_size_option, host.config_animation_option, host.config_repeat_run_assist_option, host.config_text_scale_option, host.config_high_contrast_option, host.config_reduced_motion_option]:
		option.item_selected.connect(host._on_config_option_changed)

static func _build_history_and_tutorial(host, box: VBoxContainer) -> void:
	_add_heading(host, box, "Run History")

	host.config_run_history_label = Label.new()
	host.config_run_history_label.text = "完走すると、周回ごとの所要時間と戦闘数がここに記録されます。"
	host.config_run_history_label.modulate = host.TEXT_MUTE
	host.config_run_history_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.config_run_history_label.add_theme_font_size_override("font_size", 14)
	host.config_run_history_label.custom_minimum_size = Vector2(0, 72)
	box.add_child(host.config_run_history_label)

	_add_heading(host, box, "Tutorial")

	host.config_tutorial_description = Label.new()
	host.config_tutorial_description.text = "チュートリアルを完走せずに、本番モードを最初から開始できます。"
	host.config_tutorial_description.modulate = host.TEXT_MUTE
	host.config_tutorial_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.config_tutorial_description.add_theme_font_size_override("font_size", 14)
	box.add_child(host.config_tutorial_description)

	host.config_tutorial_replay_button = Button.new()
	host.config_tutorial_replay_button.text = "再度チュートリアルをプレイ"
	host.config_tutorial_replay_button.custom_minimum_size = Vector2(280, 52)
	host.config_tutorial_replay_button.tooltip_text = "現在のループ番号とプロフィールを維持し、ランをチュートリアルとして最初から開始する。"
	UiStyles.style_button(host, host.config_tutorial_replay_button, "memory")
	host.config_tutorial_replay_button.pressed.connect(host._show_tutorial_change_confirm.bind(true))
	box.add_child(host.config_tutorial_replay_button)

	host.config_tutorial_skip_button = Button.new()
	host.config_tutorial_skip_button.text = "チュートリアルのロックを解除する"
	host.config_tutorial_skip_button.custom_minimum_size = Vector2(360, 52)
	host.config_tutorial_skip_button.tooltip_text = "チュートリアルを完走せずに、本番モードを最初から開始する。"
	UiStyles.style_button(host, host.config_tutorial_skip_button, "neutral")
	host.config_tutorial_skip_button.pressed.connect(host._show_tutorial_change_confirm.bind(false))
	box.add_child(host.config_tutorial_skip_button)
