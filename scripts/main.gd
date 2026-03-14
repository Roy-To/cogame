extends Control

const RunState = preload("res://scripts/core/run_state.gd")
const RunDirector = preload("res://scripts/core/run_director.gd")

var state
var director

var status_text: RichTextLabel
var narrative_text: RichTextLabel
var deck_text: RichTextLabel
var phase_label: Label
var log_text: RichTextLabel
var footer_label: Label
var action_buttons: Array[Button] = []
var current_actions: Array = []

func _ready() -> void:
	state = RunState.new()
	director = RunDirector.new()
	director.setup(state)
	_build_ui()
	_refresh_ui()

func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var background := ColorRect.new()
	background.color = Color("101726")
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var root := MarginContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("margin_left", 24)
	root.add_theme_constant_override("margin_top", 24)
	root.add_theme_constant_override("margin_right", 24)
	root.add_theme_constant_override("margin_bottom", 24)
	add_child(root)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 16)
	root.add_child(layout)

	var title := Label.new()
	title.text = "CoGame: Dream Roguelike Prototype"
	title.add_theme_font_size_override("font_size", 28)
	layout.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "昼は生活、夜は夢のダンジョン。既存フォルダから復元した Godot プロトタイプ。"
	subtitle.modulate = Color("c7d2fe")
	layout.add_child(subtitle)

	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 16)
	layout.add_child(columns)

	status_text = _make_panel(columns, "Run Status")
	narrative_text = _make_panel(columns, "Scene")
	deck_text = _make_panel(columns, "Deck")

	var action_panel := PanelContainer.new()
	action_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(action_panel)

	var action_box := VBoxContainer.new()
	action_box.add_theme_constant_override("separation", 12)
	action_box.custom_minimum_size = Vector2(0, 140)
	action_panel.add_child(action_box)

	phase_label = Label.new()
	phase_label.add_theme_font_size_override("font_size", 20)
	action_box.add_child(phase_label)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	action_box.add_child(grid)

	for i in range(8):
		var button := Button.new()
		button.custom_minimum_size = Vector2(220, 44)
		button.visible = false
		button.pressed.connect(_on_action_pressed.bind(i))
		grid.add_child(button)
		action_buttons.append(button)

	var log_panel := PanelContainer.new()
	log_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(log_panel)

	var log_box := VBoxContainer.new()
	log_panel.add_child(log_box)

	var log_title := Label.new()
	log_title.text = "Recent Log"
	log_box.add_child(log_title)

	log_text = RichTextLabel.new()
	log_text.fit_content = false
	log_text.scroll_active = true
	log_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_text.custom_minimum_size = Vector2(0, 180)
	log_box.add_child(log_text)

	footer_label = Label.new()
	footer_label.modulate = Color("93c5fd")
	layout.add_child(footer_label)

func _make_panel(parent: Node, title_text: String) -> RichTextLabel:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)

	var title := Label.new()
	title.text = title_text
	title.add_theme_font_size_override("font_size", 18)
	box.add_child(title)

	var content := RichTextLabel.new()
	content.fit_content = false
	content.scroll_active = true
	content.custom_minimum_size = Vector2(0, 260)
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(content)
	return content

func _refresh_ui() -> void:
	status_text.text = director.status_text()
	narrative_text.text = director.narrative_text() + "\n\n" + state.last_message
	deck_text.text = director.deck_text()
	log_text.text = director.log_text()
	phase_label.text = _phase_title(state.phase)
	footer_label.text = "復元した断片: 昼行動(散歩/読書/昼寝/夢日記), 夜ノード(?/rest/normal/elite/boss), 休憩所, Day3/6ボス報酬, Day7終了"
	_render_actions()

func _render_actions() -> void:
	current_actions = _build_actions()
	for i in range(action_buttons.size()):
		var button := action_buttons[i]
		if i < current_actions.size():
			var item: Dictionary = current_actions[i]
			button.visible = true
			button.text = item.get("label", "Action")
			button.disabled = item.get("disabled", false)
		else:
			button.visible = false

