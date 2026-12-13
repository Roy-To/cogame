extends RefCounted

const RewardFit = preload("res://scripts/ui/reward_fit.gd")

var reward_fit
var deck_delete_mode = false
var deck_upgrade_mode = false
var deck_delete_selected_choice = -1
var deck_upgrade_selected_choice = -1
var deck_preview_text_scroll_start_pointer = Vector2.ZERO
var deck_preview_text_scroll_start_value = 0.0

var host
var filters
var deck_origin: Control
var preview_origin: Control

func build_filters(box: VBoxContainer) -> void:
	filters = preload("res://scripts/ui/deck_filters.gd").new()
	filters.changed.connect(_rebuild_deck_overlay)
	box.add_child(filters)

func _init(scene) -> void:
	host = scene

func show_deck_overlay() -> void:
	if host.state == null or host.deck_overlay == null:
		return
	host._play_se("se_ui_panel_open", -3.0, 0.02)
	_open_overlay("deck")

func _open_overlay(source: String) -> void:
	if not host.deck_overlay.visible:
		deck_origin = host.get_viewport().gui_get_focus_owner()
	host.deck_overlay_source = source
	_restore_deck_preview_parent()
	deck_delete_mode = host.state.phase == "card_delete"
	deck_upgrade_mode = host.state.phase == "card_upgrade"
	deck_delete_selected_choice = -1
	deck_upgrade_selected_choice = -1
	_rebuild_deck_overlay(true)
	host.deck_preview_overlay.visible = false
	host.deck_overlay.move_to_front()
	host.deck_overlay.visible = true
	update_deck_button_state()
	focus_default()

func focus_default() -> void:
	if not host.input_mode_manager.uses_focus_navigation():
		return
	if host.deck_preview_overlay.is_visible_in_tree():
		if host.deck_preview_reward_button.visible:
			host.deck_preview_reward_button.grab_focus()
		elif deck_upgrade_mode and host.deck_preview_delete_button.visible:
			host.deck_preview_delete_button.grab_focus()
		else:
			# Require an explicit move before a destructive removal.
			host.deck_preview_close_button.grab_focus()
	elif host.deck_overlay.is_visible_in_tree():
		if host.deck_card_buttons.is_empty():
			host.deck_close_button.grab_focus()
		else:
			host.deck_card_buttons[0].grab_focus()

func _restore_focus(origin: Control) -> void:
	if not host.input_mode_manager.uses_focus_navigation():
		return
	if is_instance_valid(origin) and origin.is_visible_in_tree() and not (origin is Button and origin.disabled):
		origin.grab_focus()
	else:
		host.call_deferred("_ensure_phase_focus")

func hide_deck_overlay() -> void:
	if host.deck_overlay != null and host.deck_overlay.visible:
		host._play_se("se_ui_cancel", -3.0, 0.02)
	host.deck_preview_text_scroll_active = false
	if host.deck_preview_overlay != null:
		host.deck_preview_overlay.visible = false
	if host.deck_overlay != null:
		host.deck_overlay.visible = false
	deck_delete_mode = false
	deck_upgrade_mode = false
	host.deck_overlay_source = "deck"
	deck_delete_selected_choice = -1
	deck_upgrade_selected_choice = -1
	host.card_reward_preview_choice = -1
	preview_origin = null
	update_deck_button_state()
	_restore_focus(deck_origin)
	deck_origin = null

func on_deck_button_pressed() -> void:
	if host.deck_overlay != null and host.deck_overlay.visible and host.deck_overlay_source == "deck":
		on_deck_overlay_close_pressed()
		return
	show_deck_overlay()

func on_battle_pile_button_pressed(pile_kind: String) -> void:
	if host.state == null or host.state.phase != "battle" or pile_kind not in ["draw", "discard", "exhaust"]:
		return
	if host.deck_overlay != null and host.deck_overlay.visible and host.deck_overlay_source == pile_kind:
		on_deck_overlay_close_pressed()
		return
	_open_overlay(pile_kind)

