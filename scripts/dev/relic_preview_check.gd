extends SceneTree

const Director = preload("res://scripts/core/run_director.gd")
const State = preload("res://scripts/core/run_state.gd")

var failures = []
var saves = []

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_process(false)
	scene.session_active = true
	scene.title_overlay.hide()
	scene.game_root.show()
	var state = State.new()
	var director = Director.new()
	scene.state = state
	scene.director = director
	director.setup(state, 92, false)
	director.save_completed.connect(func(ok): saves.append(ok))
	var data = director.data
	var bracelet = data.get_relic("boss3_blue_silver_bracelet")
	var ring = data.get_relic("boss3_scarlet_ring")
	state.reset(data.run_config, data.starting_deck(), 2, {}, false)
	state.day = 2
	state.pending_memory_boss = data.boss_for_day(state.day)
	state.hp = 43
	state.max_hp = 70
	state.relics = ["shared_rusted_whetstone"]
	scene.settings["text_scale"] = 1.3
	scene.input_mode_manager.mode = "gamepad"
	_offer(scene, [ring, bracelet], "__boss_memory__", false)
	_expect(scene._action_hint().contains("ボス") and director.narrative_text().contains("ボス"), "Boss reward not identified")
	var before = state.to_dict()
	var rng = director.rng.state
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(root.size)
	await process_frame
	scene._on_action_pressed(0)
	await process_frame
	await process_frame
	scene._hide_relic_detail_popup()
	scene.action_buttons[1].grab_focus()
	await _pad(JOY_BUTTON_A)
	if not scene.relic_detail_overlay.is_visible_in_tree():
		push_error("Choosing a relic must preview it before it is granted")
		quit(1)
		return
	var confirm = scene.relic_reward_button
	var close = scene.relic_detail_close_button
	var label = scene.relic_detail_forecast_label
	_expect(confirm.has_focus() and close.focus_mode != Control.FOCUS_NONE, "Relic confirmation must be keyboard accessible")
	_expect(label.text.contains("基礎EN 3→4") and label.text.contains("HP 43/70→53/80"), "Wrong immediate effect for bracelet")
	_expect(not scene.relic_purchase_button.visible, "Shop action leaked into reward")
	await _inspect(scene)
	await _pad(JOY_BUTTON_DPAD_DOWN)
	_expect(close.has_focus(), "Cannot focus reselect action")
	await _pad(JOY_BUTTON_DPAD_UP)
	_expect(confirm.has_focus(), "Cannot focus relic grant")
	await _pad(JOY_BUTTON_B)
	_expect(not scene.relic_detail_overlay.visible and scene.action_buttons[1].has_focus(), "Cancel did not restore focus")
	scene._on_action_pressed(0)
	_expect(label.text.contains("攻撃") and label.text.contains("+1→+2") and not label.text.contains("HP"), "Wrong stacked attack bonus")
	close.pressed.emit()
	_expect(state.to_dict() == before and director.rng.state == rng and saves.is_empty(), "Relic browsing changed state, RNG or save")
	scene._on_action_pressed(1)
	state.pending_relic_choices[1] = ring
	confirm.pressed.emit()
	_expect(state.phase == "relic_reward" and state.relics.size() == 1 and saves.is_empty(), "Granted a changed choice")
	# A restored reward may have only the id of each choice. Use the same catalog as the grant.
	_offer(scene, [{"id": ring.id}, {"id": bracelet.id}], "__boss_memory__", false)
	_expect(director.save_run() and director._load_saved_run(), "Cannot restore pending reward")
	saves.clear()
	scene._refresh_ui()
	_expect(scene.current_actions[1].list_title == bracelet.name, "Restored reward has no catalog name")
	scene.action_buttons[1].grab_focus()
	await _pad(JOY_BUTTON_A)
	await _pad(JOY_BUTTON_A)
	confirm.pressed.emit()
	_expect(state.phase == "memory_choice" and state.relics.back() == bracelet.id and saves == [true], "Incorrect boss reward transition or duplicate save")
	_expect(state.energy == 4 and state.hp == 53 and state.max_hp == 80, "Boss preview differs from granted effect")
	scene._show_relic_detail_popup(bracelet.id)
	_expect(not confirm.visible and not label.visible and close.text == "閉じる", "Reward controls leaked into owned relics")
	scene._hide_relic_detail_popup()
	state.reward_choice_bonus = 1
	_offer(scene, [data.get_relic("elite_old_key")], "__elite_card_reward__", true)
	_expect(scene._action_hint().contains("エリート"), "Elite reward not identified")
	scene._on_action_pressed(0)
	_expect(label.text.contains("4→5") and state.reward_choice_bonus == 1, "Preview omitted or consumed a choice bonus")
	confirm.pressed.emit()
	_expect(state.phase == "card_reward" and state.pending_card_choices.size() == 5, "Elite reward must lead to five cards")
	state.night_nodes = [{"kind": "treasure", "next": [1]}, {"kind": "rest", "next": []}]
	state.current_node_index = 0
	_offer(scene, [data.get_relic("shop_small_compass")], "night_map", true)
	_expect(scene._action_hint().contains("宝箱") and director.narrative_text().contains("宝箱"), "Treasure not identified")
	scene._on_action_pressed(0)
	_expect(not label.visible and scene.relic_detail_description_label.text.contains("不意打ち"), "Stale stats on passive relic")
	confirm.pressed.emit()
	_expect(state.phase == "night_map" and state.night_frontier == [1] and state.relics.has("shop_small_compass"), "Treasure did not advance the route")
	_offer(scene, [data.get_relic("boss6_magic_quill")], "__boss_memory__", false)
	scene._on_action_pressed(0)
	root.size = Vector2i(1280, 720)
	DisplayServer.window_set_size(root.size)
	await process_frame
	await process_frame
	_expect(scene.get_viewport_rect().encloses(close.get_global_rect()) and label.text.contains("4→5"), "Clipped high-level boss preview")
	close.pressed.emit()
	# Godot can retain the previous minimum size when a popup is rapidly reopened.
	state.phase = "shop"
	state.mp = 300
	state.shop_relic_offers = [data.get_relic("elite_iron_shoes"), data.get_relic("shop_blue_crystal")]
	scene._refresh_ui()
	for index in [8, 9]:
		scene._on_action_pressed(index)
		await process_frame
		await process_frame
		_expect(scene.relic_purchase_button.is_visible_in_tree() and _panel_rect(scene).encloses(close.get_global_rect()), "Shop controls outside reopened popup")
		close.pressed.emit()
	director.delete_saved_run(92)
	scene.session_active = false
	scene.queue_free()
	await create_timer(0.25).timeout
	for message in failures:
		push_error(message)
	if failures.is_empty():
		print("RELIC_PREVIEW_OK")
	quit(0 if failures.is_empty() else 1)

