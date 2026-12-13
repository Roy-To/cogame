extends RefCounted

const ResponsiveLayout = preload("res://scripts/ui/layout/responsive_layout.gd")
const PortraitBattleLayout = preload("res://scripts/ui/layout/portrait_battle_layout.gd")

static func apply_screen_layout(host) -> void:
	if host.main_shell == null or host.content_row == null:
		return
	# A transiently taller story action list can make a full-rect Container keep
	# stale offsets after its minimum size shrinks again. Re-apply the viewport
	# anchors before laying out the current screen so reveal completion cannot
	# leave the game surface outside the visible canvas.
	if host.game_root != null:
		host.game_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		host.call_deferred("_clamp_game_root_to_viewport")
	var kind = ResponsiveLayout.screen_layout_kind(host)
	var portrait = ResponsiveLayout.is_portrait_mock_view(host)
	var tall_battle = kind == "battle" and portrait
	var card_rewards = host.state != null and host.state.phase == "card_reward" and portrait
	host.app_title_label.visible = kind != "battle" and not portrait
	# The reward panel already asks for a choice. Preserve space for its
	# second row on short phone screens, including at 130% text size.
	host.header_blurb.visible = kind != "battle" and not card_rewards
	host.main_shell.size_flags_vertical = Control.SIZE_EXPAND_FILL if tall_battle or card_rewards or (portrait and kind == "story") else Control.SIZE_FILL
	var kind_changed = kind != host.last_screen_layout_kind
	host.last_screen_layout_kind = kind
	_place_action_panel_for_layout(host)
	_show_core_panels(host, kind)
	ResponsiveLayout.apply_responsive_layout(host)
	PortraitBattleLayout.configure_header(host, portrait, tall_battle)
	_apply_screen_panel_sizes(host, kind)
	if kind_changed and host.game_scroll != null:
		host.game_scroll.scroll_vertical = 0
		if ResponsiveLayout.actions_before_detail(host) and not ResponsiveLayout.is_portrait_mock_view(host) and not ResponsiveLayout.use_landscape_pixel_surface(host):
			# Follow-focus can first see the previous location of a reused
			# button. Align the new panel once its parent has laid it out.
			_align_first_choices(host, host.state.phase)

static func _align_first_choices(host, phase: String) -> void:
	await host.get_tree().process_frame
	if is_instance_valid(host) and host.state != null and host.state.phase == phase and host.action_panel_node.get_parent() == host.main_shell:
		host.game_scroll.scroll_vertical = 0

static func clamp_game_root_to_viewport(host) -> void:
	if host.game_root == null:
		return
	var viewport_size = host.get_viewport_rect().size
	if host.game_root.size.x <= viewport_size.x + 0.5 and host.game_root.size.y <= viewport_size.y + 0.5:
		return
	if host.game_root.get_combined_minimum_size().x > viewport_size.x + 0.5 or host.game_root.get_combined_minimum_size().y > viewport_size.y + 0.5:
		return
	host.game_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.game_root.position = Vector2.ZERO
	host.game_root.size = viewport_size

static func _place_action_panel_for_layout(host) -> void:
	if host.main_shell == null or host.action_panel_node == null or host.content_row == null:
		return
	# ResponsiveLayout orders each mobile surface itself, including its action panel.
	if ResponsiveLayout.pin_actions(host) or ResponsiveLayout.use_landscape_pixel_surface(host) or ResponsiveLayout.is_portrait_mock_view(host):
		return
	if host.action_panel_node.get_parent() != host.main_shell:
		host.action_panel_node.reparent(host.main_shell, false)
	var phase = host.state.phase if host.state != null else ""
	var bottom_actions = phase == "night_map" or phase == "rest"
	var target_index = 0 if ResponsiveLayout.actions_before_detail(host) else 1
	if bottom_actions:
		target_index = host.main_shell.get_child_count() - 1
		if host.footer_label != null and host.footer_label.get_parent() == host.main_shell:
			# The footer shifts left when moving a panel that precedes it.
			target_index = host.footer_label.get_index()
			if host.action_panel_node.get_index() < target_index:
				target_index -= 1
	if host.action_panel_node.get_index() != target_index:
		host.main_shell.move_child(host.action_panel_node, target_index)

