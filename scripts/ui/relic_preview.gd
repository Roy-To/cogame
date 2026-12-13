extends RefCounted

const Director = preload("res://scripts/core/run_director.gd")
const State = preload("res://scripts/core/run_state.gd")
const BONUSES = {
	"attack_damage_add": "攻撃ダメージ",
	"block_card_block_add": "スキルの防御",
	"battle_start_block_add": "戦闘開始時の防御",
	"battle_end_heal_add": "戦闘終了時の回復",
	"battle_end_mp_add": "戦闘終了時のMP",
	"common_win_mp_add": "通常戦勝利時のMP",
	"skill_play_heal_add": "スキル使用時の回復"
}

var pending = {}
var source_button: Button

func open(host, index: int) -> void:
	if host.relic_detail_overlay.visible:
		return
	pending = _preview(host, index)
	if pending.is_empty():
		return
	source_button = host.action_buttons[index]
	# Let the centered container measure every action before it becomes visible.
	host.relic_detail_forecast_label.text = pending.summary
	host.relic_detail_forecast_label.visible = not pending.summary.is_empty()
	host.relic_detail_close_button.text = "選び直す"
	host.relic_reward_button.show()
	host._show_relic_detail_popup(pending.offer.id)
	host._play_se("se_ui_panel_open", -3.0, 0.02)
	if host.input_mode_manager.uses_focus_navigation():
		host.relic_reward_button.grab_focus()

func close(host) -> void:
	pending.clear()
	host.relic_detail_forecast_label.hide()
	host.relic_reward_button.hide()
	host.relic_detail_close_button.text = "閉じる"
	if is_instance_valid(source_button) and source_button.is_visible_in_tree() and host.input_mode_manager.uses_focus_navigation():
		source_button.grab_focus()
	source_button = null

func confirm(host) -> void:
	if pending.is_empty():
		return
	var index = pending.index
	var valid = host.relic_detail_id == pending.offer.id and pending == _preview(host, index)
	host._hide_relic_detail_popup()
	if valid:
		host._perform_action({"cmd": "pick_relic", "arg": str(index)})
	else:
		host._refresh_ui()

func _preview(host, index: int) -> Dictionary:
	var state = host.state
	if state == null or host.director == null or state.phase != "relic_reward":
		return {}
	if index < 0 or index >= state.pending_relic_choices.size():
		return {}
	var offer = host._ensure_dict(state.pending_relic_choices[index])
	var id = str(offer.get("id", ""))
	var relic = host.director.data.get_relic(id)
	if relic.is_empty():
		return {}
	# Apply only the grant on a private copy, without advancing the node or rolling the next reward.
	var copy = Director.new(host.director.data, false)
	copy.state = State.new()
	copy.state.from_dict(state.to_dict())
	if not copy._grant_relic(id):
		return {}
	return {
		"index": index, "offer": offer.duplicate(true), "destination": state.pending_return_phase,
		"advance": state.pending_advance_node, "summary": _summary(host.director, copy, relic.get("passive", {}))
	}

func _summary(before, after, passive: Dictionary) -> String:
	var lines = []
	var a = before.state
	var b = after.state
	if a.energy != b.energy:
		lines.append("基礎EN %d→%d" % [a.energy, b.energy])
	if a.max_hp != b.max_hp or a.hp != b.hp:
		lines.append("HP %d/%d→%d/%d" % [a.hp, a.max_hp, b.hp, b.max_hp])
	if passive.has("card_reward_choice_add"):
		lines.append("次のカード報酬 %d→%d枚" % [before.preview_reward_choice_count(), after.preview_reward_choice_count()])
	for key in BONUSES:
		if not passive.has(key):
			continue
		var old = before._relic_bonus_total(key)
		var new_bonus = after._relic_bonus_total(key)
		if old != new_bonus:
			lines.append("%s %+d→%+d" % [BONUSES[key], old, new_bonus])
	return "\n".join(lines)
