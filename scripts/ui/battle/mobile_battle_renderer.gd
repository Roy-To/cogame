extends RefCounted

const MobileBattleLayout = preload("res://scripts/ui/layout/mobile_battle_layout.gd")
const CardWidgets = preload("res://scripts/ui/builders/card_widgets.gd")
const DeckPreviewLayout = preload("res://scripts/ui/layout/deck_preview_layout.gd")

var expanded := {}

# Keep a single full-text face on the real hand button. It follows the drag
# without adding a second click target or changing the hand's focus order.
func expand_card(host, button: Button, index: int, origin: Vector2, zoom: float) -> void:
	if expanded.is_empty():
		expanded = CardWidgets.attach_preview_visual(button)
	elif expanded.aspect.get_parent() != button:
		expanded.aspect.reparent(button, false)
	host.mobile_battle_card_visuals[index].root.hide()
	host._render_card_visual(expanded, host.state.battle.hand[index], false)
	expanded.pixel_selection.visible = host._pixel_art_prototype_enabled()
	DeckPreviewLayout.place_card(host, button, expanded, origin, zoom)

func clear_expanded_card() -> void:
	if not expanded.is_empty():
		expanded.root.hide()

func surface_id() -> String:
	return "mobile"

func render(host) -> void:
	if host.mobile_battle_panel == null:
		return
	host.turn_forecast_bar.set_portrait(host._is_portrait_mock_view(), float(host.settings.get("text_scale", 1.0)))
	host.pixel_turn_forecast_bar.refresh(host.turn_forecast)
	host.mobile_battle_end_turn_button.tooltip_text = host.pixel_turn_forecast_bar.tooltip_text
	var active = (host._is_portrait_mock_view() or host._use_landscape_pixel_battle()) and host.state != null and host.state.phase == "battle"
	if not active:
		if host.landscape_battle_top_bar != null:
			host.landscape_battle_top_bar.visible = false
		if host.landscape_battle_bottom_dock != null:
			host.landscape_battle_bottom_dock.visible = false
		host.mobile_battle_selected_card_index = -1
		for button in host.mobile_battle_enemy_buttons:
			button.visible = false
		for button in host.mobile_battle_card_buttons:
			button.visible = false
		if host.mobile_battle_end_turn_button != null:
			host.mobile_battle_end_turn_button.visible = false
		for control in [host.mobile_battle_energy_label, host.mobile_battle_draw_pile_button, host.mobile_battle_discard_pile_button, host.mobile_battle_exhaust_pile_button]:
			if control != null:
				control.visible = false
		for control in [host.mobile_battle_player_hp_bar, host.mobile_battle_player_hp_label, host.mobile_battle_player_block_panel, host.mobile_battle_status_flow, host.mobile_battle_status_detail_panel]:
			if control != null:
				control.visible = false
		return
	render_enemies(host)
	render_cards(host)
	if host.landscape_battle_top_bar != null:
		host.landscape_battle_top_bar.visible = host._use_landscape_pixel_battle()
	if host.landscape_battle_bottom_dock != null:
		host.landscape_battle_bottom_dock.visible = host._use_landscape_pixel_battle()
	if host.landscape_battle_title_label != null:
		var alive_enemy_count = 0
		for enemy_state_variant in host._battle_enemies():
			var enemy_state = host._ensure_dict(enemy_state_variant)
			if bool(enemy_state.get("alive", true)) and int(enemy_state.get("hp", 0)) > 0:
				alive_enemy_count += 1
		host.landscape_battle_title_label.text = "BATTLE // %s" % (host._battle_enemy_group_label() if alive_enemy_count <= 1 else "敵編成 ×%d" % alive_enemy_count)
	if host.landscape_battle_resource_label != null:
		host.landscape_battle_resource_label.text = "HP %d/%d   ◆ MP %d   ◉ 逆流 %d/100   ↻ %s" % [
			host.state.hp,
			host.state.max_hp,
			host.state.mp,
			host.state.st,
			host._backflow_compact_count_text()
		]
	if host.landscape_battle_meta_label != null:
		host.landscape_battle_meta_label.text = "LOOP %d  DAY %d" % [host._display_loop_number(), host.state.day]
	if not host.landscape_battle_resource_values.is_empty():
		host.landscape_battle_resource_values["hp"].text = "%d/%d" % [host.state.hp, host.state.max_hp]
		host.landscape_battle_resource_values["mp"].text = str(host.state.mp)
		host.landscape_battle_resource_values["backflow"].text = "%d/100" % host.state.st
		host.landscape_battle_resource_values["count"].text = host._backflow_compact_count_text()
	if host.landscape_battle_distortion_icon != null:
		host.landscape_battle_distortion_icon.texture = host._distortion_icon_texture()
		host.landscape_battle_distortion_icon.tooltip_text = host._distortion_icon_tooltip()
	host._refresh_landscape_relic_strip(host.landscape_battle_relic_flow, 48)
	host._layout_mobile_battle_elements()
	if host.mobile_battle_end_turn_button != null:
		host.mobile_battle_end_turn_button.visible = true
		host.mobile_battle_end_turn_button.disabled = false
	for control in [host.mobile_battle_energy_label, host.mobile_battle_draw_pile_button, host.mobile_battle_discard_pile_button, host.mobile_battle_exhaust_pile_button]:
		if control != null:
			control.visible = true
	for control in [host.mobile_battle_player_hp_bar, host.mobile_battle_player_hp_label, host.mobile_battle_status_flow]:
		if control != null:
			control.visible = true
	if host._use_landscape_pixel_battle():
		if host.mobile_battle_player_hp_bar != null:
			host.mobile_battle_player_hp_bar.visible = false
		if host.mobile_battle_player_hp_label != null:
			host.mobile_battle_player_hp_label.visible = false

