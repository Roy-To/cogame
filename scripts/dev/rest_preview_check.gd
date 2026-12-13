extends SceneTree

const Director = preload("res://scripts/core/run_director.gd")
const State = preload("res://scripts/core/run_state.gd")
const SLOT = 93

var failures = []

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
	scene.state = State.new()
	scene.director = Director.new()
	scene.director.setup(scene.state, SLOT, false)
	scene.director.rng.seed = 95
	scene.settings["text_scale"] = 1.3
	var state = scene.state
	_prepare(scene)
	state.hp = 52
	state.relics = ["shop_mist_lantern", "elite_old_key"]
	state.reward_choice_bonus = 1
	var before = state.to_dict()
	var rng = scene.director.rng.state
	for bounds in [Vector2i(1280, 720), Vector2i(540, 900)]:
		root.size = bounds
		DisplayServer.window_set_size(bounds)
		await process_frame
		scene._refresh_ui()
		await process_frame
		await process_frame
		var rows = scene.action_icon_label_visuals
		_expect(rows[0].detail.text.contains("52 → 70") and rows[0].detail.text.contains("+18"), "Missing capped recovery")
		_expect(rows[1].detail.text.contains("%d枚" % state.deck.size()), "Wrong number of removable cards")
		_expect(rows[2].detail.text.contains("5枚"), "Reward count must include both bonuses")
		_expect(scene.action_hint_label.text.contains("見送") and scene.action_hint_label.text.contains("削除"), "Missing cost of skipping")
		for i in range(3):
			var button = scene.action_buttons[i]
			_expect(rows[i].detail.is_visible_in_tree() and button.get_global_rect().encloses(rows[i].detail.get_global_rect()), "Clipped option %d at %s" % [i, bounds])
		var output = OS.get_environment("COGAME_REST_PREVIEW_DIR")
		if not output.is_empty():
			var path = "rest-%s-%d.png" % [OS.get_environment("COGAME_PIXEL_ART_PROTOTYPE"), bounds.x]
			_expect(root.get_texture().get_image().save_png(output.path_join(path)) == OK, "Rest screenshot failed")
	_expect(before == state.to_dict() and rng == scene.director.rng.state, "Preview changed state or RNG")
	scene.action_buttons[2].pressed.emit()
	_expect(state.phase == "card_reward" and state.pending_card_choices.size() == 5 and state.reward_choice_bonus == 0, "Actual reward differs from preview")
	var restored = State.new()
	var resumed = Director.new()
	resumed.setup(restored, SLOT, true)
	var card_id = func(card): return card.id
	_expect(restored.pending_card_choices.map(card_id) == state.pending_card_choices.map(card_id), "Continue rerolled rest rewards")
	_expect(restored.reward_choice_bonus == 0 and resumed.rng.state == scene.director.rng.state, "Continue restored spent bonus or changed RNG")
	scene.director.skip_card_reward()
	_expect(state.phase == "night_map" and state.night_nodes[0].cleared, "Passing must spend the rest")
	_expect(scene.director._reward_choice_count(3) == 4, "Single-use bonus applied twice or permanent bonus lost")

	_prepare(scene)
	state.reward_choice_bonus = 2
	scene.director.resolve_rest("delete")
	_expect(state.pending_delete_choices.size() == state.deck.size(), "Incorrect removal choices")
	scene.director.cancel_card_delete()
	_expect(state.phase == "night_map" and state.night_nodes[0].cleared and state.reward_choice_bonus == 2, "Cancelling removal must spend the rest but preserve bonuses")

	# Maximum HP, current HP, owns lantern, actual recovery.
	for sample in [[70, 52, true, 18], [70, 70, false, 0], [71, 1, false, 22], [70, 1, true, 42], [12, 1, false, 6]]:
		_prepare(scene)
		state.max_hp = sample[0]
		state.hp = sample[1]
		if sample[2]:
			state.relics = ["shop_mist_lantern"]
		var expected = sample[1] + sample[3]
		var label = scene._build_actions()[0].list_detail
		_expect(label.contains("%d → %d" % [state.hp, expected]), "Incorrect recovery preview for %s" % str(sample))
		scene.director.resolve_rest("heal")
		_expect(state.hp == expected and state.last_message.contains("HP +%d。" % sample[3]), "Incorrect actual HP or log for %s" % str(sample))
	scene.director.delete_saved_run(SLOT)
	scene.session_active = false
	scene.queue_free()
	await create_timer(0.25).timeout
	for message in failures:
		push_error(message)
	if failures.is_empty():
		print("REST_PREVIEW_OK")
	quit(0 if failures.is_empty() else 1)

func _prepare(scene) -> void:
	var data = scene.director.data
	var state = scene.state
	state.reset(data.run_config, data.starting_deck(), 2, {}, false)
	state.phase = "rest"
	state.current_node_index = 0
	state.night_nodes = [{"kind": "rest", "next": [1]}, {"kind": "combat"}]

func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
