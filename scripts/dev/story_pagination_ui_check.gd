extends SceneTree

const RunState = preload("res://scripts/core/run_state.gd")
const RunDirector = preload("res://scripts/core/run_director.gd")

func _init() -> void:
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	_run_check.call_deferred(scene)

func _run_check(scene) -> void:
	for _frame in range(3):
		await process_frame
	scene.session_active = true
	if scene.se_player != null:
		scene.se_player.queue_free()
		await process_frame
	scene.se_player = null
	scene.state = RunState.new()
	scene.director = RunDirector.new()
	scene.director.setup(scene.state, 74, false)
	scene.director.begin_new_run(true)
	scene.title_overlay.visible = false
	scene.game_root.visible = true
	scene.settings["repeat_run_assist"] = false
	scene.state.phase = "event"
	scene.state.current_event = {
		"id": "pagination_ui_fixture",
		"title": "ページ送り確認",
		"text": "一頁目。\n二頁目。\n三頁目。\n四頁目。",
		"choices": [
			{"id": "a", "label": "選択A", "effects": []},
			{"id": "b", "label": "選択B", "effects": []}
		]
	}
	scene._refresh_ui()
	await process_frame
	if scene.current_actions.size() != 1 or str(scene.current_actions[0].get("cmd", "")) != "story_reveal":
		_fail("new story page did not begin with progressive reveal")
		return
	scene._on_action_pressed(0)
	await process_frame
	if scene.current_actions.size() != 1 or str(scene.current_actions[0].get("cmd", "")) != "story_next":
		_fail("gameplay choices were visible before the final page")
		return
	# The ordinary desktop view does not render the inactive phone panel.
	# Rotate to it and verify the reader still presents the same page.
	if not scene.mobile_adv_panel.is_visible_in_tree():
		root.size = Vector2i(390, 844)
		DisplayServer.window_set_size(root.size)
		await process_frame
		await process_frame
	if not scene.scene_body_text.text.contains("1 / 2") or not scene.mobile_adv_body_text.text.contains("1 / 2"):
		_fail("desktop and mobile story surfaces do not share page progress")
		return
	scene._on_action_pressed(0)
	await process_frame
	if scene.current_actions.size() != 1 or str(scene.current_actions[0].get("cmd", "")) != "story_reveal":
		_fail("second page did not begin with progressive reveal")
		return
	scene._on_action_pressed(0)
	await process_frame
	if scene.current_actions.size() != 3:
		_fail("final page did not restore two choices and previous navigation")
		return
	if str(scene.current_actions[0].get("cmd", "")) != "event_choice" or str(scene.current_actions[2].get("cmd", "")) != "story_previous":
		_fail("final-page action ordering changed gameplay choice indices")
		return
	scene._on_action_pressed(2)
	await process_frame
	if scene.current_actions.size() != 1 or str(scene.current_actions[0].get("cmd", "")) != "story_reveal":
		_fail("previous page did not restart progressive reveal")
		return
	scene._on_action_pressed(0)
	await process_frame
	if scene.current_actions.size() != 1 or str(scene.current_actions[0].get("cmd", "")) != "story_next":
		_fail("returning to an earlier page did not gate choices again")
		return
	print("STORY_PAGINATION_UI_OK")
	scene.director = null
	scene.state = null
	scene.queue_free()
	for _frame in range(3):
		await process_frame
	quit(0)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
