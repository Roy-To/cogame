extends SceneTree

const TestSaveSlot = preload("res://scripts/dev/test_save_slot.gd")

const SaveManagerClass = preload("res://scripts/core/save_manager.gd")
const WINDOW_SIZE = Vector2i(1280, 720)

var slot = 98

func _init() -> void:
	if not TestSaveSlot.valid_override("COGAME_JOURNEY_SLOT"):
		quit(1)
		return
	slot = int(OS.get_environment("COGAME_JOURNEY_SLOT")) if OS.has_environment("COGAME_JOURNEY_SLOT") else 98
	SaveManagerClass.new().delete_save(slot)
	root.size = WINDOW_SIZE
	DisplayServer.window_set_size(WINDOW_SIZE)
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	_run_journey.call_deferred(scene)

func _run_journey(scene) -> void:
	await _settle(scene)
	if scene.title_overlay == null or not scene.title_overlay.visible:
		_fail("Title overlay was not shown")
		return

	# Start through the same scene entry point used by the title screen.
	scene._start_slot_with_tutorial(slot, false, false)
	await _settle(scene)
	if scene.title_overlay.visible or scene.state == null:
		_fail("New run did not leave the title screen")
		return

	# Resolve the fixed opening event, take two real day actions, and resolve any
	# events they open until the night map appears.
	var preferred_day_actions = ["nap", "walk", "chores", "book"]
	var safety = 0
	while scene.state.phase != "night_map" and safety < 24:
		safety += 1
		match scene.state.phase:
			"event":
				if not _press_first_action(scene, "event_choice"):
					_fail("Opening/day event has no enabled choice")
					return
			"day":
				var pressed = false
				for action_id in preferred_day_actions:
					if not scene.state.day_actions_used.has(action_id) and _press_action(scene, "day_action", action_id):
						pressed = true
						break
				if not pressed:
					pressed = _press_first_action(scene, "day_action")
				if not pressed:
					_fail("Day phase has no enabled action")
					return
			_:
				_fail("Unexpected phase before night map: %s" % scene.state.phase)
				return
		await _settle(scene)
	if scene.state.phase != "night_map":
		_fail("Day actions did not reach the night map")
		return
	if scene.state.day_actions_used.is_empty():
		_fail("Night map was reached without recording a day action")
		return

	# Follow available nodes using the visible action model until a combat node
	# starts. Day 1 normally starts with combat; the loop also handles event/rest
	# nodes so the check remains stable if the route template changes.
	safety = 0
	while scene.state.phase != "battle" and safety < 16:
		safety += 1
		match scene.state.phase:
			"night_map":
				var node_action = _find_night_combat_action(scene)
				if node_action < 0:
					node_action = _find_action(scene, "night_node")
				if node_action < 0:
					_fail("Night map has no enabled node")
					return
				scene._on_action_pressed(node_action)
			"event":
				if not _press_first_action(scene, "event_choice"):
					_fail("Night event has no enabled choice")
					return
			"rest":
				if not _press_action(scene, "rest", "heal"):
					_fail("Rest node cannot be resolved")
					return
			"card_reward":
				scene.director.skip_card_reward()
				scene.director.save_run()
				scene._refresh_ui()
			"relic_reward":
				if scene.state.pending_relic_choices.is_empty():
					_fail("Relic reward has no choice")
					return
				scene.director.choose_relic_reward(0)
				scene.director.save_run()
				scene._refresh_ui()
			_:
				_fail("Unexpected phase while seeking combat: %s" % scene.state.phase)
				return
		await _settle(scene)
	if scene.state.phase != "battle":
		_fail("Night route did not start a battle")
		return

	var hand_before = scene.state.battle.get("hand", []).size()
	var energy_before = int(scene.state.battle.get("energy", 0))
	var played_before = int(scene.state.battle.get("played_this_turn", 0))
	var card_action = _find_action(scene, "battle_card")
	if card_action < 0:
		_fail("Battle has no enabled playable card")
		return
	scene._on_action_pressed(card_action)
	await _settle(scene)
	if scene.state.phase != "battle":
		_fail("Playing one card unexpectedly left battle")
		return
	var hand_after = scene.state.battle.get("hand", []).size()
	var played_after = int(scene.state.battle.get("played_this_turn", 0))
	if played_after <= played_before:
		_fail("Battle card action was not recorded")
		return
	# Draw effects may replace the consumed card immediately, so equal hand size
	# is valid. A larger hand still proves the card resolved through its effect.
	if hand_after > hand_before + 3:
		_fail("Battle card produced an implausible hand-size jump")
		return
	if int(scene.state.battle.get("energy", 0)) > energy_before:
		_fail("Battle card increased energy unexpectedly")
		return

	# Finish through the existing debug victory hook, then acquire a reward via
	# the same preview and confirmation handlers used by the reward UI.
	scene.director.debug_win_battle()
	scene.director.save_run()
	scene._refresh_ui()
	await _settle(scene)
	if scene.state.phase != "card_reward" or scene.state.pending_card_choices.is_empty():
		_fail("Battle victory did not open a card reward")
		return
	var deck_before_reward = scene.state.deck.size()
	var reward_action = _find_action(scene, "pick_card")
	if reward_action < 0:
		_fail("Card reward has no enabled choice")
		return
	scene._on_action_pressed(reward_action)
	await process_frame
	if scene.card_reward_preview_choice < 0 or not scene.deck_preview_overlay.visible:
		_fail("Card reward preview did not open")
		return
	scene._confirm_card_reward_selection()
	await _settle(scene)
	if scene.state.deck.size() != deck_before_reward + 1:
		_fail("Confirmed reward was not added to the deck")
		return
	if scene.state.phase != "night_map":
		_fail("Card reward did not return to the night map")
		return

	var saved_phase = scene.state.phase
	var saved_day = scene.state.day
	var saved_deck_size = scene.state.deck.size()
	var saved_frontier = scene.state.night_frontier.duplicate(true)
	if not scene.director.save_run():
		_fail("Journey save failed")
		return

	# Recreate the scene and continue the same slot to verify persisted journey
	# state, not merely in-memory state.
	root.remove_child(scene)
	scene.free()
	var restored_scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(restored_scene)
	await _settle(restored_scene)
	if restored_scene.title_overlay == null or not restored_scene.title_overlay.visible:
		_fail("Restored scene did not begin at title")
		return
	restored_scene._start_slot_with_tutorial(slot, true, false)
	await _settle(restored_scene)
	if restored_scene.state.phase != saved_phase:
		_fail("Restored phase differs: %s != %s" % [restored_scene.state.phase, saved_phase])
		return
	if restored_scene.state.day != saved_day or restored_scene.state.deck.size() != saved_deck_size:
		_fail("Restored day/deck state differs from saved state")
		return
	if restored_scene.state.night_frontier != saved_frontier:
		_fail("Restored night frontier differs from saved state")
		return
	restored_scene.director.delete_saved_run(slot)
	print("RELEASE_JOURNEY_OK")
	quit()

