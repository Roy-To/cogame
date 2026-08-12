extends RefCounted
class_name RunInvariantChecker

const PhaseRegistry = preload("res://scripts/core/phase_registry.gd")

func validate(state) -> Array:
	var errors = []
	if state == null:
		return ["state is null"]
	if not PhaseRegistry.has_phase(str(state.phase)):
		errors.append("unknown phase: %s" % str(state.phase))
	if state.max_hp <= 0:
		errors.append("max_hp must be positive")
	if state.hp < 0 or state.hp > state.max_hp:
		errors.append("hp out of range: %d/%d" % [state.hp, state.max_hp])
	if state.energy < 0:
		errors.append("base energy is negative")
	if state.day < 1 or state.day > 7:
		errors.append("day out of range: %d" % state.day)
	if state.phase == "battle":
		_validate_battle(state, errors)
	if not state.night_nodes.is_empty():
		_validate_night_route(state, errors)
	return errors

func _validate_battle(state, errors: Array) -> void:
	if typeof(state.battle) != TYPE_DICTIONARY or state.battle.is_empty():
		errors.append("battle phase has no battle payload")
		return
	var battle_energy = int(state.battle.get("energy", -1))
	var max_energy = int(state.battle.get("max_energy", 0))
	if battle_energy < 0:
		errors.append("battle energy out of range: %d/%d" % [battle_energy, max_energy])
	var enemies = _array(state.battle.get("enemies", []))
	if enemies.is_empty() or enemies.size() > 5:
		errors.append("battle enemy count out of range: %d" % enemies.size())
	var occupied_slots = {}
	for enemy_variant in enemies:
		var enemy = _dict(enemy_variant)
		if not bool(enemy.get("alive", true)) or int(enemy.get("hp", 0)) <= 0:
			continue
		var slot_index = int(enemy.get("slot_index", -1))
		if slot_index < 0 or slot_index > 4:
			errors.append("enemy slot out of range: %d" % slot_index)
		elif occupied_slots.has(slot_index):
			errors.append("duplicate enemy slot: %d" % slot_index)
		occupied_slots[slot_index] = true

func _validate_night_route(state, errors: Array) -> void:
	for index in range(state.night_nodes.size()):
		var node = _dict(state.night_nodes[index])
		for next_variant in _array(node.get("next", [])):
			var next_index = int(next_variant)
			if next_index < 0 or next_index >= state.night_nodes.size():
				errors.append("night route edge %d -> %d is out of range" % [index, next_index])
	for frontier_variant in _array(state.night_frontier):
		var frontier = int(frontier_variant)
		if frontier < 0 or frontier >= state.night_nodes.size():
			errors.append("night frontier index out of range: %d" % frontier)

func _array(value) -> Array:
	return value if typeof(value) == TYPE_ARRAY else []

func _dict(value) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}
