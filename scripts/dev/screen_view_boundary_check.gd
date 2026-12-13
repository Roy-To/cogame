extends SceneTree

const VIEW_PATHS = [
	"res://scripts/ui/views/title_screen_view.gd",
	"res://scripts/ui/views/config_screen_view.gd",
	"res://scripts/ui/views/day_screen_view.gd",
	"res://scripts/ui/views/story_screen_view.gd"
]

const BUILDERS = {
	"game_shell_builder": "game_root = MarginContainer.new()",
	"overlay_builder": "deck_overlay = ColorRect.new()",
	"title_builder": "title_overlay = ColorRect.new()",
	"config_builder": "config_overlay = ColorRect.new()",
	"mobile_panel_builder": "mobile_day_panel = Control.new()",
	"mobile_battle_builder": "mobile_battle_panel = Control.new()",
	"card_widgets": "static func attach_card_visual(",
	"landscape_hud_builder": "static func build_landscape_pixel_hud(",
	"ui_styles": "static func button_palette(",
	"ui_widgets": "func make_header_resource_chip(",
}

func _init() -> void:
	var failures = []
	var main_source = FileAccess.get_file_as_string("res://scripts/main.gd")
	for builder in BUILDERS:
		var path = "res://scripts/ui/builders/%s.gd" % builder
		var marker = BUILDERS[builder]
		if not FileAccess.file_exists(path) or not FileAccess.get_file_as_string(path).contains(marker):
			failures.append("missing construction in %s" % builder)
		if main_source.contains(marker):
			failures.append("construction leaked into main: %s" % builder)
	for path in VIEW_PATHS:
		if not ResourceLoader.exists(path):
			failures.append("missing view: %s" % path)
	for contract in [
		"title_screen_view.apply_responsive_layout(self)",
		"title_screen_view.refresh(self)",
		"config_screen_view.refresh_labels(self)",
		"config_screen_view.refresh_run_history(self)",
		"day_screen_view.render(self)",
		"story_screen_view.render(self)",
		"story_screen_view.body_text(self)"
	]:
		if main_source.find(contract) < 0:
			failures.append("main compatibility wrapper missing: %s" % contract)
	if main_source.find("var landscape = get_viewport_rect().size.x > get_viewport_rect().size.y") >= 0:
		failures.append("title responsive implementation leaked back into main")
	if main_source.find("var environment_hotspot = true") >= 0:
		failures.append("day screen rendering implementation leaked back into main")
	if main_source.find("var phase_title = {\"event\": \"EVENT\"") >= 0:
		failures.append("story screen rendering implementation leaked back into main")
	await _check_scene_wiring(failures)
	if failures.is_empty():
		print("Screen view boundary checks: ok")
		quit(0)
		return
	for failure in failures:
		push_error(failure)
	quit(1)

func _check_scene_wiring(failures: Array) -> void:
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	for overlay in [scene.title_overlay, scene.config_overlay, scene.deck_overlay, scene.tutorial_overlay]:
		if overlay == null or overlay.get_parent() != scene:
			failures.append("shared overlays must remain children of the scene")
	# Landscape HUDs have their own buttons and must not replace the header references.
	for button in [scene.deck_button, scene.title_button]:
		if button == null or not scene.header_panel_node.is_ancestor_of(button):
			failures.append("header buttons must stay in the header")
	_check_action(failures, scene.title_quick_new_button, scene._start_single_new_game)
	_check_action(failures, scene.title_quick_continue_button, scene._start_slot, [scene.SaveManagerClass.DEFAULT_SLOT, true])
	_check_action(failures, scene.title_quick_config_button, scene._show_config_panel)
	_check_action(failures, scene.title_achievements_button, scene._show_achievements_panel)
	_check_action(failures, scene.mobile_battle_end_turn_button, scene._on_mobile_battle_end_turn_pressed)
	scene.free()

func _check_action(failures: Array, button, handler: Callable, arguments: Array = []) -> void:
	var connections = button.pressed.get_connections() if button != null else []
	if connections.size() != 1:
		failures.append("expected one connection for %s" % handler.get_method())
		return
	var action: Callable = connections[0].callable
	if action.get_object() != handler.get_object() or action.get_method() != handler.get_method() or action.get_bound_arguments() != arguments:
		failures.append("incorrect button binding for %s" % handler.get_method())
