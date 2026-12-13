extends RefCounted

const ResponsiveLayout = preload("res://scripts/ui/layout/responsive_layout.gd")

static func layout_mobile_battle_elements(host) -> void:
	if host.mobile_battle_panel == null:
		return
	var panel_width = host.mobile_battle_panel.size.x
	if panel_width <= 0.0:
		return
	if ResponsiveLayout.use_landscape_pixel_battle(host):
		_layout_landscape_pixel_battle_elements(host, panel_width, host.mobile_battle_panel.size.y)
		return
	var enemy_width = 220.0
	var enemy_gap = 12.0
	var front_buttons = []
	var back_buttons = []
	for slot_index in range(host.mobile_battle_enemy_buttons.size()):
		var enemy_button = host.mobile_battle_enemy_buttons[slot_index]
		enemy_button.scale = Vector2.ONE
		enemy_button.z_index = 0
		if not enemy_button.visible:
			continue
		if slot_index < 3:
			front_buttons.append(enemy_button)
		else:
			back_buttons.append(enemy_button)
	_layout_mobile_enemy_row(back_buttons, panel_width, enemy_width, enemy_gap, 20.0, false)
	_layout_mobile_enemy_row(front_buttons, panel_width, enemy_width, enemy_gap, 260.0, true)

	var visible_cards = _visible_cards(host)
	var card_width = 150.0
	var card_side_inset = 18.0
	var card_step = 0.0
	if visible_cards.size() > 1:
		card_step = minf(112.0, (panel_width - card_side_inset * 2.0 - card_width) / float(visible_cards.size() - 1))
	var cards_width = card_width + card_step * maxf(0.0, float(visible_cards.size() - 1))
	var card_start_x = (panel_width - cards_width) * 0.5
	var card_center_index = float(visible_cards.size() - 1) * 0.5
	for card_index in range(visible_cards.size()):
		var card_button = visible_cards[card_index]
		if host.mobile_battle_drag_active and card_button == host.mobile_battle_card_buttons[host.mobile_battle_drag_button_index]:
			continue
		var button_index = host.mobile_battle_card_buttons.find(card_button)
		var selected = button_index == host.mobile_battle_selected_card_index
		_apply_mobile_battle_card_focus_style(host, button_index, selected)
		if selected:
			card_button.position = Vector2((panel_width - card_button.size.x) * 0.5, 408.0)
			card_button.rotation = 0.0
			continue
		var center_offset = float(card_index) - card_center_index
		card_button.position = Vector2(card_start_x + float(card_index) * card_step, 570.0 + absf(center_offset) * 8.0)
		card_button.rotation_degrees = center_offset * 5.5
	if host.mobile_battle_drag_hint != null:
		host.mobile_battle_drag_hint.position.x = 0.0
		host.mobile_battle_drag_hint.position.y = 532.0
		host.mobile_battle_drag_hint.size.x = panel_width
		host.mobile_battle_drag_hint.text = "カード全体を敵／自分欄へドラッグ　｜　外側タップで戻る" if host.mobile_battle_selected_card_index >= 0 else "タップで拡大　｜　拡大したカードを敵／自分欄へドラッグ"
	if host.mobile_battle_card_focus_scrim != null:
		host.mobile_battle_card_focus_scrim.position = Vector2.ZERO
		host.mobile_battle_card_focus_scrim.size = host.mobile_battle_panel.size
		host.mobile_battle_card_focus_scrim.visible = host.mobile_battle_selected_card_index >= 0
	if host.mobile_battle_player_drop_zone != null:
		host.mobile_battle_player_drop_zone.position = Vector2(0, 812)
		host.mobile_battle_player_drop_zone.size = Vector2(panel_width, 128)
	if host.mobile_battle_energy_label != null:
		host.mobile_battle_energy_label.position = Vector2(12.0, 842.0)
	if host.mobile_battle_draw_pile_button != null:
		host.mobile_battle_draw_pile_button.position = Vector2(102.0, 842.0)
	if host.mobile_battle_end_turn_button != null:
		host.mobile_battle_end_turn_button.position = Vector2(panel_width - host.mobile_battle_end_turn_button.size.x - 12.0, 812.0)
	if host.mobile_battle_discard_pile_button != null:
		host.mobile_battle_discard_pile_button.position = Vector2(panel_width - 154.0, 872.0)
	if host.mobile_battle_exhaust_pile_button != null:
		host.mobile_battle_exhaust_pile_button.position = Vector2(panel_width - 80.0, 872.0)
	var center_left = 184.0
	var center_right = panel_width - 166.0
	var center_width = maxf(150.0, center_right - center_left)
	var player_block_visible = host.mobile_battle_player_block_panel != null and host.mobile_battle_player_block_panel.visible
	var block_pill_width = 74.0 if player_block_visible else 0.0
	var hp_width = center_width - block_pill_width - (6.0 if player_block_visible else 0.0)
	if host.mobile_battle_player_hp_bar != null:
		host.mobile_battle_player_hp_bar.position = Vector2(center_left, 812.0)
		host.mobile_battle_player_hp_bar.size = Vector2(hp_width, 26.0)
	if host.mobile_battle_player_hp_label != null:
		host.mobile_battle_player_hp_label.position = Vector2(center_left, 812.0)
		host.mobile_battle_player_hp_label.size = Vector2(hp_width, 26.0)
	if host.mobile_battle_player_block_panel != null:
		host.mobile_battle_player_block_panel.position = Vector2(center_left + hp_width + 6.0, 812.0)
		host.mobile_battle_player_block_panel.size = Vector2(block_pill_width, 26.0)
	if host.mobile_battle_status_flow != null:
		host.mobile_battle_status_flow.position = Vector2(center_left, 844.0)
		host.mobile_battle_status_flow.size = Vector2(center_width, 46.0)
	if host.mobile_battle_status_detail_panel != null:
		host.mobile_battle_status_detail_panel.position = Vector2((panel_width - 460.0) * 0.5, 680.0)
		host.mobile_battle_status_detail_panel.size = Vector2(460.0, 88.0)

