extends RefCounted
class_name PhaseCommandBus

const PhaseRegistry = preload("res://scripts/core/phase_registry.gd")

func execute(director, state, command: Dictionary) -> bool:
	if director == null or state == null:
		return false
	var command_id = str(command.get("cmd", ""))
	var argument = command.get("arg")
	match command_id:
		"event_choice": director.resolve_event_choice(int(argument))
		"day_action": director.perform_day_action(str(argument))
		"cancel_day_action": director.cancel_day_action()
		"shop": director.resolve_shop(str(argument))
		"night_node": director.enter_night_node(int(argument))
		"rest": director.resolve_rest(str(argument))
		"final": director.resolve_final_choice(bool(argument))
		"battle_card": director.play_battle_card(int(argument))
		"battle_end_turn": director.end_battle_turn()
		"select_enemy_target": director.select_enemy_target(int(argument))
		"pick_card": director.choose_card_reward(int(argument))
		"skip_card": director.skip_card_reward()
		"pick_relic": director.choose_relic_reward(int(argument))
		"delete_card": director.choose_card_delete(int(argument))
		"cancel_delete": director.cancel_card_delete()
		"upgrade_card": director.choose_card_upgrade(int(argument))
		"cancel_upgrade": director.cancel_card_upgrade()
		"memory": director.resolve_memory_choice(str(argument))
		_:
			return false
	return true

func legal_commands(director, state) -> Array:
	if director == null or state == null or not PhaseRegistry.has_phase(str(state.phase)):
		return []
	match str(state.phase):
		"event":
			return _indexed_commands("event_choice", _array(state.current_event.get("choices", [])).size())
		"day":
			var commands = []
			for action in ["walk", "nap", "chores", "shop", "book"]:
				if not state.day_actions_used.has(action):
					commands.append(_command("day_action", action))
			return commands
		"shop":
			return [_command("shop", "leave")]
		"night_map":
			var commands = []
			for index_variant in _available_night_nodes(state):
				commands.append(_command("night_node", int(index_variant)))
			return commands
		"rest":
			return [_command("rest", "heal"), _command("rest", "card"), _command("rest", "delete")]
		"final_choice":
			return [_command("final", true), _command("final", false)]
		"battle":
			var commands = []
			var energy = int(state.battle.get("energy", 0))
			var hand = _array(state.battle.get("hand", []))
			for index in range(hand.size()):
				var card = _dict(hand[index])
				var cost = int(card.get("cost", 0))
				if cost < 0 or cost <= energy:
					commands.append(_command("battle_card", index))
			commands.append(_command("battle_end_turn"))
			return commands
		"card_reward":
			var commands = _indexed_commands("pick_card", state.pending_card_choices.size())
			commands.append(_command("skip_card"))
			return commands
		"relic_reward":
			return _indexed_commands("pick_relic", state.pending_relic_choices.size())
		"card_delete":
			var commands = _indexed_commands("delete_card", state.pending_delete_choices.size())
			commands.append(_command("cancel_delete"))
			return commands
		"card_upgrade":
			var commands = _indexed_commands("upgrade_card", state.pending_upgrade_choices.size())
			commands.append(_command("cancel_upgrade"))
			return commands
		"memory_choice":
			return [_command("memory", "seal"), _command("memory", "touch"), _command("memory", "write")]
	return []

func _available_night_nodes(state) -> Array:
	var result = []
	var seen = {}
	for index_variant in _array(state.night_frontier):
		var index = int(index_variant)
		if index >= 0 and index < state.night_nodes.size() and not seen.has(index):
			result.append(index)
			seen[index] = true
	if result.is_empty():
		for index in range(state.night_nodes.size()):
			if bool(_dict(state.night_nodes[index]).get("available", false)):
				result.append(index)
	return result

func _indexed_commands(command_id: String, count: int) -> Array:
	var result = []
	for index in range(count):
		result.append(_command(command_id, index))
	return result

func _command(command_id: String, argument = null) -> Dictionary:
	var result = {"cmd": command_id}
	if argument != null:
		result["arg"] = argument
	return result

func _array(value) -> Array:
	return value if typeof(value) == TYPE_ARRAY else []

func _dict(value) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}
