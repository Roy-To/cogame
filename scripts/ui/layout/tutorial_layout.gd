extends RefCounted

const MIN_TOUCH_HEIGHT = 44.0

static func place_guide(host, area: VBoxContainer) -> void:
	var bounds = host.tutorial_overlay.size
	if not host.tutorial_overlay.is_visible_in_tree() or bounds.x <= 0 or bounds.y <= 0:
		return
	var ring = host.tutorial_focus_ring
	var above = host.tutorial_active_hint_id in ["night_map", "battle_basic"]
	if ring.is_visible_in_tree():
		above = ring.get_rect().get_center().y > bounds.y * 0.5
	# Portrait stretches the 1280-wide canvas down to a narrow phone screen.
	# Keep the configured text scale and preserve a usable button height.
	var pixels = float(host.get_window().size.y) / bounds.y
	var zoom = clampf(bounds.y / bounds.x, 1.0, 2.2)
	if pixels > 0.0:
		host.tutorial_guide_button.custom_minimum_size.y = maxf(64.0, ceilf(MIN_TOUCH_HEIGHT / (pixels * zoom)))
	area.scale = Vector2.ONE * zoom
	area.set_anchor(SIDE_RIGHT, area.anchor_left + 0.80 / zoom, true)
	area.set_anchor(SIDE_BOTTOM, area.anchor_top + 0.88 / zoom, true)
	area.alignment = BoxContainer.ALIGNMENT_BEGIN if above else BoxContainer.ALIGNMENT_END

static func targets(host, hint: String) -> Array:
	match hint:
		"day_intro":
			if host._use_landscape_pixel_day():
				return [host.landscape_day_hud.get("panel")]
			return [host.header_resource_flow, host.distortion_badge.get("panel")]
		"night_map":
			var buttons = host.mobile_night_buttons if host.mobile_night_panel.is_visible_in_tree() else host.action_buttons
			for button in buttons:
				if button.is_visible_in_tree() and not button.disabled:
					return [button]
		"battle_basic":
			if host.mobile_battle_panel.is_visible_in_tree():
				return [host.mobile_battle_energy_label] + host.mobile_battle_card_buttons
			return [host.battle_hand_dock]
		"battle_formation":
			if host.mobile_battle_panel.is_visible_in_tree():
				return host.mobile_battle_enemy_buttons
			return [host.battle_stage_enemy_row]
	return []

static func highlight(host, controls: Array) -> void:
	var bounds = Rect2()
	for target in controls:
		if target == null or not target.is_visible_in_tree():
			continue
		var rect = target.get_global_rect()
		if rect.has_area():
			bounds = bounds.merge(rect) if bounds.has_area() else rect
	var ring = host.tutorial_focus_ring
	var overlay = host.tutorial_overlay
	if not bounds.has_area():
		ring.hide()
		return
	bounds = bounds.grow(10.0).intersection(overlay.get_global_rect().grow(-2.0))
	ring.position = bounds.position - overlay.global_position
	ring.size = bounds.size
	ring.visible = bounds.has_area()