func render_enemies(host) -> void:
	var enemies = host._battle_enemies()
	var selected = int(host.state.battle.get("selected_enemy_index", 0))
	for button_index in range(host.mobile_battle_enemy_buttons.size()):
		var button = host.mobile_battle_enemy_buttons[button_index]
		button.visible = false
		button.disabled = true
		button.set_meta("enemy_index", -1)
		if button_index < host.mobile_battle_enemy_visuals.size():
			var hidden_visual = host._ensure_dict(host.mobile_battle_enemy_visuals[button_index])
			var hidden_image = hidden_visual.get("image")
			if hidden_image != null:
				hidden_image.texture = null
			var hidden_intent_icon = hidden_visual.get("intent_icon")
			if hidden_intent_icon != null:
				hidden_intent_icon.texture = null
			var hidden_block_panel = hidden_visual.get("block_panel")
			if hidden_block_panel != null:
				hidden_block_panel.visible = false
			for status_button_variant in host._ensure_array(hidden_visual.get("status_buttons", [])):
				var status_button = status_button_variant as Button
				if status_button != null:
					status_button.visible = false
					status_button.icon = null
	for enemy_index in range(enemies.size()):
		var enemy_state = host._ensure_dict(enemies[enemy_index])
		var alive = bool(enemy_state.get("alive", true)) and int(enemy_state.get("hp", 0)) > 0
		if not alive:
			continue
		var slot_index = int(enemy_state.get("slot_index", enemy_index))
		if slot_index < 0 or slot_index >= host.mobile_battle_enemy_buttons.size():
			continue
		var button = host.mobile_battle_enemy_buttons[slot_index]
		var enemy = host._ensure_dict(enemy_state.get("data", {}))
		var row_label = host._enemy_row_label(str(enemy_state.get("row", host._enemy_row_for_slot_index(slot_index))))
		var hp = int(enemy_state.get("hp", 0))
		var max_hp = maxi(1, int(enemy_state.get("max_hp", 0)))
		var block = int(enemy_state.get("block", 0))
		var visual = host._ensure_dict(host.mobile_battle_enemy_visuals[slot_index]) if slot_index < host.mobile_battle_enemy_visuals.size() else {}
		var image = visual.get("image")
		var status_buttons = host._ensure_array(visual.get("status_buttons", []))
		var name_label = visual.get("name")
		var hp_bar = visual.get("hp_bar")
		var hp_label = visual.get("hp")
		var block_panel = visual.get("block_panel")
		var block_label = visual.get("block")
		if image != null:
			image.texture = host._load_image_texture(host._enemy_image_path(enemy))
			image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if host._pixel_art_prototype_enabled() else CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			image.modulate = Color.WHITE
		var status_entries = host._enemy_status_icon_entries(enemy_state)
		for status_index in range(status_buttons.size()):
			var status_button = status_buttons[status_index] as Button
			if status_button == null:
				continue
			if status_index >= status_entries.size():
				status_button.visible = false
				status_button.icon = null
				continue
			var status_entry = host._ensure_dict(status_entries[status_index])
			var status_key = "enemy:%d:%s" % [enemy_index, str(status_entry.get("id", ""))]
			status_button.visible = true
			status_button.text = str(status_entry.get("value_text", ""))
			status_button.icon = host._load_image_texture(str(status_entry.get("icon", "")))
			status_button.tooltip_text = str(status_entry.get("detail", ""))
			status_button.set_meta("status_id", status_key)
			status_button.set_meta("status_detail", str(status_entry.get("detail", "")))
			host._style_status_icon_button(status_button, str(status_entry.get("kind", "buff")), status_key == host.mobile_battle_selected_status_id, true)
		if name_label != null:
			name_label.text = "%s  [%s]" % [str(enemy.get("name", row_label + "敵")), row_label]
		if hp_bar != null:
			hp_bar.max_value = max_hp
			hp_bar.value = clampi(hp, 0, max_hp)
		if hp_label != null:
			hp_label.text = "HP %d / %d" % [hp, max_hp]
		if block_panel != null:
			block_panel.visible = block > 0
		if block_label != null:
			block_label.text = "B%d" % block
		button.text = ""
		button.icon = null
		button.disabled = false
		button.visible = true
		button.set_meta("enemy_index", enemy_index)
		host._style_battle_enemy_button(button, enemy_index == selected, false)
	refresh_intents(host)

