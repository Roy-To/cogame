extends SceneTree

const TestSaveSlot = preload("res://scripts/dev/test_save_slot.gd")

const SaveManagerClass = preload("res://scripts/core/save_manager.gd")

func _init() -> void:
	if not TestSaveSlot.valid_override("COGAME_AUTO_LOAD_SLOT"):
		quit(1)
		return
	var width = int(OS.get_environment("COGAME_CAPTURE_WIDTH")) if OS.has_environment("COGAME_CAPTURE_WIDTH") else 1600
	var height = int(OS.get_environment("COGAME_CAPTURE_HEIGHT")) if OS.has_environment("COGAME_CAPTURE_HEIGHT") else 1000
	if OS.get_environment("COGAME_CAPTURE_FRESH_SLOT") == "1" and OS.has_environment("COGAME_AUTO_LOAD_SLOT"):
		var capture_save_manager = SaveManagerClass.new()
		capture_save_manager.delete_save(int(OS.get_environment("COGAME_AUTO_LOAD_SLOT")))
	root.size = Vector2i(width, height)
	DisplayServer.window_set_size(Vector2i(width, height))
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	# The scene applies the saved window setting in _ready(). Reapply the capture
	# dimensions so landscape and portrait screenshots stay deterministic.
	root.size = Vector2i(width, height)
	DisplayServer.window_set_size(Vector2i(width, height))
	_capture.call_deferred()

