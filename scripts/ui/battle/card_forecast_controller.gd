extends RefCounted

const SLOT_LABELS = ["前左", "前中", "前右", "後左", "後右"]
const Forecast = preload("res://scripts/core/turn_forecast.gd")
const CardText = preload("res://scripts/core/card_text.gd")
const EnemyIntent = preload("res://scripts/ui/battle/enemy_intent.gd")

var host
var hovered := -1
var drag_target := -1
var enemy_hint := ""
var _intent_changes := {}

func _init(scene) -> void:
	host = scene

func bind_buttons() -> void:
	host.mobile_battle_panel.resized.connect(_layout_markers)
	host.landscape_battle_top_bar.resized.connect(_layout_markers)
	for buttons in [host.action_buttons, host.mobile_battle_card_buttons]:
		for button in buttons:
			button.focus_entered.connect(_focus_changed)
			button.focus_exited.connect(_focus_changed)
	for i in range(host.mobile_battle_card_buttons.size()):
		host.mobile_battle_card_buttons[i].gui_input.connect(_inspect_disabled.bind(i))
	for i in range(host.action_buttons.size()):
		host.action_buttons[i].mouse_entered.connect(_hover.bind(i))
		host.action_buttons[i].mouse_exited.connect(_leave.bind(i))

func _inspect_disabled(event: InputEvent, index: int) -> void:
	var button = host.mobile_battle_card_buttons[index]
	if not button.disabled or not _active():
		return
	# Unavailable cards can still be inspected without enabling play.
	var press = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	if press or (event is InputEventScreenTouch and event.pressed and not Input.is_emulating_mouse_from_touch()):
		host._toggle_mobile_battle_card_focus(index)
		button.accept_event()

func input_changed() -> void:
	if not _active():
		return
	if host.input_mode_manager.uses_focus_navigation() and host.mobile_battle_selected_card_index >= 0 and not host.mobile_battle_drag_active:
		host.mobile_battle_selected_card_index = -1
		host._layout_mobile_battle_elements()
	refresh()

func _focus_changed() -> void:
	if host.input_mode_manager.uses_focus_navigation():
		refresh()

func _hover(index: int) -> void:
	if not _active() or _mobile():
		return
	hovered = index
	refresh()

func _leave(index: int) -> void:
	if hovered == index:
		hovered = -1
		refresh()

func _active() -> bool:
	return host.session_active and host.state != null and host.state.phase == "battle" and not host.turn_forecast.is_empty()

func _mobile() -> bool:
	return host._is_portrait_mock_view() or host._use_landscape_pixel_battle()

func drag_at(point: Vector2, started: bool) -> void:
	var enemy = -1 if host._mobile_battle_drag_targets_actor() else host._mobile_battle_enemy_at_point(point)
	if started or enemy != drag_target:
		drag_target = enemy
		refresh()

func _selected_index() -> int:
	if host.mobile_battle_drag_active:
		return host.mobile_battle_drag_button_index
	var index = hovered
	if host.input_mode_manager.uses_focus_navigation():
		var owner = host.get_viewport().gui_get_focus_owner()
		if _mobile():
			return host.mobile_battle_card_buttons.find(owner)
		index = host.action_buttons.find(owner)
	elif _mobile():
		return host.mobile_battle_selected_card_index
	if index < 0 or index >= host.current_actions.size():
		return -1
	var action = host.current_actions[index]
	return int(action.arg) if action.cmd == "battle_card" else -1

func intent_for(index: int, enemy: Dictionary) -> Dictionary:
	if _intent_changes.has(index):
		return _intent_changes[index]
	return EnemyIntent.describe(host.turn_forecast, index, enemy)

func refresh() -> void:
	if not _active():
		hovered = -1
		enemy_hint = ""
		_intent_changes.clear()
		return
	var bar = host.pixel_turn_forecast_bar if host._use_landscape_pixel_battle() else host.turn_forecast_bar
	var index = _selected_index()
	var enemy = drag_target if host.mobile_battle_drag_active else -1
	var result = Forecast.predict_card(host.director, index, enemy)
	var card = {} if result.is_empty() else host.state.battle.hand[index]
	if not _mobile():
		host.desktop_battle_renderer.show_hand_detail(host, card)
	if result.is_empty():
		bar.clear_card()
	else:
		bar.show_card(card, _target_label(card, enemy), result, host.turn_forecast)
	var changes = EnemyIntent.compare(host.turn_forecast, result, host._battle_enemies())
	if changes != _intent_changes:
		_intent_changes = changes
		if _mobile():
			host.mobile_battle_renderer.refresh_intents(host)
		else:
			host.desktop_battle_renderer.refresh_intents(host)
	_show_enemy_changes(card, result)