func update_deck_button_state() -> void:
	if host.deck_button == null:
		return
	host.deck_button.text = "デッキ"
	host.deck_button.tooltip_text = "現在保有しているカードを見る"
	host.deck_button.visible = host.state == null or host.state.phase != "battle"
	host._style_button(host.deck_button, "memory")
	if host.discard_pile_button != null:
		host.discard_pile_button.visible = false
		host._style_button(host.discard_pile_button, "neutral")
	if host.exhaust_pile_button != null:
		host.exhaust_pile_button.visible = false
		host._style_button(host.exhaust_pile_button, "danger")

func battle_pile_cards(pile_kind: String) -> Array:
	if host.state == null or host.state.phase != "battle" or typeof(host.state.battle) != TYPE_DICTIONARY:
		return []
	var pile_key = "draw_pile" if pile_kind == "draw" else ("exhaust_pile" if pile_kind == "exhaust" else "discard_pile")
	return host._ensure_array(host.state.battle.get(pile_key, []))

func on_deck_overlay_close_pressed() -> void:
	var action = ""
	if host.director != null and host.state != null:
		if deck_delete_mode and host.state.phase == "card_delete":
			action = "delete"
		elif deck_upgrade_mode and host.state.phase == "card_upgrade":
			action = "upgrade"
	if action.is_empty():
		hide_deck_overlay()
		return
	host._execute_phase_command({"cmd": "cancel_" + action})
	host.director.save_run()
	hide_deck_overlay()
	host._refresh_ui()
	# The shop grid reparents its buttons on refresh, losing the old focus.
	if host.state.phase == "shop" and host.input_mode_manager.uses_focus_navigation():
		var option = "remove" if action == "delete" else "upgrade"
		for i in range(host.current_actions.size()):
			if host.current_actions[i].arg == option and not host.action_buttons[i].disabled:
				host.action_buttons[i].grab_focus()
				break

