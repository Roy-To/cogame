extends RefCounted

static func apply_responsive_layout(host) -> void:
	if host.game_margin == null:
		return
	var bounds = available_size(host)
	var compact = is_compact(bounds)
	var portrait_mock = is_portrait(bounds)
	var tight = bounds.x < 1280.0 or bounds.y < 820.0
	var landscape_pixel_surface = use_landscape_pixel_surface(host)
	var desktop = not portrait_mock and not landscape_pixel_surface
	var desktop_battle = desktop and screen_layout_kind(host) == "battle"
	var desktop_story = desktop and screen_layout_kind(host) == "story"
	var choices_first = desktop and actions_before_detail(host)
	var portrait_options = portrait_mock and host._uses_option_list()
	if host.main_shell != null:
		host.main_shell.add_theme_constant_override("separation", 0 if landscape_pixel_surface else 16)
	if host.game_scroll != null:
		var fixed_surface = landscape_pixel_surface and not (use_landscape_pixel_story(host) and small_landscape(host))
		host.game_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if fixed_surface else ScrollContainer.SCROLL_MODE_AUTO
		host.game_scroll.follow_focus = desktop or portrait_options
	if host.action_scroll != null:
		host.action_scroll.follow_focus = desktop
		# Let wrapped event labels and reward cards determine the row height.
		# A bonus row scrolls with the whole reward screen.
		host.action_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if desktop_story or choices_first or portrait_options else ScrollContainer.SCROLL_MODE_AUTO
		var portrait_reward = portrait_options or (portrait_mock and host.state != null and host.state.phase == "card_reward")
		_set_action_layout(host, desktop_battle, desktop_story, choices_first, portrait_reward)
	if landscape_pixel_surface:
		for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
			host.game_margin.add_theme_constant_override(side, 8)
		var landscape_panel = landscape_pixel_panel(host)
		if landscape_panel != null:
			landscape_panel.custom_minimum_size = Vector2(0, maxf(560.0, host.get_viewport_rect().size.y - 16.0))
		_order_columns_for_layout(host, false)
		return
	var margin = 14 if tight else 18 if compact else 24
	var separation = 10 if tight else 12 if compact else 16
	for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		host.game_margin.add_theme_constant_override(side, margin)
	if host.header_top_row != null:
		host.header_top_row.vertical = portrait_mock
		host.header_top_row.add_theme_constant_override("separation", separation)
	if host.content_row != null:
		host.content_row.visible = not portrait_mock
		host.content_row.add_theme_constant_override("separation", separation)
	if host.left_col != null:
		var left_height = 210 + 160 + 170 + separation * 2 if compact else 250 + 220 + 190 + separation * 2
		host.left_col.custom_minimum_size = Vector2(0 if portrait_mock else 240 if tight else 260 if compact else 300, left_height)
		host.left_col.add_theme_constant_override("separation", separation)
	if host.center_col != null:
		var center_height = 155 + 220 + separation if compact else 280 + 260 + separation
		host.center_col.custom_minimum_size = Vector2(0, 320 if portrait_mock else center_height)
		host.center_col.add_theme_constant_override("separation", separation)
	if host.right_col != null:
		var right_height = 155 + 220 + separation if compact else 260 + 280 + separation
		host.right_col.custom_minimum_size = Vector2(0 if portrait_mock else 280 if tight else 300 if compact else 340, right_height)
		host.right_col.add_theme_constant_override("separation", separation)
	if host.action_grid != null:
		host.action_grid.columns = 3 if portrait_mock else 2 if compact else 3
		host.action_grid.add_theme_constant_override("h_separation", 8 if compact else 10)
		host.action_grid.add_theme_constant_override("v_separation", 8 if compact else 10)
	if host.action_scroll != null:
		host.action_scroll.custom_minimum_size = Vector2(0, 120 if compact else 220)
	for button in host.action_buttons:
		button.custom_minimum_size = Vector2(0, 92 if compact else 110)
		button.add_theme_font_size_override("font_size", 16 if portrait_mock else 13 if compact else 14)
	if host.player_panel_node != null:
		host.player_panel_node.custom_minimum_size = Vector2(0, 210 if compact else 250)
	if host.route_panel_node != null:
		host.route_panel_node.custom_minimum_size = Vector2(0, 160 if compact else 220)
	if host.memory_panel_node != null:
		host.memory_panel_node.custom_minimum_size = Vector2(0, 170 if compact else 190)
	if host.scene_panel_node != null:
		host.scene_panel_node.custom_minimum_size = Vector2(0, 155 if compact else 280)
	if host.action_panel_node != null:
		host.action_panel_node.custom_minimum_size = Vector2(0, 220 if compact else 260)
	if host.battle_panel_node != null:
		host.battle_panel_node.custom_minimum_size = Vector2(0, 155 if compact else 260)
	if host.log_panel_node != null:
		host.log_panel_node.custom_minimum_size = Vector2(0, 220 if compact else 280)
	if host.scene_body_text != null:
		host.scene_body_text.custom_minimum_size = Vector2(0, 72 if compact else 220)
	for slot_button in host.battle_enemy_slots:
		slot_button.custom_minimum_size = Vector2(138 if portrait_mock else 104 if compact else 126, 92 if portrait_mock else 92 if compact else 112)
	if host.protagonist_image_rect != null:
		host.protagonist_image_rect.custom_minimum_size = Vector2(0, 120 if compact else 180)
	if host.battle_enemy_image_rect != null:
		host.battle_enemy_image_rect.custom_minimum_size = Vector2(0, 110 if compact else 150)
	if host.battle_text != null:
		host.battle_text.custom_minimum_size = Vector2(0, 72 if compact else 130)
	if host.log_text != null:
		host.log_text.custom_minimum_size = Vector2(0, 112 if compact else 220)
	if host.relics_text != null:
		host.relics_text.custom_minimum_size = Vector2(0, 48 if compact else 68)
	if host.flags_text != null:
		host.flags_text.custom_minimum_size = Vector2(0, 48 if compact else 68)
	if host.pending_text != null:
		host.pending_text.custom_minimum_size = Vector2(0, 42 if compact else 56)
	if host.app_title_label != null:
		host.app_title_label.add_theme_font_size_override("font_size", 30 if portrait_mock else 26 if compact else 32)
	if host.app_subtitle_label != null:
		host.app_subtitle_label.visible = not compact and (host.state == null or host.state.phase != "battle")
	if host.header_blurb != null:
		host.header_blurb.add_theme_font_size_override("font_size", 18 if portrait_mock else 15 if compact else 18)
	if host.header_relic_detail_label != null:
		host.header_relic_detail_label.add_theme_font_size_override("font_size", 15 if portrait_mock else 13)
	if host.action_header_label != null:
		host.action_header_label.add_theme_font_size_override("font_size", 24 if portrait_mock else 20)
	if host.action_hint_label != null:
		host.action_hint_label.add_theme_font_size_override("font_size", 16 if portrait_mock else 13)
	if host.scene_title_label != null:
		host.scene_title_label.add_theme_font_size_override("font_size", 23 if compact else 28)
	if host.battle_title_label != null:
		host.battle_title_label.add_theme_font_size_override("font_size", 20 if compact else 22)
	if desktop_story or choices_first:
		size_desktop_choices(host)
	_order_columns_for_layout(host, portrait_mock)

