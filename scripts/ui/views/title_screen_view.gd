extends RefCounted
class_name TitleScreenView

const ResponsiveLayout = preload("res://scripts/ui/layout/responsive_layout.gd")

var button_rows: Array[BoxContainer] = []

func bind_buttons(host, row: BoxContainer) -> void:
	button_rows.append(row)
	for button in row.get_children():
		button.set_meta("desktop_minimum", button.custom_minimum_size)
		button.set_meta("desktop_flags", button.size_flags_horizontal)
		host.card_touch.watch(button)

func apply_responsive_layout(host) -> void:
	if host.title_layout == null:
		return
	var size = host.get_viewport_rect().size
	var landscape = size.x > size.y
	var short = ResponsiveLayout.small_landscape(host)
	var desktop = landscape and not short
	var pixels = maxf(320.0, host.get_window().size.x) / size.x
	# Leave the old New Game hit area over the notice, above both modes.
	# A second tap in the same place must not replace an existing run.
	var prompt_center = size.y * 0.62
	var top = minf(size.y * 0.39, prompt_center - 136.0 / pixels)
	if short:
		top = minf(size.y * 0.76, size.y - 62.0 / pixels)
	if host.title_version_label != null:
		var version = host.title_version_label
		version.anchor_left = 1.0
		version.anchor_right = 1.0
		version.offset_left = -132 if desktop else -110.0 / pixels
		version.offset_top = 28 if desktop else 12.0 / pixels
		version.offset_right = -28 if desktop else -14.0 / pixels
		version.offset_bottom = 61 if desktop else 34.0 / pixels
		_font(host, version, 22 if desktop else 11.0 / pixels)
	if host.title_logo_rect != null:
		var logo = host.title_logo_rect
		logo.anchor_left = 0.20 if landscape else 0.08
		logo.anchor_right = 0.80 if landscape else 0.92
		logo.offset_left = 0
		logo.offset_top = 170 if landscape else size.y * 0.12
		logo.offset_right = 0
		logo.offset_bottom = 340 if landscape else size.y * 0.25
	if host.title_button_row != null:
		var menu = host.title_button_row
		menu.anchor_left = 0.20 if desktop else 0.035 if short else 0.11
		menu.anchor_right = 1.0 - menu.anchor_left
		menu.offset_left = 0
		menu.offset_top = 535 if desktop else top
		menu.offset_right = 0
		menu.offset_bottom = 596 if desktop else top
	if host.title_status_label != null:
		var notice = host.title_status_label
		notice.anchor_left = 0.20 if desktop else 0.05
		notice.anchor_right = 1.0 - notice.anchor_left
		notice.grow_vertical = Control.GROW_DIRECTION_END if desktop else Control.GROW_DIRECTION_BEGIN
		notice.offset_left = 0
		notice.offset_right = 0
		notice.offset_top = 500 if desktop else top - 10.0 / pixels
		notice.offset_bottom = 530 if desktop else top - 10.0 / pixels
		_font(host, notice, 14 if desktop else 13.0 / pixels)
	if host.achievements_grid != null:
		host.achievements_grid.columns = 5 if landscape else 2
	for button in host.achievement_buttons:
		if button != null:
			button.custom_minimum_size = Vector2(128 if landscape else 142, 108)
	var menu_size = clampf(host.get_window().size.x / 40.0, 13.0, 16.0) if short else 16.0
	for row in button_rows:
		var menu = row == host.title_button_row
		row.vertical = not landscape
		row.add_theme_constant_override("separation", (16 if menu else 8) if desktop else ceili(9.0 / pixels))
		for button in row.get_children():
			var height = 58.0 if button.text.contains("\n") else 48.0
			button.custom_minimum_size = button.get_meta("desktop_minimum") if desktop else Vector2(0, ceilf(height / pixels))
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL if short else button.get_meta("desktop_flags")
			button.size_flags_stretch_ratio = 1.95 if short and button.text.contains("\n") else 1.0
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT if desktop else HORIZONTAL_ALIGNMENT_CENTER
			button.autowrap_mode = TextServer.AUTOWRAP_OFF if desktop else TextServer.AUTOWRAP_WORD_SMART
			var points = (20 if menu else 12) if desktop else (menu_size if menu else 13.5) / pixels
			_font(host, button, points)
	for panel in [host.tutorial_prompt_panel, host.delete_confirm_panel, host.run_mode_prompt_panel]:
		if panel == null:
			continue
		var mode = panel == host.run_mode_prompt_panel
		# In landscape grow upward from above the old menu. A second
		# tap at the same point must never overwrite a saved game.
		panel.grow_vertical = Control.GROW_DIRECTION_BEGIN if landscape else Control.GROW_DIRECTION_BOTH
		panel.anchor_left = (0.18 if mode else 0.22) if desktop else 0.035 if short else 0.05
		panel.anchor_right = 1.0 - panel.anchor_left
		var edge = top - 10.0 / pixels if short else prompt_center
		panel.offset_top = (345 if mode else 365) if desktop else edge
		panel.offset_bottom = (528 if mode else 515) if desktop else edge
	for label in [host.tutorial_prompt_label, host.delete_confirm_label, host.run_mode_prompt_label]:
		if label != null:
			label.custom_minimum_size.y = 0 if landscape else ceilf(56.0 / pixels)
			_font(host, label, 16 if desktop else 14.0 / pixels)

