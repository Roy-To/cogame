extends SceneTree

const Director = preload("res://scripts/core/run_director.gd")
const State = preload("res://scripts/core/run_state.gd")

class SoundLog:
	var events = []
	func play(id, _volume, _pitch):
		events.append(id)

var failures = []

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.se_player = SoundLog.new()
	scene.settings["reduced_motion"] = true
	scene.session_active = true
	scene.title_overlay.visible = false
	scene.game_root.visible = true
	scene.state = State.new()
	scene.director = Director.new()
	scene.director.setup(scene.state, 90, false)
	scene.director.begin_new_run(false)
	if not _check_deck(scene):
		failures.append("Deck check did not complete")
	if not await _check_attack_order(scene):
		failures.append("Attack check did not complete")
	scene.director.delete_saved_run(90)
	scene.queue_free()
	await process_frame
	for message in failures:
		push_error(message)
	if failures.is_empty():
		print("DECK_FEEDBACK_OK")
	quit(0 if failures.is_empty() else 1)

func _check_deck(scene) -> bool:
	var state = scene.state
	var before = state.deck.duplicate(true)
	scene.director._open_card_upgrade("day", false)
	scene._refresh_ui()
	scene.deck_card_buttons[0].pressed.emit()
	if not scene.deck_preview_upgrade_card.visible or not scene.deck_preview_delete_button.visible:
		failures.append("Upgrade preview must show comparison and confirmation")
	scene.deck_preview_close_button.pressed.emit()
	if not scene.deck_overlay.visible or scene.deck_preview_overlay.visible:
		failures.append("Closing the comparison must keep the deck open")
	scene.deck_close_button.pressed.emit()
	if state.phase != "day" or state.deck != before or scene.deck_overlay.visible:
		failures.append("Cancelling upgrade must preserve the deck and return to day")

	scene.director._open_card_delete("day", false)
	scene._refresh_ui()
	var button = scene.deck_card_buttons[0]
	var choice = int(button.get_meta("deck_card")["_deck_choice_index"])
	before.remove_at(state.pending_delete_choices[choice])
	button.pressed.emit()
	if scene.deck_preview_upgrade_card.visible or not scene.deck_preview_delete_button.visible:
		failures.append("Delete preview must hide the upgrade comparison")
	scene.deck_preview_delete_button.pressed.emit()
	if state.deck != before or state.phase != "day" or scene.deck_overlay.visible:
		failures.append("Delete confirmation must remove only the selected card")

	scene.director._open_card_reward("day", false, 3, "normal")
	scene._refresh_ui()
	scene._show_card_reward_preview(0)
	scene.deck_preview_close_button.pressed.emit()
	if state.deck != before or scene.deck_preview_overlay.get_parent() != scene.deck_overlay:
		failures.append("Closing reward preview must restore the deck parent and leave the deck unchanged")
	scene._show_card_reward_preview(0)
	scene.deck_preview_reward_button.pressed.emit()
	if state.deck.size() != before.size() + 1 or state.phase != "day":
		failures.append("Confirmed reward should be granted once")
	return true

func _check_attack_order(scene) -> bool:
	scene.director.rng.seed = 420
	scene.director.debug_start_encounter_template("common_full_future_five")
	scene._refresh_ui()
	await process_frame
	scene.se_player.events.clear()
	var battle = scene.state.battle
	battle["enemy_attack_effect_serial"] = 1
	battle["hp_damage_serial"] = 1
	battle["last_hp_damage_side"] = "player"
	battle["pending_enemy_attack_effects"] = [
		{"source_slot_index": 0, "block_broken": true},
		{"source_slot_index": 1, "hp_damage": 2}
	]
	scene._refresh_ui()
	scene._refresh_ui()
	if not scene.se_player.events.is_empty() or not battle["pending_enemy_attack_effects"].is_empty():
		failures.append("Queued impacts must consume the queue and suppress early aggregate damage")
	await process_frame
	await process_frame
	var expected = ["se_enemy_attack", "se_block_break", "se_enemy_attack", "se_hp_damage_player"]
	if scene.se_player.events != expected:
		failures.append("Unexpected repeated or reordered impacts: %s" % str(scene.se_player.events))
	return true