static func _set_action_layout(host, battle: bool, story: bool, choices_first: bool, portrait_reward: bool) -> void:
	var pinned = battle or story
	var compact = pinned or choices_first or portrait_reward
	# The phase badge already names the reward. Keep both rows of cards in view.
	var heading = not pinned and not portrait_reward
	var sizing = Control.SIZE_SHRINK_END if pinned else Control.SIZE_EXPAND_FILL
	if (host.battle_hand_control_row.vertical == battle
			and host.action_header_label.visible == heading
			and host.scene_panel_heading.visible == (not compact)
			and host.action_scroll.size_flags_vertical == sizing):
		return
	host.battle_hand_dock.vertical = not battle
	host.battle_hand_control_row.vertical = battle
	host.action_header_label.visible = heading
	host.action_panel_node.size_flags_vertical = sizing
	# Keep one full row visible when a changing target hint releases space.
	# Expanding during that layout pass would clamp the scroll offset too soon.
	host.action_scroll.size_flags_vertical = sizing
	host.header_controls.vertical = not battle
	host.header_controls.size_flags_stretch_ratio = 1.04 if battle else 1.0
	host.phase_badge.panel.visible = not battle
	host.scene_panel_heading.visible = not compact
	host.battle_panel_heading.visible = not battle
	host.battle_stage_title_label.visible = not battle
	host.game_scroll.get_parent().add_theme_constant_override("separation", 8 if compact else 16)
	host.header_top_row.get_parent().add_theme_constant_override("separation", 6 if compact else 12)
	for panel in [host.header_panel_node, host.scene_panel_node, host.action_panel_node]:
		var style = panel.get_theme_stylebox("panel")
		style.content_margin_top = 6 if compact else 16
		style.content_margin_bottom = 6 if compact else 16

