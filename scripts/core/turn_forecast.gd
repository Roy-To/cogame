extends RefCounted

static func predict(source) -> Dictionary:
	if not _in_battle(source):
		return {}
	var preview = Simulation.new(source)
	return preview.resolve()

static func predict_card(source, hand_index: int, enemy_index: int = -1) -> Dictionary:
	if not _in_battle(source) or hand_index < 0 or hand_index >= source.state.battle.get("hand", []).size():
		return {}
	return Simulation.new(source).resolve_card(hand_index, enemy_index)

static func _in_battle(source) -> bool:
	return source != null and source.state != null and source.state.phase == "battle" and not source.state.battle.is_empty()

# Run the same end-turn rules on a private state. Stop before a new hand, a reward
# or a defeat transition. Never open player storage or sample hidden rolls.
class ForecastEffects extends "res://scripts/core/battle_effects.gd":
	var attack := 0
	var blocked := 0
	var enemy_block := 0
	var enemy_actions := {}
	var _current_action := {}

	func apply_enemy_action(action_id: String, action_data: Dictionary) -> String:
		# Take the action after phase changes, before any hit consumes a modifier.
		var index = host._current_enemy_index()
		var attack_before = attack
		var blocked_before = blocked
		var block_before = enemy_block
		var hp_before = int(host.state.battle.get("enemy_hp", 0))
		_current_action = {
			"type": str(action_data.get("intent", "special")),
			"effects": [], "attacked": false
		}
		var base = super.apply_enemy_action(action_id, action_data)
		_current_action.base = base
		_current_action.attack = attack - attack_before
		_current_action.blocked = blocked - blocked_before
		_current_action.block = enemy_block - block_before
		_current_action.heal = maxi(0, int(host.state.battle.get("enemy_hp", 0)) - hp_before)
		enemy_actions[index] = _current_action
		_current_action = {}
		return base

	func apply_battle_effect(effect: Dictionary, actor_side: String, default_target_side: String, card: Dictionary = {}) -> void:
		if actor_side == "enemy" and not _current_action.is_empty():
			_current_action.effects.append(effect)
		super.apply_battle_effect(effect, actor_side, default_target_side, card)

	func deal_damage(attacker_side: String, target_side: String, amount: int, times: int) -> void:
		# A fully reduced hit queues no animation. It still counts as an attack.
		if attacker_side == "enemy" and target_side == "player" and not _current_action.is_empty():
			_current_action.attacked = true
		super.deal_damage(attacker_side, target_side, amount, times)

	func _queue_enemy_attack_effect(total_damage: int, blocked_damage: int, _hp_damage: int) -> void:
		attack += total_damage
		blocked += blocked_damage

	func change_block(side: String, amount: int) -> void:
		var before = int(host.state.battle.get("enemy_block", 0))
		super.change_block(side, amount)
		if side == "enemy":
			enemy_block += maxi(0, int(host.state.battle.get("enemy_block", 0)) - before)

