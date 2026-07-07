extends Control

const RunState = preload("res://scripts/core/run_state.gd")
const RunDirector = preload("res://scripts/core/run_director.gd")
const SaveManagerClass = preload("res://scripts/core/save_manager.gd")

const BG_BASE = Color("09111d")
const BG_DEEP = Color("132238")
const PANEL_BG = Color("122033")
const PANEL_EDGE = Color("3a5b74")
const TEXT_MAIN = Color("f6efe4")
const TEXT_MUTE = Color("a9c0cf")
const TEXT_SOFT = Color("7f98aa")
const GOLD = Color("e8b968")
const TEAL = Color("79d2be")
const RED = Color("d36b62")
const BLUE = Color("6ca2ff")
const SLOT_COLORS = [Color("87d6c4"), Color("f4c96b"), Color("ee8a72")]

var save_manager = SaveManagerClass.new()

var state = null
var director = null
var session_active = false
var selected_slot = SaveManagerClass.DEFAULT_SLOT
var pending_tutorial_slot = SaveManagerClass.DEFAULT_SLOT
var pending_delete_slot = -1

var game_root
var game_margin
var game_scroll
var content_row
var left_col
var center_col
var right_col
var title_overlay
var title_resume_button
var title_status_label
var title_emblem_rect
var tutorial_prompt_panel
var tutorial_prompt_label
var delete_confirm_panel
var delete_confirm_label
var slot_cards = []
var ambient_nodes = []
var reveal_nodes = []

var slot_badge = {}
var phase_badge = {}
var loop_badge = {}
var app_title_label
var app_subtitle_label
var header_blurb
var footer_label
var title_button
var debug_toggle_button
var debug_mode_enabled = false

var hp_metric = {}
var st_metric = {}
var mp_value
var touch_value
var energy_value
var player_panel_node
var route_panel_node
var memory_panel_node
var scene_panel_node
var action_panel_node
var battle_panel_node
var log_panel_node
var route_flow
var relics_text
var flags_text
var pending_text

var scene_title_label
var scene_body_text
var scene_detail_text
var battle_title_label
var battle_intent_label
var battle_text
var log_text
var action_header_label
var action_hint_label
var action_scroll
var action_grid
var action_buttons = []
var current_actions = []
var reset_scroll_frames = 0

func _ready() -> void:
	_build_ui()
	_show_title_overlay(false)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		if session_active and director != null:
			director.save_run()
	elif what == NOTIFICATION_RESIZED:
		_apply_responsive_layout()

func _process(_delta: float) -> void:
	if reset_scroll_frames > 0:
		if game_scroll != null:
			game_scroll.scroll_vertical = 0
		reset_scroll_frames -= 1
	var time_s = float(Time.get_ticks_msec()) / 1000.0
	for item in ambient_nodes:
		var node = item["node"]
		var base = item["base"]
		var speed = float(item["speed"])
		var amplitude = float(item["amplitude"])
		var phase = float(item["phase"])
		node.position = base + Vector2(cos(time_s * speed + phase), sin(time_s * speed * 0.8 + phase)) * amplitude
		node.modulate.a = float(item["alpha"]) + sin(time_s * speed + phase) * 0.05

func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_background()
	_build_game_root()
	_build_title_overlay()

func _build_background() -> void:
	var base = ColorRect.new()
	base.color = BG_BASE
	base.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(base)

	var gradient_rect = TextureRect.new()
	gradient_rect.texture = _gradient_texture(Vector2i(1600, 900), [BG_BASE, BG_DEEP, Color("1b3450")], GradientTexture2D.FILL_LINEAR, Vector2(0.0, 0.0), Vector2(1.0, 1.0))
	gradient_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	gradient_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gradient_rect.stretch_mode = TextureRect.STRETCH_SCALE
	gradient_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gradient_rect.modulate = Color(1, 1, 1, 0.95)
	add_child(gradient_rect)

	var emblem = _make_emblem(Vector2(360, 360), SLOT_COLORS[0], Color("18314a"), GOLD)
	emblem.position = Vector2(980, -40)
	emblem.rotation = deg_to_rad(10.0)
	emblem.modulate = Color(0.85, 0.95, 1.0, 0.08)
	add_child(emblem)

	for item in [
		{"size": Vector2(420, 420), "base": Vector2(80, 80), "color": Color("4cccb4"), "speed": 0.14, "amplitude": 24.0, "phase": 0.2, "alpha": 0.18},
		{"size": Vector2(340, 340), "base": Vector2(1080, 460), "color": Color("f0bd61"), "speed": 0.11, "amplitude": 18.0, "phase": 1.4, "alpha": 0.14},
		{"size": Vector2(280, 280), "base": Vector2(860, 120), "color": Color("79a4ff"), "speed": 0.18, "amplitude": 20.0, "phase": 2.1, "alpha": 0.12}
	]:
		var glow = TextureRect.new()
		glow.texture = _radial_glow_texture(Vector2i(int(item["size"].x), int(item["size"].y)), item["color"])
		glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		glow.stretch_mode = TextureRect.STRETCH_SCALE
		glow.custom_minimum_size = item["size"]
		glow.size = item["size"]
		glow.position = item["base"]
		glow.modulate = Color(1, 1, 1, item["alpha"])
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(glow)
		ambient_nodes.append({
			"node": glow,
			"base": item["base"],
			"speed": item["speed"],
			"amplitude": item["amplitude"],
			"phase": item["phase"],
			"alpha": item["alpha"]
		})

func _build_game_root() -> void:
	game_root = MarginContainer.new()
	game_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	game_margin = game_root
	game_margin.add_theme_constant_override("margin_left", 24)
	game_margin.add_theme_constant_override("margin_top", 24)
	game_margin.add_theme_constant_override("margin_right", 24)
	game_margin.add_theme_constant_override("margin_bottom", 20)
	game_root.visible = false
	add_child(game_root)

	game_scroll = ScrollContainer.new()
	game_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	game_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	game_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	game_root.add_child(game_scroll)

	var shell = VBoxContainer.new()
	shell.add_theme_constant_override("separation", 16)
	shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	game_scroll.add_child(shell)

	var header = PanelContainer.new()
	_apply_panel_style(header, PANEL_BG, PANEL_EDGE, 24)
	shell.add_child(header)
	reveal_nodes.append(header)

	var header_box = VBoxContainer.new()
	header_box.add_theme_constant_override("separation", 12)
	header.add_child(header_box)

	var header_row = HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 12)
	header_box.add_child(header_row)

	var title_box = VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 4)
	header_row.add_child(title_box)

	var title = Label.new()
	app_title_label = title
	title.text = "Memory Night"
	title.add_theme_font_size_override("font_size", 32)
	title.modulate = TEXT_MAIN
	title_box.add_child(title)

	var subtitle = Label.new()
	app_subtitle_label = subtitle
	subtitle.text = "少女の昼と夢の夜を、7日で折り返していくカードローグライク。"
	subtitle.modulate = TEXT_MUTE
	subtitle.add_theme_font_size_override("font_size", 14)
	title_box.add_child(subtitle)

	header_blurb = Label.new()
	header_blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header_blurb.modulate = TEXT_MAIN
	header_blurb.add_theme_font_size_override("font_size", 18)
	title_box.add_child(header_blurb)

	var header_right = VBoxContainer.new()
	header_right.alignment = BoxContainer.ALIGNMENT_END
	header_right.add_theme_constant_override("separation", 10)
	header_row.add_child(header_right)

	var chip_flow = HFlowContainer.new()
	chip_flow.alignment = FlowContainer.ALIGNMENT_END
	chip_flow.add_theme_constant_override("h_separation", 8)
	chip_flow.add_theme_constant_override("v_separation", 8)
	header_right.add_child(chip_flow)

	slot_badge = _make_chip(chip_flow, "SLOT 1", SLOT_COLORS[0].darkened(0.75), SLOT_COLORS[0])
	phase_badge = _make_chip(chip_flow, "TITLE", Color("2b3550"), BLUE)
	loop_badge = _make_chip(chip_flow, "Loop 1 / Day 1", Color("352a22"), GOLD)

	var button_row = HBoxContainer.new()
	button_row.alignment = BoxContainer.ALIGNMENT_END
	button_row.add_theme_constant_override("separation", 8)
	header_right.add_child(button_row)

	title_button = Button.new()
	title_button.text = "タイトルへ"
	_style_button(title_button, "neutral")
	title_button.pressed.connect(_show_title_overlay.bind(true))
	button_row.add_child(title_button)

	if _debug_tools_available():
		debug_toggle_button = Button.new()
		debug_toggle_button.focus_mode = Control.FOCUS_NONE
		debug_toggle_button.pressed.connect(_toggle_debug_mode)
		button_row.add_child(debug_toggle_button)

	content_row = HBoxContainer.new()
	content_row.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	content_row.add_theme_constant_override("separation", 16)
	shell.add_child(content_row)

	left_col = VBoxContainer.new()
	left_col.custom_minimum_size = Vector2(300, 0)
	left_col.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	left_col.add_theme_constant_override("separation", 16)
	content_row.add_child(left_col)

	center_col = VBoxContainer.new()
	center_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_col.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	center_col.add_theme_constant_override("separation", 16)
	content_row.add_child(center_col)

	right_col = VBoxContainer.new()
	right_col.custom_minimum_size = Vector2(340, 0)
	right_col.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	right_col.add_theme_constant_override("separation", 16)
	content_row.add_child(right_col)

	var player_panel = _make_panel(left_col, "Run Status", TEAL, 250)
	player_panel_node = player_panel["panel"]
	hp_metric = _make_metric_row(player_panel["body"], "HP", RED, true, 70)
	st_metric = _make_metric_row(player_panel["body"], "ST", Color("d98cc6"), true, 100)
	mp_value = _make_value_row(player_panel["body"], "MP", TEAL)
	touch_value = _make_value_row(player_panel["body"], "記憶接触", GOLD)
	energy_value = _make_value_row(player_panel["body"], "基礎Energy", BLUE)

	var route_panel = _make_panel(left_col, "Night Route", BLUE, 220)
	route_panel_node = route_panel["panel"]
	route_flow = HFlowContainer.new()
	route_flow.add_theme_constant_override("h_separation", 8)
	route_flow.add_theme_constant_override("v_separation", 8)
	route_panel["body"].add_child(route_flow)

	var memory_panel = _make_panel(left_col, "Relics / Memory", GOLD, 190)
	memory_panel_node = memory_panel["panel"]
	relics_text = _make_rich(memory_panel["body"], 68)
	flags_text = _make_rich(memory_panel["body"], 68)
	pending_text = _make_rich(memory_panel["body"], 56)

	var scene_panel = _make_panel(center_col, "Current Scene", GOLD, 280)
	scene_panel_node = scene_panel["panel"]
	scene_title_label = Label.new()
	scene_title_label.modulate = TEXT_MAIN
	scene_title_label.add_theme_font_size_override("font_size", 28)
	scene_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scene_panel["body"].add_child(scene_title_label)

	scene_detail_text = Label.new()
	scene_detail_text.modulate = TEXT_MUTE
	scene_detail_text.add_theme_font_size_override("font_size", 13)
	scene_detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scene_panel["body"].add_child(scene_detail_text)

	scene_body_text = _make_rich(scene_panel["body"], 220)
	scene_body_text.scroll_active = true

	var action_panel = _make_panel(center_col, "Action Deck", TEAL, 260)
	action_panel_node = action_panel["panel"]
	action_header_label = Label.new()
	action_header_label.modulate = TEXT_MAIN
	action_header_label.add_theme_font_size_override("font_size", 20)
	action_panel["body"].add_child(action_header_label)

	action_hint_label = Label.new()
	action_hint_label.modulate = TEXT_MUTE
	action_hint_label.add_theme_font_size_override("font_size", 13)
	action_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	action_panel["body"].add_child(action_hint_label)

	action_scroll = ScrollContainer.new()
	action_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	action_scroll.custom_minimum_size = Vector2(0, 210)
	action_panel["body"].add_child(action_scroll)

	action_grid = GridContainer.new()
	action_grid.columns = 3
	action_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_grid.add_theme_constant_override("h_separation", 10)
	action_grid.add_theme_constant_override("v_separation", 10)
	action_scroll.add_child(action_grid)

	for i in range(18):
		var button = Button.new()
		button.visible = false
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size = Vector2(0, 90)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_on_action_pressed.bind(i))
		_style_button(button, "neutral")
		action_grid.add_child(button)
		action_buttons.append(button)

	var battle_panel = _make_panel(right_col, "Deck / Battle", RED, 260)
	battle_panel_node = battle_panel["panel"]
	battle_title_label = Label.new()
	battle_title_label.modulate = TEXT_MAIN
	battle_title_label.add_theme_font_size_override("font_size", 22)
	battle_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	battle_panel["body"].add_child(battle_title_label)

	battle_intent_label = Label.new()
	battle_intent_label.modulate = TEXT_MUTE
	battle_intent_label.add_theme_font_size_override("font_size", 13)
	battle_intent_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	battle_panel["body"].add_child(battle_intent_label)

	battle_text = _make_rich(battle_panel["body"], 220)

	var log_panel = _make_panel(right_col, "Recent Log", Color("77b6ff"), 280)
	log_panel_node = log_panel["panel"]
	log_text = _make_rich(log_panel["body"], 280)
	log_text.scroll_active = true
	log_text.size_flags_vertical = Control.SIZE_EXPAND_FILL

	footer_label = Label.new()
	footer_label.modulate = TEXT_SOFT
	footer_label.add_theme_font_size_override("font_size", 12)
	footer_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shell.add_child(footer_label)
	_apply_responsive_layout()

