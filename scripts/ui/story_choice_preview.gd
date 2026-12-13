extends RefCounted

# Desktop inspection is passive. Only the explicit mobile confirmation can
# authorize an action, even when the window changes orientation.
var host
var desktop_index := -1

func _init(scene) -> void:
	host = scene

func bind_layout() -> void:
	host.action_scroll.item_rect_changed.connect(_position_desktop)
	host.desktop_event_choice_preview.panel.minimum_size_changed.connect(_position_desktop, CONNECT_DEFERRED)

func card_at(index: int) -> Dictionary:
	if host.state == null or index < 0 or index >= host.current_actions.size():
		return {}
	var item = host.current_actions[index]
	if item.cmd == "memory" and item.arg == "touch":
		return host._memory_touch_card()
	if item.cmd == "event_choice":
		return item.get("event_card", {})
	return {}

func _mobile() -> bool:
	return host._is_portrait_mock_view() or host._use_landscape_pixel_story()

func input_changed(event: InputEvent) -> void:
	if not host.session_active or _mobile() or host._action_surface_kind() != "adv_choices":
		return
	if host.input_mode_manager.uses_focus_navigation():
		if desktop_index >= 0 and not host.action_buttons[desktop_index].has_focus():
			host.action_buttons[desktop_index].grab_focus()
		refresh_desktop()
	elif event is InputEventMouseMotion:
		# Mouse enter may precede the input-mode change or the pointer may
		# already be over the row when the first motion arrives.
		clear()
		for i in range(host.current_actions.size()):
			var button = host.action_buttons[i]
			if button.is_visible_in_tree() and button.get_global_rect().has_point(event.position):
				enter(i, false)
				break

func enter(index: int, from_focus: bool) -> void:
	if _mobile() or index >= host.current_actions.size():
		return
	if not from_focus and host.input_mode_manager.uses_focus_navigation():
		return
	var button = host.action_buttons[index]
	var focused = host.get_viewport().gui_get_focus_owner()
	var moving_focus = focused != null and focused != button and host.game_root.is_ancestor_of(focused)
	if not from_focus and moving_focus and not button.disabled and host._action_surface_kind() == "adv_choices":
		# Preserve the match between the displayed choice and Enter after
		# alternating between a mouse and directional navigation.
		button.grab_focus()
		return
	host._play_se("se_ui_hover", -7.0, 0.025)
	_show_desktop(index)

func leave(index: int, from_focus: bool) -> void:
	if index != desktop_index:
		return
	if not from_focus and host.input_mode_manager.uses_focus_navigation() and host.action_buttons[index].has_focus():
		return
	clear()

func clear() -> void:
	desktop_index = -1
	host.desktop_event_choice_preview.panel.hide()

func refresh_desktop() -> void:
	# Completing a page can reuse the focused reveal button without a new
	# focus_entered signal. Inspect its new command only after rendering.
	clear()
	if _mobile() or host._action_surface_kind() != "adv_choices":
		return
	if host.input_mode_manager.uses_focus_navigation():
		_show_desktop(host.action_buttons.find(host.get_viewport().gui_get_focus_owner()))

func _show_desktop(index: int) -> void:
	clear()
	if host._story_choice_target(index).is_empty():
		return
	var action = host.current_actions[index]
	if action.cmd == "event_choice" and not action.label.contains("\n"):
		# A single "進む" has no additional details to inspect.
		return
	desktop_index = index
	_render(host.desktop_event_choice_preview, index, false)
	_position_desktop()

func _position_desktop() -> void:
	if desktop_index < 0:
		return
	if _mobile() or not host.action_buttons[desktop_index].is_visible_in_tree():
		clear()
		return
	var panel = host.desktop_event_choice_preview.panel
	var width = host.get_viewport_rect().size.x
	var right = width - 12.0
	var bottom = host.action_panel_node.global_position.y - 8.0
	panel.custom_minimum_size.x = minf(660.0 if host.desktop_event_choice_preview.card_center.visible else 460.0, width - 24.0)
	panel.reset_size()
	panel.global_position = Vector2(right - panel.size.x, maxf(12.0, bottom - panel.size.y))

func refresh_mobile() -> void:
	var preview = host.mobile_event_choice_preview
	var index = host.event_choice_confirm_index
	if not _mobile() or host._story_choice_target(index).is_empty():
		preview.panel.hide()
		return
	_render(preview, index, true)

func _render(preview: Dictionary, index: int, mobile: bool) -> void:
	var text = _detail(host.current_actions[index])
	if not mobile and host.state.phase == "event":
		var parts = text.split("　")
		var lines = []
		for i in range(0, parts.size(), 2):
			lines.append("　".join(parts.slice(i, i + 2)))
		text = "\n".join(lines)
	preview.effect_label.text = "選択内容：" + text
	preview.panel.show()
	var card = card_at(index)
	preview.card_center.visible = not card.is_empty()
	if mobile:
		# At phone width the illustration is a thumbnail. Repeat the rules
		# beside it so the cost after battle can be read before confirming.
		var show_rules = host.story_screen_view.body_scrolls_with_page(host) and not card.is_empty()
		preview.card_detail.visible = show_rules
		preview.hint.visible = not show_rules
		if show_rules:
			var face = host.card_copy_presenter.card_face(card, host)
			preview.card_detail.text = ("%s　%s\n%s\n%s" % [
				host.card_copy_presenter.cost_label(card), host._card_type_label(card.get("type", "skill")),
				face.effect, face.aftermath
			]).strip_edges()
	if card.is_empty():
		return
	var visual = preview.visual
	host._render_card_visual(visual, card, false)
	var compact = not mobile or host._use_landscape_pixel_story()
	preview.card.custom_minimum_size = Vector2(210, 280) if compact else Vector2(260, 347)
	visual.cost.add_theme_font_size_override("font_size", 21 if compact else 25)
	visual.name.add_theme_font_size_override("font_size", 18 if compact else 22)
	visual.type.add_theme_font_size_override("font_size", 14 if compact else 17)
	visual.effect.add_theme_font_size_override("normal_font_size", 16 if compact else 19)
	visual.effect.scroll_active = true
	visual.effect.get_v_scroll_bar().value = 0.0
	host._style_button(preview.card, host._battle_card_tone(card))

func _detail(action: Dictionary) -> String:
	match action.cmd:
		"memory":
			var choice = host.director.memory_choice_spec(action.arg)
			var lines = [action.label, host._memory_effect_summary(choice)]
			if action.arg == "touch":
				var card_name = host._memory_touch_card_name()
				var options = host._ensure_dict(host.state.pending_memory_boss.get("victory_memory_choice", {}))
				var curses = int(host._ensure_dict(options.get("touch", {})).get("add_curse", 0))
				var rewards = []
				if card_name != "":
					rewards.append("記憶カード「%s」" % card_name)
				if curses > 0:
					rewards.append("呪い %d枚" % curses)
				if not rewards.is_empty():
					lines.append(" / ".join(rewards))
			return "\n".join(lines)
		"final":
			return "扉の先を見て、結末を受け入れます。" if action.arg == "see" else "扉を閉じ、夜明けを見ずに進みます。"
	return action.label
