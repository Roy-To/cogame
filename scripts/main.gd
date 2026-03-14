extends Control

const RunState = preload("res://scripts/core/run_state.gd")
const RunDirector = preload("res://scripts/core/run_director.gd")

var state
var director

var status_text
var narrative_text
var deck_text
var phase_label
var log_text
var footer_label
var action_buttons = []
var current_actions = []

func _ready() -> void:
	state = RunState.new()
	director = RunDirector.new()
	director.setup(state)
	_build_ui()
	_refresh_ui()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		if director != null:
			director.save_run()

func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var background = ColorRect.new()
	background.color = Color("101726")
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var root = MarginContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("margin_left", 24)
	root.add_theme_constant_override("margin_top", 24)
	root.add_theme_constant_override("margin_right", 24)
	root.add_theme_constant_override("margin_bottom", 24)
	add_child(root)

	var layout = VBoxContainer.new()
	layout.add_theme_constant_override("separation", 16)
	root.add_child(layout)

	var title = Label.new()
	title.text = "CoGame: Memory Night Prototype"
	title.add_theme_font_size_override("font_size", 28)
	layout.add_child(title)

	var subtitle = Label.new()
	subtitle.text = "カード戦闘、BF/ST、ボスメモリ、ループ自動保存まで含むプロトタイプ。"
	subtitle.modulate = Color("c7d2fe")
	layout.add_child(subtitle)

	var columns = HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 16)
	layout.add_child(columns)

	status_text = _make_panel(columns, "Run Status")
	narrative_text = _make_panel(columns, "Scene")
	deck_text = _make_panel(columns, "Deck / Battle")

	var action_panel = PanelContainer.new()
	action_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(action_panel)

	var action_box = VBoxContainer.new()
	action_box.add_theme_constant_override("separation", 12)
	action_box.custom_minimum_size = Vector2(0, 220)
	action_panel.add_child(action_box)

	phase_label = Label.new()
	phase_label.add_theme_font_size_override("font_size", 20)
	action_box.add_child(phase_label)

	var grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	action_box.add_child(grid)

	for i in range(16):
		var button = Button.new()
		button.custom_minimum_size = Vector2(220, 52)
		button.visible = false
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(_on_action_pressed.bind(i))
		grid.add_child(button)
		action_buttons.append(button)

	var log_panel = PanelContainer.new()
	log_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(log_panel)

	var log_box = VBoxContainer.new()
	log_panel.add_child(log_box)

	var log_title = Label.new()
	log_title.text = "Recent Log"
	log_box.add_child(log_title)

	log_text = RichTextLabel.new()
	log_text.fit_content = false
	log_text.scroll_active = true
	log_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_text.custom_minimum_size = Vector2(0, 200)
	log_box.add_child(log_text)

	footer_label = Label.new()
	footer_label.modulate = Color("93c5fd")
	layout.add_child(footer_label)

func _make_panel(parent: Node, title_text: String) -> RichTextLabel:
	var panel = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)

	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)

	var title = Label.new()
	title.text = title_text
	title.add_theme_font_size_override("font_size", 18)
	box.add_child(title)

	var content = RichTextLabel.new()
	content.fit_content = false
	content.scroll_active = true
	content.custom_minimum_size = Vector2(0, 270)
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(content)
	return content

func _refresh_ui() -> void:
	status_text.text = director.status_text()
	narrative_text.text = director.narrative_text()
	deck_text.text = director.deck_text()
	log_text.text = director.log_text()
	phase_label.text = _phase_title(state.phase)
	footer_label.text = "自動保存: user://run_save.json。起動時に続きから再開、Ending 後は次ループ開始。"
	_render_actions()

func _render_actions() -> void:
	current_actions = _build_actions()
	for i in range(action_buttons.size()):
		var button = action_buttons[i]
		if i < current_actions.size():
			var item = current_actions[i]
			button.visible = true
			button.text = str(item.get("label", "Action"))
			button.disabled = bool(item.get("disabled", false))
		else:
			button.visible = false

