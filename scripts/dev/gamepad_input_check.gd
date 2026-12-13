extends SceneTree

const InputModeManager = preload("res://scripts/core/input_mode_manager.gd")

var failures = []

func _init() -> void:
	var manager = InputModeManager.new()
	manager.ensure_actions()
	for action in InputModeManager.ACTIONS:
		_expect(InputMap.has_action(action), "registered action %s" % action)
		_expect(not InputMap.action_get_events(action).is_empty(), "mapped action %s" % action)
	var joy = InputEventJoypadButton.new()
	joy.button_index = JOY_BUTTON_A
	joy.pressed = true
	_expect(manager.observe(joy), "gamepad event changes input mode")
	_expect(manager.mode == InputModeManager.MODE_GAMEPAD and manager.uses_focus_navigation(), "gamepad enables focus navigation")
	_expect(manager.prompt().contains("A 決定"), "gamepad prompt is available")
	_expect(not manager.prompt().contains("ターン終了") and manager.prompt(false, true).contains("LB/RB ページ移動"), "gamepad hints match story and regular actions")
	_expect(manager.prompt(true).contains("LB/RB 敵切替"), "battle prompt explains target switching")
	var key = InputEventKey.new()
	key.physical_keycode = KEY_ENTER
	key.pressed = true
	_expect(manager.observe(key) and manager.mode == InputModeManager.MODE_KEYBOARD, "keyboard mode is detected")
	_expect(manager.prompt(true).contains("Q/E 敵切替"), "keyboard battle prompt explains target switching")
	_expect(not manager.prompt().contains("Q/E") and manager.prompt(false, true).contains("Q/E ページ移動"), "keyboard page controls belong on story pages")
	if failures.is_empty():
		print("Gamepad input checks: ok")
		quit(0)
		return
	for failure in failures:
		push_error(str(failure))
	quit(1)

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
