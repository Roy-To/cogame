extends RefCounted

const GAP = 12.0
const ENEMY_SIZE = Vector2(220, 230)
const CARD_SIZE = Vector2(280, 374)

static func configure_header(host, portrait: bool, active: bool) -> void:
	var pixels = maxf(0.01, float(host.get_window().size.x) / host.get_viewport_rect().size.x)
	var points = clampf(9.5 / pixels, 15.0, 31.0)
	if host.state != null:
		host.header_resource_values.backflow.value.text = host._backflow_header_text(portrait)
	var flow = host.header_resource_flow
	if portrait or flow.has_meta("portrait_metrics"):
		flow.set_meta("portrait_metrics", true if portrait else null)
		var size = points if active else clampf(12.0 / pixels, 14.0, 48.0)
		for key in ["hp", "mp", "energy", "backflow"]:
			var metric = host.header_resource_values[key]
			_font(host, metric.label, size * 0.9 if portrait else 12)
			_font(host, metric.value, size if portrait else 14)
		_layout_backflow_alert(host, portrait, pixels)
		# Cap the controls at their 320px phone size on minimized windows.
		_layout_controls(host, portrait, active, maxf(pixels, 0.25), points)
		_font(host, host.header_blurb, 12 / maxf(pixels, 0.25) if portrait else 18)
		if host.save_retry_button != null:
			var retry = host.save_retry_button
			_font(host, retry, 14 / maxf(pixels, 0.25) if portrait else 12)
			retry.custom_minimum_size = Vector2(0, ceilf(48 / maxf(pixels, 0.25)) if portrait else 48)
			retry.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 12)

static func _layout_controls(host, portrait: bool, active: bool, pixels: float, battle_size: float) -> void:
	var controls = host.header_controls
	controls.vertical = not active and not host.battle_hand_control_row.vertical
	host.phase_badge.panel.visible = controls.vertical
	host.header_relic_section.visible = not portrait or active or (host.state != null and not host.state.relics.is_empty())
	host.header_resource_values.block.panel.visible = not active and host.state != null and host.state.phase == "battle"
	var badge_size = battle_size if active else 11.0 / pixels
	_font(host, host.loop_badge.label, badge_size if portrait else 12)
	_font(host, host.phase_badge.label, 11.0 / pixels if portrait else 12)
	# The hidden deck button leaves space for the battle counters on this row.
	var points = battle_size if active else 13.0 / pixels
	var minimum = Vector2.ONE * ceilf(44.0 / pixels) if portrait else Vector2.ZERO
	for button in [host.deck_button, host.title_button, host.header_config_button]:
		_font(host, button, points if portrait else 12)
		button.custom_minimum_size = minimum
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL if portrait and not active else Control.SIZE_FILL
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER if portrait else HORIZONTAL_ALIGNMENT_LEFT

static func _layout_backflow_alert(host, portrait: bool, pixels: float) -> void:
	# Relayout visible alerts on rotation without replaying their effects.
	var panel = host.backflow_alert_panel
	panel.anchor_left = 0.04 if portrait else 0.08
	panel.anchor_right = 1.0 - panel.anchor_left
	panel.anchor_top = 0.01 if portrait else 0.18
	panel.anchor_bottom = panel.anchor_top
	panel.offset_bottom = ceilf(56.0 / pixels) if portrait else 118.0
	_font(host, host.backflow_alert_label, clampf(14.0 / pixels, 20.0, 56.0) if portrait else 24)

static func layout(host, cards: Array) -> void:
	var area = host.mobile_battle_panel.size
	var pixels = maxf(0.01, float(host.get_window().size.x) / host.get_viewport_rect().size.x)
	var dock_top = _player_area(host, area, pixels)
	var hint = host.mobile_battle_drag_hint
	var inspecting = host.mobile_battle_selected_card_index >= 0
	hint.text = "タップで拡大　｜　敵／自分欄へドラッグ"
	if inspecting and host.mobile_battle_selected_card_index < host.state.battle.hand.size():
		var index = host.mobile_battle_selected_card_index
		var target = "自分欄" if host.state.battle.hand[index].get("target") == "actor" else "敵"
		var action = "使用不可" if host.mobile_battle_card_buttons[index].disabled else target + "へドラッグ"
		hint.text = action + "　｜　外側タップで戻る"
	_battle_font(host, hint, clampf(12.0 / pixels, 21.0, 38.0))
	var hint_height = maxf(40.0, hint.get_minimum_size().y)
	var available = dock_top - hint_height - 3 * GAP
	var rear = not host.director._living_enemy_indices_in_row("back").is_empty()
	var field = minf(available * 0.43, 850.0 if rear else 500.0)
	_enemies(host, area.x, field, rear)
	hint.position = Vector2(0, field + GAP)
	hint.size = Vector2(area.x, hint_height)
	var hand = Rect2(0, hint.get_rect().end.y + GAP, area.x, available - field)
	_hand(host, cards, hand)
	host.mobile_battle_card_focus_scrim.size = area
	host.mobile_battle_card_focus_scrim.visible = inspecting

