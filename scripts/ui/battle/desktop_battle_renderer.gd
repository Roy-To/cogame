extends RefCounted

const EnemyIntent = preload("res://scripts/ui/battle/enemy_intent.gd")

func surface_id() -> String:
	return "desktop"

func render_panel(host) -> void:
	host.turn_forecast_bar.refresh(host.turn_forecast)
	host.battle_end_turn_button.tooltip_text = host.turn_forecast_bar.tooltip_text
	host._refresh_battle_visual()
	if host.state.phase == "battle":
		show_hand_detail(host, {})
		host.battle_text.text = host.director.battle_summary_text(EnemyIntent.summary(host))
	else:
		host.battle_title_label.tooltip_text = ""
		host.battle_title_label.text = "Deck / Route Notes"
		host.battle_intent_label.text = "デッキ枚数 %d  |  昼行動 %d" % [host.state.deck.size(), host.state.day_actions_left]
		host.battle_text.text = host.director.deck_text()

func show_hand_detail(host, card: Dictionary) -> void:
	if not card.is_empty():
		host.battle_title_label.text = str(card.get("name", "カード"))
		host.battle_title_label.tooltip_text = host._card_tooltip(card)
		host.battle_intent_label.text = host.card_copy_presenter.card_text(card, host)
		return
	var battle = host.state.battle
	var kind = {"common": "通常戦", "elite": "エリート戦", "boss": "ボス戦", "final": "最終戦"}.get(battle.get("kind"), "戦闘")
	host.battle_title_label.text = "%s　ターン%d" % [kind, battle.get("turn", 1)]
	host.battle_title_label.tooltip_text = host._battle_enemy_group_label()
	host.battle_intent_label.text = "手札 %d　山札 %d\n捨て札 %d　廃棄 %d" % [
		battle.get("hand", []).size(), battle.get("draw_pile", []).size(),
		battle.get("discard_pile", []).size(), battle.get("exhaust_pile", []).size()
	]

func render_stage(host) -> void:
	if host.battle_stage_box == null or host.state == null or host.state.phase != "battle":
		return
	var battle = host.state.battle
	var enemy_name = host._battle_enemy_group_label()
	var kind = str(battle.get("kind", "battle")).capitalize()
	host.battle_stage_title_label.text = "%s / %s" % [kind, enemy_name]
	render_enemies(host)
	host.battle_stage_enemy_status_label.text = host._selected_enemy_summary_text(true)
	host.battle_stage_enemy_status_label.tooltip_text = host._selected_enemy_summary_text()
	host.battle_stage_intent_label.text = "次の行動　%s" % EnemyIntent.summary(host)
	host.battle_stage_player_status_label.text = host._player_battle_status_line()
	host.battle_stage_player_status_label.tooltip_text = host._player_battle_status_tooltip()
	host.battle_stage_piles_label.text = host._battle_pile_summary()
	if host.battle_stage_debug_label != null:
		host.battle_stage_debug_label.visible = host._debug_tools_available() and host.debug_mode_enabled
		host.battle_stage_debug_label.text = host._battle_debug_summary_text() if host.battle_stage_debug_label.visible else ""

func refresh_intents(host) -> void:
	render_enemies(host, true)
	var summary = EnemyIntent.summary(host)
	host.battle_stage_intent_label.text = "次の行動　%s" % summary
	host.battle_text.text = host.director.battle_summary_text(summary)

func render_enemies(host, text_only: bool = false) -> void:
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
		var intent = host.card_forecast.intent_for(enemy_index, enemy_state)
		button.tooltip_text = intent.tooltip
		button.text = "%s%s[%s] %s\nHP %d/%d  B%d\n%s%s" % [
			"▶ " if enemy_index == selected and alive else "",
			guard_line,
			row_label,
			str(enemy.get("name", "敵")),
			int(enemy_state.get("hp", 0)),
			int(enemy_state.get("max_hp", 0)),
			int(enemy_state.get("block", 0)),
			intent.text,
			debug_line
		]
		if text_only:
			continue
		button.icon = host._load_image_texture(host._enemy_image_path(enemy))
		button.add_theme_font_size_override("font_size", 11 if host._is_compact_view() else 12)
		host._apply_route_button_style(button, Color("332019") if enemy_index == selected and alive else Color("1a2738"), Color("e8b968") if enemy_index == selected and alive else (Color("667085") if blocked else host._route_kind_edge("combat")))