class Simulation extends "res://scripts/core/run_director.gd":
	var _energy_gain := 0
	var _rolls := 0
	var _victory := false
	var _unknown_draw := false

	func _init(source) -> void:
		super(source.data, false)
		state = RunStateClass.new()
		state.from_dict(source.state.to_dict())
		battle_effects = ForecastEffects.new(self)
		rng.seed = 0

	func resolve_card(hand_index: int, enemy_index: int) -> Dictionary:
		var card = state.battle.hand[hand_index]
		if enemy_index != -1:
			if not _living_enemy_indices().has(enemy_index):
				return {"reason": enemy_target_blocked_reason(enemy_index, card)}
			select_enemy_target(enemy_index)
		var reason = battle_card_unavailable_reason(card)
		if not reason.is_empty():
			return {"reason": reason}
		var hp_before = _enemy_hp_total()
		var block_before = int(state.battle.get("player_block", 0))
		var rng_before = rng.state
		play_battle_card(hand_index)
		# The battle array keeps its indices even when survivors move to the front.
		# The enemy turn can consume Block and tick statuses. Preserve the
		# immediate state, including effects transferred after a lethal hit.
		var enemies = []
		for enemy in state.battle.enemies:
			enemies.append({
				"hp": int(enemy.hp),
				"block": int(enemy.get("block", 0)),
				"statuses": _ensure_dict(enemy.get("statuses", {})).duplicate()
			})
		var immediate_uncertain = _unknown_draw or _rolls > 0 or rng.state != rng_before
		var result = {
			"enemies": enemies,
			"damage": hp_before - _enemy_hp_total(),
			"block": int(state.battle.get("player_block", 0)) - block_before,
			"energy": state.battle.energy,
			"st": state.st,
			"rolls": _rolls,
			"hp": state.hp,
			"victory": _victory,
			"unknown_draw": _unknown_draw,
			"immediate_uncertain": immediate_uncertain,
			"uncertain": immediate_uncertain,
			"ending": {}
		}
		if state.phase == "battle":
			# Count only upcoming enemy attacks, but keep rolls triggered by the card.
			battle_effects = ForecastEffects.new(self)
			var ending = resolve()
			ending.uncertain = ending.uncertain or result.uncertain
			result.uncertain = ending.uncertain
			result.ending = ending
			result.after_combat = ending.after_combat
		else:
			result.after_combat = _project_aftermath()
		return result

	# Combat logs include overkill. Read the actual HP changes across all targets.
	func _enemy_hp_total() -> int:
		var total = 0
		for enemy in state.battle.enemies:
			total += int(enemy.hp)
		return total

	func resolve() -> Dictionary:
		var hp_before = state.hp
		var st_before = state.st
		var rng_before = rng.state
		end_battle_turn()
		for action in battle_effects.enemy_actions.values():
			action.text = run_text.projected_action_text(action)
			action.erase("effects")
		var result = {
			"attack": battle_effects.attack,
			"blocked": battle_effects.blocked,
			"enemy_block": battle_effects.enemy_block,
			"enemy_actions": battle_effects.enemy_actions,
			"hp_before": hp_before,
			"hp_after": state.hp,
			"lethal": state.hp <= 0,
			"st_before": st_before,
			"st_after": state.st,
			"st_gain": _energy_gain,
			"carried": int(state.battle.get("carried_energy", 0)),
			"rolls": _rolls,
			"unknown_draw": _unknown_draw,
			"uncertain": _unknown_draw or _rolls > 0 or rng.state != rng_before
		}
		result.after_combat = _project_aftermath()
		return result

	# This is the last operation on the simulation. Preserve the immediate and
	# turn-end snapshots above, and exclude rewards and defeat penalties.
	func _project_aftermath() -> Dictionary:
		var effects = _ensure_array(state.battle.get("after_combat_effects", []))
		if effects.is_empty():
			return {}
		var st = state.st
		var mp = state.mp
		var count = state.backflow_total_count
		var pending = state.pending_backflow_count
		battle_specials.apply_after_combat_effects(state.battle)
		var rolls = state.backflow_total_count - count
		# Only crossing the meter threshold spends 100 pressure.
		var thresholds = rolls
		for effect in effects:
			if _ensure_dict(effect).get("op") == "queue_backflow_roll":
				thresholds -= 1
		return {
			"st_gain": state.st - st + 100 * thresholds,
			"st_after": state.st,
			"rolls": rolls,
			"reserved": state.pending_backflow_count - pending,
			"mp_delta": state.mp - mp
		}

	func _draw_cards(count: int) -> void:
		# Split at the reshuffle boundary. Discard modifiers remain active until
		# the pile actually moves, and the forecast never shuffles with live RNG.
		while count > 0 and state.phase == "battle":
			var room = _current_player_hand_limit() - state.battle.hand.size()
			if room <= 0:
				return
			if state.battle.draw_pile.is_empty():
				if state.battle.discard_pile.is_empty():
					return
				state.battle.draw_pile = state.battle.discard_pile
				state.battle.discard_pile = []
			var batch = mini(count, mini(room, state.battle.draw_pile.size()))
			_mask_unknown_draws(state.battle.draw_pile, batch)
			super._draw_cards(batch)
			count -= batch

	# A known last card and piles with equivalent triggers are deterministic.
	# For mixed triggers keep the hand size, but never look at which card is on
	# top, even on a second draw or an indirect draw from an active power.
	func _mask_unknown_draws(pile: Array, count: int) -> void:
		if pile.size() < 2:
			return
		if count == pile.size() and pile.all(func(card): return card.get("on_draw_effects", []).is_empty()):
			# Every card is guaranteed. Canonical order also prevents a later
			# random discard on the simulation from revealing the hidden order.
			pile.sort_custom(func(a, b): return JSON.stringify(a) < JSON.stringify(b))
			return
		for key in ["on_draw_effects", "end_turn_effects", "passive_battle_mods"]:
			var common = pile[0].get(key, [])
			for card in pile:
				if card.get(key, []) != common:
					_unknown_draw = true
					for i in range(pile.size()):
						pile[i] = {}
					return

	func _clear_leftover_energy() -> void:
		var before = state.st
		var total = state.backflow_total_count
		super._clear_leftover_energy()
		_energy_gain = state.st - before + 100 * (state.backflow_total_count - total)

	func _flush_battle_backflows() -> void:
		# A roll could apply vulnerability. Keep the deterministic projection
		# and flag it as an estimate instead of exposing a future random event.
		_rolls += int(state.battle.get("pending_backflow_count", 0))
		state.battle["pending_backflow_count"] = 0

	func _begin_player_turn(_is_first_turn: bool = false) -> void:
		# No draw or random card selection. Only the scheduled upper bound is public.
		var limit = battle_specials.card_lock_limit()
		if limit > 0:
			var index = _current_enemy_index(false)
			if battle_effects.enemy_actions.has(index):
				battle_effects.enemy_actions[index].next_lock = limit

	func _handle_defeat(_source: String) -> void:
		state.phase = "ended"

	func _on_battle_victory() -> void:
		_victory = true
		state.phase = "ended"