func _offer(scene, choices: Array, destination: String, advance: bool) -> void:
	scene.state.phase = "relic_reward"
	scene.state.pending_relic_choices = choices
	scene.state.pending_return_phase = destination
	scene.state.pending_advance_node = advance
	scene._refresh_ui()

func _panel_rect(scene) -> Rect2:
	return scene.relic_detail_overlay.find_children("*", "PanelContainer", false, false)[0].get_global_rect()

func _inspect(scene) -> void:
	for bounds in [Vector2i(1280, 720), Vector2i(540, 900)]:
		root.size = bounds
		DisplayServer.window_set_size(bounds)
		await process_frame
		await process_frame
		for control in [scene.relic_detail_icon, scene.relic_detail_forecast_label, scene.relic_reward_button, scene.relic_detail_close_button]:
			_expect(control.is_visible_in_tree() and scene.get_viewport_rect().encloses(control.get_global_rect()), "Clipped relic popup at %s" % bounds)
			_expect(_panel_rect(scene).encloses(control.get_global_rect()), "Relic action outside panel at %s" % bounds)
		var output = OS.get_environment("COGAME_RELIC_PREVIEW_DIR")
		if not output.is_empty():
			var path = "relic-%s-%d.png" % [OS.get_environment("COGAME_PIXEL_ART_PROTOTYPE"), bounds.x]
			_expect(root.get_texture().get_image().save_png(output.path_join(path)) == OK, "Relic screenshot failed")

func _pad(code: JoyButton) -> void:
	var event = InputEventJoypadButton.new()
	event.button_index = code
	event.pressed = true
	root.push_input(event, true)
	await process_frame
	event.pressed = false
	root.push_input(event, true)
	await process_frame
	await process_frame

func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