static func _show_core_panels(host, kind: String) -> void:
	var landscape_pixel_surface = ResponsiveLayout.use_landscape_pixel_surface(host)
	if host.header_panel_node != null:
		host.header_panel_node.visible = not landscape_pixel_surface
	if host.footer_label != null:
		host.footer_label.visible = not landscape_pixel_surface and not ResponsiveLayout.is_portrait_mock_view(host)
	if landscape_pixel_surface:
		if host.content_row != null:
			host.content_row.visible = false
		for column in [host.left_col, host.center_col, host.right_col]:
			if column != null:
				column.visible = false
		for panel in [host.player_panel_node, host.route_panel_node, host.memory_panel_node, host.scene_panel_node, host.action_panel_node, host.battle_panel_node, host.log_panel_node]:
			if panel != null:
				panel.visible = false
		if host.action_panel_node != null:
			host.action_panel_node.visible = ResponsiveLayout.use_landscape_pixel_action_surface(host)
		if host.mobile_adv_panel != null:
			host.mobile_adv_panel.visible = ResponsiveLayout.use_landscape_pixel_story(host)
		if host.mobile_battle_panel != null:
			host.mobile_battle_panel.visible = ResponsiveLayout.use_landscape_pixel_battle(host)
		if host.mobile_day_panel != null:
			host.mobile_day_panel.visible = ResponsiveLayout.use_landscape_pixel_day(host)
		if host.mobile_night_panel != null:
			host.mobile_night_panel.visible = ResponsiveLayout.use_landscape_pixel_night_map(host)
		return
	# Portrait panels stay under main_shell when the window rotates back.
	for panel in [host.mobile_day_panel, host.mobile_adv_panel, host.mobile_night_panel, host.mobile_battle_panel]:
		if panel != null:
			panel.visible = false
	if ResponsiveLayout.is_portrait_mock_view(host):
		_show_mobile_core_panels(host, kind)
		return
	if host.left_col != null:
		host.left_col.visible = ["day", "night", "reward"].has(kind)
	if host.center_col != null:
		host.center_col.visible = true
	if host.right_col != null:
		host.right_col.visible = ["day", "night", "battle", "story"].has(kind)
	# Hiding and showing the hand on every refresh would discard keyboard
	# focus, including while changing the selected enemy with Q/E.
	for panel in [host.player_panel_node, host.route_panel_node, host.memory_panel_node, host.battle_panel_node, host.log_panel_node]:
		if panel != null:
			panel.visible = false
	if host.action_panel_node != null:
		host.action_panel_node.visible = true
	if host.scene_panel_node != null:
		host.scene_panel_node.visible = true
	match kind:
		"day":
			if host.memory_panel_node != null:
				host.memory_panel_node.visible = true
			if host.battle_panel_node != null:
				host.battle_panel_node.visible = true
			if host.log_panel_node != null:
				host.log_panel_node.visible = true
		"night":
			if host.route_panel_node != null:
				host.route_panel_node.visible = true
			if host.memory_panel_node != null:
				host.memory_panel_node.visible = true
			if host.battle_panel_node != null:
				host.battle_panel_node.visible = true
			if host.log_panel_node != null:
				host.log_panel_node.visible = true
		"battle":
			if host.battle_panel_node != null:
				host.battle_panel_node.visible = true
			if host.log_panel_node != null:
				host.log_panel_node.visible = true
		"reward":
			if host.memory_panel_node != null:
				host.memory_panel_node.visible = true
			if host.battle_panel_node != null:
				host.battle_panel_node.visible = true
		"story":
			if host.log_panel_node != null:
				host.log_panel_node.visible = true