func _settle(scene) -> void:
	await process_frame
	root.size = WINDOW_SIZE
	DisplayServer.window_set_size(WINDOW_SIZE)
	await process_frame
	root.size = WINDOW_SIZE
	if scene != null and is_instance_valid(scene):
		scene._refresh_ui()
	for _frame in range(2):
		await process_frame

func _find_action(scene, command: String, argument: String = "") -> int:
	for index in range(scene.current_actions.size()):
		var action = scene.current_actions[index]
		if bool(action.get("disabled", false)) or str(action.get("cmd", "")) != command:
			continue
		if argument == "" or str(action.get("arg", "")) == argument:
			return index
	return -1

func _press_action(scene, command: String, argument: String = "") -> bool:
	var index = _find_action(scene, command, argument)
	if index < 0:
		var reveal_index = _find_action(scene, "story_reveal")
		if reveal_index >= 0:
			scene._on_action_pressed(reveal_index)
			index = _find_action(scene, command, argument)
	if index < 0:
		return false
	scene._on_action_pressed(index)
	return true

func _press_first_action(scene, command: String) -> bool:
	return _press_action(scene, command)

func _find_night_combat_action(scene) -> int:
	for index in range(scene.current_actions.size()):
		var action = scene.current_actions[index]
		if bool(action.get("disabled", false)) or str(action.get("cmd", "")) != "night_node":
			continue
		var node_index = int(action.get("arg", -1))
		if node_index >= 0 and node_index < scene.state.night_nodes.size():
			if str(scene.state.night_nodes[node_index].get("kind", "")) == "combat":
				return index
	return -1

func _fail(message: String) -> void:
	SaveManagerClass.new().delete_save(slot)
	push_error(message)
	quit(1)
