extends "res://scripts/dev/card_input_fixture.gd"

var scene
var state

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var home = OS.get_environment("COGAME_TEST_HOME")
	if home.is_empty() or not OS.get_user_data_dir().simplify_path().begins_with(home.simplify_path() + "/"):
		push_error("Shop checks require an isolated test home")
		quit(1)
		return
	scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_process(false)
	scene.settings.reduced_motion = true
	state = scene.state
	for scale in [1.0, 1.3]:
		scene.settings.text_scale = scale
		await _resize(Vector2i(1280, 720))
		_setup()
		await _settle()
		var original = _metrics()
		var before = state.to_dict()
		var rng = scene.director.rng.state
		for bounds in [Vector2i(320, 340), Vector2i(320, 568), Vector2i(390, 844), Vector2i(540, 900), Vector2i(900, 1017)]:
			await _resize(bounds)
			scene.game_scroll.scroll_vertical = 0
			await _settle()
			_check_layout()
			_capture("top")
			await _show(11)
			_capture("bottom")
		await _resize(Vector2i(1280, 720))
		_expect(_metrics() == original, "Shop measurements changed after rotation")
		_expect(state.to_dict() == before and rng == scene.director.rng.state, "Layout changed play")
	await _check_controls()
	scene.session_active = false
	scene.queue_free()
	await create_timer(0.25).timeout
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("PORTRAIT_SHOP_OK")
	quit(0 if failures.is_empty() else 1)

func _setup() -> void:
	var data = scene.director.data
	state.reset(data.run_config, data.starting_deck(), 2, {}, false)
	state.phase = "shop"
	state.day_actions_left = 1
	state.mp = 52
	state.shop_card_offers = []
	for id in ["atk_heavy_strike", "skl_breath", "skl_row_screen", "pwr_repeating_night", "atk_three_slices", "atk_strike"]:
		state.shop_card_offers.append(data.get_card(id))
	state.shop_relic_offers = []
	for id in ["shop_old_photo", "shop_small_compass", "shop_mist_lantern"]:
		state.shop_relic_offers.append(data.get_relic(id))
	scene._refresh_ui()
	scene.game_scroll.scroll_vertical = 0

func _metrics() -> Array:
	return [scene.action_grid.columns, scene.action_card_reward_layout.card_grid.columns, scene.action_buttons[0].text,
			scene.action_buttons[0].custom_minimum_size, scene.action_buttons[11].get_theme_font_size("font_size"),
			scene.action_card_visuals[2].root.is_visible_in_tree(), scene.action_icon_label_visuals[8].root.is_visible_in_tree()]

func _check_layout() -> void:
	var context = "%s x%s" % [root.size, scene.settings.text_scale]
	var unit = float(root.size.x) / scene.get_viewport_rect().size.x
	_expect(scene.action_grid.columns == 1 and scene.action_card_reward_layout.card_grid.columns == 2, "Shop columns: " + context)
	_expect(not scene.action_scroll.get_v_scroll_bar().is_visible_in_tree(), "Nested shop scroller: " + context)
	var previous = []
	var shelf = scene.action_card_reward_layout.portrait_grid
	for i in 12:
		var button = scene.action_buttons[i]
		var rect = button.get_global_rect()
		var note = "%d at %s" % [i, context]
		_expect(button.is_visible_in_tree() and rect.size.y * unit >= 44, "Short shop item " + note)
		_expect(rect.position.x >= 0 and rect.end.x <= scene.get_viewport_rect().end.x, "Overflow in shop " + note)
		for other in previous:
			_expect(not other.intersects(rect), "Overlapping item " + note)
		previous.append(rect)
		if i in [0, 1, 8, 9, 10]:
			var row = scene.action_icon_label_visuals[i]
			_expect(row.root.is_visible_in_tree() and rect.grow(1).encloses(row.root.get_global_rect()), "Clipped row " + note)
			_expect(row.detail.get_theme_font_size("font_size") * unit >= 12.5 * scene.settings.text_scale, "Small row " + note)
			_expect("MP" in row.detail.text or "MP" in row.badge.text or "無料" in row.detail.text or "無料" in row.badge.text, "Missing price " + note)
		elif i == 11:
			_expect(button.get_theme_font_size("font_size") * unit >= 13 * scene.settings.text_scale, "Small exit label " + note)
		elif shelf.faces.has(i):
			var visual = shelf.faces[i]
			var price = visual.shop_price
			_expect(visual.root.is_visible_in_tree() and visual.root.size.x * unit > 125, "Small card " + note)
			_expect(price.is_visible_in_tree() and price.text == "MP %d" % scene.director.shop_card_cost(state.shop_card_offers[i - 2]), "Wrong price " + note)
			_expect(price.get_theme_font_size("font_size") * unit >= 11.5 * scene.settings.text_scale and price.get_line_count() == 1, "Small or wrapped price " + note)
			_expect(visual.name.get_line_count() == 1 and visual.type.get_line_count() == 1, "Wrapped heading " + note)
			_expect(visual.effect.get_content_height() <= visual.effect.size.y + 1 and visual.root.get_global_rect().grow(1).encloses(visual.effect.get_global_rect()), "Clipped effect " + note)
			_expect(price.get_global_rect().end.y <= visual.type.get_parent().get_parent().get_global_rect().position.y, "Price covered " + note)
		else:
			failures.append("Missing portrait face " + note)