func _font(host, control: Control, size: float) -> void:
	control.set_meta(host.ACCESSIBILITY_FONT_SIZE_KEYS.font_size, roundi(size))
	host._apply_accessibility_to_node(control, float(host.settings.get("text_scale", 1.0)))

func refresh(host) -> void:
	host._apply_title_progress_visuals()
	var summaries = host.save_manager.list_slots()
	var default_slot = host._default_save_slot()
	var default_summary = summaries[default_slot - 1] if summaries.size() >= default_slot else {}
	var quick_actions = host.title_slot_presenter.quick_actions(default_summary)
	host.title_status_label.text = quick_actions.notice
	host.title_status_label.visible = not quick_actions.notice.is_empty()
	if host.title_quick_continue_button != null:
		host.title_quick_continue_button.visible = bool(quick_actions.get("continue_visible", true))
		host.title_quick_continue_button.disabled = bool(quick_actions.get("continue_disabled", true))
		host.title_quick_continue_button.tooltip_text = str(quick_actions.get("continue_tooltip", ""))
	if host.title_quick_new_button != null:
		host.title_quick_new_button.disabled = quick_actions.new_disabled
		host.title_quick_new_button.tooltip_text = str(quick_actions.get("new_tooltip", ""))
	if host.title_quick_config_button != null:
		host.title_quick_config_button.tooltip_text = "音量・表示・演出設定を開く。"
	if host.title_achievements_button != null:
		host.title_achievements_button.tooltip_text = "獲得した実績と、未到達の結末を確認する。"
	for i in range(host.slot_cards.size()):
		var info = host.slot_cards[i]
		var summary = summaries[i]
		var slot_id = int(summary.get("slot_id", i + 1))
		var slot_view = host.title_slot_presenter.slot_view(summary, host._phase_title)
		var can_continue = bool(slot_view.get("can_continue", false))
		info["slot_tag"].text = "現在プレイ中" if host.session_active and host.selected_slot == slot_id else ""
		info["summary"].text = str(slot_view.get("summary_text", ""))
		info["meta"].text = str(slot_view.get("meta_text", ""))
		info["body"].text = str(slot_view.get("body_text", ""))
		info["continue"].visible = can_continue
		info["continue"].disabled = not can_continue
		info["continue"].tooltip_text = "保存から再開する。" if can_continue else ""
		info["new"].text = str(slot_view.get("new_text", ""))
		info["new"].tooltip_text = str(slot_view.get("new_tooltip", ""))
		info["delete"].visible = bool(slot_view.get("delete_visible", false))
		info["delete"].disabled = host.session_active and host.selected_slot == slot_id
		info["delete"].tooltip_text = "現在プレイ中の保存は削除できない。" if info["delete"].disabled else "保存を削除する。"