func _build_title_overlay() -> void:
	title_overlay = ColorRect.new()
	title_overlay.color = Color(0.03, 0.05, 0.09, 0.92)
	title_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(title_overlay)

	var overlay_margin = MarginContainer.new()
	overlay_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_margin.add_theme_constant_override("margin_left", 28)
	overlay_margin.add_theme_constant_override("margin_top", 28)
	overlay_margin.add_theme_constant_override("margin_right", 28)
	overlay_margin.add_theme_constant_override("margin_bottom", 28)
	title_overlay.add_child(overlay_margin)

	var overlay_scroll = ScrollContainer.new()
	overlay_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	overlay_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	overlay_margin.add_child(overlay_scroll)

	var overlay_shell = VBoxContainer.new()
	overlay_shell.alignment = BoxContainer.ALIGNMENT_CENTER
	overlay_shell.add_theme_constant_override("separation", 20)
	overlay_shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	overlay_scroll.add_child(overlay_shell)

	var hero = PanelContainer.new()
	_apply_panel_style(hero, Color("112033"), Color("436a82"), 30)
	overlay_shell.add_child(hero)

	var hero_box = VBoxContainer.new()
	hero_box.add_theme_constant_override("separation", 16)
	hero.add_child(hero_box)

	title_emblem_rect = _make_emblem(Vector2(140, 140), SLOT_COLORS[0], Color("18314a"), GOLD)
	title_emblem_rect.modulate = Color(1, 1, 1, 0.9)
	hero_box.add_child(title_emblem_rect)

	var title = Label.new()
	title.text = "Memory Night"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.modulate = TEXT_MAIN
	title.add_theme_font_size_override("font_size", 36)
	hero_box.add_child(title)

	var intro = Label.new()
	intro.text = "昼は生活の選択、夜は夢のダンジョン。続きから入るか、新しい 7 日を始めるかを選ぶ。"
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.modulate = TEXT_MUTE
	intro.add_theme_font_size_override("font_size", 15)
	hero_box.add_child(intro)

	title_status_label = Label.new()
	title_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_status_label.modulate = TEXT_SOFT
	title_status_label.add_theme_font_size_override("font_size", 12)
	hero_box.add_child(title_status_label)

	title_resume_button = Button.new()
	title_resume_button.text = "ゲームに戻る"
	title_resume_button.custom_minimum_size = Vector2(0, 46)
	_style_button(title_resume_button, "memory")
	title_resume_button.pressed.connect(_resume_from_title)
	hero_box.add_child(title_resume_button)

	tutorial_prompt_panel = PanelContainer.new()
	_apply_panel_style(tutorial_prompt_panel, Color("101c2d"), GOLD, 14)
	tutorial_prompt_panel.visible = false
	hero_box.add_child(tutorial_prompt_panel)

	var prompt_box = VBoxContainer.new()
	prompt_box.add_theme_constant_override("separation", 10)
	tutorial_prompt_panel.add_child(prompt_box)

	tutorial_prompt_label = Label.new()
	tutorial_prompt_label.text = "チュートリアルをプレイしますか。"
	tutorial_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tutorial_prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tutorial_prompt_label.modulate = TEXT_MAIN
	prompt_box.add_child(tutorial_prompt_label)

	var prompt_buttons = HBoxContainer.new()
	prompt_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	prompt_buttons.add_theme_constant_override("separation", 8)
	prompt_box.add_child(prompt_buttons)

	var tutorial_yes = Button.new()
	tutorial_yes.text = "チュートリアルありで開始"
	tutorial_yes.custom_minimum_size = Vector2(180, 46)
	_style_button(tutorial_yes, "memory")
	tutorial_yes.pressed.connect(_start_pending_tutorial_choice.bind(true))
	prompt_buttons.add_child(tutorial_yes)

	var tutorial_no = Button.new()
	tutorial_no.text = "チュートリアルなしで開始"
	tutorial_no.custom_minimum_size = Vector2(180, 46)
	_style_button(tutorial_no, "neutral")
	tutorial_no.pressed.connect(_start_pending_tutorial_choice.bind(false))
	prompt_buttons.add_child(tutorial_no)

	delete_confirm_panel = PanelContainer.new()
	_apply_panel_style(delete_confirm_panel, Color("1b1720"), RED, 14)
	delete_confirm_panel.visible = false
	hero_box.add_child(delete_confirm_panel)

	var delete_box = VBoxContainer.new()
	delete_box.add_theme_constant_override("separation", 10)
	delete_confirm_panel.add_child(delete_box)

	delete_confirm_label = Label.new()
	delete_confirm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	delete_confirm_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	delete_confirm_label.modulate = TEXT_MAIN
	delete_box.add_child(delete_confirm_label)

	var delete_buttons = HBoxContainer.new()
	delete_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	delete_buttons.add_theme_constant_override("separation", 8)
	delete_box.add_child(delete_buttons)

	var delete_confirm_button = Button.new()
	delete_confirm_button.text = "削除する"
	delete_confirm_button.custom_minimum_size = Vector2(140, 46)
	_style_button(delete_confirm_button, "danger")
	delete_confirm_button.pressed.connect(_confirm_delete_slot)
	delete_buttons.add_child(delete_confirm_button)

	var delete_cancel_button = Button.new()
	delete_cancel_button.text = "キャンセル"
	delete_cancel_button.custom_minimum_size = Vector2(140, 46)
	_style_button(delete_cancel_button, "neutral")
	delete_cancel_button.pressed.connect(_cancel_delete_slot)
	delete_buttons.add_child(delete_cancel_button)

	var slots_wrap = HFlowContainer.new()
	slots_wrap.add_theme_constant_override("separation", 14)
	slots_wrap.add_theme_constant_override("h_separation", 14)
	slots_wrap.add_theme_constant_override("v_separation", 14)
	slots_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	overlay_shell.add_child(slots_wrap)

	for slot_id in range(1, SaveManagerClass.SLOT_COUNT + 1):
		var card = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(300, 320)
		_apply_panel_style(card, Color("101c2d"), SLOT_COLORS[slot_id - 1], 24)
		slots_wrap.add_child(card)

		var card_box = VBoxContainer.new()
		card_box.add_theme_constant_override("separation", 12)
		card.add_child(card_box)

		var title_row = HBoxContainer.new()
		card_box.add_child(title_row)

		var slot_title = Label.new()
		slot_title.text = "SLOT %d" % slot_id
		slot_title.modulate = TEXT_MAIN
		slot_title.add_theme_font_size_override("font_size", 20)
		title_row.add_child(slot_title)

		var slot_tag = Label.new()
		slot_tag.text = ""
		slot_tag.modulate = SLOT_COLORS[slot_id - 1]
		title_row.add_child(slot_tag)

		var summary = Label.new()
		summary.modulate = TEXT_MAIN
		summary.add_theme_font_size_override("font_size", 15)
		summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card_box.add_child(summary)

		var meta = Label.new()
		meta.modulate = TEXT_MUTE
		meta.add_theme_font_size_override("font_size", 12)
		meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card_box.add_child(meta)

		var body = Label.new()
		body.modulate = TEXT_SOFT
		body.add_theme_font_size_override("font_size", 12)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card_box.add_child(body)

		var button_box = VBoxContainer.new()
		button_box.add_theme_constant_override("separation", 8)
		card_box.add_child(button_box)

		var continue_button = Button.new()
		continue_button.text = "続きから再開"
		continue_button.custom_minimum_size = Vector2(0, 46)
		_style_button(continue_button, "slot_%d" % slot_id)
		continue_button.pressed.connect(_start_slot.bind(slot_id, true))
		button_box.add_child(continue_button)

		var new_button = Button.new()
		new_button.text = "新しく始める"
		new_button.custom_minimum_size = Vector2(0, 46)
		_style_button(new_button, "memory")
		new_button.pressed.connect(_show_tutorial_prompt.bind(slot_id))
		button_box.add_child(new_button)

		var delete_button = Button.new()
		delete_button.text = "保存を削除..."
		delete_button.custom_minimum_size = Vector2(0, 46)
		_style_button(delete_button, "danger")
		delete_button.pressed.connect(_delete_slot.bind(slot_id))
		button_box.add_child(delete_button)

		slot_cards.append({
			"panel": card,
			"slot_title": slot_title,
			"slot_tag": slot_tag,
			"summary": summary,
			"meta": meta,
			"body": body,
			"continue": continue_button,
			"new": new_button,
			"delete": delete_button
		})

