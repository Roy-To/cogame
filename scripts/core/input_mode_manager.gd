extends RefCounted
class_name InputModeManager

const MODE_POINTER = "pointer"
const MODE_TOUCH = "touch"
const MODE_KEYBOARD = "keyboard"
const MODE_GAMEPAD = "gamepad"
const ACTIONS = ["game_confirm", "game_cancel", "game_context_previous", "game_context_next", "game_end_turn", "game_deck"]

var mode = MODE_POINTER

func ensure_actions() -> void:
	for action in ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.5)
	_add_key("game_confirm", KEY_ENTER)
	_add_key("game_confirm", KEY_SPACE)
	_add_joy_button("game_confirm", JOY_BUTTON_A)
	# Modal buttons use Godot's native press/release and toggle behavior.
	_add_joy_button("ui_accept", JOY_BUTTON_A)
	_add_key("game_cancel", KEY_ESCAPE)
	_add_joy_button("game_cancel", JOY_BUTTON_B)
	_add_key("game_context_previous", KEY_Q)
	_add_joy_button("game_context_previous", JOY_BUTTON_LEFT_SHOULDER)
	_add_key("game_context_next", KEY_E)
	_add_joy_button("game_context_next", JOY_BUTTON_RIGHT_SHOULDER)
	_add_key("game_end_turn", KEY_T)
	_add_joy_button("game_end_turn", JOY_BUTTON_Y)
	_add_key("game_deck", KEY_D)
	_add_joy_button("game_deck", JOY_BUTTON_X)

func observe(event: InputEvent) -> bool:
	var next_mode = mode
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		next_mode = MODE_TOUCH
	elif event is InputEventJoypadButton:
		next_mode = MODE_GAMEPAD
	elif event is InputEventJoypadMotion and absf(event.axis_value) >= 0.55:
		next_mode = MODE_GAMEPAD
	elif event is InputEventKey and event.pressed:
		next_mode = MODE_KEYBOARD
	elif event is InputEventMouseButton:
		next_mode = MODE_POINTER
	elif event is InputEventMouseMotion and event.relative.length_squared() >= 4.0:
		next_mode = MODE_POINTER
	if next_mode == mode:
		return false
	mode = next_mode
	return true

func uses_focus_navigation() -> bool:
	return mode in [MODE_KEYBOARD, MODE_GAMEPAD]

func prompt(battle: bool = false, story: bool = false) -> String:
	if mode == MODE_GAMEPAD:
		if battle:
			return "方向キー 手札選択　A 決定　LB/RB 敵切替　Y ターン終了　X デッキ"
		return "方向キー 選択　A 決定　B 戻る　" + ("LB/RB ページ移動　" if story else "") + "X デッキ"
	if mode == MODE_KEYBOARD:
		if battle:
			return "矢印キー 手札選択　Enter 決定　Q/E 敵切替　T ターン終了　D デッキ"
		return "矢印キー 選択　Enter 決定　Esc 戻る　" + ("Q/E ページ移動　" if story else "") + "D デッキ"
	return ""

func _add_key(action: String, keycode: Key) -> void:
	var event = InputEventKey.new()
	event.physical_keycode = keycode
	_add_event_once(action, event)

func _add_joy_button(action: String, button_index: JoyButton) -> void:
	var event = InputEventJoypadButton.new()
	event.button_index = button_index
	_add_event_once(action, event)

func _add_event_once(action: String, event: InputEvent) -> void:
	for existing in InputMap.action_get_events(action):
		if existing.as_text() == event.as_text():
			return
	InputMap.action_add_event(action, event)