func _rebuild_deck_overlay(reset_filters: bool = false) -> void:
	var scroll = host.deck_canvas.get_parent()
	scroll.scroll_horizontal = 0
	scroll.scroll_vertical = 0
	for child in host.deck_canvas.get_children():
		host.deck_canvas.remove_child(child)
		child.queue_free()
	host.deck_card_buttons.clear()
	host.deck_card_visuals.clear()
	var cards = []
	if deck_delete_mode or deck_upgrade_mode:
		var pending_choices = host.state.pending_delete_choices if deck_delete_mode else host.state.pending_upgrade_choices
		for choice_index in range(pending_choices.size()):
			var deck_index = int(pending_choices[choice_index])
			if deck_index < 0 or deck_index >= host.state.deck.size():
				continue
			var choice_card = host._ensure_dict(host.state.deck[deck_index]).duplicate(true)
			choice_card["_deck_choice_index"] = choice_index
			cards.append(choice_card)
	elif host.deck_overlay_source == "deck":
		for card_variant in host.state.deck:
			cards.append(host._ensure_dict(card_variant).duplicate(true))
	else:
		for card_variant in battle_pile_cards(host.deck_overlay_source):
			cards.append(host._ensure_dict(card_variant).duplicate(true))
	cards.sort_custom(_deck_card_less)
	var total = cards.size()
	if reset_filters:
		filters.setup(host, cards, _deck_card_type_order)
	cards = cards.filter(filters.matches)
	var groups = {}
	for card_variant in cards:
		var card = host._ensure_dict(card_variant)
		var cost = int(card.get("cost", -1))
		if not groups.has(cost):
			groups[cost] = []
		groups[cost].append(card)
	var costs = groups.keys()
	costs.sort_custom(func(a, b): return _deck_cost_sort_value(int(a)) < _deck_cost_sort_value(int(b)))
	var card_size = Vector2(180, 240)
	var column_step = 205.0
	var overlap_step = card_size.y * 0.5
	var heading_height = 44.0
	var max_height = 300.0
	for column_index in range(costs.size()):
		var cost = int(costs[column_index])
		var column_cards = host._ensure_array(groups[cost])
		var x = float(column_index) * column_step
		var heading = Label.new()
		heading.position = Vector2(x, 0)
		heading.size = Vector2(card_size.x, 36)
		heading.text = "%s COST  (%d枚)" % ["X" if cost < 0 else str(cost), column_cards.size()]
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		heading.add_theme_font_size_override("font_size", 18)
		heading.add_theme_color_override("font_color", host.GOLD)
		host.deck_canvas.add_child(heading)
		for card_index in range(column_cards.size()):
			var card = host._ensure_dict(column_cards[card_index])
			var button = Button.new()
			button.position = Vector2(x, heading_height + float(card_index) * overlap_step)
			button.size = card_size
			button.custom_minimum_size = card_size
			button.z_index = card_index + 1
			button.set_meta("stack_order", button.z_index)
			button.focus_entered.connect(update_card_focus)
			button.focus_exited.connect(button.set_z_index.bind(button.z_index))
			button.tooltip_text = host._battle_card_tooltip(card)
			button.set_meta("deck_card", card.duplicate(true))
			button.set_meta("deck_cost", cost)
			button.set_meta("deck_type_order", _deck_card_type_order(str(card.get("type", "skill"))))
			host._style_button(button, host._battle_card_tone(card))
			button.pressed.connect(_show_deck_card_preview.bind(card.duplicate(true), int(card.get("_deck_choice_index", -1))))
			host.deck_canvas.add_child(button)
			# Overlapping cards are not geometric neighbors to Godot.
			if card_index > 0:
				var above = host.deck_card_buttons.back()
				above.focus_neighbor_bottom = above.get_path_to(button)
				button.focus_neighbor_top = button.get_path_to(above)
			var visual = host._attach_card_visual(button, false)
			host._render_card_visual(visual, card, false)
			host.deck_card_buttons.append(button)
			host.deck_card_visuals.append(visual)
		max_height = maxf(max_height, heading_height + card_size.y + overlap_step * maxf(0.0, float(column_cards.size() - 1)))
	host.deck_canvas.custom_minimum_size = Vector2(maxf(620.0, float(costs.size()) * column_step - 25.0), max_height + 12.0)
	if cards.is_empty():
		var empty_label = Label.new()
		empty_label.position = Vector2(0, 54)
		empty_label.size = Vector2(620, 60)
		empty_label.text = "強化できるカードはありません。自動で前の画面へ戻ります。" if deck_upgrade_mode else "カードはありません"
		if total > 0:
			empty_label.text = "条件に合うカードがありません。"
		empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_label.add_theme_font_size_override("font_size", 20)
		empty_label.add_theme_color_override("font_color", host.TEXT_MUTE)
		host.deck_canvas.add_child(empty_label)
	var source_title = "山札" if host.deck_overlay_source == "draw" else ("捨て札" if host.deck_overlay_source == "discard" else ("廃棄札" if host.deck_overlay_source == "exhaust" else "保有デッキ"))
	if deck_delete_mode:
		source_title = "削除するカードを選択"
	elif deck_upgrade_mode:
		source_title = "強化するカードを選択"
	host.deck_summary_label.text = "%s  全%d枚" % [source_title, total]
	if filters.selected_type != null or filters.selected_cost != null:
		host.deck_summary_label.text += "   %d枚表示" % cards.size()
	host.deck_hint_label.text = "種類とコストを組み合わせて絞り込めます。カードを押すと拡大します。"
	if deck_delete_mode:
		host.deck_hint_label.text = "カードを選んで拡大し、内容を確認してから削除してください。"
		host.deck_close_button.text = "削除をやめる"
		host.deck_close_button.disabled = false
	elif deck_upgrade_mode:
		host.deck_hint_label.text = "未強化カードを選び、強化前後の効果を比べられます。"
		if host.state.pending_return_phase == "shop" and host.state.flags.get("shop_upgrade_used_this_visit", false):
			var cost = int(host.director.data.run_config.get("shop", {}).get("upgrade_cost_mp", 2))
			host.deck_hint_label.text = "残り %d MP。キャンセルすると強化費用の %d MP が戻ります。" % [host.state.mp, cost]
		host.deck_close_button.text = "キャンセル"
		host.deck_close_button.disabled = false
	elif host.deck_overlay_source in ["draw", "discard", "exhaust"]:
		host.deck_close_button.text = "戦闘へ戻る"
		host.deck_close_button.disabled = false
	else:
		host.deck_close_button.text = "閉じる"
		host.deck_close_button.disabled = false