func _make_panel(parent: Node, title_text: String, accent: Color, min_height: float = 0.0) -> Dictionary:
	var panel = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if min_height > 0.0:
		panel.custom_minimum_size = Vector2(0, min_height)
	_apply_panel_style(panel, PANEL_BG, accent, 22)
	parent.add_child(panel)
	reveal_nodes.append(panel)

	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)

	var title_row = HBoxContainer.new()
	box.add_child(title_row)

	var title = Label.new()
	title.text = title_text
	title.modulate = TEXT_MAIN
	title.add_theme_font_size_override("font_size", 18)
	title_row.add_child(title)

	var line = ColorRect.new()
	line.color = accent
	line.custom_minimum_size = Vector2(0, 2)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_row.add_child(line)

	var body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(body)
	return {"panel": panel, "body": body}

func _apply_responsive_layout() -> void:
	if game_margin == null:
		return
	var viewport_size = get_viewport_rect().size
	var window_size = DisplayServer.window_get_size()
	var width = min(viewport_size.x, float(window_size.x))
	var height = min(viewport_size.y, float(window_size.y))
	var compact = width < 1320.0 or height < 850.0
	var tight = width < 1120.0 or height < 760.0
	var margin = 14 if tight else 18 if compact else 24
	var separation = 10 if tight else 12 if compact else 16
	game_margin.add_theme_constant_override("margin_left", margin)
	game_margin.add_theme_constant_override("margin_top", margin)
	game_margin.add_theme_constant_override("margin_right", margin)
	game_margin.add_theme_constant_override("margin_bottom", margin)
	if content_row != null:
		content_row.add_theme_constant_override("separation", separation)
	if left_col != null:
		var left_height = 210 + 160 + 170 + separation * 2 if compact else 250 + 220 + 190 + separation * 2
		left_col.custom_minimum_size = Vector2(240 if tight else 260 if compact else 300, left_height)
		left_col.add_theme_constant_override("separation", separation)
	if center_col != null:
		var center_height = 155 + 220 + separation if compact else 280 + 260 + separation
		center_col.custom_minimum_size = Vector2(0, center_height)
		center_col.add_theme_constant_override("separation", separation)
	if right_col != null:
		var right_height = 155 + 220 + separation if compact else 260 + 280 + separation
		right_col.custom_minimum_size = Vector2(280 if tight else 300 if compact else 340, right_height)
		right_col.add_theme_constant_override("separation", separation)
	if action_grid != null:
		action_grid.columns = 2 if compact else 3
		action_grid.add_theme_constant_override("h_separation", 8 if compact else 10)
		action_grid.add_theme_constant_override("v_separation", 8 if compact else 10)
	if action_scroll != null:
		action_scroll.custom_minimum_size = Vector2(0, 96 if compact else 210)
	for button in action_buttons:
		button.custom_minimum_size = Vector2(0, 72 if compact else 90)
		button.add_theme_font_size_override("font_size", 12 if compact else 13)
	if player_panel_node != null:
		player_panel_node.custom_minimum_size = Vector2(0, 210 if compact else 250)
	if route_panel_node != null:
		route_panel_node.custom_minimum_size = Vector2(0, 160 if compact else 220)
	if memory_panel_node != null:
		memory_panel_node.custom_minimum_size = Vector2(0, 170 if compact else 190)
	if scene_panel_node != null:
		scene_panel_node.custom_minimum_size = Vector2(0, 155 if compact else 280)
	if action_panel_node != null:
		action_panel_node.custom_minimum_size = Vector2(0, 220 if compact else 260)
	if battle_panel_node != null:
		battle_panel_node.custom_minimum_size = Vector2(0, 155 if compact else 260)
	if log_panel_node != null:
		log_panel_node.custom_minimum_size = Vector2(0, 220 if compact else 280)
	if scene_body_text != null:
		scene_body_text.custom_minimum_size = Vector2(0, 72 if compact else 220)
	if battle_text != null:
		battle_text.custom_minimum_size = Vector2(0, 72 if compact else 220)
	if log_text != null:
		log_text.custom_minimum_size = Vector2(0, 150 if compact else 280)
	if relics_text != null:
		relics_text.custom_minimum_size = Vector2(0, 48 if compact else 68)
	if flags_text != null:
		flags_text.custom_minimum_size = Vector2(0, 48 if compact else 68)
	if pending_text != null:
		pending_text.custom_minimum_size = Vector2(0, 42 if compact else 56)
	if app_title_label != null:
		app_title_label.add_theme_font_size_override("font_size", 26 if compact else 32)
	if app_subtitle_label != null:
		app_subtitle_label.visible = not compact
	if header_blurb != null:
		header_blurb.add_theme_font_size_override("font_size", 15 if compact else 18)
	if scene_title_label != null:
		scene_title_label.add_theme_font_size_override("font_size", 23 if compact else 28)
	if battle_title_label != null:
		battle_title_label.add_theme_font_size_override("font_size", 20 if compact else 22)
	_order_columns_for_layout(compact)

func _order_columns_for_layout(compact: bool) -> void:
	if left_col != null and player_panel_node != null and route_panel_node != null and memory_panel_node != null:
		if compact:
			left_col.move_child(memory_panel_node, 0)
			left_col.move_child(route_panel_node, 1)
			left_col.move_child(player_panel_node, 2)
		else:
			left_col.move_child(player_panel_node, 0)
			left_col.move_child(route_panel_node, 1)
			left_col.move_child(memory_panel_node, 2)
	if center_col != null and scene_panel_node != null and action_panel_node != null:
		if compact:
			center_col.move_child(action_panel_node, 0)
			center_col.move_child(scene_panel_node, 1)
		else:
			center_col.move_child(scene_panel_node, 0)
			center_col.move_child(action_panel_node, 1)
	if right_col != null and battle_panel_node != null and log_panel_node != null:
		if compact:
			right_col.move_child(log_panel_node, 0)
			right_col.move_child(battle_panel_node, 1)
		else:
			right_col.move_child(battle_panel_node, 0)
			right_col.move_child(log_panel_node, 1)

func _make_metric_row(parent: Node, label_text: String, fill_color: Color, with_bar: bool, max_value: int) -> Dictionary:
	var row = VBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	parent.add_child(row)

	var head = HBoxContainer.new()
	row.add_child(head)

	var label = Label.new()
	label.text = label_text
	label.modulate = TEXT_MUTE
	label.add_theme_font_size_override("font_size", 12)
	head.add_child(label)

	var value = Label.new()
	value.text = "0"
	value.modulate = TEXT_MAIN
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.add_theme_font_size_override("font_size", 14)
	head.add_child(value)

	var bar = null
	if with_bar:
		bar = ProgressBar.new()
		bar.max_value = max_value
		bar.show_percentage = false
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.custom_minimum_size = Vector2(0, 14)
		_apply_progress_style(bar, fill_color)
		row.add_child(bar)
	return {"value": value, "bar": bar}

func _make_value_row(parent: Node, label_text: String, value_color: Color) -> Label:
	var row = HBoxContainer.new()
	parent.add_child(row)

	var label = Label.new()
	label.text = label_text
	label.modulate = TEXT_MUTE
	label.add_theme_font_size_override("font_size", 12)
	row.add_child(label)

	var value = Label.new()
	value.text = "0"
	value.modulate = value_color
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value.add_theme_font_size_override("font_size", 15)
	row.add_child(value)
	return value

func _make_rich(parent: Node, min_height: float) -> RichTextLabel:
	var rich = RichTextLabel.new()
	rich.fit_content = false
	rich.scroll_active = false
	rich.selection_enabled = true
	rich.custom_minimum_size = Vector2(0, min_height)
	rich.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rich.add_theme_color_override("default_color", TEXT_MAIN)
	rich.add_theme_font_size_override("normal_font_size", 14)
	parent.add_child(rich)
	return rich

func _make_chip(parent: Node, text_value: String, bg: Color, edge: Color) -> Dictionary:
	var panel = PanelContainer.new()
	_apply_panel_style(panel, bg, edge, 18)
	parent.add_child(panel)

	var label = Label.new()
	label.text = text_value
	label.modulate = TEXT_MAIN
	label.add_theme_font_size_override("font_size", 12)
	panel.add_child(label)
	return {"panel": panel, "label": label}

func _make_emblem(size: Vector2, edge: Color, fill: Color, accent: Color) -> Control:
	var root = Control.new()
	root.custom_minimum_size = size
	root.size = size
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var frame = PanelContainer.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_apply_panel_style(frame, Color(fill.r, fill.g, fill.b, 0.9), edge, int(min(size.x, size.y) * 0.11))
	root.add_child(frame)

	var gate = PanelContainer.new()
	gate.anchor_left = 0.24
	gate.anchor_top = 0.2
	gate.anchor_right = 0.76
	gate.anchor_bottom = 0.8
	_apply_panel_style(gate, Color("112033"), accent, int(min(size.x, size.y) * 0.08))
	root.add_child(gate)

	var slit_top = ColorRect.new()
	slit_top.color = TEXT_MAIN
	slit_top.anchor_left = 0.2
	slit_top.anchor_top = 0.36
	slit_top.anchor_right = 0.68
	slit_top.anchor_bottom = 0.4
	gate.add_child(slit_top)

	var slit_bottom = ColorRect.new()
	slit_bottom.color = TEXT_MAIN
	slit_bottom.anchor_left = 0.2
	slit_bottom.anchor_top = 0.52
	slit_bottom.anchor_right = 0.68
	slit_bottom.anchor_bottom = 0.56
	gate.add_child(slit_bottom)

	var lock_ring = PanelContainer.new()
	lock_ring.anchor_left = 0.63
	lock_ring.anchor_top = 0.34
	lock_ring.anchor_right = 0.94
	lock_ring.anchor_bottom = 0.66
	_apply_panel_style(lock_ring, Color("0d1624"), accent, int(min(size.x, size.y) * 0.2))
	gate.add_child(lock_ring)

	var keyhole = PanelContainer.new()
	keyhole.anchor_left = 0.35
	keyhole.anchor_top = 0.35
	keyhole.anchor_right = 0.65
	keyhole.anchor_bottom = 0.65
	_apply_panel_style(keyhole, accent, accent, int(min(size.x, size.y) * 0.2))
	lock_ring.add_child(keyhole)

	var echo_a = ColorRect.new()
	echo_a.color = edge
	echo_a.anchor_left = 0.14
	echo_a.anchor_top = 0.72
	echo_a.anchor_right = 0.44
	echo_a.anchor_bottom = 0.74
	echo_a.rotation = deg_to_rad(-40.0)
	root.add_child(echo_a)

	var echo_b = ColorRect.new()
	echo_b.color = edge
	echo_b.anchor_left = 0.18
	echo_b.anchor_top = 0.8
	echo_b.anchor_right = 0.48
	echo_b.anchor_bottom = 0.81
	echo_b.rotation = deg_to_rad(-40.0)
	root.add_child(echo_b)

	return root

func _apply_panel_style(panel: PanelContainer, bg: Color, edge: Color, radius: int) -> void:
	var style = StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = edge
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", style)