func _capture(name: String) -> void:
	var path = OS.get_environment("COGAME_OPTIONS_DIR")
	if not path.is_empty() and root.size.x in [320, 390]:
		var file = "shelf-%s-%s-%dx%d-%d.png" % [OS.get_environment("COGAME_PIXEL_ART_PROTOTYPE"), name, root.size.x, root.size.y, roundi(scene.settings.text_scale * 100)]
		_expect(root.get_texture().get_image().save_png(path.path_join(file)) == OK, "Cannot capture shop")

func _show(index: int) -> void:
	var button = scene.action_buttons[index]
	scene.game_scroll.ensure_control_visible(button)
	await _settle()
	_expect(scene.get_viewport_rect().grow(1).encloses(button.get_global_rect()), "Cannot reach shop item %d" % index)

func _check_controls() -> void:
	await _resize(Vector2i(390, 844))
	_setup()
	await _settle()
	var before = state.to_dict()
	for index in [1, 2, 8, 11]:
		for gesture in ["cancel", "swipe", "scroll", "rotate"]:
			await _show(index)
			await _gesture(scene.action_buttons[index], gesture)
			if state.to_dict() != before or scene.relic_detail_overlay.visible or scene.deck_preview_overlay.visible:
				failures.append("%s activated shop item %d" % [gesture, index])
				return
	var last = scene.action_buttons[11]
	last.grab_focus()
	await _settle()
	scene.game_scroll.scroll_vertical = 0
	await _settle()
	_expect(not scene.get_viewport_rect().encloses(last.get_global_rect()), "Expected hidden shop exit")
	await _key(KEY_ENTER)
	_expect(state.to_dict() == before and scene.get_viewport_rect().grow(1).encloses(last.get_global_rect()), "Enter must reveal the exit first")
	for index in [2, 8]:
		await _show(index)
		var item = scene.action_buttons[index]
		var neighbor = scene.action_buttons[index + 1]
		var next_position = neighbor.position
		var price = scene.director.shop_card_cost(state.shop_card_offers[0]) if index == 2 else scene.director.shop_relic_cost(state.shop_relic_offers[0])
		var buy = scene.deck_preview_reward_button if index == 2 else scene.relic_purchase_button
		var mp = state.mp
		await _gesture(item, "tap")
		_expect(buy.is_visible_in_tree() and state.mp == mp, "Tap must open purchase confirmation")
		await _gesture(buy, "cancel")
		_expect(buy.is_visible_in_tree() and state.mp == mp, "Canceled touch spent MP")
		await _gesture(buy, "tap")
		_expect(not buy.is_visible_in_tree() and item.disabled and state.mp == mp - price, "Expected exactly one purchase")
		if index == 2:
			var visual = scene.action_card_reward_layout.portrait_grid.faces[index]
			_expect(not visual.root.is_visible_in_tree() and item.text.contains("売り切れ"), "Stale card left on shelf")
			_expect(neighbor.position == next_position, "Purchase moved the adjacent card")
			_capture("sold")
		else:
			_expect(scene.action_icon_label_visuals[index].title.text == "売り切れ", "Stale relic left on shelf")
	await _show(11)
	await _gesture(last, "tap")
	_expect(state.phase != "shop", "Fresh exit tap should leave shop")
