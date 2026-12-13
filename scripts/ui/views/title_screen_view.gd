extends RefCounted
class_name TitleScreenView

func apply_responsive_layout(host) -> void:
	if host.title_layout == null:
		return
	var landscape = host.get_viewport_rect().size.x > host.get_viewport_rect().size.y
	if host.title_version_label != null:
		host.title_version_label.anchor_left = 1.0
		host.title_version_label.anchor_right = 1.0
		host.title_version_label.offset_left = -132
		host.title_version_label.offset_top = 28 if landscape else 39
		host.title_version_label.offset_right = -28
		host.title_version_label.offset_bottom = 61 if landscape else 72
	if host.title_logo_rect != null:
		host.title_logo_rect.anchor_left = 0.20 if landscape else 0.08
		host.title_logo_rect.anchor_right = 0.80 if landscape else 0.92
		host.title_logo_rect.offset_left = 0
		host.title_logo_rect.offset_top = 170 if landscape else 445
		host.title_logo_rect.offset_right = 0
		host.title_logo_rect.offset_bottom = 340 if landscape else 585
	if host.title_button_row != null:
		host.title_button_row.anchor_left = 0.20 if landscape else 0.0
		host.title_button_row.anchor_right = 0.80 if landscape else 1.0
		host.title_button_row.offset_left = 0 if landscape else 18
		host.title_button_row.offset_top = 535 if landscape else 905
		host.title_button_row.offset_right = 0 if landscape else -18
		host.title_button_row.offset_bottom = 596 if landscape else 966
	if host.title_status_label != null:
		host.title_status_label.anchor_left = 0.20 if landscape else 0.0
		host.title_status_label.anchor_right = 0.80 if landscape else 1.0
		host.title_status_label.offset_left = 0 if landscape else 32
		host.title_status_label.offset_top = 500 if landscape else 856
		host.title_status_label.offset_right = 0 if landscape else -32
		host.title_status_label.offset_bottom = 530 if landscape else 890
	if host.achievements_grid != null:
		host.achievements_grid.columns = 5 if landscape else 2
	for button in host.achievement_buttons:
		if button != null:
			button.custom_minimum_size = Vector2(128 if landscape else 142, 108)
	for dialog_panel in [host.tutorial_prompt_panel, host.delete_confirm_panel]:
		if dialog_panel == null:
			continue
		dialog_panel.anchor_left = 0.22 if landscape else 0.08
		dialog_panel.anchor_right = 0.78 if landscape else 0.92
		dialog_panel.offset_top = 365 if landscape else 988
		dialog_panel.offset_bottom = 515 if landscape else 1118
	if host.run_mode_prompt_panel != null:
		host.run_mode_prompt_panel.anchor_left = 0.18 if landscape else 0.05
		host.run_mode_prompt_panel.anchor_right = 0.82 if landscape else 0.95
		host.run_mode_prompt_panel.offset_top = 345 if landscape else 970
		host.run_mode_prompt_panel.offset_bottom = 535 if landscape else 1195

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