func _apply_progress_style(bar: ProgressBar, fill_color: Color) -> void:
	var bg = StyleBoxFlat.new()
	bg.bg_color = Color("233448")
	bg.set_corner_radius_all(7)
	bg.content_margin_left = 0
	bg.content_margin_right = 0
	bg.content_margin_top = 0
	bg.content_margin_bottom = 0
	bar.add_theme_stylebox_override("background", bg)

	var fill = StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(7)
	bar.add_theme_stylebox_override("fill", fill)

func _style_button(button: Button, tone: String) -> void:
	var palette = _button_palette(tone)
	button.add_theme_color_override("font_color", palette["text"])
	button.add_theme_color_override("font_hover_color", palette["text"])
	button.add_theme_color_override("font_pressed_color", palette["text"])
	button.add_theme_color_override("font_disabled_color", palette["disabled_text"])
	button.add_theme_font_size_override("font_size", 13)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT

	var normal = StyleBoxFlat.new()
	normal.bg_color = palette["normal"]
	normal.border_color = palette["border"]
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(18)
	normal.content_margin_left = 14
	normal.content_margin_right = 14
	normal.content_margin_top = 12
	normal.content_margin_bottom = 12
	button.add_theme_stylebox_override("normal", normal)

	var hover = normal.duplicate()
	hover.bg_color = palette["hover"]
	button.add_theme_stylebox_override("hover", hover)

	var pressed = normal.duplicate()
	pressed.bg_color = palette["pressed"]
	button.add_theme_stylebox_override("pressed", pressed)

	var disabled = normal.duplicate()
	disabled.bg_color = palette["disabled"]
	disabled.border_color = palette["disabled_border"]
	button.add_theme_stylebox_override("disabled", disabled)

func _button_palette(tone: String) -> Dictionary:
	match tone:
		"day":
			return {
				"normal": Color("18314a"),
				"hover": Color("21415f"),
				"pressed": Color("142739"),
				"disabled": Color("0f1926"),
				"border": Color("69b9ff"),
				"disabled_border": Color("33485d"),
				"text": TEXT_MAIN,
				"disabled_text": TEXT_SOFT
			}
		"rest":
			return {
				"normal": Color("173241"),
				"hover": Color("21495c"),
				"pressed": Color("102734"),
				"disabled": Color("101a21"),
				"border": TEAL,
				"disabled_border": Color("38505b"),
				"text": TEXT_MAIN,
				"disabled_text": TEXT_SOFT
			}
		"shop":
			return {
				"normal": Color("372919"),
				"hover": Color("4a3620"),
				"pressed": Color("2a1f13"),
				"disabled": Color("1e1710"),
				"border": GOLD,
				"disabled_border": Color("5b4934"),
				"text": TEXT_MAIN,
				"disabled_text": TEXT_SOFT
			}
		"memory":
			return {
				"normal": Color("2d233a"),
				"hover": Color("3b2b4b"),
				"pressed": Color("221a2d"),
				"disabled": Color("18141d"),
				"border": Color("d39fff"),
				"disabled_border": Color("554766"),
				"text": TEXT_MAIN,
				"disabled_text": TEXT_SOFT
			}
		"danger":
			return {
				"normal": Color("3d1f22"),
				"hover": Color("50272b"),
				"pressed": Color("30171a"),
				"disabled": Color("201315"),
				"border": RED,
				"disabled_border": Color("614244"),
				"text": TEXT_MAIN,
				"disabled_text": TEXT_SOFT
			}
		"attack":
			return {
				"normal": Color("3b2024"),
				"hover": Color("4a272c"),
				"pressed": Color("30181b"),
				"disabled": Color("211316"),
				"border": Color("ef8d78"),
				"disabled_border": Color("624348"),
				"text": TEXT_MAIN,
				"disabled_text": TEXT_SOFT
			}
		"skill":
			return {
				"normal": Color("172f3b"),
				"hover": Color("1f3c4b"),
				"pressed": Color("122631"),
				"disabled": Color("101920"),
				"border": TEAL,
				"disabled_border": Color("35545e"),
				"text": TEXT_MAIN,
				"disabled_text": TEXT_SOFT
			}
		"locked":
			return {
				"normal": Color("272a31"),
				"hover": Color("2c3139"),
				"pressed": Color("1d2025"),
				"disabled": Color("1a1b1f"),
				"border": Color("a6adb8"),
				"disabled_border": Color("5d6673"),
				"text": TEXT_MAIN,
				"disabled_text": TEXT_SOFT
			}
		"event":
			return {
				"normal": Color("213229"),
				"hover": Color("2a4135"),
				"pressed": Color("1a271f"),
				"disabled": Color("131a16"),
				"border": Color("97d6ab"),
				"disabled_border": Color("4f6456"),
				"text": TEXT_MAIN,
				"disabled_text": TEXT_SOFT
			}
		"slot_1":
			return {
				"normal": Color("18313b"),
				"hover": Color("20404c"),
				"pressed": Color("11242b"),
				"disabled": Color("10161a"),
				"border": SLOT_COLORS[0],
				"disabled_border": Color("41555d"),
				"text": TEXT_MAIN,
				"disabled_text": TEXT_SOFT
			}
		"slot_2":
			return {
				"normal": Color("382b17"),
				"hover": Color("473620"),
				"pressed": Color("2a2012"),
				"disabled": Color("19140f"),
				"border": SLOT_COLORS[1],
				"disabled_border": Color("61523e"),
				"text": TEXT_MAIN,
				"disabled_text": TEXT_SOFT
			}
		"slot_3":
			return {
				"normal": Color("3a241e"),
				"hover": Color("492d24"),
				"pressed": Color("2d1c18"),
				"disabled": Color("1b1412"),
				"border": SLOT_COLORS[2],
				"disabled_border": Color("634b46"),
				"text": TEXT_MAIN,
				"disabled_text": TEXT_SOFT
			}
		_:
			return {
				"normal": Color("162435"),
				"hover": Color("203246"),
				"pressed": Color("101b28"),
				"disabled": Color("10161e"),
				"border": PANEL_EDGE,
				"disabled_border": Color("374755"),
				"text": TEXT_MAIN,
				"disabled_text": TEXT_SOFT
			}

func _show_title_overlay(allow_resume: bool) -> void:
	if session_active and director != null:
		director.save_run()
	title_overlay.visible = true
	if tutorial_prompt_panel != null:
		tutorial_prompt_panel.visible = false
	if delete_confirm_panel != null:
		delete_confirm_panel.visible = false
	pending_delete_slot = -1
	title_resume_button.visible = allow_resume and session_active
	title_status_label.text = "現在のプレイ: SLOT %d" % selected_slot if session_active else "保存スロットを選ぶとここから開始する。"
	_refresh_title_overlay()
	game_root.visible = session_active

func _resume_from_title() -> void:
	title_overlay.visible = false
	game_root.visible = session_active
	_refresh_ui()
	_reset_game_scroll_to_top()
	_animate_reveal()

func _refresh_title_overlay() -> void:
	var summaries = save_manager.list_slots()
	for i in range(slot_cards.size()):
		var info = slot_cards[i]
		var summary = summaries[i]
		var slot_id = int(summary.get("slot_id", i + 1))
		var has_save = bool(summary.get("has_save", false))
		info["slot_tag"].text = "現在プレイ中" if session_active and selected_slot == slot_id else ""
		info["summary"].text = _slot_summary_text(summary)
		info["meta"].text = _slot_meta_text(summary)
		info["body"].text = _slot_body_text(summary)
		info["continue"].visible = has_save
		info["continue"].disabled = not has_save
		info["continue"].tooltip_text = "SLOT %d の保存から再開する。" % slot_id if has_save else ""
		info["new"].text = "上書きして新しく始める" if has_save else "新しく始める"
		info["new"].tooltip_text = "既存の保存を消して Day 1 から始める。" if has_save else "Day 1 から新しいプレイを始める。"
		info["delete"].visible = has_save
		info["delete"].disabled = session_active and selected_slot == slot_id
		info["delete"].tooltip_text = "現在プレイ中のスロットは削除できない。" if info["delete"].disabled else "SLOT %d の保存を削除する。" % slot_id

func _slot_summary_text(summary: Dictionary) -> String:
	if not bool(summary.get("has_save", false)):
		return "空きスロット"
	var title = str(summary.get("ending_title", ""))
	if title != "":
		return "Loop %d / Day %d\nEnding: %s" % [int(summary.get("loop_index", 1)), int(summary.get("day", 1)), title]
	return "Loop %d / Day %d\n%s" % [int(summary.get("loop_index", 1)), int(summary.get("day", 1)), _phase_title(str(summary.get("phase", "day")))]

func _slot_meta_text(summary: Dictionary) -> String:
	if not bool(summary.get("has_save", false)):
		return "このスロットは未使用。"
	var updated = int(summary.get("updated_at_unix", 0))
	var updated_text = _format_timestamp(updated)
	return "HP %d/%d  MP %d  記憶接触 %d  ST %d\n更新: %s" % [
		int(summary.get("hp", 0)),
		int(summary.get("max_hp", 0)),
		int(summary.get("mp", 0)),
		int(summary.get("touch_count", 0)),
		int(summary.get("st", 0)),
		updated_text
	]

func _slot_body_text(summary: Dictionary) -> String:
	if not bool(summary.get("has_save", false)):
		return "夢に潜る準備はできている。新規開始で Day 1 から入る。"
	var last = str(summary.get("last_message", ""))
	if last == "":
		last = "前回のログがまだ無い。"
	return last

func _format_timestamp(unix_time: int) -> String:
	if unix_time <= 0:
		return "-"
	var dt = Time.get_datetime_dict_from_unix_time(unix_time)
	return "%04d-%02d-%02d %02d:%02d" % [int(dt.year), int(dt.month), int(dt.day), int(dt.hour), int(dt.minute)]

func _start_slot(slot_id: int, continue_existing: bool) -> void:
	_start_slot_with_tutorial(slot_id, continue_existing, true)

func _show_tutorial_prompt(slot_id: int) -> void:
	pending_tutorial_slot = slot_id
	if delete_confirm_panel != null:
		delete_confirm_panel.visible = false
	pending_delete_slot = -1
	if tutorial_prompt_panel == null:
		_start_slot_with_tutorial(slot_id, false, true)
		return
	if save_manager.has_save(slot_id):
		tutorial_prompt_label.text = "SLOT %d の保存を上書きして新しく始めます。\n現在の続きは消えます。チュートリアルをプレイしますか。" % slot_id
	else:
		tutorial_prompt_label.text = "SLOT %d で新しく始めます。\nチュートリアルをプレイしますか。" % slot_id
	tutorial_prompt_panel.visible = true

func _start_pending_tutorial_choice(play_tutorial: bool) -> void:
	_start_slot_with_tutorial(pending_tutorial_slot, false, play_tutorial)

func _start_slot_with_tutorial(slot_id: int, continue_existing: bool, play_tutorial: bool) -> void:
	selected_slot = slot_id
	state = RunState.new()
	director = RunDirector.new()
	if continue_existing and save_manager.has_save(slot_id):
		director.setup(state, slot_id, true)
	else:
		director.setup(state, slot_id, false)
		director.delete_saved_run(slot_id)
		director.begin_new_run(play_tutorial)
	session_active = true
	if tutorial_prompt_panel != null:
		tutorial_prompt_panel.visible = false
	if delete_confirm_panel != null:
		delete_confirm_panel.visible = false
	pending_delete_slot = -1
	title_overlay.visible = false
	game_root.visible = true
	_refresh_ui()
	_reset_game_scroll_to_top()
	_animate_reveal()