static func _layout_landscape_pixel_battle_elements(host, panel_width: float, panel_height: float) -> void:
	var back_buttons = []
	var front_buttons = []
	for slot_index in range(host.mobile_battle_enemy_buttons.size()):
		var enemy_button = host.mobile_battle_enemy_buttons[slot_index]
		if not enemy_button.visible:
			continue
		enemy_button.rotation = 0.0
		if slot_index < 3:
			enemy_button.z_index = 2
			front_buttons.append(enemy_button)
		else:
			enemy_button.z_index = 1
			back_buttons.append(enemy_button)
	var has_back_row = not back_buttons.is_empty()
	var front_scale = 0.72 if has_back_row else 1.0 if front_buttons.size() <= 2 else 0.94
	if has_back_row:
		_layout_landscape_pixel_enemy_row(host, back_buttons, panel_width, 122.0, 0.62)
	_layout_landscape_pixel_enemy_row(host, front_buttons, panel_width, 238.0 if has_back_row else 154.0, front_scale)

	var visible_cards = _visible_cards(host)
	var card_width = 165.0
	var hand_left = 250.0
	var hand_right = panel_width - 250.0
	var hand_width = maxf(card_width, hand_right - hand_left)
	var card_step = card_width + 8.0
	if visible_cards.size() > 1:
		card_step = minf(card_step, (hand_width - card_width) / float(visible_cards.size() - 1))
	var card_row_width = card_width + card_step * float(maxi(0, visible_cards.size() - 1))
	var card_start_x = hand_left + (hand_width - card_row_width) * 0.5
	var card_y = maxf(370.0, panel_height - 240.0)
	for card_index in range(visible_cards.size()):
		var card_button = visible_cards[card_index]
		if host.mobile_battle_drag_active and card_button == host.mobile_battle_card_buttons[host.mobile_battle_drag_button_index]:
			continue
		var button_index = host.mobile_battle_card_buttons.find(card_button)
		var selected = button_index == host.mobile_battle_selected_card_index
		_apply_mobile_battle_card_focus_style(host, button_index, selected)
		card_button.scale = Vector2.ONE
		if selected:
			card_button.position = Vector2((panel_width - card_button.size.x) * 0.5, maxf(88.0, card_y - 178.0))
			card_button.rotation = 0.0
		else:
			card_button.position = Vector2(card_start_x + float(card_index) * card_step, card_y)
			card_button.rotation = 0.0

	if host.landscape_battle_bottom_dock != null:
		host.landscape_battle_bottom_dock.position = Vector2(0.0, card_y + 16.0)
		host.landscape_battle_bottom_dock.size = Vector2(panel_width, panel_height - card_y - 16.0)
	if host.landscape_battle_top_bar != null:
		host.landscape_battle_top_bar.position = Vector2(0, 0)
		host.landscape_battle_top_bar.size = Vector2(panel_width, 96.0)
	if host.mobile_battle_drag_hint != null:
		host.mobile_battle_drag_hint.position = Vector2(0, card_y - 24.0)
		host.mobile_battle_drag_hint.size = Vector2(panel_width, 28)
		host.mobile_battle_drag_hint.text = "" if host.mobile_battle_selected_card_index < 0 else "敵／自分へドラッグ　｜　外側タップで戻る"
		host.mobile_battle_drag_hint.add_theme_font_size_override("font_size", 14)
	if host.mobile_battle_card_focus_scrim != null:
		host.mobile_battle_card_focus_scrim.position = Vector2.ZERO
		host.mobile_battle_card_focus_scrim.size = host.mobile_battle_panel.size
		host.mobile_battle_card_focus_scrim.visible = host.mobile_battle_selected_card_index >= 0
	if host.mobile_battle_player_drop_zone != null:
		host.mobile_battle_player_drop_zone.position = Vector2(0, card_y - 8.0)
		host.mobile_battle_player_drop_zone.size = Vector2(panel_width, panel_height - card_y + 8.0)
	if host.mobile_battle_energy_label != null:
		host.mobile_battle_energy_label.position = Vector2(22.0, card_y + 28.0)
		host.mobile_battle_energy_label.size = Vector2(104.0, 102.0)
	if host.mobile_battle_draw_pile_button != null:
		host.mobile_battle_draw_pile_button.position = Vector2(22.0, card_y + 136.0)
		host.mobile_battle_draw_pile_button.size = Vector2(104.0, 66.0)
	if host.mobile_battle_end_turn_button != null:
		host.mobile_battle_end_turn_button.position = Vector2(panel_width - 154.0, card_y + 28.0)
		host.mobile_battle_end_turn_button.size = Vector2(132.0, 82.0)
	if host.mobile_battle_discard_pile_button != null:
		host.mobile_battle_discard_pile_button.position = Vector2(panel_width - 166.0, card_y + 118.0)
		host.mobile_battle_discard_pile_button.size = Vector2(72.0, 66.0)
	if host.mobile_battle_exhaust_pile_button != null:
		host.mobile_battle_exhaust_pile_button.position = Vector2(panel_width - 86.0, card_y + 118.0)
		host.mobile_battle_exhaust_pile_button.size = Vector2(72.0, 66.0)
	var center_left = 18.0
	var center_width = 194.0
	var player_block_visible = host.mobile_battle_player_block_panel != null and host.mobile_battle_player_block_panel.visible
	if host.mobile_battle_player_block_panel != null:
		host.mobile_battle_player_block_panel.position = Vector2(52.0, card_y + 184.0)
		host.mobile_battle_player_block_panel.size = Vector2(74.0 if player_block_visible else 0.0, 26.0)
	if host.mobile_battle_status_flow != null:
		host.mobile_battle_status_flow.position = Vector2(center_left, card_y + 184.0)
		host.mobile_battle_status_flow.size = Vector2(center_width, 46.0)
	if host.mobile_battle_status_detail_panel != null:
		host.mobile_battle_status_detail_panel.position = Vector2((panel_width - 460.0) * 0.5, card_y - 112.0)
		host.mobile_battle_status_detail_panel.size = Vector2(460.0, 78.0)

