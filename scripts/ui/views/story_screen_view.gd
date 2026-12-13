extends RefCounted
class_name StoryScreenView

func render(host) -> void:
	if host.mobile_adv_panel == null:
		return
	var landscape_pixel = host._use_landscape_pixel_story()
	var active = (host._is_portrait_mock_view() or landscape_pixel) and host.state != null and ["event", "memory_choice", "final_choice", "ended"].has(host.state.phase)
	if not active:
		host._hide_landscape_pixel_hud(host.landscape_adv_hud)
		for button in host.mobile_adv_choice_buttons:
			button.visible = false
		return
	if landscape_pixel:
		var phase_title = {"event": "EVENT", "memory_choice": "MEMORY", "final_choice": "FINAL CHOICE", "ended": "ENDING"}.get(host.state.phase, "STORY")
		host._update_landscape_pixel_hud(host.landscape_adv_hud, "%s // %s" % [phase_title, host._scene_title()])
		host.mobile_adv_panel.custom_minimum_size = Vector2(0, maxf(560.0, host.get_viewport_rect().size.y - 16.0))
		host._apply_panel_style(host.mobile_adv_panel, Color("081923", 0.96), Color("18d8e6"), 0)
		host.mobile_adv_title_label.add_theme_font_size_override("font_size", 22)
		host.mobile_adv_body_text.add_theme_font_size_override("normal_font_size", 22)
	else:
		host._hide_landscape_pixel_hud(host.landscape_adv_hud)
	if host.mobile_adv_title_label != null:
		host.mobile_adv_title_label.visible = not landscape_pixel
		host.mobile_adv_title_label.text = host._scene_title()
	# The landscape canvas cannot scroll. Give memory confirmation and its
	# full card the space normally occupied by the story and choice rows.
	var confirming_memory = landscape_pixel and host.state.phase == "memory_choice" and host.event_choice_confirm_index >= 0
	if host.mobile_adv_body_text != null:
		host.mobile_adv_body_text.visible = not confirming_memory
		host.mobile_adv_body_text.text = body_text(host)
		host.mobile_adv_body_text.visible_characters = host.story_renderer.visible_character_count() if host._story_presentation_active() else -1
		host.mobile_adv_body_text.custom_minimum_size = Vector2(0, 80 if landscape_pixel and host.event_choice_confirm_index >= 0 else 170)
	if confirming_memory:
		host._configure_choice_rows(host.mobile_adv_choice_buttons, host.mobile_adv_choice_rows, 0)
		if host.input_mode_manager.uses_focus_navigation():
			host.mobile_event_choice_preview.back_button.grab_focus()
		return
	for i in range(host.mobile_adv_choice_buttons.size()):
		var button = host.mobile_adv_choice_buttons[i]
		if i >= host.current_actions.size():
			button.visible = false
			continue
		var item = host._ensure_dict(host.current_actions[i])
		var action_label = str(item.get("label", "選択"))
		var is_cancel_action = str(item.get("cmd", "")) == "cancel_day_action"
		var is_selected = ["event", "memory_choice", "final_choice"].has(host.state.phase) and i == host.event_choice_confirm_index
		if landscape_pixel:
			if is_cancel_action:
				button.text = "◀ 戻る　%s" % action_label
			elif is_selected:
				button.text = "✓ 選択中　%s" % action_label
			else:
				button.text = action_label
		else:
			button.text = action_label
		button.icon = host._action_button_texture(item)
		var icon_max_width = int(item.get("icon_max_width", 0))
		button.remove_theme_constant_override("icon_max_width")
		if icon_max_width > 0:
			button.add_theme_constant_override("icon_max_width", icon_max_width)
		button.expand_icon = false
		button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if str(item.get("cmd", "")) == "memory" else CanvasItem.TEXTURE_FILTER_NEAREST
		button.disabled = bool(item.get("disabled", false))
		button.tooltip_text = str(item.get("tooltip", ""))
		button.visible = true
		host._style_button(button, "memory" if is_selected else str(item.get("tone", "event")))
		button.add_theme_font_size_override("font_size", 18)
	host._configure_choice_rows(host.mobile_adv_choice_buttons, host.mobile_adv_choice_rows, mini(host.current_actions.size(), host.mobile_adv_choice_buttons.size()))

func body_text(host) -> String:
	if host.state == null or host.director == null:
		return ""
	host._sync_story_paginator()
	if host._story_presentation_active():
		return host.story_renderer.current_text()
	match host.state.phase:
		"event":
			return host.director.narrative_text()
		"memory_choice":
			return host._memory_choice_detail_text()
		"final_choice":
			return host.state.last_message
		"ended":
			return "%s\n\n結末本文\n\n%s" % [host._ending_result_detail(), host.state.ending_text]
	return host.state.last_message