func _delete_slot(slot_id: int) -> void:
	if session_active and selected_slot == slot_id:
		return
	pending_delete_slot = slot_id
	if tutorial_prompt_panel != null:
		tutorial_prompt_panel.visible = false
	if delete_confirm_panel == null:
		save_manager.delete_save(slot_id)
		_refresh_title_overlay()
		return
	delete_confirm_label.text = "SLOT %d の保存を削除します。\nこの操作は戻せません。" % slot_id
	delete_confirm_panel.visible = true

func _confirm_delete_slot() -> void:
	if pending_delete_slot <= 0:
		return
	save_manager.delete_save(pending_delete_slot)
	pending_delete_slot = -1
	if delete_confirm_panel != null:
		delete_confirm_panel.visible = false
	_refresh_title_overlay()

func _cancel_delete_slot() -> void:
	pending_delete_slot = -1
	if delete_confirm_panel != null:
		delete_confirm_panel.visible = false
	_refresh_title_overlay()

func _reset_game_scroll_to_top() -> void:
	reset_scroll_frames = 8
	if game_scroll != null:
		game_scroll.scroll_vertical = 0

func _animate_reveal() -> void:
	var tween = create_tween()
	tween.set_parallel(true)
	for node in reveal_nodes:
		node.modulate.a = 0.0
		node.position.y += 12.0
		tween.tween_property(node, "modulate:a", 1.0, 0.22)
		tween.tween_property(node, "position:y", node.position.y - 12.0, 0.22)

func _refresh_ui() -> void:
	if not session_active or director == null or state == null:
		game_root.visible = false
		return
	game_root.visible = true
	title_button.visible = true
	if debug_toggle_button != null:
		debug_toggle_button.visible = true
		debug_toggle_button.text = "DEBUG: %s" % ("ON" if debug_mode_enabled else "OFF")
		_style_button(debug_toggle_button, "danger" if debug_mode_enabled else "locked")
	slot_badge["label"].text = "SLOT %d" % selected_slot
	phase_badge["label"].text = _phase_title(state.phase)
	loop_badge["label"].text = "Loop %d / Day %d" % [state.loop_index, state.day]
	header_blurb.text = state.last_message

	_update_metric(hp_metric, state.hp, state.max_hp, "%d / %d" % [state.hp, state.max_hp])
	_update_metric(st_metric, state.st, 100, "%d / 100" % state.st)
	mp_value.text = str(state.mp)
	touch_value.text = str(state.touch_count)
	energy_value.text = str(state.energy)

	_refresh_route_preview()
	_refresh_collection_panel()
	_refresh_scene_panel()
	_refresh_battle_panel()
	log_text.text = director.log_text()
	footer_label.text = "Autosave: SLOT %d / user://saves/slot_%d.json  |  タイトルへ戻るとスロット切替と新規開始ができる。" % [selected_slot, selected_slot]
	_render_actions()

func _update_metric(metric: Dictionary, value: int, max_value: int, text_value: String) -> void:
	metric["value"].text = text_value
	if metric["bar"] != null:
		metric["bar"].max_value = max_value
		metric["bar"].value = value

func _refresh_route_preview() -> void:
	_clear_children(route_flow)
	if state.night_nodes.is_empty():
		for token_variant in director.night_template_tokens(state.day):
			var template_column = VBoxContainer.new()
			template_column.add_theme_constant_override("separation", 6)
			route_flow.add_child(template_column)
			var chip = _make_chip(template_column, str(token_variant), Color("20334b"), _route_kind_edge(_kind_for_token(str(token_variant))))
			chip["label"].modulate = TEXT_MAIN
		return
	var available_indices = _available_route_indices()
	var grouped = {}
	var max_depth = -1
	for i in range(state.night_nodes.size()):
		var node = state.night_nodes[i]
		var depth = int(node.get("depth", i))
		max_depth = maxi(max_depth, depth)
		if not grouped.has(depth):
			grouped[depth] = []
		grouped[depth].append(i)
	for depth in range(max_depth + 1):
		var column = VBoxContainer.new()
		column.add_theme_constant_override("separation", 6)
		route_flow.add_child(column)

		var depth_label = Label.new()
		depth_label.text = "%d" % (depth + 1)
		depth_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		depth_label.modulate = TEXT_SOFT
		depth_label.add_theme_font_size_override("font_size", 11)
		column.add_child(depth_label)

		for index_variant in grouped.get(depth, []):
			var index = int(index_variant)
			var route_node = state.night_nodes[index]
			var visual = _route_node_visual(index, route_node)
			var enabled = state.phase == "night_map" and available_indices.has(index)
			_make_route_node_button(column, index, route_node, visual, enabled, depth + 1)
	if max_depth < 0:
		var chip = _make_chip(route_flow, "Day Hub", Color("20334b"), TEAL)
		chip["label"].modulate = TEXT_MAIN

func _route_node_visual(index: int, node: Dictionary) -> Dictionary:
	var kind = str(node.get("kind", "event"))
	var fill = Color("1a2738")
	var edge = _route_kind_edge(kind)
	if _available_route_indices().has(index):
		fill = Color("322817")
		edge = GOLD
	elif state.phase != "night_map" and index == state.current_node_index:
		fill = Color("2f2136")
		edge = GOLD
	elif bool(node.get("cleared", false)):
		fill = Color("18302f")
		edge = TEAL
	elif bool(node.get("visited", false)):
		fill = Color("213142")
		edge = BLUE
	return {"fill": fill, "edge": edge}

func _route_node_short_label(node: Dictionary) -> String:
	var token = str(node.get("token", ""))
	if token != "":
		return token
	match str(node.get("kind", "event")):
		"combat":
			return "C"
		"rest":
			return "R"
		"elite", "elite_option":
			return "E"
		"boss":
			return "BOSS"
		"final":
			return "FINAL"
		_:
			return "?"

func _route_kind_edge(kind: String) -> Color:
	match kind:
		"combat":
			return RED
		"rest":
			return TEAL
		"elite", "elite_option":
			return GOLD
		"boss", "final":
			return RED.lightened(0.1)
		_:
			return BLUE

func _available_route_indices() -> Array:
	var result = []
	var seen = {}
	for index_variant in state.night_frontier:
		var index = int(index_variant)
		if index >= 0 and index < state.night_nodes.size() and not seen.has(index):
			result.append(index)
			seen[index] = true
	if result.is_empty():
		for i in range(state.night_nodes.size()):
			var node = state.night_nodes[i]
			if bool(node.get("available", false)) and not seen.has(i):
				result.append(i)
				seen[i] = true
	if result.is_empty() and state.current_node_index >= 0 and state.current_node_index < state.night_nodes.size():
		result.append(state.current_node_index)
	return result

func _make_route_node_button(parent: Node, index: int, node: Dictionary, visual: Dictionary, enabled: bool, depth: int) -> Button:
	var button = Button.new()
	button.text = _route_node_short_label(node)
	button.tooltip_text = "列 %d: %s" % [depth, str(node.get("label", node.get("token", "node")))]
	button.focus_mode = Control.FOCUS_NONE
	button.disabled = not enabled
	button.custom_minimum_size = Vector2(56, 52)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 12)
	button.add_theme_color_override("font_color", TEXT_MAIN)
	button.add_theme_color_override("font_hover_color", TEXT_MAIN)
	button.add_theme_color_override("font_pressed_color", TEXT_MAIN)
	button.add_theme_color_override("font_disabled_color", TEXT_SOFT)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_apply_route_button_style(button, visual["fill"], visual["edge"])
	if enabled:
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.pressed.connect(_on_route_node_pressed.bind(index))
	parent.add_child(button)
	return button

func _apply_route_button_style(button: Button, fill: Color, edge: Color) -> void:
	var normal = StyleBoxFlat.new()
	normal.bg_color = fill
	normal.border_color = edge
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(18)
	normal.content_margin_left = 8
	normal.content_margin_right = 8
	normal.content_margin_top = 10
	normal.content_margin_bottom = 10
	button.add_theme_stylebox_override("normal", normal)

	var hover = normal.duplicate()
	hover.bg_color = fill.lightened(0.08)
	button.add_theme_stylebox_override("hover", hover)

	var pressed = normal.duplicate()
	pressed.bg_color = fill.darkened(0.1)
	button.add_theme_stylebox_override("pressed", pressed)

	var disabled = normal.duplicate()
	disabled.bg_color = fill.darkened(0.18)
	disabled.border_color = edge.darkened(0.25)
	button.add_theme_stylebox_override("disabled", disabled)

func _refresh_collection_panel() -> void:
	var relic_text = "Relics\n%s" % director.data.relic_summary(state.relics)
	relics_text.text = relic_text

	var memory_flags = []
	for key in state.flags.keys():
		var name = str(key)
		if name.begins_with("mf"):
			memory_flags.append(name)
	memory_flags.sort()
	var memory_summary = "記憶の痕跡\nなし" if memory_flags.is_empty() else "記憶の痕跡\n%d件" % memory_flags.size()
	if debug_mode_enabled and not memory_flags.is_empty():
		memory_summary += "\n%s" % ", ".join(memory_flags)
	flags_text.text = memory_summary

	var pending_parts = []
	var forced_count = state.pending_forced_events.size()
	if state.pending_forced_event_id != "" and forced_count == 0:
		forced_count = 1
	if forced_count > 0:
		pending_parts.append("強制イベント %d" % forced_count)
	var warp_count = state.pending_enemy_warps.size()
	if not state.pending_enemy_warp.is_empty() and warp_count == 0:
		warp_count = 1
	if warp_count > 0:
		pending_parts.append("敵歪み %d" % warp_count)
	pending_text.text = "Pending\n%s" % ("なし" if pending_parts.is_empty() else ", ".join(pending_parts))

func _refresh_scene_panel() -> void:
	scene_title_label.text = _scene_title()
	scene_detail_text.text = _scene_detail()
	scene_body_text.text = director.narrative_text()

func _refresh_battle_panel() -> void:
	if state.phase == "battle":
		var enemy = state.battle.get("enemy", {})
		battle_title_label.text = "Battle Summary: %s" % str(enemy.get("name", "Battle"))
		battle_intent_label.text = "次の敵行動: %s" % str(state.battle.get("next_intent", "待機"))
		battle_text.text = director.battle_summary_text()
	else:
		battle_title_label.text = "Deck / Route Notes"
		battle_intent_label.text = "デッキ枚数 %d  |  昼行動 %d" % [state.deck.size(), state.day_actions_left]
		battle_text.text = director.deck_text()

func _scene_title() -> String:
	match state.phase:
		"event":
			return str(state.current_event.get("title", "イベント"))
		"battle":
			return "Battle"
		"card_reward":
			return "Card Reward"
		"relic_reward":
			return "Relic Reward"
		"memory_choice":
			return "Memory Choice"
		"ended":
			return state.ending_title
		_:
			return _phase_title(state.phase)