static func _show_mobile_core_panels(host, kind: String) -> void:
	for column in [host.left_col, host.center_col, host.right_col]:
		if column != null:
			column.visible = false
	if host.content_row != null:
		host.content_row.visible = false
	for panel in [host.player_panel_node, host.route_panel_node, host.memory_panel_node, host.scene_panel_node, host.action_panel_node, host.battle_panel_node, host.log_panel_node]:
		if panel != null:
			panel.visible = false
	var phase = host.state.phase if host.state != null else ""
	if host.action_panel_node != null:
		host.action_panel_node.visible = true
	match kind:
		"night":
			if phase == "night_map":
				if host.action_panel_node != null:
					host.action_panel_node.visible = false
				if host.mobile_night_panel != null:
					host.mobile_night_panel.visible = true
			else:
				if host.action_panel_node != null:
					host.action_panel_node.visible = true
		"battle":
			if host.action_panel_node != null:
				host.action_panel_node.visible = false
			if host.mobile_battle_panel != null:
				host.mobile_battle_panel.visible = true
		"reward":
			pass
		"story":
			if host.action_panel_node != null:
				host.action_panel_node.visible = false
			if host.mobile_adv_panel != null:
				host.mobile_adv_panel.visible = true
		"day":
			if ["shop", "card_delete", "card_upgrade"].has(phase):
				return
			# Show the same five actions below the picture with their full
			# descriptions, so a phone player does not have to hover.
			host.action_panel_node.visible = phase == "day" and host._is_portrait_mock_view()
			if host.mobile_day_panel != null:
				host.mobile_day_panel.visible = true

static func _apply_screen_panel_sizes(host, kind: String) -> void:
	var bounds = ResponsiveLayout.available_size(host)
	var compact = ResponsiveLayout.is_compact(bounds)
	var portrait_mock = ResponsiveLayout.is_portrait(bounds)
	var surface = host._action_surface_kind()
	if ResponsiveLayout.use_landscape_pixel_surface(host):
		var landscape_panel = ResponsiveLayout.landscape_pixel_panel(host)
		if landscape_panel != null:
			landscape_panel.custom_minimum_size = Vector2(0, maxf(560.0, host.get_viewport_rect().size.y - 16.0))
		return
	if portrait_mock:
		_apply_mobile_panel_sizes(host, kind, surface)
		return
	if host.center_col != null:
		host.center_col.custom_minimum_size = Vector2(520 if kind == "battle" else 0, host.center_col.custom_minimum_size.y)
		# Day actions occupy their own row. The remaining center column
		# contains only the description, without the second panel's minimum.
		if surface == "day_hub":
			host.center_col.custom_minimum_size.y = 0
	if host.right_col != null and kind == "battle":
		host.right_col.custom_minimum_size = Vector2(280 if compact else 320, host.right_col.custom_minimum_size.y)
	if host.action_panel_node != null:
		match surface:
			"day_hub":
				host.action_panel_node.custom_minimum_size = Vector2(0, 230 if compact else 250)
			"shop_shelf":
				host.action_panel_node.custom_minimum_size = Vector2(0, 340 if not compact else 280)
			"reward_cards":
				host.action_panel_node.custom_minimum_size = Vector2(0, 280 if compact else 320)
			"adv_choices":
				host.action_panel_node.custom_minimum_size = Vector2(0, 120)
			"night_map":
				host.action_panel_node.custom_minimum_size = Vector2(0, 150)
			"option_list":
				host.action_panel_node.custom_minimum_size = Vector2(0, 330 if compact else 360)
			"battle_hand":
				host.action_panel_node.custom_minimum_size = Vector2.ZERO
			_:
				host.action_panel_node.custom_minimum_size = Vector2(0, 220)
	if host.scene_panel_node != null:
		host.scene_panel_node.custom_minimum_size = Vector2(0, 430 if portrait_mock and kind == "battle" else 400 if kind == "battle" and not compact else 360 if kind == "story" else 300 if kind == "reward" else 310 if kind == "battle" else 220)
		if surface == "day_hub" and compact:
			host.scene_panel_node.custom_minimum_size.y = 180
	if host.battle_panel_node != null:
		host.battle_panel_node.custom_minimum_size = Vector2(0, 240 if kind == "battle" else 220)
	if host.log_panel_node != null:
		host.log_panel_node.custom_minimum_size = Vector2(0, 180 if kind == "battle" else 220)
	if host.memory_panel_node != null:
		host.memory_panel_node.custom_minimum_size = Vector2(0, 220)
	if host.route_panel_node != null:
		host.route_panel_node.custom_minimum_size = Vector2(0, 320 if kind == "night" and not compact else 240 if kind == "night" else 180)
	if host.protagonist_image_rect != null:
		match kind:
			"story":
				host.protagonist_image_rect.custom_minimum_size = Vector2(0, 220 if compact else 300)
			"day":
				host.protagonist_image_rect.custom_minimum_size = Vector2(0, 120 if compact else 160)
			_:
				host.protagonist_image_rect.custom_minimum_size = Vector2(0, 120 if compact else 180)
	if kind == "battle":
		ResponsiveLayout.size_desktop_hand(host)
		for button in host.action_buttons:
			button.custom_minimum_size = Vector2(152, 210)