func _build_actions() -> Array:
	match state.phase:
		"event":
			var event_actions = []
			for i in range(state.current_event.get("choices", []).size()):
				var choice = state.current_event.get("choices", [])[i]
				event_actions.append(_action(str(choice.get("label", "選択")), "event_choice", str(i)))
			return event_actions
		"day":
			return [
				_action("散歩", "day_action", "walk", state.day_actions_used.has("walk")),
				_action("昼寝", "day_action", "nap", state.day_actions_used.has("nap")),
				_action("家事", "day_action", "chores", state.day_actions_used.has("chores")),
				_action("夢日記", "day_action", "shop", state.day_actions_used.has("shop")),
				_action("読書", "day_action", "book", state.day_actions_used.has("book"))
			]
		"shop":
			var shop = director.data.run_config.get("shop", {})
			return [
				_action("コモン購入 MP%d" % int(shop.get("buy_common_cost_mp", 2)), "shop", "buy_common"),
				_action("アンコモン購入 MP%d" % int(shop.get("buy_uncommon_cost_mp", 3)), "shop", "buy_uncommon"),
				_action("レア購入 MP%d" % int(shop.get("buy_rare_cost_mp", 5)), "shop", "buy_rare"),
				_action("メモリー購入 MP%d" % int(shop.get("buy_memory_cost_mp", 7)), "shop", "buy_memory"),
				_action("カード削除 MP%d" % int(shop.get("remove_cost_mp", 2)), "shop", "remove"),
				_action("ランダム強化 MP%d" % int(shop.get("upgrade_cost_mp", 2)), "shop", "upgrade"),
				_action("閉じる", "shop", "leave")
			]
		"night_map":
			var actions = []
			for i in range(state.night_nodes.size()):
				var node = state.night_nodes[i]
				var disabled = i != state.current_node_index
				var prefix = "[今] " if i == state.current_node_index else "[済] " if i < state.current_node_index else "[先] "
				actions.append(_action(prefix + str(node.get("label", node.get("token", "node"))), "night_node", str(i), disabled))
			return actions
		"elite_offer":
			return [
				_action("挑む", "elite", "fight"),
				_action("やり過ごす", "elite", "skip")
			]
		"final_choice":
			return [
				_action("見る", "final", "see"),
				_action("閉じる", "final", "close")
			]
		"battle":
			var battle_actions = []
			for i in range(state.battle.get("hand", []).size()):
				var card = state.battle.get("hand", [])[i]
				var cost = int(card.get("cost", -1))
				var locked = bool(card.get("locked", false))
				var disabled = locked or cost < 0 or cost > int(state.battle.get("energy", 0))
				var prefix = "LOCK " if locked else "X " if cost < 0 else "%dE " % cost
				battle_actions.append(_action(prefix + str(card.get("name", "Card")) + "\n" + str(card.get("text", "")), "battle_card", str(i), disabled))
			battle_actions.append(_action("ターン終了", "battle_end_turn", ""))
			return battle_actions
		"card_reward":
			var reward_actions = []
			for i in range(state.pending_card_choices.size()):
				var card = state.pending_card_choices[i]
				reward_actions.append(_action("[%s] %s" % [str(card.get("rarity", "common")), str(card.get("name", "Unknown"))], "pick_card", str(i)))
			reward_actions.append(_action("見送る", "skip_card", ""))
			return reward_actions
		"card_delete":
			var delete_actions = []
			for i in range(state.pending_delete_choices.size()):
				var deck_index = int(state.pending_delete_choices[i])
				var card_to_delete = state.deck[deck_index]
				delete_actions.append(_action("削除: %s" % str(card_to_delete.get("name", "Unknown")), "delete_card", str(i)))
			delete_actions.append(_action("やめる", "cancel_delete", ""))
			return delete_actions
		"memory_choice":
			return [
				_action("seal: 封じる", "memory", "seal"),
				_action("touch: 触れる", "memory", "touch"),
				_action("write: 書く", "memory", "write")
			]
		"ended":
			return [_action("次のループを始める", "new_run", "")]
		_:
			return []

func _action(label: String, cmd: String, arg: String, disabled: bool = false) -> Dictionary:
	return {"label": label, "cmd": cmd, "arg": arg, "disabled": disabled}

func _on_action_pressed(index: int) -> void:
	if index >= current_actions.size():
		return
	var item = current_actions[index]
	match str(item.get("cmd", "")):
		"event_choice":
			director.resolve_event_choice(int(item.get("arg", "0")))
		"day_action":
			director.perform_day_action(str(item.get("arg", "")))
		"shop":
			director.resolve_shop(str(item.get("arg", "")))
		"night_node":
			director.enter_night_node(int(item.get("arg", "0")))
		"elite":
			director.resolve_elite_offer(str(item.get("arg", "")) == "fight")
		"final":
			director.resolve_final_choice(str(item.get("arg", "")) == "see")
		"battle_card":
			director.play_battle_card(int(item.get("arg", "0")))
		"battle_end_turn":
			director.end_battle_turn()
		"pick_card":
			director.choose_card_reward(int(item.get("arg", "0")))
		"skip_card":
			director.skip_card_reward()
		"delete_card":
			director.choose_card_delete(int(item.get("arg", "0")))
		"cancel_delete":
			director.cancel_card_delete()
		"memory":
			director.resolve_memory_choice(str(item.get("arg", "")))
		"new_run":
			director.begin_new_run()
	director.save_run()
	_refresh_ui()

func _phase_title(phase: String) -> String:
	match phase:
		"event":
			return "Event"
		"day":
			return "Day Hub"
		"shop":
			return "Dream Diary Shop"
		"night_map":
			return "Night Route"
		"elite_offer":
			return "Elite Choice"
		"final_choice":
			return "Final Gate"
		"battle":
			return "Battle"
		"card_reward":
			return "Card Reward"
		"card_delete":
			return "Card Delete"
		"memory_choice":
			return "Boss Memory"
		"ended":
			return "Ending"
		_:
			return phase.capitalize()