func _scene_detail() -> String:
	match state.phase:
		"day":
			if _is_tutorial_loop():
				return "1周目は導線を少し絞っている。本棚は Day2、記録ノートは Day3 で解放。"
			if _is_loop2_plus():
				return "病室と病棟で昼を過ごす。昼の行動は 2 回までで、同じ行動はその日は選べない。"
			return "昼の行動は 2 回まで。同じ行動はその日は選べない。"
		"night_map":
			if _is_tutorial_loop():
				return "1周目の夜は短めの分岐ルート。2周目以降は同系統の構成で少し長くなる。"
			return "開いているノードから次の進路を選ぶ。金枠が現在の候補で、ルート図から直接押せる。"
		"rest":
			return "小休止。回復、削除、カード補充のいずれかを行う。"
		"battle":
			return director.status_text()
		"shop":
			if _is_loop2_plus():
				return "記録ノートを開いてデッキを整理する。MP を使ってカード、削除、強化、レリックを扱える。"
			return "MP を使ってカード購入、削除、強化、レリック購入ができる。"
		"relic_reward":
			return "エリート報酬。候補からレリックを 1 つ選ぶ。"
		"memory_choice":
			return _memory_choice_detail_text()
		"ended":
			return "次のループを始めるか、タイトルへ戻って別スロットを選ぶ。"
		_:
			return state.last_message

func _render_actions() -> void:
	current_actions = _build_actions()
	action_header_label.text = _phase_title(state.phase)
	action_hint_label.text = _action_hint()
	for i in range(action_buttons.size()):
		var button = action_buttons[i]
		if i < current_actions.size():
			var item = current_actions[i]
			button.visible = true
			button.text = str(item.get("label", "Action"))
			button.tooltip_text = str(item.get("tooltip", ""))
			button.disabled = bool(item.get("disabled", false))
			_style_button(button, str(item.get("tone", "neutral")))
		else:
			button.visible = false
			button.tooltip_text = ""

func _build_actions() -> Array:
	if not session_active:
		return []
	match state.phase:
		"event":
			var event_actions = []
			for i in range(state.current_event.get("choices", []).size()):
				var choice = state.current_event.get("choices", [])[i]
				event_actions.append(_action(_event_choice_label(choice), "event_choice", str(i), false, "event", _event_choice_tooltip(choice)))
			return event_actions
		"day":
			var walk_copy = _day_action_copy("walk")
			var nap_copy = _day_action_copy("nap")
			var chores_copy = _day_action_copy("chores")
			var shop_copy = _day_action_copy("shop")
			var book_copy = _day_action_copy("book")
			var walk_locked = _tutorial_day_action_locked_reason("walk")
			var nap_locked = _tutorial_day_action_locked_reason("nap")
			var chores_locked = _tutorial_day_action_locked_reason("chores")
			var shop_locked = _tutorial_day_action_locked_reason("shop")
			var book_locked = _tutorial_day_action_locked_reason("book")
			return [
				_day_action_button("walk", walk_copy, walk_locked),
				_day_action_button("nap", nap_copy, nap_locked),
				_day_action_button("chores", chores_copy, chores_locked),
				_day_action_button("shop", shop_copy, shop_locked),
				_day_action_button("book", book_copy, book_locked)
			]
		"shop":
			var shop_actions = [
				_action(_shop_remove_label(), "shop", "remove", _shop_remove_disabled(), "danger", _shop_remove_tooltip()),
				_action(_shop_upgrade_label(), "shop", "upgrade", _shop_upgrade_disabled(), "shop", _shop_upgrade_tooltip())
			]
			for i in range(6):
				var card = _shop_card_offer(i)
				var card_disabled = card.is_empty() or _shop_card_unavailable_reason(card) != ""
				var card_label = "売り切れ" if card.is_empty() else _shop_card_label(card)
				var card_tone = "neutral" if card_disabled else _tone_for_rarity(str(card.get("rarity", "common")))
				shop_actions.append(_action(card_label, "shop", "buy_card_%d" % i, card_disabled, card_tone, _shop_card_tooltip(card)))
			for i in range(3):
				var relic = _shop_relic_offer(i)
				var disabled = relic.is_empty() or _shop_relic_unavailable_reason(relic) != ""
				var label = "売り切れ" if relic.is_empty() else _shop_relic_label(relic)
				var tone = "neutral" if disabled else _tone_for_rarity(str(relic.get("rarity", "common")))
				shop_actions.append(_action(label, "shop", "buy_relic_%d" % i, disabled, tone, _shop_relic_tooltip(relic)))
			shop_actions.append(_action("閉じる", "shop", "leave", false, "neutral"))
			return shop_actions
		"night_map":
			var actions = []
			for index_variant in _available_route_indices():
				var route_index = int(index_variant)
				var node = state.night_nodes[route_index]
				var depth = int(node.get("depth", route_index)) + 1
				var prefix = "列%d  " % depth
				actions.append(_action(prefix + str(node.get("label", node.get("token", "node"))), "night_node", str(route_index), false, _tone_for_node(str(node.get("kind", "event")))))
			return actions
		"rest":
			return [
				_action("回復\n最大 HP の 30% 回復", "rest", "heal", false, "rest"),
				_action("カード削除\n不要札を 1 枚消す", "rest", "delete", false, "danger"),
				_action("カード3択\nコモン寄り報酬を見る", "rest", "card", false, "shop")
			]
		"final_choice":
			return [
				_action("見る\n扉の先を受け入れる", "final", "see", false, "memory"),
				_action("閉じる\n夜明けを見ないで進む", "final", "close", false, "danger")
			]
		"battle":
			var battle_actions = []
			for i in range(state.battle.get("hand", []).size()):
				var card = state.battle.get("hand", [])[i]
				var cost = int(card.get("cost", -1))
				var locked = bool(card.get("locked", false))
				var unavailable = _battle_card_unavailable_reason(card)
				var disabled = unavailable != ""
				var prefix = "LOCK " if locked else "X " if cost < 0 else "%dE " % cost
				var label_suffix = "\n%s" % unavailable if unavailable != "" else ""
				battle_actions.append(_action(prefix + str(card.get("name", "Card")) + "\n" + str(card.get("text", "")) + label_suffix, "battle_card", str(i), disabled, _battle_card_tone(card), _battle_card_tooltip(card)))
			if _debug_tools_available() and debug_mode_enabled:
				battle_actions.append(_action("DEBUG\n一撃で倒す", "debug_win_battle", "", false, "danger"))
			battle_actions.append(_action("ターン終了\n敵の行動へ進む", "battle_end_turn", "", false, "neutral"))
			return battle_actions
		"card_reward":
			var reward_actions = []
			for i in range(state.pending_card_choices.size()):
				var card = state.pending_card_choices[i]
				reward_actions.append(_action(_reward_card_label(card), "pick_card", str(i), false, _tone_for_rarity(str(card.get("rarity", "common"))), _card_tooltip(card)))
			reward_actions.append(_action("見送る", "skip_card", "", false, "neutral"))
			return reward_actions
		"relic_reward":
			var relic_actions = []
			for i in range(state.pending_relic_choices.size()):
				var relic = state.pending_relic_choices[i]
				var rarity = str(relic.get("rarity", "common"))
				relic_actions.append(_action("[%s] %s\n%s" % [rarity, str(relic.get("name", "Unknown")), str(relic.get("desc", ""))], "pick_relic", str(i), false, _tone_for_rarity(rarity)))
			return relic_actions
		"card_delete":
			var delete_actions = []
			for i in range(state.pending_delete_choices.size()):
				var deck_index = int(state.pending_delete_choices[i])
				var card_to_delete = state.deck[deck_index]
				delete_actions.append(_action("削除\n%s" % str(card_to_delete.get("name", "Unknown")), "delete_card", str(i), false, "danger"))
			delete_actions.append(_action("やめる", "cancel_delete", "", false, "neutral"))
			return delete_actions
		"memory_choice":
			return [
				_action(_memory_action_label("seal"), "memory", "seal", false, "rest"),
				_action(_memory_action_label("touch"), "memory", "touch", false, "memory"),
				_action(_memory_action_label("write"), "memory", "write", false, "shop")
			]
		"ended":
			return [
				_action("次のループを始める", "new_run", "", false, "memory"),
				_action("タイトルへ戻る", "back_to_title", "", false, "neutral")
			]
		_:
			return []

func _action(label: String, cmd: String, arg: String, disabled: bool = false, tone: String = "neutral", tooltip: String = "") -> Dictionary:
	return {"label": label, "cmd": cmd, "arg": arg, "disabled": disabled, "tone": tone, "tooltip": tooltip}

func _event_choice_label(choice: Dictionary) -> String:
	var label = str(choice.get("label", "選択"))
	var summary = _effects_summary(choice.get("effects", []), true)
	if summary == "":
		return label
	return "%s\n%s" % [label, summary]

func _event_choice_tooltip(choice: Dictionary) -> String:
	var card_lines = []
	for effect_variant in choice.get("effects", []):
		if typeof(effect_variant) != TYPE_DICTIONARY:
			continue
		var effect = effect_variant
		if str(effect.get("op", "")) != "card_add":
			continue
		var card = director.data.get_card(str(effect.get("card_id", ""))) if director != null else {}
		if card.is_empty():
			continue
		card_lines.append(_card_tooltip(card))
	if card_lines.is_empty():
		return ""
	return "獲得カード\n\n%s" % "\n\n".join(card_lines)

func _card_tooltip(card: Dictionary) -> String:
	var lines = [
		str(card.get("name", "Unknown")),
		"Rarity: %s / Cost: %s / Type: %s" % [
			str(card.get("rarity", "common")),
			_card_cost_label(card),
			str(card.get("type", "card"))
		]
	]
	var text = str(card.get("text", ""))
	if text != "":
		lines.append(text)
	var effect_text = _effects_summary(card.get("effects", []))
	if effect_text != "":
		lines.append("使用時: %s" % effect_text)
	var start_text = _effects_summary(card.get("battle_start_effects", []))
	if start_text != "":
		lines.append("戦闘開始時: %s" % start_text)
	var draw_text = _effects_summary(card.get("on_draw_effects", []))
	if draw_text != "":
		lines.append("ドロー時: %s" % draw_text)
	var end_text = _effects_summary(card.get("end_turn_effects", []))
	if end_text != "":
		lines.append("ターン終了時: %s" % end_text)
	return "\n".join(lines)

func _effects_summary(effects_value, include_empty: bool = false) -> String:
	if typeof(effects_value) != TYPE_ARRAY:
		return ""
	var parts = []
	for effect_variant in effects_value:
		var text = _effect_summary(effect_variant)
		if text != "":
			parts.append(text)
	if parts.is_empty() and include_empty:
		return "効果なし"
	return " / ".join(parts)