static func _apply_mobile_panel_sizes(host, kind: String, surface: String) -> void:
	if host.mobile_day_panel != null:
		host.mobile_day_panel.custom_minimum_size = Vector2(0, 790)
	if host.mobile_adv_panel != null:
		var preview_card = host.story_preview.card_at(host.event_choice_confirm_index)
		var preview_height = 850 if not preview_card.is_empty() else 500 if host.event_choice_confirm_index >= 0 and host.state != null and ["event", "memory_choice", "final_choice"].has(host.state.phase) else 390
		host.mobile_adv_panel.custom_minimum_size = Vector2(0, preview_height)
	if host.mobile_battle_panel != null:
		host.mobile_battle_panel.custom_minimum_size = Vector2(0, 940)
	if host.scene_panel_node != null:
		match kind:
			"battle":
				host.scene_panel_node.custom_minimum_size = Vector2(0, 680)
			"story":
				host.scene_panel_node.custom_minimum_size = Vector2(0, 760)
			_:
				host.scene_panel_node.custom_minimum_size = Vector2(0, 620)
	if host.route_panel_node != null:
		host.route_panel_node.custom_minimum_size = Vector2(0, 760)
	if host.action_panel_node != null:
		match surface:
			"day_hub":
				host.action_panel_node.custom_minimum_size = Vector2(0, 430)
			"battle_hand":
				host.action_panel_node.custom_minimum_size = Vector2(0, 300)
			"shop_shelf", "reward_cards":
				host.action_panel_node.custom_minimum_size = Vector2.ZERO if host.state.phase == "card_reward" else Vector2(0, 900)
			"option_list":
				host.action_panel_node.custom_minimum_size = Vector2(0, 460)
			"adv_choices":
				host.action_panel_node.custom_minimum_size = Vector2(0, 180)
			"night_map":
				host.action_panel_node.custom_minimum_size = Vector2(0, 240)
			_:
				host.action_panel_node.custom_minimum_size = Vector2(0, 300)
	if host.scene_body_text != null:
		host.scene_body_text.custom_minimum_size = Vector2(0, 360 if kind == "story" else 160)
	if host.action_scroll != null:
		match surface:
			"day_hub":
				host.action_scroll.custom_minimum_size = Vector2(0, 320)
			"battle_hand":
				host.action_scroll.custom_minimum_size = Vector2(0, 210)
			"shop_shelf", "reward_cards":
				host.action_scroll.custom_minimum_size = Vector2.ZERO if host.state.phase == "card_reward" else Vector2(0, 760)
			"option_list":
				host.action_scroll.custom_minimum_size = Vector2(0, 350)
			"adv_choices":
				host.action_scroll.custom_minimum_size = Vector2(0, 96)
			"night_map":
				host.action_scroll.custom_minimum_size = Vector2(0, 130)
			_:
				host.action_scroll.custom_minimum_size = Vector2(0, 220)
	if host.protagonist_image_rect != null:
		host.protagonist_image_rect.custom_minimum_size = Vector2(0, 220)
	for slot_button in host.battle_enemy_slots:
		slot_button.custom_minimum_size = Vector2(260, 118)
	if host.battle_stage_enemy_row != null:
		host.battle_stage_enemy_row.add_theme_constant_override("separation", 12)