static func _layout_landscape_pixel_enemy_row(host, buttons: Array, panel_width: float, y: float, display_scale: float) -> void:
	if buttons.is_empty():
		return
	var display_width = 230.0 * display_scale
	var gap = 54.0
	var row_width = display_width * float(buttons.size()) + gap * float(maxi(0, buttons.size() - 1))
	var start_x = (panel_width - row_width) * 0.5
	for index in range(buttons.size()):
		var button = buttons[index]
		button.scale = Vector2(display_scale, display_scale)
		button.custom_minimum_size = Vector2(230, 245)
		button.size = Vector2(230, 245)
		button.position = Vector2(start_x + float(index) * (display_width + gap), y)
		_apply_landscape_enemy_visual(host, button)

static func _apply_landscape_enemy_visual(host, button: Button) -> void:
	var slot_index = host.mobile_battle_enemy_buttons.find(button)
	if slot_index < 0 or slot_index >= host.mobile_battle_enemy_visuals.size():
		return
	var visual = host._ensure_dict(host.mobile_battle_enemy_visuals[slot_index])
	visual["image"].position = Vector2(-17, -18)
	visual["image"].size = Vector2(264, 208)
	visual["name"].visible = false
	visual["hp_bar"].position = Vector2(28, 184)
	visual["hp_bar"].size = Vector2(174, 15)
	visual["hp"].position = Vector2(28, 162)
	visual["hp"].size = Vector2(174, 22)
	visual["hp"].add_theme_font_size_override("font_size", 17)
	visual["block_panel"].position = Vector2(158, 202)
	visual["intent_icon"].position = Vector2(66, 206)
	visual["intent_icon"].size = Vector2(26, 26)
	visual["intent"].position = Vector2(94, 204)
	visual["intent"].size = Vector2(92, 30)
	visual["intent"].add_theme_font_size_override("font_size", 16)
	var status_column = visual["status_buttons"][0].get_parent() if not visual["status_buttons"].is_empty() else null
	if status_column != null:
		status_column.position = Vector2(2, 18)