func _effect_summary(effect_value) -> String:
	if typeof(effect_value) != TYPE_DICTIONARY:
		return ""
	var effect = effect_value
	var amount = int(effect.get("amount", 0))
	match str(effect.get("op", "")):
		"hp_damage":
			return "HP -%d" % amount
		"hp_heal":
			return "HP +%d" % amount
		"block_add":
			return "防御 +%d" % amount
		"draw":
			return "ドロー +%d" % amount
		"energy_add":
			return "Energy +%d" % amount
		"mp_add":
			return "MP %s%d" % ["+" if amount >= 0 else "", amount]
		"st_add", "pressure_add":
			return "ST +%d" % amount
		"st_sub":
			return "ST -%d" % amount
		"distortion_add":
			return _distortion_effect_label(amount)
		"distortion_sub":
			return _distortion_effect_label(-amount)
		"card_add":
			var card = director.data.get_card(str(effect.get("card_id", ""))) if director != null else {}
			return "カード +%s" % str(card.get("name", effect.get("card_id", "")))
		"card_upgrade":
			return "カード強化 +%d" % int(effect.get("count", 1))
		"status_add":
			return "%s +%d" % [_status_label_for_ui(str(effect.get("status", effect.get("status_id", "状態")))), amount]
		"status_remove":
			var status_id = str(effect.get("status", effect.get("status_id", "状態")))
			var status_label = "全デバフ" if status_id == "debuff" else _status_label_for_ui(status_id)
			return "%s -%d" % [status_label, amount]
		"hand_discard_random":
			return "手札破棄 +%d" % amount
		"queue_backflow_roll":
			return "逆流判定"
		"buff_add":
			return _buff_effect_summary(effect)
		"flag_add":
			return _flag_effect_summary(str(effect.get("flag_id", "")))
	return ""

func _buff_effect_summary(effect: Dictionary) -> String:
	var meta = effect.get("meta", {})
	if typeof(meta) != TYPE_DICTIONARY:
		meta = {}
	var amount = int(meta.get("amount", 1))
	match str(effect.get("buff_id", "")):
		"next_night_block_start":
			return "次戦 防御 +%d" % amount
		"next_night_heal_start":
			return "夜開始 HP +%d" % amount
		"night_reward_extra_choice":
			return "次カード報酬候補 +%d" % amount
		"night_elite_reward_boost":
			return "次エリート報酬候補 +%d" % amount
		"next_battles_enemy_warp":
			return "次戦が歪む"
	return ""

func _flag_effect_summary(flag_id: String) -> String:
	if ["book_sleep", "book_key", "book_mirror"].has(flag_id):
		return "読む: %s" % _book_title_for_ui(flag_id)
	return ""

func _book_title_for_ui(book_id: String) -> String:
	if director != null and director.data != null:
		var title = director.data.book_title(book_id)
		if title != book_id:
			return title
	match book_id:
		"book_sleep":
			return "睡眠と夢"
		"book_key":
			return "鍵と境界"
		"book_mirror":
			return "鏡の章"
	return book_id

func _memory_choice_detail_text() -> String:
	var boss = state.pending_memory_boss if state != null else {}
	var boss_name = str(boss.get("name", "記憶"))
	var touch_card_name = _memory_touch_card_name()
	var lines = ["%s の記憶をどう扱うか選ぶ。" % boss_name]
	var memory_data = director.current_memory_choice_data()
	var prompt_lines = memory_data.get("prompt_lines", [])
	if typeof(prompt_lines) == TYPE_ARRAY:
		for line in prompt_lines:
			lines.append(str(line))
	var choices = memory_data.get("choices", {})
	if typeof(choices) == TYPE_DICTIONARY:
		for choice_id in ["seal", "touch", "write"]:
			var choice = choices.get(choice_id, {})
			if typeof(choice) != TYPE_DICTIONARY:
				continue
			var extra = ""
			if choice_id == "touch" and touch_card_name != "":
				extra = " / 記憶カード「%s」" % touch_card_name
			lines.append("%s: %s%s" % [
				str(choice.get("label", choice_id)),
				_memory_effect_summary(choice),
				extra
			])
	return "\n".join(lines)

func _memory_action_label(choice_id: String) -> String:
	var touch_card_name = _memory_touch_card_name()
	var choice = director.memory_choice_spec(choice_id)
	var suffix = ""
	if choice_id == "touch" and touch_card_name != "":
		suffix = "\n記憶カード: %s" % touch_card_name
	return "%s\n%s / %s\n%s%s" % [
		choice_id,
		str(choice.get("label", choice_id)),
		str(choice.get("subtext", "")),
		_memory_effect_summary(choice),
		suffix
	]

func _memory_effect_summary(choice: Dictionary) -> String:
	var explicit = str(choice.get("effect_summary", ""))
	if explicit != "":
		return explicit
	var effects = choice.get("effects", {})
	if typeof(effects) != TYPE_DICTIONARY:
		effects = {}
	var parts = [
		"ST %+d" % int(effects.get("st", 0)),
		"MP %+d" % int(effects.get("mp", 0))
	]
	if int(effects.get("touch", 0)) > 0:
		parts.append("記憶に触れる")
	var distortion = int(effects.get("distortion", 0))
	if distortion > 0:
		parts.append(_distortion_effect_label(distortion))
	elif distortion < 0:
		parts.append(_distortion_effect_label(distortion))
	return "効果：" + " / ".join(parts)

func _distortion_effect_label(amount: int) -> String:
	if amount >= 3:
		return "歪みが大きく増加"
	if amount == 2:
		return "歪みが増加"
	if amount == 1:
		return "歪みがやや増加"
	if amount == -1:
		return "歪みがやや減少"
	if amount <= -2:
		return "歪みが減少"
	return ""

func _status_label_for_ui(status_id: String) -> String:
	match status_id:
		"weak":
			return "弱体"
		"vulnerable":
			return "脆弱"
		"sedate":
			return "鎮静"
		"reflect":
			return "反射"
		"fury":
			return "怒気"
		"pursuit":
			return "追撃"
		"next_turn_energy_add":
			return "次ターンEnergy"
		"next_turn_draw_add":
			return "次ターンドロー"
		"hand_limit_add":
			return "手札上限"
		"enemy_damage_mul":
			return "敵ダメージ倍率"
	return status_id

func _memory_touch_card_name() -> String:
	if state == null or director == null:
		return ""
	var boss = state.pending_memory_boss
	var options = boss.get("victory_memory_choice", {})
	if typeof(options) != TYPE_DICTIONARY:
		return ""
	var touch_data = options.get("touch", {})
	if typeof(touch_data) != TYPE_DICTIONARY:
		return ""
	var card_id = str(touch_data.get("get_card", ""))
	if card_id == "":
		return ""
	var card = director.data.get_card(card_id)
	return str(card.get("name", card_id))

func _action_hint() -> String:
	match state.phase:
		"day":
			if _is_tutorial_loop():
				return "残り昼行動 %d。1周目は導線を絞っている。本棚は Day2、記録ノートは Day3 で解放。" % state.day_actions_left
			if _is_loop2_plus():
				return "残り昼行動 %d。病棟散策、休息、病棟の手伝い、記録ノート、談話室の本棚から 2 つ選ぶ。" % state.day_actions_left
			return "残り昼行動 %d。重複した行動はその日は選べない。" % state.day_actions_left
		"night_map":
			if _is_tutorial_loop():
				return "1周目も分岐あり。2周目以降は同じ系統のマスで 1 列ぶん長くなる。"
			return "金枠のノードが現在の分岐候補。左のルート図を直接押すか、下の候補ボタンから進める。"
		"rest":
			return "小休止。回復で安定、削除でデッキ圧縮、3択で増強。"
		"battle":
			if _debug_tools_available() and debug_mode_enabled:
				return "手札を切るかターン終了。DEBUG ON 中は『一撃で倒す』が使える。逃走は Turn4 以降、ボス戦不可。"
			return "手札を切るかターン終了。逃走は Turn4 以降、ボス戦不可。右上の戦闘欄で Intent と山札状況を確認できる。"
		"shop":
			return "店ではカード6枠、レリック3枠、削除、強化をまとめて扱える。閉じるまで店内に残る。"
		"card_reward":
			return "候補から 1 枚取るか見送る。"
		"relic_reward":
			if state.pending_return_phase == "__boss_memory__":
				return "Day2 / Day4 / Day6 ボス報酬。各プールから抽選された 3択から 1 つ選ぶ。"
			return "エリート報酬。レリックを 1 つ選ぶ。"
		"memory_choice":
			return "ボス勝利後の分岐。封じると安定、触れると伸びるが逆流しやすい。"
		_:
			return "画面下のボタンから現在フェーズの処理を進める。"

func _on_action_pressed(index: int) -> void:
	if index >= current_actions.size() or director == null:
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
		"rest":
			director.resolve_rest(str(item.get("arg", "")))
		"final":
			director.resolve_final_choice(str(item.get("arg", "")) == "see")
		"battle_card":
			director.play_battle_card(int(item.get("arg", "0")))
		"battle_end_turn":
			director.end_battle_turn()
		"debug_win_battle":
			if _debug_tools_available() and debug_mode_enabled:
				director.debug_win_battle()
		"pick_card":
			director.choose_card_reward(int(item.get("arg", "0")))
		"pick_relic":
			director.choose_relic_reward(int(item.get("arg", "0")))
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
		"back_to_title":
			_show_title_overlay(true)
			return
	director.save_run()
	_refresh_ui()

func _on_route_node_pressed(index: int) -> void:
	if director == null or state == null or state.phase != "night_map":
		return
	director.enter_night_node(index)
	director.save_run()
	_refresh_ui()

func _toggle_debug_mode() -> void:
	debug_mode_enabled = not debug_mode_enabled
	_refresh_ui()

func _phase_title(phase: String) -> String:
	match phase:
		"event":
			return "Event"
		"day":
			return "Day Hub"
		"shop":
			if _is_loop2_plus():
				return "Record Notes"
			return "Dream Diary"
		"night_map":
			return "Night Route"
		"rest":
			return "Rest Site"
		"final_choice":
			return "Final Gate"
		"battle":
			return "Battle"
		"card_reward":
			return "Card Reward"
		"relic_reward":
			return "Relic Reward"
		"card_delete":
			return "Card Delete"
		"memory_choice":
			return "Memory Choice"
		"ended":
			return "Ending"
		_:
			return phase.capitalize()

func _debug_tools_available() -> bool:
	return OS.is_debug_build()

func _is_tutorial_loop() -> bool:
	return state != null and state.loop_index == 1

func _is_loop2_plus() -> bool:
	return state != null and state.loop_index >= 2

func _card_cost_label(card: Dictionary) -> String:
	var cost = int(card.get("cost", -1))
	if cost < 0:
		return "X"
	return "%dE" % cost

func _reward_card_label(card: Dictionary) -> String:
	return "[%s / %s] %s\n%s" % [
		str(card.get("rarity", "common")),
		_card_cost_label(card),
		str(card.get("name", "Unknown")),
		str(card.get("text", ""))
	]

func _shop_relic_offer(index: int) -> Dictionary:
	if state == null or index < 0 or index >= state.shop_relic_offers.size():
		return {}
	return state.shop_relic_offers[index]

func _shop_card_offer(index: int) -> Dictionary:
	if state == null or index < 0 or index >= state.shop_card_offers.size():
		return {}
	return state.shop_card_offers[index]