func _build_actions() -> Array:
	match state.phase:
		"day":
			return [
				_action("散歩", "day_action", "walk", state.day_action_taken),
				_action("読書", "day_action", "reading", state.day_action_taken),
				_action("昼寝", "day_action", "nap", state.day_action_taken),
				_action("夢日記ショップ", "day_action", "shop", state.day_action_taken),
				_action("夜へ進む", "start_night", "", not state.day_action_taken)
			]
		"shop":
			return [
				_action("カード追加", "shop", "card"),
				_action("レリック取得", "shop", "relic"),
				_action("カード削除", "shop", "delete"),
				_action("店を出る", "shop", "leave")
			]
		"night_map":
			var actions: Array = []
			for i in range(state.night_nodes.size()):
				var node: Dictionary = state.night_nodes[i]
				var disabled: bool = i != state.current_node_index
				var prefix := "[今] " if i == state.current_node_index else "[済] " if i < state.current_node_index else "[先] "
				actions.append(_action(prefix + _node_label(node.get("kind", "normal")), "night_node", str(i), disabled))
			return actions
		"night_rest":
			return [
				_action("休息 30%回復", "rest", "heal"),
				_action("カード削除", "rest", "delete"),
				_action("カード3択", "rest", "card"),
				_action("睡眠", "rest", "sleep")
			]
		"card_reward":
			var reward_actions: Array = []
			for i in range(state.pending_card_choices.size()):
				var card: Dictionary = state.pending_card_choices[i]
				reward_actions.append(_action("[%s] %s" % [card.get("rarity", "common"), card.get("name", "Unknown")], "pick_card", str(i)))
			reward_actions.append(_action("見送る", "skip_card", ""))
			return reward_actions
		"card_delete":
			var delete_actions: Array = []
			for i in range(state.pending_delete_choices.size()):
				var deck_index: int = state.pending_delete_choices[i]
				var card_to_delete: Dictionary = state.deck[deck_index]
				delete_actions.append(_action("削除: %s" % card_to_delete.get("name", "Unknown"), "delete_card", str(i)))
			delete_actions.append(_action("やめる", "cancel_delete", ""))
			return delete_actions
		"ended":
			return [_action("最初からやり直す", "new_run", "")]
		_:
			return []

func _action(label: String, cmd: String, arg: String, disabled: bool = false) -> Dictionary:
	return {"label": label, "cmd": cmd, "arg": arg, "disabled": disabled}

func _on_action_pressed(index: int) -> void:
	if index >= current_actions.size():
		return
	var item: Dictionary = current_actions[index]
	match item.get("cmd", ""):
		"day_action":
			director.perform_day_action(item.get("arg", ""))
		"start_night":
			director.start_night()
		"shop":
			director.resolve_shop(item.get("arg", ""))
		"night_node":
			director.enter_night_node(int(item.get("arg", "0")))
		"rest":
			director.resolve_rest(item.get("arg", ""))
		"pick_card":
			director.choose_card_reward(int(item.get("arg", "0")))
		"skip_card":
			director.skip_card_reward()
		"delete_card":
			director.choose_card_delete(int(item.get("arg", "0")))
		"cancel_delete":
			director.cancel_card_delete()
		"new_run":
			director.begin_new_run()
	_refresh_ui()

func _phase_title(phase: String) -> String:
	match phase:
		"day":
			return "Day Phase"
		"shop":
			return "Dream Diary Shop"
		"night_map":
			return "Night Dungeon"
		"night_rest":
			return "Rest Site"
		"card_reward":
			return "Card Reward"
		"card_delete":
			return "Card Delete"
		"ended":
			return "Run End"
		_:
			return phase.capitalize()

func _node_label(kind: String) -> String:
	match kind:
		"question":
			return "? イベント"
		"rest":
			return "休憩所"
		"normal":
			return "通常戦"
		"elite":
			return "エリート"
		"boss":
			return "ボス"
		_:
			return kind