static func _apply_mobile_battle_card_focus_style(host, button_index: int, selected: bool) -> void:
	if button_index < 0 or button_index >= host.mobile_battle_card_buttons.size():
		return
	var button = host.mobile_battle_card_buttons[button_index]
	var normal_size = Vector2(165, 220) if ResponsiveLayout.use_landscape_pixel_battle(host) else Vector2(150, 200)
	button.custom_minimum_size = Vector2(280, 373) if selected else normal_size
	button.size = Vector2(280, 373) if selected else normal_size
	button.pivot_offset = button.size * 0.5
	button.z_index = 60 if selected else 0
	button.modulate = Color.WHITE if selected or host.mobile_battle_selected_card_index < 0 else Color(0.66, 0.66, 0.70, 0.82)
	var visual = host._ensure_dict(host.mobile_battle_card_visuals[button_index]) if button_index < host.mobile_battle_card_visuals.size() else {}
	if visual.is_empty():
		return
	var pixel_selection = visual.get("pixel_selection")
	if pixel_selection != null:
		pixel_selection.visible = selected and host._pixel_art_prototype_enabled()
	var pixel_mode = host._pixel_art_prototype_enabled()
	visual["cost"].add_theme_font_size_override("font_size", 28 if selected else 20 if pixel_mode else 17)
	visual["name"].add_theme_font_size_override("font_size", 24 if selected else 18 if pixel_mode else 15)
	visual["type"].add_theme_font_size_override("font_size", 20 if selected else 16 if pixel_mode else 11)
	visual["effect"].add_theme_font_size_override("normal_font_size", 20 if selected else 16 if pixel_mode else 12)
	visual["effect"].scroll_active = selected

static func _layout_mobile_enemy_row(buttons: Array, panel_width: float, button_width: float, gap: float, y: float, arc: bool) -> void:
	if buttons.is_empty():
		return
	button_width = minf(button_width, (panel_width - gap * float(buttons.size() - 1)) / float(buttons.size()))
	var row_width = button_width * float(buttons.size()) + gap * float(buttons.size() - 1)
	var start_x = (panel_width - row_width) * 0.5
	var center_index = float(buttons.size() - 1) * 0.5
	for index in range(buttons.size()):
		var button = buttons[index]
		button.custom_minimum_size.x = button_width
		button.size.x = button_width
		var center_offset = absf(float(index) - center_index)
		button.position = Vector2(start_x + float(index) * (button_width + gap), y + (16.0 - center_offset * 16.0 if arc else 0.0))

static func _visible_cards(host) -> Array:
	var visible_cards = []
	for card_button in host.mobile_battle_card_buttons:
		if card_button.visible:
			visible_cards.append(card_button)
	return visible_cards