func update_card_focus() -> void:
	var button = host.get_viewport().gui_get_focus_owner()
	if button == null or not button.has_meta("stack_order"):
		return
	# Raise the selected card only while navigating with keys or a pad.
	# Pointer hit-testing still uses the original overlapped order.
	button.z_index = host.deck_card_buttons.size() + 1 if host.input_mode_manager.uses_focus_navigation() else button.get_meta("stack_order")

func _deck_card_less(a, b) -> bool:
	var card_a = host._ensure_dict(a)
	var card_b = host._ensure_dict(b)
	var cost_a = _deck_cost_sort_value(int(card_a.get("cost", -1)))
	var cost_b = _deck_cost_sort_value(int(card_b.get("cost", -1)))
	if cost_a != cost_b:
		return cost_a < cost_b
	var type_a = _deck_card_type_order(str(card_a.get("type", "skill")))
	var type_b = _deck_card_type_order(str(card_b.get("type", "skill")))
	if type_a != type_b:
		return type_a < type_b
	return str(card_a.get("name", card_a.get("id", ""))) < str(card_b.get("name", card_b.get("id", "")))

func _deck_cost_sort_value(cost: int) -> int:
	return 999 if cost < 0 else cost

func _deck_card_type_order(card_type: String) -> int:
	return {"attack": 0, "skill": 1, "power": 2}.get(card_type, 3)

func _show_deck_card_preview(card: Dictionary, deck_choice_index: int = -1) -> void:
	preview_origin = host.get_viewport().gui_get_focus_owner()
	deck_delete_selected_choice = deck_choice_index if deck_delete_mode else -1
	deck_upgrade_selected_choice = deck_choice_index if deck_upgrade_mode else -1
	_configure_deck_preview_comparison(deck_upgrade_mode)
	_render_preview(host.deck_preview_visual, host.deck_preview_card, card)
	if deck_upgrade_mode and host.director != null and host.director.data != null:
		var upgraded_card = host.director.data.upgrade_card(card)
		_render_preview(host.deck_preview_upgrade_visual, host.deck_preview_upgrade_card, upgraded_card)
	if host.deck_preview_delete_button != null:
		host.deck_preview_delete_button.visible = (deck_delete_mode and deck_delete_selected_choice >= 0) or (deck_upgrade_mode and deck_upgrade_selected_choice >= 0)
		var remove_cost = host.state.pending_shop_remove_cost if host.state != null else -1
		var confirm = host.deck_preview_delete_button
		confirm.text = "このカードを強化" if deck_upgrade_mode else "このカードを削除"
		if deck_delete_mode and remove_cost >= 0:
			var price = "無料" if remove_cost == 0 else "%d MP" % remove_cost
			confirm.text = "%sで削除　残り %d MP" % [price, host.state.mp - remove_cost]
		host._style_button(confirm, "shop" if deck_upgrade_mode else "danger")
		confirm.alignment = HORIZONTAL_ALIGNMENT_CENTER
		confirm.add_theme_font_size_override("font_size", 16)
	if host.deck_preview_reward_button != null:
		host.deck_preview_reward_button.visible = host.card_reward_preview_choice >= 0
	host.deck_preview_overlay.move_to_front()
	host.deck_preview_overlay.visible = true
	focus_default()

