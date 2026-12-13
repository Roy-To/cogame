extends RefCounted

func surface_id() -> String:
	return "desktop"

func render_panel(host) -> void:
	host.turn_forecast_bar.refresh(host.turn_forecast)
	host.battle_end_turn_button.tooltip_text = host.turn_forecast_bar.tooltip_text
	host._refresh_battle_visual()
	if host.state.phase == "battle":
		host.battle_title_label.text = "Battle Details: %s" % host._battle_enemy_group_label()
		host.battle_intent_label.text = host._battle_pile_summary()
		host.battle_text.text = host.director.battle_summary_text()
	else:
		host.battle_title_label.text = "Deck / Route Notes"
		host.battle_intent_label.text = "デッキ枚数 %d  |  昼行動 %d" % [host.state.deck.size(), host.state.day_actions_left]
		host.battle_text.text = host.director.deck_text()

func render_stage(host) -> void:
	if host.battle_stage_box == null or host.state == null or host.state.phase != "battle":
		return
	var battle = host.state.battle
	var enemy_name = host._battle_enemy_group_label()
	var kind = str(battle.get("kind", "battle")).capitalize()
	host.battle_stage_title_label.text = "%s / %s" % [kind, enemy_name]
	render_enemies(host)
	host.battle_stage_enemy_status_label.text = host._selected_enemy_summary_text()
	host.battle_stage_intent_label.text = "Intent: %s" % str(battle.get("next_intent", "待機"))
	host.battle_stage_player_status_label.text = host._player_battle_status_line()
	host.battle_stage_player_status_label.tooltip_text = host._player_battle_status_tooltip()
	host.battle_stage_piles_label.text = host._battle_pile_summary()
	if host.battle_stage_debug_label != null:
		host.battle_stage_debug_label.visible = host._debug_tools_available() and host.debug_mode_enabled
		host.battle_stage_debug_label.text = host._battle_debug_summary_text() if host.battle_stage_debug_label.visible else ""

func render_enemies(host) -> void:
	var enemies = host._battle_enemies()
	var selected = int(host.state.battle.get("selected_enemy_index", 0))
	for i in range(host.battle_enemy_slots.size()):
		var button = host.battle_enemy_slots[i]
		var slot_index = int(button.get_meta("slot_index", i))
		var enemy_index = host._enemy_index_for_slot_index(enemies, slot_index)
		if enemy_index < 0:
			button.visible = false
			button.icon = null
			continue
		var enemy_state = enemies[enemy_index]
		var enemy = host._ensure_dict(enemy_state.get("data", {}))
		var alive = bool(enemy_state.get("alive", true)) and int(enemy_state.get("hp", 0)) > 0
		if not alive:
			button.visible = false
			button.icon = null
			button.text = ""
			continue
		var row_label = host._enemy_row_label(str(enemy_state.get("row", host._enemy_row_for_slot_index(slot_index))))
		var blocked = host._enemy_target_blocked_for_ui(enemy_index)
		var debug_line = "\nslot %d %s/%s role:%s guard:%s taunt:%s" % [
			int(enemy_state.get("slot_index", i)),
			str(enemy_state.get("row", "")),
			str(enemy_state.get("column", "")),
			str(enemy.get("combat_role", "-")),
			str(enemy_state.get("guarding", false)),
			str(enemy_state.get("taunt", false))
		] if host._debug_tools_available() and host.debug_mode_enabled else ""
		button.visible = true
		button.disabled = not alive
		button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if host._pixel_art_prototype_enabled() else CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var guard_line = "GUARD\n" if blocked and alive and host.debug_mode_enabled else ""
		var intent_text = str(enemy_state.get("next_intent", "待機"))
		button.text = "%s%s[%s] %s\nHP %d/%d  B%d\n%s%s" % [
			"TARGET\n" if enemy_index == selected and alive else "",
			guard_line,
			row_label,
			str(enemy.get("name", "敵")),
			int(enemy_state.get("hp", 0)),
			int(enemy_state.get("max_hp", 0)),
			int(enemy_state.get("block", 0)),
			intent_text,
			debug_line
		]
		button.icon = host._load_image_texture(host._enemy_image_path(enemy))
		button.add_theme_font_size_override("font_size", 11 if host._is_compact_view() else 12)
		host._apply_route_button_style(button, Color("332019") if enemy_index == selected and alive else Color("1a2738"), Color("e8b968") if enemy_index == selected and alive else (Color("667085") if blocked else host._route_kind_edge("combat")))
