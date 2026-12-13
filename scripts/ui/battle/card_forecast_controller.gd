extends RefCounted

const SLOT_LABELS = ["前左", "前中", "前右", "後左", "後右"]
const Forecast = preload("res://scripts/core/turn_forecast.gd")
const CardText = preload("res://scripts/core/card_text.gd")

var host
var hovered := -1
var drag_target := -1
var enemy_hint := ""

func _init(scene) -> void:
	host = scene

func bind_buttons() -> void:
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
	# Disabled buttons do not emit button_down. Inspect without enabling play.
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

func refresh() -> void:
	if not _active():
		hovered = -1
		enemy_hint = ""
		return
	var bar = host.pixel_turn_forecast_bar if host._use_landscape_pixel_battle() else host.turn_forecast_bar
	var index = _selected_index()
	var enemy = drag_target if host.mobile_battle_drag_active else -1
	var result = Forecast.predict_card(host.director, index, enemy)
	var card = {} if result.is_empty() else host.state.battle.hand[index]
	if not _mobile():
		host.desktop_battle_renderer.show_hand_detail(host, card)
	_show_enemy_changes(card, result)
	if result.is_empty():
		bar.clear_card()
		return
	bar.show_card(card, _target_label(card, enemy), result, host.turn_forecast)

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

func _show_enemy_changes(card: Dictionary, result: Dictionary) -> void:
	for visual in host.mobile_battle_enemy_visuals:
		visual.forecast.clear()
	var lines = []
	var outcomes = result.get("enemies", [])
	var mobile = _mobile()
	var random_target = card.get("target") == "random_enemy" and result.get("immediate_uncertain", false)
	if random_target:
		lines.append("攻撃対象はランダム。与ダメージは目安です。")
	else:
		for i in range(outcomes.size()):
			var enemy = host.state.battle.enemies[i]
			var after = outcomes[i]
			var block = int(enemy.get("block", 0))
			if enemy.hp == after.hp and block == after.block:
				continue
			var slot = int(enemy.get("slot_index", i))
			var changes = []
			if after.hp != enemy.hp:
				changes.append("HP %d→%d" % [enemy.hp, after.hp])
			if after.block != block:
				changes.append("防御 %d→%d" % [block, after.block])
			if after.hp == 0 and enemy.hp > 0:
				changes[0] += " 撃破"
			if result.immediate_uncertain:
				changes[0] = "目安 " + changes[0]
			if slot < 0 or slot >= SLOT_LABELS.size():
				continue
			if mobile:
				host.mobile_battle_enemy_visuals[slot].forecast.show_change(enemy, after, "\n".join(changes), host._is_portrait_mock_view())
			else:
				lines.append("%s %s" % [SLOT_LABELS[slot], " ".join(changes)])
	var hint = "" if mobile else "　／　".join(lines)
	if hint != enemy_hint:
		enemy_hint = hint
		host._refresh_input_prompt()