static func _hand(host, cards: Array, area: Rect2) -> void:
	var focus = host.mobile_battle_selected_card_index
	if focus < 0:
		host.mobile_battle_renderer.clear_expanded_card()
	var rows = 2 if cards.size() > 5 or (cards.size() >= 4 and area.size.y >= 760.0) else 1
	var columns = maxi(1, ceili(float(cards.size()) / rows))
	var width = minf(360.0, (area.size.x - GAP * (columns + 1)) / columns)
	width = minf(width, (area.size.y - GAP * (rows - 1)) / rows * 0.75)
	var face = Vector2(width, width / 0.75)
	var first_y = area.get_center().y - (face.y * rows + GAP * (rows - 1)) * 0.5
	for i in range(cards.size()):
		var button = cards[i]
		var index = host.mobile_battle_card_buttons.find(button)
		if host.mobile_battle_drag_active and index == host.mobile_battle_drag_button_index:
			continue
		var selected = index == focus
		var hidden = focus >= 0 and not selected
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE if hidden else Control.MOUSE_FILTER_STOP
		button.modulate = Color.TRANSPARENT if hidden else Color.WHITE
		button.z_index = 60 if selected else 0
		button.rotation = 0.0
		button.scale = Vector2.ONE
		var visual = host.mobile_battle_card_visuals[index]
		if selected:
			var zoom = minf(3.0, minf((area.size.x - 2 * GAP) / CARD_SIZE.x, area.size.y / CARD_SIZE.y))
			button.custom_minimum_size = CARD_SIZE * zoom
			host.mobile_battle_renderer.expand_card(host, button, index, area.get_center() - CARD_SIZE * zoom * 0.5, zoom)
		else:
			var col = i % columns
			var row = floori(float(i) / columns)
			var row_count = mini(columns, cards.size() - row * columns)
			var first_x = (area.size.x - face.x * row_count - GAP * (row_count - 1)) * 0.5
			button.custom_minimum_size = face
			button.size = face
			button.position = Vector2(first_x + col * (face.x + GAP), first_y + row * (face.y + GAP))
			visual.root.show()
			visual.pixel_selection.hide()
			visual.effect.scroll_active = false
			_battle_font(host, visual.cost, width * 0.104)
			_battle_font(host, visual.name, width * 0.085)
			_battle_font(host, visual.type, width * 0.062)
			_battle_font(host, visual.effect, width * 0.066)
		button.pivot_offset = button.size * 0.5

static func _enemies(host, width: float, height: float, rear: bool) -> void:
	var front = []
	var back = []
	var row_height = height / (2.0 if rear else 1.0)
	var zoom = minf(1.7, (row_height - GAP) / ENEMY_SIZE.y)
	for slot in range(host.mobile_battle_enemy_buttons.size()):
		var button = host.mobile_battle_enemy_buttons[slot]
		if not button.visible:
			continue
		button.z_index = 0
		var row = front if slot < 3 else back
		row.append(button)
		var visual = host.mobile_battle_enemy_visuals[slot]
		visual.image.position = Vector2(40, 4)
		visual.image.size = Vector2(168, 120)
		visual.name.show()
		visual.hp_bar.position = Vector2(8, 155)
		visual.hp_bar.size = Vector2(138, 24)
		visual.block_panel.position = Vector2(149, 155)
		visual.intent_icon.position = Vector2(8, 191)
		visual.intent_icon.size = Vector2(26, 26)
		visual.status_buttons[0].get_parent().position = Vector2(7, 8)
		fit_enemy_text(host, visual.name, Rect2(4, 124, 212, 30), zoom, 18)
		fit_enemy_text(host, visual.hp, visual.hp_bar.get_rect(), zoom, 17)
		fit_intent(host, visual, zoom)
	var top = (row_height - ENEMY_SIZE.y * zoom) * 0.5
	for buttons in [back, front]:
		if buttons.is_empty():
			continue
		var step = ENEMY_SIZE.x * zoom + GAP
		var left = (width + GAP - step * buttons.size()) * 0.5
		for i in range(buttons.size()):
			var button = buttons[i]
			button.custom_minimum_size = ENEMY_SIZE
			button.size = ENEMY_SIZE
			button.scale = Vector2.ONE * zoom
			button.position = Vector2(left + step * i, top)
		top += row_height