func _capture() -> void:
	var scene = root.get_child(0)
	var history_scroll: ScrollContainer = null
	var capture_size = Vector2i(
		int(OS.get_environment("COGAME_CAPTURE_WIDTH")) if OS.has_environment("COGAME_CAPTURE_WIDTH") else 1600,
		int(OS.get_environment("COGAME_CAPTURE_HEIGHT")) if OS.has_environment("COGAME_CAPTURE_HEIGHT") else 1000
	)
	# Window size changes are asynchronous with the normal desktop display driver.
	# Reapply after one frame so the earlier settings load cannot win the race.
	await process_frame
	root.size = capture_size
	DisplayServer.window_set_size(capture_size)
	await process_frame
	root.size = capture_size
	if OS.get_environment("COGAME_CAPTURE_LAYOUT_DEBUG") == "1" and scene != null and scene.main_shell != null:
		for child in scene.main_shell.get_children():
			print("LAYOUT %d %s %s visible=%s min=%s size=%s" % [child.get_index(), child.name, child.get_class(), child.visible, child.custom_minimum_size, child.size])
		if scene.title_logo_rect != null:
			print("TITLE_LOGO visible=%s rect=%s texture=%s" % [scene.title_logo_rect.visible, scene.title_logo_rect.get_global_rect(), scene.title_logo_rect.texture])
	if OS.has_environment("COGAME_CAPTURE_HAND_SIZE") and scene != null and scene.state != null and scene.state.phase == "battle":
		var requested_hand_size = clampi(int(OS.get_environment("COGAME_CAPTURE_HAND_SIZE")), 1, 10)
		var hand = scene.state.battle.get("hand", []).duplicate(true)
		var source_hand = hand.duplicate(true)
		if not source_hand.is_empty():
			while hand.size() < requested_hand_size:
				hand.append(source_hand[hand.size() % source_hand.size()].duplicate(true))
			hand.resize(requested_hand_size)
			scene.state.battle["hand"] = hand
			scene._refresh_ui()
	if OS.has_environment("COGAME_CAPTURE_CARD_IDS") and scene != null and scene.state != null and scene.state.phase == "battle":
		var capture_hand = []
		for card_id in OS.get_environment("COGAME_CAPTURE_CARD_IDS").split(",", false):
			var card = scene.director.data.get_card(card_id.strip_edges())
			if not card.is_empty():
				capture_hand.append(card.duplicate(true))
		if not capture_hand.is_empty():
			scene.state.battle["hand"] = capture_hand
			scene._refresh_ui()
	if OS.has_environment("COGAME_CAPTURE_ENEMY_COUNT") and scene != null and scene.state != null and scene.state.phase == "battle":
		var requested_enemy_count = clampi(int(OS.get_environment("COGAME_CAPTURE_ENEMY_COUNT")), 1, 5)
		var source_enemies = scene.state.battle.get("enemies", [])
		if not source_enemies.is_empty():
			var capture_enemies = []
			var slot_order = [0, 1, 2, 3, 4]
			for enemy_index in range(requested_enemy_count):
				var enemy = source_enemies[enemy_index % source_enemies.size()].duplicate(true)
				enemy["slot_index"] = slot_order[enemy_index]
				enemy["row"] = "front" if enemy_index < 3 else "back"
				enemy["column"] = enemy_index if enemy_index < 3 else enemy_index - 3
				capture_enemies.append(enemy)
			scene.state.battle["enemies"] = capture_enemies
			scene.state.battle["selected_enemy_index"] = 0
			scene._refresh_ui()
	if OS.has_environment("COGAME_CAPTURE_CARD_FOCUS_INDEX") and scene != null and scene.state != null and scene.state.phase == "battle":
		scene._toggle_mobile_battle_card_focus(int(OS.get_environment("COGAME_CAPTURE_CARD_FOCUS_INDEX")))
	if OS.get_environment("COGAME_CAPTURE_STATUS_SAMPLE") == "1" and scene != null and scene.state != null and scene.state.phase == "battle":
		scene.state.hp = mini(scene.state.hp, 53)
		scene.state.battle["player_statuses"] = {"weak": 2, "vulnerable": 1}
		scene.state.battle["player_block"] = 7
		scene.state.battle["player_buffs"] = {
			"next_turn_energy_add": {"turns": 1, "amount": 1},
			"pursuit": {"turns": 2, "amount": 3}
		}
		var enemies = scene.state.battle.get("enemies", []).duplicate(true)
		if not enemies.is_empty():
			var enemy = enemies[0].duplicate(true)
			enemy["block"] = 8
			enemy["statuses"] = {"weak": 2, "vulnerable": 1}
			enemy["buffs"] = {"fury": {"turns": 2, "amount": 3}}
			enemies[0] = enemy
			scene.state.battle["enemies"] = enemies
		scene._refresh_ui()
		if OS.get_environment("COGAME_CAPTURE_ENEMY_STATUS_DETAIL") == "1":
			var enemy_visual = scene.mobile_battle_enemy_visuals[1] if scene.mobile_battle_enemy_visuals.size() > 1 else {}
			var enemy_status_buttons = enemy_visual.get("status_buttons", [])
			if not enemy_status_buttons.is_empty():
				scene._on_mobile_enemy_status_pressed(enemy_status_buttons[0])
		elif OS.get_environment("COGAME_CAPTURE_STATUS_DETAIL") == "1":
			scene._on_mobile_battle_status_pressed(0)
	if OS.has_environment("COGAME_CAPTURE_PILE_OVERLAY") and scene != null and scene.state != null and scene.state.phase == "battle":
		scene._on_battle_pile_button_pressed(OS.get_environment("COGAME_CAPTURE_PILE_OVERLAY"))
	var enemy_attack_capture = OS.get_environment("COGAME_CAPTURE_ENEMY_ATTACK_SEQUENCE")
	if enemy_attack_capture in ["1", "impact"] and scene != null and scene.state != null and scene.state.phase == "battle":
		scene._on_mobile_battle_end_turn_pressed()
		if enemy_attack_capture == "impact":
			await create_timer(0.38).timeout
	var damage_flash = OS.get_environment("COGAME_CAPTURE_DAMAGE_FLASH")
	if damage_flash != "" and scene != null and scene.state != null and scene.state.phase == "battle":
		scene.state.battle["hp_damage_serial"] = int(scene.state.battle.get("hp_damage_serial", 0)) + 1
		scene.state.battle["last_hp_damage_side"] = damage_flash
		scene.state.battle["last_hp_damage_enemy_index"] = int(scene.state.battle.get("selected_enemy_index", 0)) if damage_flash == "enemy" else -1
		scene._refresh_ui()
	var defeat_effect = OS.get_environment("COGAME_CAPTURE_DEFEAT_EFFECT")
	if defeat_effect != "" and scene != null and scene.state != null and scene.state.phase == "battle":
		for _settle_frame in range(8):
			await process_frame
		var defeat_enemies = scene.state.battle.get("enemies", [])
		if not defeat_enemies.is_empty():
			var defeat_enemy = defeat_enemies[int(scene.state.battle.get("selected_enemy_index", 0))]
			scene.state.enemy_defeat_effect_serial += 1
			scene.state.last_enemy_defeat_effect = {
				"enemy": defeat_enemy.get("data", {}),
				"enemy_index": int(scene.state.battle.get("selected_enemy_index", 0)),
				"slot_index": int(defeat_enemy.get("slot_index", 1)),
				"effect_kind": defeat_effect
			}
			scene._refresh_ui()
	if OS.get_environment("COGAME_CAPTURE_TUTORIAL") == "1" and scene != null and scene.state != null:
		scene.state.tutorial_mode = true
		scene.state.loop_index = 1
		scene._refresh_ui()
	if OS.get_environment("COGAME_CAPTURE_TURN_DANGER") == "1" and scene != null and scene.state != null and scene.state.phase == "battle":
		scene.state.hp = 1
		scene.state.st = 99
		scene.state.battle["energy"] = 3
		scene.state.battle["player_block"] = 0
		scene._refresh_ui()
	if OS.has_environment("COGAME_CAPTURE_BACKFLOW_TOTAL") and scene != null and scene.state != null:
		scene.state.tutorial_mode = false
		scene.state.loop_index = maxi(2, scene.state.loop_index)
		scene.state.backflow_total_count = maxi(0, int(OS.get_environment("COGAME_CAPTURE_BACKFLOW_TOTAL")))
		scene._refresh_ui()
	if OS.get_environment("COGAME_CAPTURE_HISTORY_SAMPLE") == "1" and scene != null and scene.state != null and scene.director != null:
		scene.state.run_mode = "normal"
		scene.state.retire_count = 2
		scene.director.run_history = [
			{"loop_index": 2, "run_mode": "normal", "group": "loop2", "ending_id": "ed_normal_clear", "ending_title": "NORMAL END", "active_play_seconds": 900.0, "battle_count": 20, "retire_count": 0},
			{"loop_index": 2, "run_mode": "normal", "group": "loop2", "ending_id": "ed_bad1", "ending_title": "BAD END", "active_play_seconds": 1200.0, "battle_count": 22, "retire_count": 2},
			{"loop_index": 3, "run_mode": "normal", "group": "loop3_plus", "ending_id": "ed_secret_margin", "ending_title": "SECRET END", "active_play_seconds": 720.0, "battle_count": 14, "retire_count": -1},
			{"loop_index": 3, "run_mode": "hard", "group": "loop3_plus", "ending_id": "ed_true_clear", "ending_title": "TRUE END", "active_play_seconds": 600.0, "battle_count": 12, "retire_count": 1}
		]
		if scene.state.phase == "ended":
			scene._refresh_ui()
			if scene.story_paginator.has_next():
				scene._change_story_page(1)
		else:
			scene._show_config_panel()
			scene._refresh_config_run_history()
			var scroll_node = scene.config_run_history_label.get_parent()
			while scroll_node != null and not (scroll_node is ScrollContainer):
				scroll_node = scroll_node.get_parent()
			history_scroll = scroll_node as ScrollContainer
	if OS.get_environment("COGAME_CAPTURE_ACHIEVEMENTS") == "1" and scene != null:
		scene._show_achievements_panel()
	if OS.has_environment("COGAME_CAPTURE_ADVENTURE_CHOICE_INDEX") and scene != null and scene.state != null:
		var choice_index = int(OS.get_environment("COGAME_CAPTURE_ADVENTURE_CHOICE_INDEX"))
		if scene.state.phase in ["event", "memory_choice", "final_choice"]:
			scene._on_mobile_adventure_choice_pressed(choice_index)
	for _frame in range(8):
		await process_frame
	if history_scroll != null:
		root.gui_release_focus()
		history_scroll.scroll_vertical = 650
		for _frame in range(4):
			await process_frame
	if OS.get_environment("COGAME_CAPTURE_SCROLL") == "bottom" and scene != null and scene.game_scroll != null:
		var scroll_bar = scene.game_scroll.get_v_scroll_bar()
		scene.game_scroll.scroll_vertical = int(scroll_bar.max_value)
		for _frame in range(4):
			await process_frame
	if OS.get_environment("COGAME_CAPTURE_ASSERT_LAYOUT") == "1" and not _assert_major_layout(scene):
		await _cleanup_and_quit(scene, 1)
		return
	var output = OS.get_environment("COGAME_CAPTURE_PATH") if OS.has_environment("COGAME_CAPTURE_PATH") else "/tmp/cogame_ui.png"
	var error = root.get_texture().get_image().save_png(output)
	if error != OK:
		push_error("Could not save UI screenshot: %s" % error_string(error))
		await _cleanup_and_quit(scene, 1)
		return
	print("UI screenshot: %s" % output)
	await _cleanup_and_quit(scene, 0)