func _render_preview(visual: Dictionary, panel: Button, card: Dictionary) -> void:
	host._render_card_visual(visual, card, false)
	visual["cost"].add_theme_font_size_override("font_size", 25)
	visual["name"].add_theme_font_size_override("font_size", 22)
	visual["type"].add_theme_font_size_override("font_size", 17)
	visual["effect"].add_theme_font_size_override("normal_font_size", 19)
	visual["effect"].scroll_active = true
	visual["effect"].get_v_scroll_bar().value = 0.0
	host._style_button(panel, host._battle_card_tone(card))

func _configure_deck_preview_comparison(show_comparison: bool) -> void:
	if host.deck_preview_card == null:
		return
	if reward_fit != null:
		reward_fit.hide()
		for control in [host.deck_preview_card, host.deck_preview_close_button, host.deck_preview_reward_button]:
			control.scale = Vector2.ONE
		host.deck_preview_reward_button.position = host.deck_preview_overlay.size * 0.5 + Vector2(-140, 200)
	host.deck_preview_card.offset_left = -304 if show_comparison else -140
	host.deck_preview_card.offset_top = -187
	host.deck_preview_card.offset_right = -24 if show_comparison else 140
	host.deck_preview_card.offset_bottom = 187
	if host.deck_preview_upgrade_card != null:
		host.deck_preview_upgrade_card.visible = show_comparison
	if host.deck_preview_before_label != null:
		host.deck_preview_before_label.visible = show_comparison
	if host.deck_preview_after_label != null:
		host.deck_preview_after_label.visible = show_comparison
	if host.deck_preview_upgrade_arrow != null:
		host.deck_preview_upgrade_arrow.visible = show_comparison
	if host.deck_preview_close_button != null:
		host.deck_preview_close_button.offset_left = -140
		host.deck_preview_close_button.offset_right = 140
		host.deck_preview_close_button.offset_top = -320 if show_comparison else -245
		host.deck_preview_close_button.offset_bottom = -272 if show_comparison else -197

func hide_deck_card_preview() -> void:
	host.deck_preview_text_scroll_active = false
	_configure_deck_preview_comparison(false)
	deck_delete_selected_choice = -1
	deck_upgrade_selected_choice = -1
	host.card_reward_preview_choice = -1
	if host.deck_preview_delete_button != null:
		host.deck_preview_delete_button.visible = false
	if host.deck_preview_reward_button != null:
		host.deck_preview_reward_button.visible = false
		host.deck_preview_reward_button.text = "このカードを取得"
	host.deck_preview_overlay.visible = false
	_restore_deck_preview_parent()
	_restore_focus(preview_origin)
	preview_origin = null

func _restore_deck_preview_parent() -> void:
	if host.deck_preview_overlay != null and host.deck_overlay != null and host.deck_preview_overlay.get_parent() != host.deck_overlay:
		host.deck_preview_overlay.reparent(host.deck_overlay, false)

func show_card_reward_preview(choice_index: int) -> void:
	if host.state == null or host.state.phase != "card_reward" or choice_index < 0 or choice_index >= host.state.pending_card_choices.size():
		return
	host.card_reward_preview_choice = choice_index
	show_card_comparison(host._ensure_dict(host.state.pending_card_choices[choice_index]))

func show_card_comparison(card: Dictionary) -> void:
	host._play_se("se_ui_panel_open", -3.0, 0.02)
	deck_delete_selected_choice = -1
	deck_delete_mode = false
	deck_upgrade_selected_choice = -1
	deck_upgrade_mode = false
	if host.deck_preview_overlay.get_parent() != host:
		host.deck_preview_overlay.reparent(host, false)
	_show_deck_card_preview(card)
	if reward_fit == null:
		reward_fit = RewardFit.new(host)
		host.deck_preview_overlay.add_child(reward_fit)
		reward_fit.set_anchors_preset(Control.PRESET_CENTER)
		host.deck_preview_overlay.resized.connect(_position_reward_fit)
	reward_fit.compare(card, host.state.deck, host._card_type_label(card.get("type", "")), host.state.energy)
	host._apply_accessibility_to_node(reward_fit, float(host.settings.get("text_scale", 1.0)))
	_position_reward_fit()

