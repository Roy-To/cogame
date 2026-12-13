extends RefCounted

static func predict(source) -> Dictionary:
	if source == null or source.state == null or source.state.phase != "battle" or source.state.battle.is_empty():
		return {}
	var preview = Simulation.new(source)
	return preview.resolve()

# Run the same end-turn rules on a private state. Stop before a draw, a reward
# or a defeat transition. Never open player storage or sample hidden rolls.
class ForecastEffects extends "res://scripts/core/battle_effects.gd":
	var attack := 0
	var blocked := 0
	var enemy_block := 0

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

	func _init(source) -> void:
		super(source.data, false)
		state = RunStateClass.new()
		state.from_dict(source.state.to_dict())
		battle_effects = ForecastEffects.new(self)
		rng.seed = 0

	func resolve() -> Dictionary:
		var hp_before = state.hp
		var st_before = state.st
		var rng_before = rng.state
		end_battle_turn()
		return {
			"attack": battle_effects.attack,
			"blocked": battle_effects.blocked,
			"enemy_block": battle_effects.enemy_block,
			"hp_before": hp_before,
			"hp_after": state.hp,
			"lethal": state.hp <= 0,
			"st_before": st_before,
			"st_after": state.st,
			"st_gain": _energy_gain,
			"carried": int(state.battle.get("carried_energy", 0)),
			"rolls": _rolls,
			"uncertain": _rolls > 0 or rng.state != rng_before
		}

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
		pass

	func _handle_defeat(_source: String) -> void:
		state.phase = "ended"

	func _on_battle_victory() -> void:
		state.phase = "ended"