static func fit_intent(host, visual: Dictionary, zoom: float) -> void:
	var left = 36 if visual.intent_icon.texture != null else 4
	fit_enemy_text(host, visual.intent, Rect2(left, 180, 216 - left, 48), zoom, 18)

static func fit_enemy_text(host, label: Label, area: Rect2, zoom: float, points: int) -> void:
	# Size the font at its final resolution, even when its parent is scaled.
	label.scale = Vector2.ONE / zoom
	label.position = area.position
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	var base = maxi(1, roundi(points * zoom))
	var available = area.size * zoom
	while base > 0:
		_font(host, label, base)
		var minimum = label.get_minimum_size()
		if minimum.x <= available.x and minimum.y <= available.y:
			break
		base -= 1
	label.size = available

static func _buttons(host) -> Array:
	return [host.mobile_battle_energy_label, host.mobile_battle_draw_pile_button, host.mobile_battle_discard_pile_button, host.mobile_battle_exhaust_pile_button, host.mobile_battle_end_turn_button]

static func _player_area(host, area: Vector2, pixels: float) -> float:
	var height = maxf(66.0, ceilf(44.0 / pixels))
	var hp_height = clampf(20.0 / pixels, 46.0, 72.0)
	var y = area.y - height - GAP
	var top = y - hp_height - GAP
	var zone = host.mobile_battle_player_drop_zone
	zone.position = Vector2(0, top)
	zone.size = Vector2(area.x, area.y - top)
	var width = (area.x - 6 * GAP) / 5.55
	var x = GAP
	for button in _buttons(host):
		if not button.has_meta("landscape_icon"):
			button.set_meta("landscape_icon", button.get_theme_constant("icon_max_width"))
		button.add_theme_constant_override("icon_max_width", roundi(height * 0.44))
		_battle_font(host, button, clampf(height * 0.27, 18, 34))
		button.size = Vector2(width * (1.55 if button == host.mobile_battle_end_turn_button else 1.0), height)
		button.position = Vector2(x, y)
		x += button.size.x + GAP
	var hp_width = area.x * 0.52
	_battle_font(host, host.mobile_battle_player_hp_label, hp_height * 0.50)
	for node in [host.mobile_battle_player_hp_bar, host.mobile_battle_player_hp_label]:
		node.position = Vector2(GAP, top)
		node.size = Vector2(hp_width, hp_height)
	var block = host.mobile_battle_player_block_panel
	block.size = Vector2(74, 26)
	block.scale = Vector2.ONE * (hp_height / 30.0)
	block.position = Vector2(hp_width + 2 * GAP, top + hp_height * 0.06)
	var start = block.position.x + block.size.x * block.scale.x + GAP
	host.mobile_battle_status_flow.position = Vector2(start, top)
	host.mobile_battle_status_flow.size = Vector2(area.x - start - GAP, hp_height)
	host.mobile_battle_status_detail_panel.position = Vector2((area.x - 460) * 0.5, top - 100)
	host.mobile_battle_status_detail_panel.size = Vector2(460, 88)
	return top

static func restore_controls(host) -> void:
	if not host.mobile_battle_drag_hint.has_meta("landscape_font"):
		return
	host.mobile_battle_player_block_panel.scale = Vector2.ONE
	var controls = [host.mobile_battle_drag_hint, host.mobile_battle_player_hp_label]
	for visual in host.mobile_battle_card_visuals:
		controls.append_array([visual.cost, visual.name, visual.type, visual.effect])
	for button in _buttons(host):
		if button.has_meta("landscape_icon"):
			button.add_theme_constant_override("icon_max_width", button.get_meta("landscape_icon"))
			button.remove_meta("landscape_icon")
			controls.append(button)
	for node in controls:
		if node.has_meta("landscape_font"):
			_font(host, node, node.get_meta("landscape_font"), "normal_font_size" if node is RichTextLabel else "font_size")
			node.remove_meta("landscape_font")

static func _battle_font(host, node: Control, points: float) -> void:
	var key = "normal_font_size" if node is RichTextLabel else "font_size"
	if not node.has_meta("landscape_font"):
		node.set_meta("landscape_font", node.get_meta(host.ACCESSIBILITY_FONT_SIZE_KEYS[key], node.get_theme_font_size(key)))
	_font(host, node, points, key)

static func _font(host, node: Control, points: float, key: String = "font_size") -> void:
	host._set_ui_font(node, points, key)