func _cleanup_and_quit(scene, exit_code: int) -> void:
	if OS.get_environment("COGAME_CAPTURE_DELETE_SLOT") == "1" and scene != null and scene.director != null:
		var slot = scene.director.current_slot()
		if slot > SaveManagerClass.SLOT_COUNT and slot == int(OS.get_environment("COGAME_AUTO_LOAD_SLOT")):
			scene.director.delete_saved_run(slot)
	# The attack-impact fixture intentionally captures in the middle of an async
	# enemy sequence. Let its queued lunges finish before freeing Main, otherwise
	# Godot reports the suspended GDScript function states as leaked instances.
	if OS.get_environment("COGAME_CAPTURE_ENEMY_ATTACK_SEQUENCE") != "":
		await create_timer(5.0).timeout
	if scene != null and is_instance_valid(scene):
		scene.queue_free()
		# Frame counts can elapse before the mixer releases panel and card sounds.
		await create_timer(0.25).timeout
	quit(exit_code)

func _assert_major_layout(scene) -> bool:
	if scene == null:
		push_error("LAYOUT_QA: main scene is missing")
		return false
	# Controls use the stretched logical canvas while root.size is in physical
	# pixels. The full-rect Main control is the visible logical viewport.
	var viewport_rect = scene.get_global_rect()
	var controls = []
	_add_visible_control(controls, "title_overlay", scene.title_overlay)
	_add_visible_control(controls, "config_panel", scene.config_panel)
	_add_visible_control(controls, "achievements_panel", scene.achievements_panel)
	_add_visible_control(controls, "game_root", scene.game_root)
	_add_visible_control(controls, "header", scene.header_panel_node)
	_add_visible_control(controls, "scene_panel", scene.scene_panel_node)
	_add_visible_control(controls, "action_panel", scene.action_panel_node)
	_add_visible_control(controls, "battle_panel", scene.mobile_battle_panel)
	_add_visible_control(controls, "battle_top", scene.landscape_battle_top_bar)
	_add_visible_control(controls, "battle_bottom", scene.landscape_battle_bottom_dock)
	_add_visible_control(controls, "tutorial_overlay", scene.tutorial_overlay)
	_add_visible_control(controls, "tutorial_guide", scene.tutorial_guide_panel)
	_add_visible_control(controls, "delete_confirm", scene.delete_confirm_panel)
	_add_visible_control(controls, "config_tutorial_confirm", scene.config_tutorial_skip_confirm_panel)
	_add_visible_control(controls, "relic_detail", scene.relic_detail_overlay)
	_add_visible_control(controls, "deck_overlay", scene.deck_overlay)
	_add_visible_control(controls, "deck_preview", scene.deck_preview_overlay)
	_add_visible_control(controls, "battle_status_detail", scene.mobile_battle_status_detail_panel)
	if not scene.mobile_event_choice_preview.is_empty():
		_add_visible_control(controls, "mobile_event_preview", scene.mobile_event_choice_preview.get("panel"))
	if not scene.desktop_event_choice_preview.is_empty():
		_add_visible_control(controls, "desktop_event_preview", scene.desktop_event_choice_preview.get("panel"))
	if scene.state != null and scene.state.phase == "battle":
		for index in range(scene.mobile_battle_enemy_buttons.size()):
			_add_visible_control(controls, "enemy_%d" % index, scene.mobile_battle_enemy_buttons[index])
		for index in range(scene.mobile_battle_card_buttons.size()):
			_add_visible_control(controls, "card_%d" % index, scene.mobile_battle_card_buttons[index])
		_add_visible_control(controls, "energy", scene.mobile_battle_energy_label)
		_add_visible_control(controls, "draw", scene.mobile_battle_draw_pile_button)
		_add_visible_control(controls, "end_turn", scene.mobile_battle_end_turn_button)
		_add_visible_control(controls, "discard", scene.mobile_battle_discard_pile_button)
		_add_visible_control(controls, "exhaust", scene.mobile_battle_exhaust_pile_button)
	var ok = true
	for entry_variant in controls:
		var entry: Dictionary = entry_variant
		var rect: Rect2 = entry["control"].get_global_rect()
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			push_error("LAYOUT_QA: %s has an empty rect: %s" % [entry["name"], rect])
			ok = false
			continue
		if not _rect_contains_rect(viewport_rect, rect, 1.0):
			push_error("LAYOUT_QA: %s is outside %s: %s" % [entry["name"], viewport_rect, rect])
			ok = false
	if scene.state != null and scene.state.phase == "battle":
		ok = _assert_no_overlap("battle_top", scene.landscape_battle_top_bar, "battle_bottom", scene.landscape_battle_bottom_dock) and ok
		for index in range(scene.mobile_battle_enemy_buttons.size()):
			var enemy_button = scene.mobile_battle_enemy_buttons[index]
			if enemy_button != null and enemy_button.is_visible_in_tree():
				ok = _assert_no_overlap("enemy_%d" % index, enemy_button, "battle_top", scene.landscape_battle_top_bar) and ok
				ok = _assert_no_overlap("enemy_%d" % index, enemy_button, "battle_bottom", scene.landscape_battle_bottom_dock) and ok
		var dock_buttons = [
			["energy", scene.mobile_battle_energy_label],
			["draw", scene.mobile_battle_draw_pile_button],
			["end_turn", scene.mobile_battle_end_turn_button],
			["discard", scene.mobile_battle_discard_pile_button],
			["exhaust", scene.mobile_battle_exhaust_pile_button]
		]
		for left_index in range(dock_buttons.size()):
			for right_index in range(left_index + 1, dock_buttons.size()):
				ok = _assert_no_overlap(
					str(dock_buttons[left_index][0]), dock_buttons[left_index][1],
					str(dock_buttons[right_index][0]), dock_buttons[right_index][1]
				) and ok
	if ok:
		print("LAYOUT_QA_OK: %d major controls" % controls.size())
	return ok

func _add_visible_control(entries: Array, control_name: String, control) -> void:
	if control != null and control is Control and control.is_visible_in_tree():
		entries.append({"name": control_name, "control": control})

func _rect_contains_rect(outer: Rect2, inner: Rect2, tolerance: float) -> bool:
	return inner.position.x >= outer.position.x - tolerance \
		and inner.position.y >= outer.position.y - tolerance \
		and inner.end.x <= outer.end.x + tolerance \
		and inner.end.y <= outer.end.y + tolerance

func _assert_no_overlap(left_name: String, left, right_name: String, right) -> bool:
	if left == null or right == null or not (left is Control) or not (right is Control):
		return true
	if not left.is_visible_in_tree() or not right.is_visible_in_tree():
		return true
	var intersection = left.get_global_rect().intersection(right.get_global_rect())
	if intersection.size.x > 1.0 and intersection.size.y > 1.0:
		push_error("LAYOUT_QA: %s overlaps %s: %s" % [left_name, right_name, intersection])
		return false
	return true