static func size_desktop_hand(host) -> void:
	# One complete row. A sixth card starts a second scrollable row.
	host.action_grid.columns = 5
	host.action_scroll.custom_minimum_size = Vector2(0, 210)

static func size_desktop_choices(host) -> void:
	host.action_scroll.custom_minimum_size = Vector2.ZERO
	match host.state.phase:
		"day":
			host.action_grid.columns = 5
		"event", "memory_choice", "final_choice", "ended":
			host.action_grid.columns = clampi(host.current_actions.size(), 1, 2)
		"card_reward", "relic_reward":
			host.action_grid.columns = 1

static func pin_actions(host) -> bool:
	return screen_layout_kind(host) in ["battle", "story"]

static func actions_before_detail(host) -> bool:
	return host.state != null and host.state.phase in ["day", "card_reward", "relic_reward"]

static func _order_columns_for_layout(host, portrait_mock: bool) -> void:
	if host.main_shell == null or host.content_row == null:
		return
	if use_landscape_pixel_surface(host):
		var landscape_panel = landscape_pixel_panel(host)
		if landscape_panel != null and landscape_panel.get_parent() != host.main_shell:
			landscape_panel.reparent(host.main_shell, false)
		_move_main_shell_child(host, landscape_panel, 0)
		return
	if portrait_mock:
		_apply_mobile_panel_order(host, screen_layout_kind(host))
	else:
		_restore_desktop_panel_parents(host)
		if host.content_row.get_parent() != host.main_shell:
			host.content_row.reparent(host.main_shell, false)
		var content_index = 1 if actions_before_detail(host) else 0
		_move_main_shell_child(host, host.content_row, content_index)
		for column in [host.left_col, host.center_col, host.right_col]:
			if column != null and column.get_parent() != host.content_row:
				column.reparent(host.content_row, false)
		if host.left_col != null and host.left_col.get_index() != 0:
			host.content_row.move_child(host.left_col, 0)
		if host.center_col != null and host.center_col.get_index() != 1:
			host.content_row.move_child(host.center_col, 1)
		if host.right_col != null and host.right_col.get_index() != 2:
			host.content_row.move_child(host.right_col, 2)

static func _apply_mobile_panel_order(host, kind: String) -> void:
	if host.main_shell == null:
		return
	var ordered_panels = _mobile_ordered_panels(host, kind)
	for panel in ordered_panels:
		if panel != null and panel.get_parent() != host.main_shell:
			panel.reparent(host.main_shell, false)
	for i in range(ordered_panels.size()):
		_move_main_shell_child(host, ordered_panels[i], i)
	if host.footer_label != null and host.footer_label.get_parent() == host.main_shell:
		host.main_shell.move_child(host.footer_label, host.main_shell.get_child_count() - 1)

static func _mobile_ordered_panels(host, kind: String) -> Array:
	var phase = host.state.phase if host.state != null else ""
	match kind:
		"night":
			if phase == "night_map":
				return [host.mobile_night_panel]
			return [host.action_panel_node]
		"battle":
			return [host.mobile_battle_panel]
		"reward":
			return [host.action_panel_node]
		"story":
			return [host.mobile_adv_panel]
		"day":
			if ["shop", "card_delete", "card_upgrade"].has(phase):
				return [host.action_panel_node]
			return [host.mobile_day_panel, host.action_panel_node] if is_portrait_mock_view(host) else [host.mobile_day_panel]
	return [host.scene_panel_node, host.action_panel_node]