func _shop_relic_label(relic: Dictionary) -> String:
	var reason = _shop_relic_unavailable_reason(relic)
	var suffix = "\n%s" % reason if reason != "" else ""
	return "[%s / MP %d] %s\n%s" % [
		str(relic.get("rarity", "common")),
		director.shop_relic_cost(relic),
		str(relic.get("name", "Unknown")),
		str(relic.get("desc", ""))
	] + suffix

func _shop_remove_label() -> String:
	var remaining = director.shop_remove_remaining()
	var cost = director.shop_remove_cost()
	var cost_text = "無料" if cost == 0 else "MP %d" % cost
	var reason = _shop_remove_unavailable_reason()
	var suffix = "\n%s" % reason if reason != "" else ""
	return "カード削除\n%s / 残り %d%s" % [cost_text, remaining, suffix]

func _shop_upgrade_label() -> String:
	var shop = director.data.run_config.get("shop", {})
	var cost = int(shop.get("upgrade_cost_mp", 2))
	var reason = _shop_upgrade_unavailable_reason()
	var suffix = "\n%s" % reason if reason != "" else ""
	return "ランダム強化\nMP %d%s" % [cost, suffix]

func _day_action_button(action: String, copy: Dictionary, lock_reason: String) -> Dictionary:
	var reason = _day_action_unavailable_reason(action, lock_reason)
	var disabled = reason != ""
	var tone = str(copy.get("tone", "day")) if not disabled else "locked"
	return _action(_day_action_button_label(copy, reason), "day_action", action, disabled, tone, reason)

func _day_action_unavailable_reason(action: String, lock_reason: String) -> String:
	if lock_reason != "":
		return lock_reason
	if state.day_actions_used.has(action):
		return "今日は選択済み"
	if state.day_actions_left <= 0:
		return "昼行動が残っていない"
	return ""

func _shop_card_label(card: Dictionary) -> String:
	var reason = _shop_card_unavailable_reason(card)
	var suffix = "\n%s" % reason if reason != "" else ""
	return "[%s / %s / MP %d] %s\n%s%s" % [
		str(card.get("rarity", "common")),
		_card_cost_label(card),
		director.shop_card_cost(card),
		str(card.get("name", "Unknown")),
		str(card.get("text", "")),
		suffix
	]

func _shop_card_unavailable_reason(card: Dictionary) -> String:
	if card.is_empty():
		return "売り切れ"
	var cost = director.shop_card_cost(card)
	if state.mp < cost:
		return "MP不足 %d/%d" % [state.mp, cost]
	return ""

func _shop_card_tooltip(card: Dictionary) -> String:
	if card.is_empty():
		return "この枠は売り切れ。"
	var reason = _shop_card_unavailable_reason(card)
	var tooltip = _card_tooltip(card)
	if reason != "":
		return "%s\n\n%s" % [reason, tooltip]
	return tooltip

func _shop_relic_unavailable_reason(relic: Dictionary) -> String:
	if relic.is_empty():
		return "売り切れ"
	var cost = director.shop_relic_cost(relic)
	if state.mp < cost:
		return "MP不足 %d/%d" % [state.mp, cost]
	return ""

func _shop_relic_tooltip(relic: Dictionary) -> String:
	if relic.is_empty():
		return "この枠は売り切れ。"
	var reason = _shop_relic_unavailable_reason(relic)
	var lines = [
		str(relic.get("name", "Unknown")),
		"Rarity: %s / MP %d" % [str(relic.get("rarity", "common")), director.shop_relic_cost(relic)],
		str(relic.get("desc", ""))
	]
	if reason != "":
		lines.push_front(reason)
	return "\n".join(lines)

func _shop_remove_disabled() -> bool:
	return _shop_remove_unavailable_reason() != ""

func _shop_remove_unavailable_reason() -> String:
	if not director.can_use_shop_remove():
		return "この周回の削除回数を使い切った"
	if state.deck.is_empty():
		return "削除できるカードがない"
	var cost = director.shop_remove_cost()
	if state.mp < cost:
		return "MP不足 %d/%d" % [state.mp, cost]
	return ""

func _shop_remove_tooltip() -> String:
	var reason = _shop_remove_unavailable_reason()
	var base = "デッキから不要なカードを1枚削除する。"
	return base if reason == "" else "%s\n%s" % [reason, base]

func _shop_upgrade_disabled() -> bool:
	return _shop_upgrade_unavailable_reason() != ""

func _shop_upgrade_unavailable_reason() -> String:
	if bool(state.flags.get("shop_upgrade_used_this_visit", false)):
		return "この来店では強化済み"
	var shop = director.data.run_config.get("shop", {})
	var cost = int(shop.get("upgrade_cost_mp", 2))
	if state.mp < cost:
		return "MP不足 %d/%d" % [state.mp, cost]
	if _upgradable_deck_count() <= 0:
		return "強化できるカードがない"
	return ""

func _shop_upgrade_tooltip() -> String:
	var reason = _shop_upgrade_unavailable_reason()
	var base = "ランダムな未強化カードを1枚強化する。"
	return base if reason == "" else "%s\n%s" % [reason, base]

func _upgradable_deck_count() -> int:
	var count = 0
	for card_variant in state.deck:
		var card = card_variant if typeof(card_variant) == TYPE_DICTIONARY else {}
		if not bool(card.get("upgraded", false)) and typeof(card.get("upgrade", null)) == TYPE_DICTIONARY:
			count += 1
	return count

func _battle_card_unavailable_reason(card: Dictionary) -> String:
	if bool(card.get("locked", false)):
		return "使用不可: LOCK"
	var cost = int(card.get("cost", -1))
	if cost < 0:
		return "使用不可"
	var energy = int(state.battle.get("energy", 0))
	if cost > energy:
		return "Energy不足 %d/%d" % [energy, cost]
	return ""

func _battle_card_tooltip(card: Dictionary) -> String:
	var reason = _battle_card_unavailable_reason(card)
	var tooltip = _card_tooltip(card)
	if reason != "":
		return "%s\n\n%s" % [reason, tooltip]
	return tooltip

func _tutorial_day_action_locked_reason(action: String) -> String:
	if not _is_tutorial_loop():
		return ""
	match action:
		"book":
			if state.day < 2:
				return "Day2 で解放"
		"shop":
			if state.day < 3:
				return "Day3 で解放"
	return ""

func _day_action_button_label(copy: Dictionary, lock_reason: String) -> String:
	var title = str(copy.get("title", "行動"))
	var detail = str(copy.get("detail", ""))
	if lock_reason != "":
		return "%s\n%s" % [title, lock_reason]
	return "%s\n%s" % [title, detail]

func _day_action_copy(action: String) -> Dictionary:
	if _is_loop2_plus():
		match action:
			"walk":
				return {"title": "病棟散策", "detail": "廊下や中庭を歩いて気配を探る", "tone": "day"}
			"nap":
				return {"title": "休息", "detail": "病室のベッドで目を閉じる", "tone": "rest"}
			"chores":
				return {"title": "病棟の手伝い", "detail": "リネンや配膳に触れて手を動かす", "tone": "day"}
			"shop":
				return {"title": "記録ノート", "detail": "メモ帳を開いて記憶とデッキを整理する", "tone": "shop"}
			"book":
				return {"title": "談話室の本棚", "detail": _reading_action_detail(), "tone": "memory"}
	match action:
		"walk":
			return {"title": "散歩", "detail": "駅前や通学路を歩く", "tone": "day"}
		"nap":
			return {"title": "昼寝", "detail": "MP を整えて夢を見る", "tone": "rest"}
		"chores":
			return {"title": "家事", "detail": "部屋や流しに向き合う", "tone": "day"}
		"shop":
			return {"title": "夢日記", "detail": "店でデッキを整える", "tone": "shop"}
		"book":
			return {"title": "読書", "detail": _reading_action_detail(), "tone": "memory"}
	return {"title": action, "detail": "", "tone": "neutral"}

func _reading_action_detail() -> String:
	if state == null:
		return "静かなページを開く"
	var parts = []
	for book_id in ["book_sleep", "book_key", "book_mirror"]:
		var progress = int(state.book_progress.get(book_id, 0))
		if state.completed_books.has(book_id) or progress >= 3:
			parts.append("%s 読了" % _book_title_for_ui(book_id))
		else:
			parts.append("%s あと%d回" % [_book_title_for_ui(book_id), 3 - progress])
	return "\n".join(parts)

func _tone_for_node(kind: String) -> String:
	match kind:
		"combat":
			return "attack"
		"rest":
			return "rest"
		"elite", "elite_option":
			return "shop"
		"boss", "final":
			return "danger"
		_:
			return "event"

func _kind_for_token(token: String) -> String:
	match token:
		"C":
			return "combat"
		"R", "REST":
			return "rest"
		"E?":
			return "elite"
		"BOSS":
			return "boss"
		"FINAL":
			return "final"
		_:
			return "event"

func _label_for_token(token: String) -> String:
	match token:
		"C":
			return "戦闘"
		"?":
			return "夜イベント"
		"R", "REST":
			return "小休止"
		"E?":
			return "危険候補"
		"BOSS":
			return "ボス"
		"FINAL":
			return "最終扉"
		_:
			return token

func _tone_for_rarity(rarity: String) -> String:
	match rarity:
		"memory":
			return "memory"
		"rare":
			return "shop"
		"uncommon":
			return "skill"
		"curse":
			return "danger"
		_:
			return "day"

func _battle_card_tone(card: Dictionary) -> String:
	if bool(card.get("locked", false)):
		return "locked"
	var rarity = str(card.get("rarity", "common"))
	if rarity == "memory":
		return "memory"
	if rarity == "curse" or str(card.get("type", "")) == "curse" or int(card.get("cost", 0)) < 0:
		return "danger"
	match str(card.get("type", "skill")):
		"attack":
			return "attack"
		"skill":
			return "skill"
		_:
			return "neutral"

func _clear_children(node: Node) -> void:
	for child in node.get_children():
		child.queue_free()

func _gradient_texture(size: Vector2i, colors: Array, fill_mode: int, from: Vector2, to: Vector2) -> GradientTexture2D:
	var gradient = Gradient.new()
	gradient.colors = PackedColorArray(colors)
	var offsets = PackedFloat32Array()
	for i in range(colors.size()):
		offsets.append(float(i) / float(max(1, colors.size() - 1)))
	gradient.offsets = offsets
	var texture = GradientTexture2D.new()
	texture.width = size.x
	texture.height = size.y
	texture.gradient = gradient
	texture.fill = fill_mode
	texture.fill_from = from
	texture.fill_to = to
	return texture

func _radial_glow_texture(size: Vector2i, color: Color) -> GradientTexture2D:
	var gradient = Gradient.new()
	gradient.colors = PackedColorArray([Color(color.r, color.g, color.b, 1.0), Color(color.r, color.g, color.b, 0.0)])
	gradient.offsets = PackedFloat32Array([0.0, 1.0])
	var texture = GradientTexture2D.new()
	texture.width = size.x
	texture.height = size.y
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 1.0)
	return texture
