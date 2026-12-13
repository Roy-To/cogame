extends SceneTree

const TestSaveSlot = preload("res://scripts/dev/test_save_slot.gd")

const SaveManagerClass = preload("res://scripts/core/save_manager.gd")

func _init() -> void:
	if not TestSaveSlot.valid_override("COGAME_AUTO_LOAD_SLOT"):
		quit(1)
		return
	var slot = int(OS.get_environment("COGAME_AUTO_LOAD_SLOT")) if OS.has_environment("COGAME_AUTO_LOAD_SLOT") else 99
	SaveManagerClass.new().delete_save(slot)
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(root.size)
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(root.size)
	_run_check.call_deferred(scene, slot)

func _run_check(scene, slot: int) -> void:
	for _frame in range(8):
		await process_frame
	if scene.state == null or scene.state.phase != "battle":
		_fail("Battle phase was not initialized", slot)
		return
	var enemies = scene.state.battle.get("enemies", [])
	if enemies.is_empty():
		_fail("Battle has no target enemy", slot)
		return
	var strike = scene.director.data.get_card("atk_strike")
	if strike.is_empty():
		_fail("Starter strike card was not found", slot)
		return
	scene.state.battle["hand"] = [strike.duplicate(true)]
	scene.state.battle["energy"] = maxi(1, int(strike.get("cost", 1)))
	scene._refresh_ui()
	for _frame in range(4):
		await process_frame
	if scene.mobile_battle_card_buttons.is_empty() or not scene.mobile_battle_card_buttons[0].visible:
		_fail("Playable card control is missing", slot)
		return
	var enemy_button = null
	for candidate in scene.mobile_battle_enemy_buttons:
		if candidate.visible and not candidate.disabled and int(candidate.get_meta("enemy_index", -1)) == 0:
			enemy_button = candidate
			break
	if enemy_button == null:
		_fail("Playable enemy control is missing", slot)
		return
	var hand_before = scene.state.battle.get("hand", []).size()
	var energy_before = int(scene.state.battle.get("energy", 0))
	var hp_before = int(scene.state.battle.get("enemies", [])[0].get("hp", 0))
	scene._on_mobile_battle_card_drag_started(0)
	var drop_point = enemy_button.get_global_rect().get_center()
	scene._update_mobile_battle_card_drag(drop_point)
	scene._finish_mobile_battle_card_drag(drop_point)
	for _frame in range(4):
		await process_frame
	var hand_after = scene.state.battle.get("hand", []).size()
	var energy_after = int(scene.state.battle.get("energy", 0))
	var hp_after = int(scene.state.battle.get("enemies", [])[0].get("hp", 0))
	if hand_after != hand_before - 1:
		_fail("Dragged card was not removed from hand", slot)
		return
	if energy_after >= energy_before:
		_fail("Dragged card did not consume energy", slot)
		return
	if hp_after >= hp_before:
		_fail("Dragged attack card did not damage the enemy", slot)
		return
	scene.director.delete_saved_run(slot)
	# Allow the audio mixer to release stopped playback after the scene exits.
	scene.queue_free()
	await create_timer(0.25).timeout
	print("PIXEL_LANDSCAPE_CARD_INTERACTION_OK")
	quit()

func _fail(message: String, slot: int) -> void:
	SaveManagerClass.new().delete_save(slot)
	push_error(message)
	quit(1)