func refresh_intents(host) -> void:
	var enemies = host._battle_enemies()
	for slot in range(host.mobile_battle_enemy_buttons.size()):
		var button = host.mobile_battle_enemy_buttons[slot]
		var index = int(button.get_meta("enemy_index", -1))
		if not button.visible or index < 0 or index >= enemies.size():
			continue
		var enemy = enemies[index]
		var visual = host.mobile_battle_enemy_visuals[slot]
		var intent = host.card_forecast.intent_for(index, enemy)
		var row = host._enemy_row_label(str(enemy.get("row", host._enemy_row_for_slot_index(slot))))
		var restriction = host.director.enemy_target_blocked_reason(index)
		button.tooltip_text = "%s%s\n%s" % [row, " / " + restriction if not restriction.is_empty() else "", intent.tooltip]
		visual.intent_icon.texture = host._load_image_texture(host._intent_icon_path(intent.type)) if not intent.type.is_empty() else null
		visual.intent.add_theme_color_override("font_color", host.TEAL if intent.get("safer", false) else host.GOLD)
		visual.intent.text = intent.text.replace(", ", "\n") if host._is_portrait_mock_view() and intent.text.count(", ") == 1 else intent.text
		MobileBattleLayout.fit_intent(host, button, visual)

func render_cards(host) -> void:
	var hand = host._ensure_array(host.state.battle.get("hand", []))
	if host.mobile_battle_selected_card_index >= hand.size():
		host.mobile_battle_selected_card_index = -1
	for i in range(host.mobile_battle_card_buttons.size()):
		var button = host.mobile_battle_card_buttons[i]
		var card_visual = host._ensure_dict(host.mobile_battle_card_visuals[i]) if i < host.mobile_battle_card_visuals.size() else {}
		if i >= hand.size():
			button.visible = false
			button.disabled = true
			button.set_meta("action_index", -1)
			host._hide_card_visual(card_visual)
			continue
		var card = host._ensure_dict(hand[i])
		var unavailable = host._battle_card_unavailable_reason(card, false)
		var disabled = unavailable != ""
		button.text = ""
		button.icon = null
		button.tooltip_text = host._battle_card_tooltip(card)
		button.disabled = disabled
		button.visible = true
		button.set_meta("action_index", i)
		host._style_button(button, str(host._battle_card_tone(card)))
		host._render_card_visual(card_visual, card, disabled)