func _position_reward_fit() -> void:
	if not reward_fit.visible:
		return
	# Tall virtual canvases leave room below the card for larger text.
	var center = host.deck_preview_overlay.size * 0.5
	var stack = host.deck_preview_overlay.size.y >= 1800
	var zoom = 2.0 if stack else 1.0
	for control in [host.deck_preview_card, host.deck_preview_close_button, host.deck_preview_reward_button]:
		control.scale = Vector2.ONE * zoom
	var origin = center + (Vector2(-280, -690) if stack else Vector2(-372, -187))
	host.deck_preview_card.position = origin
	host.deck_preview_close_button.position = origin - Vector2(0, 58 * zoom)
	host.deck_preview_reward_button.position = origin + Vector2(0, 387 * zoom)
	reward_fit.size = Vector2(440, 374)
	reward_fit.scale = Vector2.ONE * (1.5 if stack else 1.0)
	reward_fit.position = center + (Vector2(-330, 230) if stack else Vector2(-68, -187))

func confirm_card_reward_selection() -> void:
	if host.director == null or host.state == null or host.state.phase != "card_reward" or host.card_reward_preview_choice < 0:
		return
	var choice_index = host.card_reward_preview_choice
	host._play_se("se_reward_card", -1.0, 0.025)
	hide_deck_card_preview()
	host._execute_phase_command({"cmd": "pick_card", "arg": choice_index})
	host.director.save_run()
	host._refresh_ui()

func confirm_deck_delete_selection() -> void:
	if host.director == null or host.state == null:
		return
	var choice_index = deck_upgrade_selected_choice if deck_upgrade_mode else deck_delete_selected_choice
	if deck_upgrade_mode:
		if host.state.phase != "card_upgrade" or choice_index < 0:
			return
		host._play_se("se_card_upgrade", -1.0, 0.02)
	elif not deck_delete_mode or host.state.phase != "card_delete" or choice_index < 0:
		return
	else:
		host._play_se("se_card_remove", -1.0, 0.02)
	deck_delete_selected_choice = -1
	deck_upgrade_selected_choice = -1
	if deck_upgrade_mode:
		host._execute_phase_command({"cmd": "upgrade_card", "arg": choice_index})
	else:
		host._execute_phase_command({"cmd": "delete_card", "arg": choice_index})
	host.director.save_run()
	hide_deck_overlay()
	host._refresh_ui()

func on_deck_preview_effect_gui_input(event: InputEvent) -> void:
	var pressed = (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventScreenTouch and event.pressed)
	if not pressed:
		return
	host.deck_preview_text_scroll_active = true
	deck_preview_text_scroll_start_pointer = host.get_viewport().get_mouse_position()
	deck_preview_text_scroll_start_value = host.deck_preview_visual["effect"].get_v_scroll_bar().value
	host.deck_preview_visual["effect"].accept_event()

func update_deck_preview_text_scroll(pointer_position: Vector2) -> void:
	if host.deck_preview_visual.is_empty():
		return
	var effect = host.deck_preview_visual.get("effect")
	if effect == null:
		return
	effect.get_v_scroll_bar().value = deck_preview_text_scroll_start_value + deck_preview_text_scroll_start_pointer.y - pointer_position.y

func sync_card_delete_overlay() -> void:
	if host.state != null and host.state.phase == "card_delete":
		if not deck_delete_mode or host.deck_overlay == null or not host.deck_overlay.visible:
			_open_overlay("deck")
	elif host.state != null and host.state.phase == "card_upgrade":
		if not deck_upgrade_mode or host.deck_overlay == null or not host.deck_overlay.visible:
			_open_overlay("deck")
	elif deck_delete_mode or deck_upgrade_mode:
		hide_deck_overlay()