static func _restore_desktop_panel_parents(host) -> void:
	_reparent_panel(host.player_panel_node, host.left_col)
	_reparent_panel(host.route_panel_node, host.left_col)
	_reparent_panel(host.memory_panel_node, host.left_col)
	_reparent_panel(host.scene_panel_node, host.center_col)
	_reparent_panel(host.battle_panel_node, host.right_col)
	_reparent_panel(host.log_panel_node, host.right_col)
	var action_parent = host.game_scroll.get_parent() if pin_actions(host) else host.main_shell
	_reparent_panel(host.action_panel_node, action_parent)

static func _reparent_panel(panel: Node, parent: Node) -> void:
	if panel == null or parent == null:
		return
	if panel.get_parent() != parent:
		panel.reparent(parent, false)

static func _move_main_shell_child(host, node: Node, desired_index: int) -> void:
	if node == null or node.get_parent() != host.main_shell:
		return
	var max_index = maxi(0, host.main_shell.get_child_count() - 1)
	var target = clampi(desired_index, 0, max_index)
	if node.get_index() != target:
		host.main_shell.move_child(node, target)

static func is_portrait_mock_view(host) -> bool:
	return is_portrait(available_size(host))

static func available_size(host) -> Vector2:
	var viewport_size = host.get_viewport_rect().size
	var window_size = DisplayServer.window_get_size()
	return Vector2(minf(viewport_size.x, window_size.x), minf(viewport_size.y, window_size.y))

# The 1280×720 canvas shrinks uniformly on a phone held sideways.
# Use the visible window, not the expanded logical canvas, for tap targets.
static func small_landscape(host) -> bool:
	var size = host.get_window().size
	return size.x > size.y and (size.x < 1100 or size.y < 560)

static func is_compact(bounds: Vector2) -> bool:
	return bounds.x < 1500.0 or bounds.y < 950.0

static func is_portrait(bounds: Vector2) -> bool:
	return bounds.x <= 900.0 and bounds.y >= bounds.x

static func use_landscape_pixel_battle(host) -> bool:
	return host._pixel_art_prototype_enabled() and host.state != null and host.state.phase == "battle" and not is_portrait_mock_view(host)

static func use_landscape_pixel_day(host) -> bool:
	return host.state != null and host.state.phase == "day" and _illustrated_landscape(host)

static func use_landscape_pixel_night_map(host) -> bool:
	return host._pixel_art_prototype_enabled() and host.state != null and host.state.phase == "night_map" and not is_portrait_mock_view(host)

static func use_landscape_pixel_story(host) -> bool:
	if host.state == null or host.state.phase not in ["event", "memory_choice", "final_choice", "ended"]:
		return false
	# Keep a pending choice on the same controls until the player dismisses
	# it. Swapping the back button for a desktop action would redirect Enter.
	return _illustrated_landscape(host) or (host.event_choice_confirm_index >= 0 and not is_portrait_mock_view(host))

# Phones reuse the full-width panels and the same confirmation controls
# after rotation. Large non-pixel windows keep the desktop columns.
static func _illustrated_landscape(host) -> bool:
	return small_landscape(host) or (host._pixel_art_prototype_enabled() and not is_portrait_mock_view(host))

static func use_landscape_pixel_action_surface(host) -> bool:
	return host._pixel_art_prototype_enabled() and host.state != null and ["card_reward", "relic_reward", "shop", "card_delete", "card_upgrade", "rest"].has(host.state.phase) and not is_portrait_mock_view(host)

static func use_landscape_pixel_surface(host) -> bool:
	return use_landscape_pixel_battle(host) or use_landscape_pixel_day(host) or use_landscape_pixel_night_map(host) or use_landscape_pixel_story(host) or use_landscape_pixel_action_surface(host)

static func landscape_pixel_panel(host) -> Control:
	if use_landscape_pixel_day(host):
		return host.mobile_day_panel
	if use_landscape_pixel_night_map(host):
		return host.mobile_night_panel
	if use_landscape_pixel_story(host):
		return host.mobile_adv_panel
	if use_landscape_pixel_action_surface(host):
		return host.action_panel_node
	if use_landscape_pixel_battle(host):
		return host.mobile_battle_panel
	return null

static func screen_layout_kind(host) -> String:
	if host.state == null:
		return "day"
	match host.state.phase:
		"day", "shop", "card_delete", "card_upgrade":
			return "day"
		"night_map", "rest":
			return "night"
		"battle":
			return "battle"
		"card_reward", "relic_reward":
			return "reward"
		"event", "memory_choice", "final_choice", "ended":
			return "story"
	return "story"