func _target_label(card: Dictionary, index: int) -> String:
	if CardText.enemy_target(card) == "back_enemy" and host.director._living_enemy_indices_in_row("back").is_empty():
		return "後列なし"
	if index < 0:
		index = int(host.state.battle.get("selected_enemy_index", -1))
	var enemies = host.state.battle.enemies
	if index >= 0 and index < enemies.size():
		var enemy = enemies[index]
		var row = host._enemy_row_label(str(enemy.get("row", "front")))
		if host.director._card_uses_selected_enemy_target(card):
			return row + {"left": "左", "center": "中央", "right": "右"}.get(enemy.get("column", ""), "")
		if card.get("target") == "same_row":
			return row
	return host._card_target_badge(card).trim_prefix("対象:")

func _layout_markers() -> void:
	if not _active() or not _mobile():
		return
	# All positions are local to the battle panel. Leave the card and HUD clear.
	var top = 0.0 if host._is_portrait_mock_view() else host.landscape_battle_top_bar.get_rect().end.y
	var bottom = 0.0
	for button in host.mobile_battle_enemy_buttons:
		if button.visible:
			bottom = maxf(bottom, button.position.y + button.size.y * button.scale.y)
	var index = host.mobile_battle_selected_card_index
	if index >= 0 and host._is_portrait_mock_view() and not host.mobile_battle_drag_active:
		bottom = minf(bottom, host.mobile_battle_card_buttons[index].position.y)
	var front = Vector2(top + 6.0, bottom - 6.0)
	var back = front
	if not host.director._living_enemy_indices_in_row("back").is_empty():
		var middle = (top + bottom) * 0.5
		front.x = middle + 3.0
		back.y = middle - 3.0
	for slot in range(host.mobile_battle_enemy_visuals.size()):
		var badge = host.mobile_battle_enemy_visuals[slot].forecast
		if badge.visible:
			badge.place(host._is_portrait_mock_view(), front if slot < 3 else back, float(host.settings.get("text_scale", 1.0)))

func _show_enemy_changes(card: Dictionary, result: Dictionary) -> void:
	for visual in host.mobile_battle_enemy_visuals:
		visual.forecast.clear()
	var front = []
	var back = []
	var outcomes = result.get("enemies", [])
	var mobile = _mobile()
	var random_target = card.get("target") == "random_enemy" and result.get("immediate_uncertain", false)
	if random_target:
		front.append("攻撃対象はランダム。与ダメージは目安です。")
	else:
		for i in range(outcomes.size()):
			var enemy = host.state.battle.enemies[i]
			var after = outcomes[i]
			var block = int(enemy.get("block", 0))
			var slot = int(enemy.get("slot_index", i))
			var changes = []
			if after.hp != enemy.hp:
				changes.append("HP %d→%d" % [enemy.hp, after.hp])
			if after.block != block:
				changes.append("防御 %d→%d" % [block, after.block])
			if after.hp > 0:
				var statuses = host._ensure_dict(enemy.get("statuses", {}))
				for key in ["weak", "vulnerable"]:
					var previous = int(statuses.get(key, 0))
					var current = int(after.statuses.get(key, 0))
					if current != previous:
						changes.append("%s %d→%d" % [host.director.run_text.status_label_for_ui(key), previous, current])
			if changes.is_empty():
				continue
			if after.hp == 0 and enemy.hp > 0:
				changes[0] += " 撃破"
			if result.immediate_uncertain:
				changes[0] = "目安 " + changes[0]
			if slot < 0 or slot >= SLOT_LABELS.size():
				continue
			if mobile:
				host.mobile_battle_enemy_visuals[slot].forecast.show_change(enemy, after, "\n".join(changes))
			else:
				var row = front if slot < 3 else back
				row.append("%s %s" % [SLOT_LABELS[slot], " ".join(changes)])
	if mobile and not outcomes.is_empty():
		_layout_markers()
	var hint = "" if mobile else "　／　".join(front + back)
	if front.size() + back.size() > 3:
		hint = "　／　".join(front) + "\n" + "　／　".join(back)
	if hint != enemy_hint:
		enemy_hint = hint
		host._refresh_input_prompt()
