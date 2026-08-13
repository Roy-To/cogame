extends Control

const RunState = preload("res://scripts/core/run_state.gd")
const RunDirector = preload("res://scripts/core/run_director.gd")
const SaveManagerClass = preload("res://scripts/core/save_manager.gd")
const SettingsManagerClass = preload("res://scripts/core/settings_manager.gd")
const SePlayerClass = preload("res://scripts/core/se_player.gd")
const PhaseRegistry = preload("res://scripts/core/phase_registry.gd")
const StoryPaginatorClass = preload("res://scripts/ui/story_paginator.gd")
const InputModeManagerClass = preload("res://scripts/core/input_mode_manager.gd")
const BgmPlayerClass = preload("res://scripts/core/bgm_player.gd")
const PhaseCommandBusClass = preload("res://scripts/core/phase_command_bus.gd")
const DiagnosticRecorderClass = preload("res://scripts/core/diagnostic_recorder.gd")
const DiagnosticBundleClass = preload("res://scripts/core/diagnostic_bundle.gd")
const RuntimeDiagnosticsClass = preload("res://scripts/core/runtime_diagnostics.gd")

const BG_BASE = Color("09111d")
const BG_DEEP = Color("132238")
const PANEL_BG = Color("122033")
const PANEL_EDGE = Color("3a5b74")
const TEXT_MAIN = Color("f6efe4")
const TEXT_MUTE = Color("c6d7e2")
const TEXT_SOFT = Color("a8bfce")
const GOLD = Color("e8b968")
const TEAL = Color("79d2be")
const RED = Color("d36b62")
const BLUE = Color("6ca2ff")
const COMBAT_ATTACK_FLASH = Color("ff4f5e")
const COMBAT_BLOCK_FLASH = Color("4acfff")
const NIGHT_ROUTE_PASSED_COLOR = Color("62c9bd", 0.78)
const NIGHT_ROUTE_FUTURE_COLOR = Color("c9c1ad", 0.46)
const NIGHT_ROUTE_AVAILABLE_COLOR = Color("f2c96f", 1.0)
const NIGHT_NODE_CURRENT_COLOR = Color("77e6ff", 1.0)
const NIGHT_NODE_PASSED_COLOR = Color("70b9b0", 0.68)
const NIGHT_NODE_FUTURE_COLOR = Color("d0c8b5", 0.66)
const NIGHT_NODE_AVAILABLE_COLOR = Color("e2bd6c", 0.96)
const ENEMY_ATTACK_ANTICIPATION_SECONDS = 0.36
const ENEMY_ATTACK_RECOVERY_SECONDS = 0.34
const ENEMY_ATTACK_WINDUP_DISTANCE = 10.0
const ENEMY_ATTACK_LUNGE_DISTANCE = 52.0
const SLOT_COLORS = [Color("87d6c4"), Color("f4c96b"), Color("ee8a72")]
const DISTORTION_ICON_MAX_LEVEL = 10
const DISTORTION_ICON_PATH = "res://assets/icons/memory/distortion_%02d.png"
const RESOURCE_ICON_HP = "res://assets/icons/effect/effect_hp.png"
const RESOURCE_ICON_MP = "res://assets/icons/effect/effect_mp.png"
const RESOURCE_ICON_BACKFLOW = "res://assets/icons/effect/effect_st.png"
const RESOURCE_ICON_ENERGY = "res://assets/icons/effect/effect_energy.png"
const RESOURCE_ICON_BLOCK = "res://assets/icons/effect/effect_block.png"
const BATTLE_ICON_DRAW = "res://assets/images/ui/ui_card_back.png"
const BATTLE_ICON_DISCARD = "res://assets/icons/effect/effect_card.png"
const BATTLE_ICON_EXHAUST = "res://assets/icons/shop/shop_remove.png"
const BATTLE_ICON_END_TURN = "res://assets/icons/card/battle_end_turn.png"
const MEMORY_CHOICE_ICON_SEAL = "res://assets/icons/memory/memory_seal.png"
const MEMORY_CHOICE_ICON_TOUCH = "res://assets/icons/memory/memory_touch.png"
const MEMORY_CHOICE_ICON_WRITE = "res://assets/icons/memory/memory_write.png"
const LOOP1_DAY_BACKGROUND_PATH = "res://assets/images/backgrounds/day_home_loop1.png"
const HOME_DAY_MAP_PATH = "res://assets/generated/pixel_runtime/images/ui/day/home_interactive_pixel_v2.png"
const HOSPITAL_DAY_MAP_PATH = "res://assets/generated/pixel_runtime/images/ui/day/hospital_ward_interactive_pixel_v2.png"
const NIGHT_ROUTE_MAP_PATH = "res://assets/generated/pixel_runtime/images/ui/night/dream_route_map_pixel_v2.png"
const UI_FONT_PATH = "res://assets/fonts/NotoSansJP-Variable.ttf"
const PIXEL_UI_FONT_PATH = "res://assets/fonts/x12y16pxMaruMonica.ttf"
const PIXEL_PROTOTYPE_BACKGROUND = "res://assets/generated/pixel_prototype/battle_common_pixel_v1.png"
const TITLE_LOGO_PATH = "res://assets/generated/title/memory_night_logo.png"
const TITLE_BACKGROUND_NIGHT_PATH = "res://assets/generated/title/title_bg_night.png"
const TITLE_BACKGROUND_HOSPITAL_PATH = "res://assets/generated/title/title_bg_hospital.png"
const TITLE_BACKGROUND_COURTYARD_PATH = "res://assets/generated/title/title_bg_courtyard.png"
const PIXEL_STORY_BACKGROUND = "res://assets/generated/pixel_prototype/story_records_corridor_pixel_v1.png"
const PIXEL_RUNTIME_ASSET_ROOT = "res://assets/generated/pixel_runtime/"
const PIXEL_PROTOTYPE_ENEMY_PATHS = {
	"enm_small_shadow": "res://assets/generated/pixel_prototype/enm_small_shadow_pixel_v1.png"
}
const PIXEL_PROTOTYPE_CARD_PATHS = {
	"atk_strike": "res://assets/generated/pixel_prototype/atk_strike_pixel_v1.png",
	"atk_line_cut": "res://assets/generated/pixel_prototype/atk_line_cut_pixel_v1.png",
	"atk_heavy_strike": "res://assets/generated/pixel_prototype/atk_heavy_strike_pixel_v1.png",
	"def_defend": "res://assets/generated/pixel_prototype/def_defend_pixel_v1.png",
	"skl_meditation": "res://assets/generated/pixel_prototype/skl_meditation_pixel_v1.png",
	"skl_breath": "res://assets/generated/pixel_prototype/skl_breath_pixel_v1.png",
	"mem_keyhole": "res://assets/generated/pixel_prototype/mem_keyhole_pixel_v1.png"
}
const TOUCH_SCROLL_THRESHOLD = 12.0
const MOBILE_NIGHT_SCROLL_DRAG_THRESHOLD = 6.0
const MOBILE_NIGHT_NODE_SIZE = Vector2(140, 126)
const MOBILE_NIGHT_NODE_ICON_SIZE = 80
const MOBILE_NIGHT_NODE_ICON_TOP = 6
const ACHIEVEMENT_HINT_UNLOCK_LOOPS = 3
const ACCESSIBILITY_FONT_SIZE_KEYS = ["font_size", "normal_font_size", "bold_font_size", "italics_font_size", "mono_font_size"]
const ACHIEVEMENTS = [
	{
		"id": "tutorial_clear",
		"title": "はじめての朝",
		"description": "チュートリアルをクリアした。",
		"hint": "最初の夜を最後まで進めよう。",
		"icon": "res://assets/icons/achievement/tutorial_clear.png"
	},
	{
		"id": "ed_true_clear",
		"title": "痛みの先の朝",
		"description": "TRUE END に到達した。",
		"hint": "歪みを抑え、記憶に触れながら、逆流を小さく保って最深部へ。",
		"icon": "res://assets/icons/achievement/true_clear.png"
	},
	{
		"id": "ed_true_fail",
		"title": "届かなかった朝",
		"description": "TRUE END・届かなかった朝 に到達した。",
		"hint": "現実へ向かう条件を整えたうえで、最後の記憶に敗れる。",
		"icon": "res://assets/icons/achievement/true_fail.png"
	},
	{
		"id": "ed_normal_clear",
		"title": "曖昧な自分",
		"description": "NORMAL END に到達した。",
		"hint": "歪みと逆流を中程度に抑え、六日目の夜を越えよう。",
		"icon": "res://assets/icons/achievement/normal_clear.png"
	},
	{
		"id": "ed_bad1",
		"title": "沈む前に",
		"description": "『沈む前に』に到達した。",
		"hint": "最終日より前に、何度も夜の戦いで倒れてみる。",
		"icon": "res://assets/icons/achievement/bad1.png"
	},
	{
		"id": "ed_bad2",
		"title": "届かなかった結末",
		"description": "『届かなかった結末』に到達した。",
		"hint": "逆流を限界まで高めたまま、六日目の夜を越える。",
		"icon": "res://assets/icons/achievement/bad2.png"
	},
	{
		"id": "ed_fiction_clear",
		"title": "完成した幸福",
		"description": "FICTION END・完成した幸福 に到達した。",
		"hint": "歪みを深め、逆流を抑えながら理想の世界の最深部に勝利する。",
		"icon": "res://assets/icons/achievement/fiction_clear.png"
	},
	{
		"id": "ed_fiction_fail",
		"title": "崩れた理想",
		"description": "FICTION END・崩れた理想 に到達した。",
		"hint": "理想の世界へ入る条件を整えたうえで、最後の戦いに敗れる。",
		"icon": "res://assets/icons/achievement/fiction_fail.png"
	},
	{
		"id": "ed_secret_margin",
		"title": "余白の外",
		"description": "SECRET END・余白の外 に到達した。",
		"hint": "三冊すべてを読み終え、歪みと逆流を十分に高めて六日目を越える。",
		"icon": "res://assets/icons/achievement/secret_margin.png"
	},
	{
		"id": "ed_midrun_break",
		"title": "夜の途中で",
		"description": "『夜の途中で』に到達した。",
		"hint": "夜の途中で記憶をつなぐ力を使い果たす。",
		"icon": "res://assets/icons/achievement/midrun_break.png"
	}
]

var save_manager = SaveManagerClass.new()
var settings_manager = SettingsManagerClass.new()
var settings = {}
var se_player = null
var bgm_player = null
var story_paginator = StoryPaginatorClass.new()
var input_mode_manager = InputModeManagerClass.new()
var phase_command_bus = PhaseCommandBusClass.new()
var diagnostic_recorder = DiagnosticRecorderClass.new()
var runtime_diagnostics = null

var state = null
var director = null
var session_active = false
var selected_slot = SaveManagerClass.DEFAULT_SLOT
var pending_tutorial_slot = SaveManagerClass.DEFAULT_SLOT
var pending_run_mode_slot = SaveManagerClass.DEFAULT_SLOT
var pending_delete_slot = -1

var game_root
var game_margin
var game_scroll
var main_shell
var header_panel_node
var header_top_row
var background_image_rect
var background_scrim
var background_map_overlay_rect
var background_noise_rect
var current_background_path = ""
var background_texture_cache = {}
var content_row
var left_col
var center_col
var right_col
var title_overlay
var title_layout
var title_version_label
var title_logo_rect
var title_button_row
var title_status_label
var title_emblem_rect
var run_mode_prompt_panel
var run_mode_prompt_label
var tutorial_prompt_panel
var tutorial_prompt_label
var tutorial_overlay
var tutorial_focus_ring
var tutorial_guide_panel
var tutorial_guide_kicker
var tutorial_guide_label
var tutorial_guide_button
var tutorial_active_hint_id = ""
var tutorial_focus_targets = []
var delete_confirm_panel
var delete_confirm_label
var config_overlay
var config_panel
var config_master_slider
var config_bgm_slider
var config_se_slider
var config_master_value
var config_bgm_value
var config_se_value
var config_fullscreen_option
var config_window_size_option
var config_animation_option
var config_repeat_run_assist_option
var config_text_scale_option
var config_high_contrast_option
var config_reduced_motion_option
var config_run_history_label
var config_status_label
var config_tutorial_description
var config_tutorial_replay_button
var config_tutorial_skip_button
var config_tutorial_skip_confirm_panel
var config_tutorial_skip_confirm_label
var slot_cards = []
var ambient_nodes = []
var reveal_nodes = []

var slot_badge = {}
var phase_badge = {}
var loop_badge = {}
var distortion_badge = {}
var app_title_label
var app_subtitle_label
var header_blurb
var header_resource_flow
var header_resource_values = {}
var header_relic_section
var header_relic_flow
var header_relic_detail_label
var header_relic_buttons = []
var header_relic_signature = ""
var header_selected_relic_id = ""
var relic_detail_overlay
var relic_detail_icon
var relic_detail_name_label
var relic_detail_rarity_label
var relic_detail_description_label
var relic_detail_id = ""
var footer_label
var title_button
var title_quick_new_button
var title_quick_continue_button
var title_quick_config_button
var title_achievements_button
var achievements_overlay
var achievements_panel
var achievements_grid
var achievements_progress_label
var achievements_hint_status_label
var achievements_detail_label
var achievement_buttons = []
var header_config_button
var deck_button
var discard_pile_button
var exhaust_pile_button
var battle_hand_dock
var battle_hand_control_row
var battle_hand_left_rail
var battle_hand_right_rail
var battle_energy_label
var battle_draw_pile_button
var battle_discard_pile_button
var battle_exhaust_pile_button
var battle_end_turn_button
var deck_overlay
var deck_canvas
var deck_summary_label
var deck_hint_label
var deck_close_button
var deck_card_buttons = []
var deck_card_visuals = []
var deck_preview_overlay
var deck_preview_card
var deck_preview_visual = {}
var deck_preview_upgrade_card
var deck_preview_upgrade_visual = {}
var deck_preview_before_label
var deck_preview_after_label
var deck_preview_upgrade_arrow
var deck_preview_close_button
var deck_preview_delete_button
var deck_preview_reward_button
var deck_delete_mode = false
var deck_upgrade_mode = false
var deck_overlay_source = "deck"
var deck_delete_selected_choice = -1
var deck_upgrade_selected_choice = -1
var card_reward_preview_choice = -1
var deck_preview_text_scroll_active = false
var deck_preview_text_scroll_start_pointer = Vector2.ZERO
var deck_preview_text_scroll_start_value = 0.0
var debug_toggle_button
var debug_defeat_enemy_button
var debug_mode_enabled = false
var last_screen_layout_kind = ""
var observed_backflow_serial = -1
var backflow_alert_panel
var backflow_alert_label
var backflow_alert_generation = 0
var book_completion_alert_panel
var book_completion_alert_label
var book_completion_alert_generation = 0
var observed_completed_books = []
var observed_completed_books_initialized = false
var observed_block_absorb_serial = -1
var observed_hp_damage_serial = -1
var observed_enemy_attack_effect_serial = -1
var observed_enemy_defeat_effect_serial = -1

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
var protagonist_image_rect
var battle_stage_box
var battle_stage_enemy_row
var battle_enemy_slots = []
var battle_stage_title_label
var battle_stage_enemy_status_label
var battle_stage_intent_label
var battle_stage_player_status_label
var battle_stage_piles_label
var battle_stage_debug_label
var battle_title_label
var battle_intent_label
var battle_enemy_image_rect
var battle_text
var log_text
var action_header_label
var action_hint_label
var action_scroll
var action_grid
var action_buttons = []
var action_card_visuals = []
var action_icon_label_visuals = []
var action_choice_rows = []
var rest_choice_rows = []
var action_card_reward_layout = {}
var landscape_action_hud = {}
var mobile_day_panel
var mobile_day_home_map_rect
var mobile_day_map_rect
var mobile_day_buttons = []
var mobile_day_button_visuals = []
var mobile_day_message_panel
var mobile_day_message_text
var landscape_day_hud = {}
var mobile_adv_panel
var mobile_adv_title_label
var mobile_adv_body_text
var mobile_adv_choice_buttons = []
var mobile_adv_choice_rows = []
var landscape_adv_hud = {}
var mobile_event_choice_preview = {}
var desktop_event_choice_preview = {}
var event_choice_confirm_index = -1
var event_choice_confirm_event_id = ""
var event_preview_text_scroll_active = false
var event_preview_scroll_effect
var event_preview_text_scroll_start_pointer = Vector2.ZERO
var event_preview_text_scroll_start_value = 0.0
var mobile_night_panel
var mobile_night_scroll
var mobile_night_canvas
var mobile_night_buttons = []
var mobile_night_button_visuals = []
var mobile_night_lines = []
var mobile_night_last_focus_index = -2
var mobile_night_scroll_dragging = false
var mobile_night_scroll_drag_moved = false
var mobile_night_scroll_drag_start_pointer = Vector2.ZERO
var mobile_night_scroll_drag_start_value = 0
var mobile_night_scroll_touch_index = -1
var mobile_night_scroll_touch_start_pointer = Vector2.ZERO
var mobile_night_scroll_touch_start_value = 0
var landscape_night_hud = {}
var mobile_battle_panel
var mobile_battle_enemy_buttons = []
var mobile_battle_enemy_visuals = []
var mobile_battle_card_buttons = []
var mobile_battle_card_visuals = []
var mobile_battle_card_focus_scrim
var mobile_battle_drag_hint
var mobile_battle_player_drop_zone
var mobile_battle_end_turn_button
var mobile_battle_energy_label
var mobile_battle_draw_pile_button
var mobile_battle_discard_pile_button
var mobile_battle_exhaust_pile_button
var mobile_battle_player_hp_bar
var mobile_battle_player_hp_label
var mobile_battle_player_block_panel
var mobile_battle_player_block_label
var mobile_battle_status_flow
var mobile_battle_status_buttons = []
var mobile_battle_status_detail_panel
var mobile_battle_status_detail_label
var mobile_battle_selected_status_id = ""
var mobile_battle_selected_card_index = -1
var mobile_battle_drag_button_index = -1
var mobile_battle_drag_origin_position = Vector2.ZERO
var mobile_battle_drag_origin_rotation = 0.0
var mobile_battle_drag_start_pointer = Vector2.ZERO
var mobile_battle_drag_scroll_vertical = 0
var mobile_battle_drag_active = false
var mobile_battle_text_scroll_active = false
var mobile_battle_text_scroll_start_value = 0.0
var landscape_battle_top_bar
var landscape_battle_bottom_dock
var landscape_battle_title_label
var landscape_battle_resource_label
var landscape_battle_meta_label
var landscape_battle_resource_values = {}
var landscape_battle_distortion_icon
var landscape_battle_relic_flow
var landscape_debug_defeat_enemy_button
var current_actions = []
var reset_scroll_frames = 0
var main_touch_scroll_index = -1
var main_touch_scroll_start_pointer = Vector2.ZERO
var main_touch_scroll_start_value = 0
var main_touch_scroll_dragging = false

func _ready() -> void:
	input_mode_manager.ensure_actions()
	_apply_bundled_ui_font()
	debug_mode_enabled = OS.has_environment("COGAME_DEBUG_DEFAULT_ON") and OS.get_environment("COGAME_DEBUG_DEFAULT_ON") == "1" and _debug_tools_available()
	settings = settings_manager.load_settings()
	settings_manager.apply(settings)
	se_player = SePlayerClass.new()
	add_child(se_player)
	bgm_player = BgmPlayerClass.new()
	add_child(bgm_player)
	runtime_diagnostics = RuntimeDiagnosticsClass.new()
	add_child(runtime_diagnostics)
	_build_ui()
	_apply_accessibility_settings()
	if OS.has_environment("COGAME_AUTO_LOAD_SLOT"):
		_start_slot_with_tutorial(int(OS.get_environment("COGAME_AUTO_LOAD_SLOT")), true, false)
		_apply_auto_phase_from_env()
	else:
		_show_title_overlay()
	if OS.has_environment("COGAME_AUTO_CONFIG") and OS.get_environment("COGAME_AUTO_CONFIG") == "1":
		_show_title_overlay()
		_show_config_panel()
	if OS.has_feature("web"):
		JavaScriptBridge.eval("globalThis.__cogameRuntimeReady = { version: 1 };")

func _apply_bundled_ui_font() -> void:
	var font_path = PIXEL_UI_FONT_PATH if _pixel_art_prototype_enabled() else UI_FONT_PATH
	var bundled_font = load(font_path)
	if bundled_font == null:
		push_warning("Bundled UI font could not be loaded: %s" % font_path)
		return
	if _pixel_art_prototype_enabled():
		var pixel_font = bundled_font.duplicate()
		if pixel_font is FontFile:
			pixel_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
			pixel_font.hinting = TextServer.HINTING_NONE
			pixel_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
			pixel_font.oversampling = 1.0
		var pixel_theme = Theme.new()
		pixel_theme.default_font = pixel_font
		pixel_theme.default_font_size = 16
		theme = pixel_theme
		return
	var weighted_font = FontVariation.new()
	weighted_font.base_font = bundled_font
	var text_server = TextServerManager.get_primary_interface()
	weighted_font.variation_opentype = {text_server.name_to_tag("wght"): 600}
	var ui_theme = Theme.new()
	ui_theme.default_font = weighted_font
	theme = ui_theme

func _play_se(sound_id: String, volume_db: float = 0.0, pitch_jitter: float = 0.0) -> void:
	if se_player != null:
		se_player.play(sound_id, volume_db, pitch_jitter)

func _queue_se(sound_id: String, delay: float, volume_db: float = 0.0, pitch_jitter: float = 0.0) -> void:
	get_tree().create_timer(delay).timeout.connect(_play_se.bind(sound_id, volume_db, pitch_jitter))

func _audio_snapshot() -> Dictionary:
	return {
		"phase": str(state.phase) if state != null else "",
		"hp": int(state.hp) if state != null else 0,
		"mp": int(state.mp) if state != null else 0,
		"block": int(state.battle.get("player_block", 0)) if state != null and state.phase == "battle" else 0,
	}

func _play_card_type_se(card: Dictionary) -> void:
	match str(card.get("type", "skill")):
		"attack":
			_play_se("se_card_attack", 0.0, 0.025)
		"power":
			_play_se("se_card_power", -1.0, 0.015)
		"memory":
			_play_se("se_card_memory", -1.0, 0.015)
		_:
			_play_se("se_card_skill", -1.0, 0.025)

func _play_action_se_before(item: Dictionary) -> void:
	var command = str(item.get("cmd", ""))
	var argument = str(item.get("arg", ""))
	match command:
		"event_choice":
			_play_se("se_event_choice", -1.0, 0.02)
		"day_action":
			_play_se("se_day_action", -1.0, 0.02)
		"cancel_day_action", "cancel_delete", "skip_card", "back_to_title":
			_play_se("se_ui_cancel", -2.0, 0.02)
		"shop":
			if argument == "leave":
				_play_se("se_ui_cancel", -2.0, 0.02)
			elif argument == "upgrade":
				_play_se("se_card_upgrade", -1.0)
			elif argument.begins_with("buy_"):
				_play_se("se_shop_purchase", -1.0, 0.02)
			else:
				_play_se("se_ui_confirm", -2.0, 0.02)
		"night_node":
			_play_se("se_map_node_select", -1.0, 0.02)
		"rest":
			_play_se("se_rest_heal" if argument == "heal" else "se_ui_confirm", -1.0, 0.02)
		"final":
			_play_se("se_final_gate_open", -1.0)
		"battle_card":
			var hand = _ensure_array(state.battle.get("hand", [])) if state != null and state.phase == "battle" else []
			var card_index = int(argument)
			if card_index >= 0 and card_index < hand.size():
				_play_card_type_se(_ensure_dict(hand[card_index]))
		"battle_end_turn":
			_play_se("se_turn_end", -1.0, 0.015)
		"pick_relic":
			_play_se("se_reward_relic", -1.0, 0.02)
		"delete_card":
			_play_se("se_card_remove", -1.0, 0.02)
		"memory":
			_play_se("se_memory_%s" % argument, -1.0)
		"new_run":
			_play_se("se_ui_confirm", -2.0, 0.02)

func _play_audio_after_action(before: Dictionary, command: String = "") -> void:
	if state == null:
		return
	var before_phase = str(before.get("phase", ""))
	var after_phase = str(state.phase)
	if before_phase != "battle" and after_phase == "battle":
		_play_se("se_battle_start", -1.0)
	if before_phase == "battle" and after_phase != "battle":
		if ["card_reward", "relic_reward", "memory_choice", "night_map"].has(after_phase):
			_play_se("se_battle_victory", -1.0)
		else:
			_play_se("se_battle_defeat", -1.0)
	if before_phase != after_phase and ["card_reward", "relic_reward"].has(after_phase):
		_queue_se("se_reward_open", 0.16, -2.0)
	if before_phase != "ended" and after_phase == "ended":
		_queue_se("se_ending_reveal", 0.18, -1.0)
	if before_phase == "battle" and after_phase == "battle":
		if int(state.hp) > int(before.get("hp", state.hp)):
			_play_se("se_heal", -1.0, 0.02)
		if int(state.battle.get("player_block", 0)) > int(before.get("block", 0)):
			_play_se("se_block_gain", -2.0, 0.02)
			_flash_combat_item(_player_block_flash_target(), COMBAT_BLOCK_FLASH)
		if command == "battle_end_turn":
			_queue_se("se_card_draw", 0.38, -3.0, 0.03)
	if int(state.mp) > int(before.get("mp", state.mp)):
		_play_se("se_mp_gain", -3.0, 0.02)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		if session_active and director != null:
			director.save_run()
	elif what == NOTIFICATION_RESIZED:
		_apply_screen_layout()
		_apply_title_responsive_layout()

func _process(delta: float) -> void:
	_track_active_playtime(delta)
	if reset_scroll_frames > 0:
		if game_scroll != null:
			game_scroll.scroll_vertical = 0
		reset_scroll_frames -= 1
	var animation_speed = _animation_speed()
	if not _motion_effects_enabled():
		return
	var time_s = float(Time.get_ticks_msec()) / 1000.0 * animation_speed
	for item in ambient_nodes:
		var node = item["node"]
		var base = item["base"]
		var speed = float(item["speed"])
		var amplitude = float(item["amplitude"])
		var phase = float(item["phase"])
		node.position = base + Vector2(cos(time_s * speed + phase), sin(time_s * speed * 0.8 + phase)) * amplitude
		node.modulate.a = float(item["alpha"]) + sin(time_s * speed + phase) * 0.05

func _track_active_playtime(delta: float) -> void:
	if not session_active or state == null or state.phase == "ended":
		return
	if game_root == null or not game_root.visible or title_overlay == null or title_overlay.visible:
		return
	if config_overlay != null and config_overlay.visible:
		return
	if DisplayServer.get_name().to_lower() != "headless" and not DisplayServer.window_is_focused():
		return
	var active_delta = clampf(delta, 0.0, 0.5)
	if active_delta <= 0.0:
		return
	state.active_play_seconds += active_delta
	state.phase_play_seconds[state.phase] = float(state.phase_play_seconds.get(state.phase, 0.0)) + active_delta

func _input(event: InputEvent) -> void:
	if input_mode_manager.observe(event):
		call_deferred("_ensure_phase_focus")
		_refresh_input_prompt()
	var cancel_pressed = event.is_action_pressed("ui_cancel") or event.is_action_pressed("game_cancel")
	if relic_detail_overlay != null and relic_detail_overlay.visible and cancel_pressed:
		_hide_relic_detail_popup()
		get_viewport().set_input_as_handled()
		return
	if deck_overlay != null and deck_overlay.visible and cancel_pressed:
		if deck_preview_overlay != null and deck_preview_overlay.visible:
			_hide_deck_card_preview()
		else:
			_on_deck_overlay_close_pressed()
		get_viewport().set_input_as_handled()
		return
	if _handle_semantic_input(event):
		return
	if _handle_main_touch_scroll(event):
		return
	if event_preview_text_scroll_active:
		if event is InputEventMouseMotion or event is InputEventScreenDrag:
			_update_event_preview_text_scroll(event.position)
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			event_preview_text_scroll_active = false
		elif event is InputEventScreenTouch and not event.pressed:
			event_preview_text_scroll_active = false
		return
	if deck_preview_text_scroll_active:
		if event is InputEventMouseMotion or event is InputEventScreenDrag:
			_update_deck_preview_text_scroll(event.position)
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			deck_preview_text_scroll_active = false
		elif event is InputEventScreenTouch and not event.pressed:
			deck_preview_text_scroll_active = false
		return
	if mobile_battle_drag_button_index < 0:
		return
	if event is InputEventMouseMotion:
		if mobile_battle_text_scroll_active:
			_update_mobile_battle_card_text_scroll(event.position)
		else:
			_update_mobile_battle_card_drag(event.position)
	elif event is InputEventScreenDrag:
		if mobile_battle_text_scroll_active:
			_update_mobile_battle_card_text_scroll(event.position)
		else:
			_update_mobile_battle_card_drag(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_finish_mobile_battle_card_drag(event.position)
	elif event is InputEventScreenTouch and not event.pressed:
		_finish_mobile_battle_card_drag(event.position)

func _handle_semantic_input(event: InputEvent) -> bool:
	if not session_active or state == null or director == null:
		return false
	if event.is_action_pressed("game_context_previous"):
		if _story_pagination_active() and story_paginator.has_previous():
			_change_story_page(-1)
		else:
			_cycle_battle_enemy_target(-1)
		get_viewport().set_input_as_handled()
		return true
	if event.is_action_pressed("game_context_next"):
		if _story_pagination_active() and story_paginator.has_next():
			_change_story_page(1)
		else:
			_cycle_battle_enemy_target(1)
		get_viewport().set_input_as_handled()
		return true
	if event.is_action_pressed("game_end_turn") and state.phase == "battle":
		_on_mobile_battle_end_turn_pressed()
		get_viewport().set_input_as_handled()
		return true
	if event.is_action_pressed("game_deck"):
		_on_deck_button_pressed()
		get_viewport().set_input_as_handled()
		return true
	if event.is_action_pressed("game_cancel") and _story_pagination_active() and story_paginator.has_previous():
		_change_story_page(-1)
		get_viewport().set_input_as_handled()
		return true
	if event.is_action_pressed("game_confirm"):
		var focused = get_viewport().gui_get_focus_owner()
		if focused is Button and focused.is_visible_in_tree() and not focused.disabled:
			if focused in mobile_battle_card_buttons:
				var action_index = int(focused.get_meta("action_index", -1))
				if action_index >= 0:
					_on_action_pressed(action_index)
			else:
				focused.pressed.emit()
			get_viewport().set_input_as_handled()
			return true
	return false

func _cycle_battle_enemy_target(direction: int) -> void:
	if state.phase != "battle":
		return
	var enemies = _battle_enemies()
	var living_indices = []
	for i in range(enemies.size()):
		var enemy_state = _ensure_dict(enemies[i])
		if bool(enemy_state.get("alive", true)) and int(enemy_state.get("hp", 0)) > 0:
			living_indices.append(i)
	if living_indices.size() < 2:
		return
	var selected = int(state.battle.get("selected_enemy_index", living_indices[0]))
	var position = living_indices.find(selected)
	if position < 0:
		position = 0
	else:
		position = posmod(position + direction, living_indices.size())
	_execute_phase_command({"cmd": "select_enemy_target", "arg": living_indices[position]})
	director.save_run()
	_play_se("se_ui_confirm", -5.0, 0.01)
	_refresh_ui()

func _ensure_phase_focus() -> void:
	if not input_mode_manager.uses_focus_navigation() or not session_active:
		return
	var focused = get_viewport().gui_get_focus_owner()
	if focused is Control and focused.is_visible_in_tree() and focused.focus_mode != Control.FOCUS_NONE:
		if not (focused is BaseButton) or not focused.disabled:
			return
	var candidates = []
	if state != null and state.phase == "battle":
		candidates.append_array(mobile_battle_card_buttons)
		candidates.append(mobile_battle_end_turn_button)
	else:
		candidates.append_array(mobile_adv_choice_buttons)
		candidates.append_array(action_buttons)
	for candidate in candidates:
		if candidate is Control and candidate.is_visible_in_tree() and candidate.focus_mode != Control.FOCUS_NONE:
			if not (candidate is BaseButton) or not candidate.disabled:
				candidate.grab_focus()
				return

func _refresh_input_prompt() -> void:
	if action_hint_label == null or state == null:
		return
	var base_hint = _action_hint()
	var prompt = input_mode_manager.prompt()
	action_hint_label.text = base_hint if prompt == "" else "%s\n%s" % [base_hint, prompt]

func _handle_main_touch_scroll(event: InputEvent) -> bool:
	if game_scroll == null or not game_scroll.is_visible_in_tree():
		_reset_main_touch_scroll()
		return false
	if event_preview_text_scroll_active or deck_preview_text_scroll_active or mobile_battle_drag_button_index >= 0:
		_reset_main_touch_scroll()
		return false
	if deck_overlay != null and deck_overlay.visible:
		_reset_main_touch_scroll()
		return false
	if event is InputEventScreenTouch:
		if event.pressed:
			if not game_scroll.get_global_rect().has_point(event.position):
				return false
			main_touch_scroll_index = event.index
			main_touch_scroll_start_pointer = event.position
			main_touch_scroll_start_value = game_scroll.scroll_vertical
			main_touch_scroll_dragging = false
			return false
		if event.index != main_touch_scroll_index:
			return false
		var consumed = main_touch_scroll_dragging
		_reset_main_touch_scroll()
		if consumed:
			get_viewport().set_input_as_handled()
		return consumed
	if event is InputEventScreenDrag and event.index == main_touch_scroll_index:
		var drag_delta = event.position - main_touch_scroll_start_pointer
		if not main_touch_scroll_dragging:
			if absf(drag_delta.y) < TOUCH_SCROLL_THRESHOLD or absf(drag_delta.y) <= absf(drag_delta.x):
				return false
			main_touch_scroll_dragging = true
		game_scroll.scroll_vertical = main_touch_scroll_start_value - int(drag_delta.y)
		get_viewport().set_input_as_handled()
		return true
	return false

func _reset_main_touch_scroll() -> void:
	main_touch_scroll_index = -1
	main_touch_scroll_dragging = false

func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_background()
	_build_game_root()
	_build_title_overlay()
	_build_config_panel(self)
	_build_tutorial_overlay()

func _build_tutorial_overlay() -> void:
	tutorial_overlay = Control.new()
	tutorial_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	tutorial_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	tutorial_overlay.z_index = 300
	tutorial_overlay.visible = false
	add_child(tutorial_overlay)

	var scrim = ColorRect.new()
	scrim.color = Color(0.015, 0.025, 0.045, 0.56)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tutorial_overlay.add_child(scrim)

	tutorial_focus_ring = Panel.new()
	tutorial_focus_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var focus_style = StyleBoxFlat.new()
	focus_style.bg_color = Color(0.08, 0.12, 0.18, 0.08)
	focus_style.border_color = GOLD
	focus_style.set_border_width_all(4)
	focus_style.set_corner_radius_all(16)
	focus_style.shadow_color = Color(GOLD, 0.4)
	focus_style.shadow_size = 10
	tutorial_focus_ring.add_theme_stylebox_override("panel", focus_style)
	tutorial_overlay.add_child(tutorial_focus_ring)

	tutorial_guide_panel = PanelContainer.new()
	tutorial_guide_panel.anchor_left = 0.10
	tutorial_guide_panel.anchor_right = 0.90
	tutorial_guide_panel.anchor_top = 0.62
	tutorial_guide_panel.anchor_bottom = 0.94
	_apply_panel_style(tutorial_guide_panel, Color("101c2d"), GOLD, 22)
	tutorial_overlay.add_child(tutorial_guide_panel)

	var guide_box = VBoxContainer.new()
	guide_box.add_theme_constant_override("separation", 12)
	tutorial_guide_panel.add_child(guide_box)

	tutorial_guide_kicker = Label.new()
	tutorial_guide_kicker.text = "TUTORIAL"
	tutorial_guide_kicker.modulate = GOLD
	tutorial_guide_kicker.add_theme_font_size_override("font_size", 14)
	guide_box.add_child(tutorial_guide_kicker)

	tutorial_guide_label = Label.new()
	tutorial_guide_label.modulate = TEXT_MAIN
	tutorial_guide_label.add_theme_font_size_override("font_size", 19)
	tutorial_guide_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tutorial_guide_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	guide_box.add_child(tutorial_guide_label)

	tutorial_guide_button = Button.new()
	tutorial_guide_button.text = "OK"
	tutorial_guide_button.custom_minimum_size = Vector2(180, 48)
	_style_button(tutorial_guide_button, "memory")
	tutorial_guide_button.pressed.connect(_on_tutorial_guide_confirmed)
	guide_box.add_child(tutorial_guide_button)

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

	background_image_rect = TextureRect.new()
	background_image_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	background_image_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background_image_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background_image_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if _pixel_art_prototype_enabled() else CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	background_image_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background_image_rect.modulate = Color(1, 1, 1, 0.68 if _pixel_art_prototype_enabled() else 0.42)
	add_child(background_image_rect)

	background_map_overlay_rect = TextureRect.new()
	background_map_overlay_rect.texture = _load_image_texture("res://assets/images/ui/ui_map_texture.png")
	background_map_overlay_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	background_map_overlay_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background_map_overlay_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background_map_overlay_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background_map_overlay_rect.modulate = Color(1, 1, 1, 0.16)
	background_map_overlay_rect.visible = false
	add_child(background_map_overlay_rect)

	background_scrim = ColorRect.new()
	background_scrim.color = Color(0.03, 0.06, 0.10, 0.42)
	background_scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	background_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background_scrim)

	background_noise_rect = TextureRect.new()
	background_noise_rect.texture = _load_image_texture("res://assets/images/ui/ui_noise_overlay.png")
	background_noise_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	background_noise_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background_noise_rect.stretch_mode = TextureRect.STRETCH_SCALE
	background_noise_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background_noise_rect.modulate = Color(1, 1, 1, 0.0 if _pixel_art_prototype_enabled() else 0.08)
	add_child(background_noise_rect)

	var emblem = _make_emblem(Vector2(360, 360), SLOT_COLORS[0], Color("18314a"), GOLD)
	emblem.position = Vector2(980, -40)
	emblem.rotation = deg_to_rad(10.0)
	emblem.modulate = Color(0.85, 0.95, 1.0, 0.08)
	emblem.visible = not _pixel_art_prototype_enabled()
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
		glow.visible = not _pixel_art_prototype_enabled()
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

	var game_frame = VBoxContainer.new()
	game_frame.add_theme_constant_override("separation", 16)
	game_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	game_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	game_root.add_child(game_frame)

	game_scroll = ScrollContainer.new()
	game_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	game_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	game_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	game_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	game_scroll.scroll_deadzone = int(TOUCH_SCROLL_THRESHOLD)
	game_frame.add_child(game_scroll)

	main_shell = VBoxContainer.new()
	main_shell.add_theme_constant_override("separation", 16)
	main_shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	game_scroll.add_child(main_shell)

	var header = PanelContainer.new()
	header_panel_node = header
	header.z_index = 10
	_apply_panel_style(header, PANEL_BG, PANEL_EDGE, 24)
	game_frame.add_child(header)
	game_frame.move_child(header, 0)
	reveal_nodes.append(header)

	var header_box = VBoxContainer.new()
	header_box.add_theme_constant_override("separation", 12)
	header.add_child(header_box)

	header_top_row = BoxContainer.new()
	header_top_row.vertical = true
	header_top_row.add_theme_constant_override("separation", 12)
	header_box.add_child(header_top_row)

	var title_box = VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 4)
	header_top_row.add_child(title_box)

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

	header_resource_flow = HFlowContainer.new()
	header_resource_flow.add_theme_constant_override("h_separation", 7)
	header_resource_flow.add_theme_constant_override("v_separation", 7)
	title_box.add_child(header_resource_flow)
	header_resource_values["hp"] = _make_header_resource_chip(header_resource_flow, "HP", RESOURCE_ICON_HP, RED)
	header_resource_values["mp"] = _make_header_resource_chip(header_resource_flow, "MP", RESOURCE_ICON_MP, TEAL)
	header_resource_values["energy"] = _make_header_resource_chip(header_resource_flow, "EN", RESOURCE_ICON_ENERGY, BLUE)
	header_resource_values["backflow"] = _make_header_resource_chip(header_resource_flow, "逆流", RESOURCE_ICON_BACKFLOW, Color("d98cc6"))
	header_resource_values["block"] = _make_header_resource_chip(header_resource_flow, "", RESOURCE_ICON_BLOCK, Color("65cce8"))
	header_resource_values["block"]["panel"].visible = false

	var header_right = VBoxContainer.new()
	header_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_right.add_theme_constant_override("separation", 10)
	header_top_row.add_child(header_right)

	var chip_flow = HFlowContainer.new()
	chip_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chip_flow.alignment = FlowContainer.ALIGNMENT_BEGIN
	chip_flow.add_theme_constant_override("h_separation", 8)
	chip_flow.add_theme_constant_override("v_separation", 8)
	header_right.add_child(chip_flow)

	slot_badge = _make_chip(chip_flow, "", SLOT_COLORS[0].darkened(0.75), SLOT_COLORS[0])
	slot_badge["panel"].visible = false
	phase_badge = _make_chip(chip_flow, "TITLE", Color("2b3550"), BLUE)
	loop_badge = _make_chip(chip_flow, "Loop 1 / Day 1", Color("352a22"), GOLD)
	distortion_badge = _make_distortion_badge(chip_flow)

	var button_row = HFlowContainer.new()
	button_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button_row.alignment = FlowContainer.ALIGNMENT_BEGIN
	button_row.add_theme_constant_override("h_separation", 8)
	button_row.add_theme_constant_override("v_separation", 8)
	header_right.add_child(button_row)

	deck_button = Button.new()
	deck_button.text = "デッキ"
	deck_button.tooltip_text = "現在保有しているカードを見る"
	_style_button(deck_button, "memory")
	deck_button.pressed.connect(_on_deck_button_pressed)
	button_row.add_child(deck_button)

	discard_pile_button = Button.new()
	discard_pile_button.text = "捨て札 0"
	discard_pile_button.tooltip_text = "戦闘中の捨て札を見る"
	discard_pile_button.visible = false
	_style_button(discard_pile_button, "neutral")
	discard_pile_button.pressed.connect(_on_battle_pile_button_pressed.bind("discard"))
	button_row.add_child(discard_pile_button)

	exhaust_pile_button = Button.new()
	exhaust_pile_button.text = "廃棄札 0"
	exhaust_pile_button.tooltip_text = "この戦闘で廃棄されたカードを見る"
	exhaust_pile_button.visible = false
	_style_button(exhaust_pile_button, "danger")
	exhaust_pile_button.pressed.connect(_on_battle_pile_button_pressed.bind("exhaust"))
	button_row.add_child(exhaust_pile_button)

	title_button = Button.new()
	title_button.text = "タイトルへ"
	_style_button(title_button, "neutral")
	title_button.pressed.connect(_show_title_overlay)
	button_row.add_child(title_button)

	header_config_button = Button.new()
	header_config_button.text = "Config"
	header_config_button.tooltip_text = "音量・表示・演出設定を開く"
	_style_button(header_config_button, "neutral")
	header_config_button.pressed.connect(_show_config_panel)
	button_row.add_child(header_config_button)

	if _debug_tools_available():
		debug_toggle_button = Button.new()
		debug_toggle_button.focus_mode = Control.FOCUS_NONE
		debug_toggle_button.pressed.connect(_toggle_debug_mode)
		button_row.add_child(debug_toggle_button)

		debug_defeat_enemy_button = Button.new()
		debug_defeat_enemy_button.text = "敵を一撃で倒す"
		debug_defeat_enemy_button.tooltip_text = "DEBUG: 選択中の敵を一撃で倒す"
		debug_defeat_enemy_button.focus_mode = Control.FOCUS_NONE
		debug_defeat_enemy_button.visible = false
		_style_button(debug_defeat_enemy_button, "danger")
		debug_defeat_enemy_button.pressed.connect(_on_debug_defeat_enemy_pressed)
		button_row.add_child(debug_defeat_enemy_button)

	header_relic_section = VBoxContainer.new()
	header_relic_section.visible = true
	header_relic_section.add_theme_constant_override("separation", 6)
	header_box.add_child(header_relic_section)

	var relic_row = HBoxContainer.new()
	relic_row.add_theme_constant_override("separation", 10)
	header_relic_section.add_child(relic_row)

	var relic_heading = Label.new()
	relic_heading.text = "RELICS"
	relic_heading.custom_minimum_size = Vector2(58, 48)
	relic_heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	relic_heading.add_theme_font_size_override("font_size", 12)
	relic_heading.add_theme_color_override("font_color", GOLD)
	relic_row.add_child(relic_heading)

	var relic_scroll = ScrollContainer.new()
	relic_scroll.custom_minimum_size = Vector2(0, 62)
	relic_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	relic_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	relic_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	relic_row.add_child(relic_scroll)

	header_relic_flow = HBoxContainer.new()
	header_relic_flow.add_theme_constant_override("separation", 7)
	relic_scroll.add_child(header_relic_flow)

	header_relic_detail_label = Label.new()
	header_relic_detail_label.visible = false
	header_relic_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header_relic_detail_label.add_theme_font_size_override("font_size", 13)
	header_relic_detail_label.add_theme_color_override("font_color", TEXT_MAIN)
	header_relic_section.add_child(header_relic_detail_label)

	content_row = HBoxContainer.new()
	content_row.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	content_row.add_theme_constant_override("separation", 16)
	main_shell.add_child(content_row)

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
	st_metric = _make_metric_row(player_panel["body"], "逆流値", Color("d98cc6"), true, 100)
	st_metric["row"].tooltip_text = _st_tooltip_text()
	st_metric["value"].tooltip_text = _st_tooltip_text()
	if st_metric["bar"] != null:
		st_metric["bar"].tooltip_text = _st_tooltip_text()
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
	relics_text.bbcode_enabled = true
	relics_text.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	flags_text = _make_rich(memory_panel["body"], 68)
	pending_text = _make_rich(memory_panel["body"], 56)

	var scene_panel = _make_panel(center_col, "Current Scene", GOLD, 280)
	scene_panel_node = scene_panel["panel"]
	battle_stage_box = VBoxContainer.new()
	battle_stage_box.visible = false
	battle_stage_box.add_theme_constant_override("separation", 10)
	scene_panel["body"].add_child(battle_stage_box)

	battle_stage_title_label = Label.new()
	battle_stage_title_label.modulate = TEXT_MAIN
	battle_stage_title_label.add_theme_font_size_override("font_size", 26)
	battle_stage_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	battle_stage_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	battle_stage_box.add_child(battle_stage_title_label)

	battle_stage_enemy_row = VBoxContainer.new()
	battle_stage_enemy_row.add_theme_constant_override("separation", 8)
	battle_stage_box.add_child(battle_stage_enemy_row)

	for row in ["back", "front"]:
		var lane = HBoxContainer.new()
		lane.alignment = BoxContainer.ALIGNMENT_CENTER
		lane.add_theme_constant_override("separation", 10)
		battle_stage_enemy_row.add_child(lane)
		var column_count = 2 if row == "back" else 3
		for column in range(column_count):
			var slot_index = _enemy_slot_index(row, column)
			var slot_button = Button.new()
			slot_button.visible = false
			slot_button.expand_icon = true
			slot_button.custom_minimum_size = Vector2(120, 120)
			slot_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			slot_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
			slot_button.set_meta("slot_index", slot_index)
			slot_button.pressed.connect(_on_enemy_slot_pressed.bind(slot_index))
			_style_button(slot_button, "danger")
			lane.add_child(slot_button)
			battle_enemy_slots.append(slot_button)

	battle_stage_enemy_status_label = Label.new()
	battle_stage_enemy_status_label.modulate = TEXT_MAIN
	battle_stage_enemy_status_label.add_theme_font_size_override("font_size", 18)
	battle_stage_enemy_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	battle_stage_enemy_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	battle_stage_box.add_child(battle_stage_enemy_status_label)

	battle_stage_intent_label = Label.new()
	battle_stage_intent_label.modulate = GOLD
	battle_stage_intent_label.add_theme_font_size_override("font_size", 15)
	battle_stage_intent_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	battle_stage_intent_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	battle_stage_box.add_child(battle_stage_intent_label)

	battle_stage_player_status_label = Label.new()
	battle_stage_player_status_label.modulate = TEXT_MUTE
	battle_stage_player_status_label.add_theme_font_size_override("font_size", 14)
	battle_stage_player_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	battle_stage_player_status_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	battle_stage_player_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	battle_stage_box.add_child(battle_stage_player_status_label)

	battle_stage_piles_label = Label.new()
	battle_stage_piles_label.modulate = TEXT_SOFT
	battle_stage_piles_label.add_theme_font_size_override("font_size", 14)
	battle_stage_piles_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	battle_stage_piles_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	battle_stage_piles_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	battle_stage_box.add_child(battle_stage_piles_label)

	battle_stage_debug_label = Label.new()
	battle_stage_debug_label.visible = false
	battle_stage_debug_label.modulate = TEXT_MUTE
	battle_stage_debug_label.add_theme_font_size_override("font_size", 11)
	battle_stage_debug_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	battle_stage_box.add_child(battle_stage_debug_label)

	protagonist_image_rect = TextureRect.new()
	protagonist_image_rect.custom_minimum_size = Vector2(0, 180)
	protagonist_image_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	protagonist_image_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	protagonist_image_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	protagonist_image_rect.visible = false
	scene_panel["body"].add_child(protagonist_image_rect)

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
	desktop_event_choice_preview = _build_event_choice_preview(scene_panel["body"], false)

	var action_panel = _make_panel(center_col, "", TEAL, 260)
	action_panel_node = action_panel["panel"]
	landscape_action_hud = _build_landscape_pixel_hud(action_panel["body"])
	action_header_label = Label.new()
	action_header_label.modulate = TEXT_MAIN
	action_header_label.add_theme_font_size_override("font_size", 20)
	action_panel["body"].add_child(action_header_label)

	action_hint_label = Label.new()
	action_hint_label.modulate = TEXT_MUTE
	action_hint_label.add_theme_font_size_override("font_size", 13)
	action_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	action_panel["body"].add_child(action_hint_label)

	battle_hand_dock = VBoxContainer.new()
	battle_hand_dock.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	battle_hand_dock.size_flags_vertical = Control.SIZE_EXPAND_FILL
	battle_hand_dock.add_theme_constant_override("separation", 12)
	action_panel["body"].add_child(battle_hand_dock)

	battle_hand_left_rail = HBoxContainer.new()
	battle_hand_left_rail.custom_minimum_size = Vector2(0, 56)
	battle_hand_left_rail.add_theme_constant_override("separation", 8)

	battle_energy_label = Button.new()
	battle_energy_label.text = "0/0"
	battle_energy_label.icon = _load_image_texture(RESOURCE_ICON_ENERGY)
	battle_energy_label.expand_icon = true
	battle_energy_label.tooltip_text = "現在のEN"
	battle_energy_label.custom_minimum_size = Vector2(92, 52)
	battle_energy_label.focus_mode = Control.FOCUS_NONE
	battle_energy_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	battle_energy_label.add_theme_constant_override("icon_max_width", 32)
	_style_button(battle_energy_label, "locked")
	battle_hand_left_rail.add_child(battle_energy_label)

	battle_draw_pile_button = Button.new()
	battle_draw_pile_button.text = "0"
	battle_draw_pile_button.icon = _load_image_texture(BATTLE_ICON_DRAW)
	battle_draw_pile_button.expand_icon = true
	battle_draw_pile_button.add_theme_constant_override("icon_max_width", 32)
	battle_draw_pile_button.custom_minimum_size = Vector2(76, 52)
	battle_draw_pile_button.tooltip_text = "現在の山札を見る"
	battle_draw_pile_button.pressed.connect(_on_battle_pile_button_pressed.bind("draw"))
	_style_button(battle_draw_pile_button, "memory")
	battle_hand_left_rail.add_child(battle_draw_pile_button)

	action_scroll = ScrollContainer.new()
	action_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	action_scroll.custom_minimum_size = Vector2(0, 210)
	battle_hand_dock.add_child(action_scroll)

	action_grid = GridContainer.new()
	action_grid.columns = 3
	action_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_grid.add_theme_constant_override("h_separation", 10)
	action_grid.add_theme_constant_override("v_separation", 10)
	action_scroll.add_child(action_grid)

	battle_hand_right_rail = VBoxContainer.new()
	battle_hand_right_rail.custom_minimum_size = Vector2(142, 110)
	battle_hand_right_rail.add_theme_constant_override("separation", 7)

	battle_end_turn_button = Button.new()
	battle_end_turn_button.text = "ターン終了"
	battle_end_turn_button.icon = _load_image_texture(BATTLE_ICON_END_TURN)
	battle_end_turn_button.expand_icon = true
	battle_end_turn_button.add_theme_constant_override("icon_max_width", 30)
	battle_end_turn_button.custom_minimum_size = Vector2(142, 52)
	battle_end_turn_button.pressed.connect(_on_mobile_battle_end_turn_pressed)
	_style_button(battle_end_turn_button, "neutral")
	battle_hand_right_rail.add_child(battle_end_turn_button)
	var battle_hand_right_pile_row = HBoxContainer.new()
	battle_hand_right_pile_row.add_theme_constant_override("separation", 7)
	battle_hand_right_rail.add_child(battle_hand_right_pile_row)

	battle_discard_pile_button = Button.new()
	battle_discard_pile_button.text = "0"
	battle_discard_pile_button.icon = _load_image_texture(BATTLE_ICON_DISCARD)
	battle_discard_pile_button.expand_icon = true
	battle_discard_pile_button.add_theme_constant_override("icon_max_width", 32)
	battle_discard_pile_button.custom_minimum_size = Vector2(76, 52)
	battle_discard_pile_button.tooltip_text = "現在の捨て札を見る"
	battle_discard_pile_button.pressed.connect(_on_battle_pile_button_pressed.bind("discard"))
	_style_button(battle_discard_pile_button, "neutral")
	battle_hand_right_pile_row.add_child(battle_discard_pile_button)

	battle_exhaust_pile_button = Button.new()
	battle_exhaust_pile_button.text = "0"
	battle_exhaust_pile_button.icon = _load_image_texture(BATTLE_ICON_EXHAUST)
	battle_exhaust_pile_button.expand_icon = true
	battle_exhaust_pile_button.add_theme_constant_override("icon_max_width", 32)
	battle_exhaust_pile_button.custom_minimum_size = Vector2(76, 52)
	battle_exhaust_pile_button.tooltip_text = "この戦闘の廃棄札を見る"
	battle_exhaust_pile_button.pressed.connect(_on_battle_pile_button_pressed.bind("exhaust"))
	_style_button(battle_exhaust_pile_button, "danger")
	battle_hand_right_pile_row.add_child(battle_exhaust_pile_button)

	battle_hand_control_row = HBoxContainer.new()
	battle_hand_control_row.add_theme_constant_override("separation", 8)
	battle_hand_control_row.add_child(battle_hand_left_rail)
	var battle_hand_control_spacer = Control.new()
	battle_hand_control_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	battle_hand_control_row.add_child(battle_hand_control_spacer)
	battle_hand_control_row.add_child(battle_hand_right_rail)
	battle_hand_dock.add_child(battle_hand_control_row)
	action_choice_rows = [
		_build_centerable_choice_row(action_grid),
		_build_centerable_choice_row(action_grid),
		_build_centerable_choice_row(action_grid),
		_build_centerable_choice_row(action_grid)
	]
	rest_choice_rows = [
		_build_centerable_choice_row(action_grid),
		_build_centerable_choice_row(action_grid)
	]
	action_card_reward_layout = _build_card_reward_layout(action_grid)

	for i in range(18):
		var button = Button.new()
		button.visible = false
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.expand_icon = true
		button.custom_minimum_size = Vector2(0, 90)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_on_action_pressed.bind(i))
		button.mouse_entered.connect(_on_action_hovered.bind(i))
		button.mouse_exited.connect(_on_action_unhovered.bind(i))
		button.focus_entered.connect(_on_action_hovered.bind(i))
		_style_button(button, "neutral")
		action_grid.add_child(button)
		action_buttons.append(button)
		action_card_visuals.append(_attach_card_visual(button, false))
		action_icon_label_visuals.append(_attach_action_icon_label_visual(button))

	action_panel_node.reparent(main_shell, false)
	main_shell.move_child(action_panel_node, 1)
	_build_mobile_day_panel()
	_build_mobile_adventure_panel()
	_build_mobile_night_panel()
	_build_mobile_battle_panel()

	var battle_panel = _make_panel(right_col, "Deck / Battle", RED, 260)
	battle_panel_node = battle_panel["panel"]
	battle_enemy_image_rect = TextureRect.new()
	battle_enemy_image_rect.custom_minimum_size = Vector2(0, 150)
	battle_enemy_image_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	battle_enemy_image_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	battle_enemy_image_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	battle_enemy_image_rect.visible = false
	battle_panel["body"].add_child(battle_enemy_image_rect)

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
	main_shell.add_child(footer_label)
	_build_deck_overlay()
	_build_relic_detail_popup()
	_build_backflow_alert()
	_build_book_completion_alert()
	_apply_responsive_layout()

func _build_relic_detail_popup() -> void:
	relic_detail_overlay = ColorRect.new()
	relic_detail_overlay.color = Color(0.005, 0.01, 0.02, 0.86)
	relic_detail_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	relic_detail_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	relic_detail_overlay.z_index = 1050
	relic_detail_overlay.visible = false
	add_child(relic_detail_overlay)

	var dismiss_button = Button.new()
	dismiss_button.flat = true
	dismiss_button.set_anchors_preset(Control.PRESET_FULL_RECT)
	dismiss_button.focus_mode = Control.FOCUS_NONE
	dismiss_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	dismiss_button.pressed.connect(_hide_relic_detail_popup)
	relic_detail_overlay.add_child(dismiss_button)

	var panel = PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -240
	panel.offset_top = -230
	panel.offset_right = 240
	panel.offset_bottom = 230
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_apply_panel_style(panel, Color("0b1726", 0.99), GOLD, 22)
	relic_detail_overlay.add_child(panel)

	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 30)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_right", 30)
	margin.add_theme_constant_override("margin_bottom", 24)
	panel.add_child(margin)

	var box = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)

	relic_detail_icon = TextureRect.new()
	relic_detail_icon.custom_minimum_size = Vector2(208, 208)
	relic_detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	relic_detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	relic_detail_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	relic_detail_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(relic_detail_icon)

	relic_detail_name_label = Label.new()
	relic_detail_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	relic_detail_name_label.add_theme_font_size_override("font_size", 25)
	relic_detail_name_label.add_theme_color_override("font_color", TEXT_MAIN)
	box.add_child(relic_detail_name_label)

	relic_detail_rarity_label = Label.new()
	relic_detail_rarity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	relic_detail_rarity_label.add_theme_font_size_override("font_size", 14)
	relic_detail_rarity_label.add_theme_color_override("font_color", GOLD)
	box.add_child(relic_detail_rarity_label)

	relic_detail_description_label = Label.new()
	relic_detail_description_label.custom_minimum_size = Vector2(400, 58)
	relic_detail_description_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	relic_detail_description_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	relic_detail_description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	relic_detail_description_label.add_theme_font_size_override("font_size", 17)
	relic_detail_description_label.add_theme_color_override("font_color", TEXT_SOFT)
	box.add_child(relic_detail_description_label)

	var close_button = Button.new()
	close_button.text = "閉じる"
	close_button.custom_minimum_size = Vector2(180, 46)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close_button.pressed.connect(_hide_relic_detail_popup)
	_style_button(close_button, "neutral")
	box.add_child(close_button)

func _show_relic_detail_popup(relic_id: String) -> void:
	if relic_detail_overlay == null or director == null:
		return
	var relic = director.data.get_relic(relic_id)
	if relic.is_empty():
		return
	relic_detail_id = relic_id
	relic_detail_icon.texture = _load_image_texture(_relic_image_path(relic))
	relic_detail_name_label.text = str(relic.get("name", relic_id))
	relic_detail_rarity_label.text = _relic_rarity_label(str(relic.get("rarity", "common")))
	relic_detail_description_label.text = str(relic.get("desc", "説明なし"))
	relic_detail_overlay.move_to_front()
	relic_detail_overlay.visible = true

func _hide_relic_detail_popup() -> void:
	if relic_detail_overlay != null and relic_detail_overlay.visible:
		relic_detail_overlay.visible = false
	relic_detail_id = ""

func _relic_rarity_label(rarity: String) -> String:
	return {
		"common": "COMMON / 通常",
		"uncommon": "UNCOMMON / 希少",
		"rare": "RARE / レア",
		"boss": "BOSS RELIC",
		"special": "SPECIAL",
		"memory": "MEMORY / 記憶",
	}.get(rarity, rarity.to_upper())

func _build_backflow_alert() -> void:
	backflow_alert_panel = PanelContainer.new()
	backflow_alert_panel.anchor_left = 0.08
	backflow_alert_panel.anchor_top = 0.18
	backflow_alert_panel.anchor_right = 0.92
	backflow_alert_panel.anchor_bottom = 0.18
	backflow_alert_panel.offset_bottom = 118
	backflow_alert_panel.z_index = 900
	backflow_alert_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backflow_alert_panel.visible = false
	_apply_panel_style(backflow_alert_panel, Color("2b1237", 0.98), Color("ef8cff"), 18)
	add_child(backflow_alert_panel)

	backflow_alert_label = Label.new()
	backflow_alert_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	backflow_alert_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	backflow_alert_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	backflow_alert_label.add_theme_font_size_override("font_size", 24)
	backflow_alert_label.add_theme_color_override("font_color", Color("fff2ff"))
	backflow_alert_panel.add_child(backflow_alert_label)

func _build_book_completion_alert() -> void:
	book_completion_alert_panel = PanelContainer.new()
	book_completion_alert_panel.anchor_left = 0.06
	book_completion_alert_panel.anchor_top = 0.16
	book_completion_alert_panel.anchor_right = 0.94
	book_completion_alert_panel.anchor_bottom = 0.16
	book_completion_alert_panel.offset_bottom = 154
	book_completion_alert_panel.z_index = 910
	book_completion_alert_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	book_completion_alert_panel.visible = false
	_apply_panel_style(book_completion_alert_panel, Color("102c2b", 0.98), GOLD, 18)
	add_child(book_completion_alert_panel)

	book_completion_alert_label = Label.new()
	book_completion_alert_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	book_completion_alert_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	book_completion_alert_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	book_completion_alert_label.add_theme_font_size_override("font_size", 21)
	book_completion_alert_label.add_theme_color_override("font_color", Color("fff7dc"))
	book_completion_alert_panel.add_child(book_completion_alert_label)

func _build_deck_overlay() -> void:
	deck_overlay = ColorRect.new()
	deck_overlay.color = Color(0.015, 0.025, 0.05, 0.96)
	deck_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	deck_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	deck_overlay.z_index = 800
	deck_overlay.visible = false
	add_child(deck_overlay)

	var margin = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	deck_overlay.add_child(margin)

	var panel = PanelContainer.new()
	_apply_panel_style(panel, Color("0c1929"), TEAL, 18)
	margin.add_child(panel)

	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)

	var header = HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	box.add_child(header)

	deck_summary_label = Label.new()
	deck_summary_label.text = "保有デッキ"
	deck_summary_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deck_summary_label.add_theme_font_size_override("font_size", 24)
	deck_summary_label.add_theme_color_override("font_color", TEXT_MAIN)
	header.add_child(deck_summary_label)

	deck_close_button = Button.new()
	deck_close_button.text = "閉じる"
	deck_close_button.custom_minimum_size = Vector2(132, 56)
	deck_close_button.focus_mode = Control.FOCUS_NONE
	_style_button(deck_close_button, "neutral")
	deck_close_button.pressed.connect(_on_deck_overlay_close_pressed)
	header.add_child(deck_close_button)

	deck_hint_label = Label.new()
	deck_hint_label.text = "コスト順。各コスト内は アタック → スキル → パワー。カードを押すと拡大します。"
	deck_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	deck_hint_label.add_theme_font_size_override("font_size", 16)
	deck_hint_label.add_theme_color_override("font_color", TEXT_MUTE)
	box.add_child(deck_hint_label)

	var scroll = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	box.add_child(scroll)

	deck_canvas = Control.new()
	deck_canvas.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(deck_canvas)

	deck_preview_overlay = ColorRect.new()
	deck_preview_overlay.color = Color(0.01, 0.015, 0.03, 0.90)
	deck_preview_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	deck_preview_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	deck_preview_overlay.z_index = 1000
	deck_preview_overlay.visible = false
	deck_overlay.add_child(deck_preview_overlay)

	deck_preview_card = Button.new()
	deck_preview_card.anchor_left = 0.5
	deck_preview_card.anchor_top = 0.5
	deck_preview_card.anchor_right = 0.5
	deck_preview_card.anchor_bottom = 0.5
	deck_preview_card.offset_left = -140
	deck_preview_card.offset_top = -187
	deck_preview_card.offset_right = 140
	deck_preview_card.offset_bottom = 187
	deck_preview_card.focus_mode = Control.FOCUS_NONE
	deck_preview_card.z_index = 1
	_style_button(deck_preview_card, "memory")
	deck_preview_overlay.add_child(deck_preview_card)
	deck_preview_visual = _attach_card_visual(deck_preview_card, true)

	deck_preview_upgrade_card = Button.new()
	deck_preview_upgrade_card.anchor_left = 0.5
	deck_preview_upgrade_card.anchor_top = 0.5
	deck_preview_upgrade_card.anchor_right = 0.5
	deck_preview_upgrade_card.anchor_bottom = 0.5
	deck_preview_upgrade_card.offset_left = 24
	deck_preview_upgrade_card.offset_top = -187
	deck_preview_upgrade_card.offset_right = 304
	deck_preview_upgrade_card.offset_bottom = 187
	deck_preview_upgrade_card.focus_mode = Control.FOCUS_NONE
	deck_preview_upgrade_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	deck_preview_upgrade_card.z_index = 1
	deck_preview_upgrade_card.visible = false
	_style_button(deck_preview_upgrade_card, "memory")
	deck_preview_overlay.add_child(deck_preview_upgrade_card)
	deck_preview_upgrade_visual = _attach_card_visual(deck_preview_upgrade_card, true)

	deck_preview_before_label = Label.new()
	deck_preview_before_label.text = "強化前"
	deck_preview_before_label.anchor_left = 0.5
	deck_preview_before_label.anchor_top = 0.5
	deck_preview_before_label.anchor_right = 0.5
	deck_preview_before_label.anchor_bottom = 0.5
	deck_preview_before_label.offset_left = -304
	deck_preview_before_label.offset_top = -232
	deck_preview_before_label.offset_right = -24
	deck_preview_before_label.offset_bottom = -196
	deck_preview_before_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	deck_preview_before_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	deck_preview_before_label.add_theme_font_size_override("font_size", 20)
	deck_preview_before_label.add_theme_color_override("font_color", TEXT_MUTE)
	deck_preview_before_label.visible = false
	deck_preview_before_label.z_index = 2
	deck_preview_overlay.add_child(deck_preview_before_label)

	deck_preview_after_label = Label.new()
	deck_preview_after_label.text = "強化後"
	deck_preview_after_label.anchor_left = 0.5
	deck_preview_after_label.anchor_top = 0.5
	deck_preview_after_label.anchor_right = 0.5
	deck_preview_after_label.anchor_bottom = 0.5
	deck_preview_after_label.offset_left = 24
	deck_preview_after_label.offset_top = -232
	deck_preview_after_label.offset_right = 304
	deck_preview_after_label.offset_bottom = -196
	deck_preview_after_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	deck_preview_after_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	deck_preview_after_label.add_theme_font_size_override("font_size", 20)
	deck_preview_after_label.add_theme_color_override("font_color", GOLD)
	deck_preview_after_label.visible = false
	deck_preview_after_label.z_index = 2
	deck_preview_overlay.add_child(deck_preview_after_label)

	deck_preview_upgrade_arrow = Label.new()
	deck_preview_upgrade_arrow.text = "▶"
	deck_preview_upgrade_arrow.anchor_left = 0.5
	deck_preview_upgrade_arrow.anchor_top = 0.5
	deck_preview_upgrade_arrow.anchor_right = 0.5
	deck_preview_upgrade_arrow.anchor_bottom = 0.5
	deck_preview_upgrade_arrow.offset_left = -22
	deck_preview_upgrade_arrow.offset_top = -24
	deck_preview_upgrade_arrow.offset_right = 22
	deck_preview_upgrade_arrow.offset_bottom = 24
	deck_preview_upgrade_arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	deck_preview_upgrade_arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	deck_preview_upgrade_arrow.add_theme_font_size_override("font_size", 24)
	deck_preview_upgrade_arrow.add_theme_color_override("font_color", GOLD)
	deck_preview_upgrade_arrow.visible = false
	deck_preview_upgrade_arrow.z_index = 2
	deck_preview_overlay.add_child(deck_preview_upgrade_arrow)

	var preview_effect = deck_preview_visual.get("effect")
	if preview_effect != null:
		preview_effect.mouse_filter = Control.MOUSE_FILTER_STOP
		preview_effect.scroll_active = true
		preview_effect.gui_input.connect(_on_deck_preview_effect_gui_input)

	deck_preview_close_button = Button.new()
	deck_preview_close_button.text = "拡大表示を閉じる"
	deck_preview_close_button.anchor_left = 0.5
	deck_preview_close_button.anchor_top = 0.5
	deck_preview_close_button.anchor_right = 0.5
	deck_preview_close_button.anchor_bottom = 0.5
	deck_preview_close_button.offset_left = -140
	deck_preview_close_button.offset_top = -245
	deck_preview_close_button.offset_right = 140
	deck_preview_close_button.offset_bottom = -197
	deck_preview_close_button.z_index = 2
	_style_button(deck_preview_close_button, "neutral")
	deck_preview_close_button.pressed.connect(_hide_deck_card_preview)
	deck_preview_overlay.add_child(deck_preview_close_button)

	deck_preview_delete_button = Button.new()
	deck_preview_delete_button.text = "このカードを削除"
	deck_preview_delete_button.anchor_left = 0.5
	deck_preview_delete_button.anchor_top = 0.5
	deck_preview_delete_button.anchor_right = 0.5
	deck_preview_delete_button.anchor_bottom = 0.5
	deck_preview_delete_button.offset_left = -140
	deck_preview_delete_button.offset_top = 200
	deck_preview_delete_button.offset_right = 140
	deck_preview_delete_button.offset_bottom = 252
	deck_preview_delete_button.z_index = 2
	deck_preview_delete_button.visible = false
	_style_button(deck_preview_delete_button, "danger")
	deck_preview_delete_button.pressed.connect(_confirm_deck_delete_selection)
	deck_preview_overlay.add_child(deck_preview_delete_button)

	deck_preview_reward_button = Button.new()
	deck_preview_reward_button.text = "このカードを取得"
	deck_preview_reward_button.anchor_left = 0.5
	deck_preview_reward_button.anchor_top = 0.5
	deck_preview_reward_button.anchor_right = 0.5
	deck_preview_reward_button.anchor_bottom = 0.5
	deck_preview_reward_button.offset_left = -140
	deck_preview_reward_button.offset_top = 200
	deck_preview_reward_button.offset_right = 140
	deck_preview_reward_button.offset_bottom = 252
	deck_preview_reward_button.z_index = 2
	deck_preview_reward_button.visible = false
	_style_button(deck_preview_reward_button, "shop")
	deck_preview_reward_button.pressed.connect(_confirm_card_reward_selection)
	deck_preview_overlay.add_child(deck_preview_reward_button)

func _show_deck_overlay() -> void:
	if state == null or deck_overlay == null:
		return
	_play_se("se_ui_panel_open", -3.0, 0.02)
	deck_overlay_source = "deck"
	_restore_deck_preview_parent()
	if state.phase == "card_delete":
		_show_card_delete_overlay()
		return
	if state.phase == "card_upgrade":
		_show_card_upgrade_overlay()
		return
	deck_delete_mode = false
	deck_upgrade_mode = false
	deck_delete_selected_choice = -1
	deck_upgrade_selected_choice = -1
	_rebuild_deck_overlay()
	deck_preview_overlay.visible = false
	deck_overlay.move_to_front()
	deck_overlay.visible = true
	_update_deck_button_state()

func _hide_deck_overlay() -> void:
	if deck_overlay != null and deck_overlay.visible:
		_play_se("se_ui_cancel", -3.0, 0.02)
	deck_preview_text_scroll_active = false
	if deck_preview_overlay != null:
		deck_preview_overlay.visible = false
	if deck_overlay != null:
		deck_overlay.visible = false
	deck_delete_mode = false
	deck_upgrade_mode = false
	deck_overlay_source = "deck"
	deck_delete_selected_choice = -1
	deck_upgrade_selected_choice = -1
	card_reward_preview_choice = -1
	_update_deck_button_state()

func _on_deck_button_pressed() -> void:
	if deck_overlay != null and deck_overlay.visible and deck_overlay_source == "deck":
		_on_deck_overlay_close_pressed()
		return
	_show_deck_overlay()

func _on_battle_pile_button_pressed(pile_kind: String) -> void:
	if state == null or state.phase != "battle" or pile_kind not in ["draw", "discard", "exhaust"]:
		return
	if deck_overlay != null and deck_overlay.visible and deck_overlay_source == pile_kind:
		_on_deck_overlay_close_pressed()
		return
	deck_overlay_source = pile_kind
	deck_delete_mode = false
	deck_upgrade_mode = false
	deck_delete_selected_choice = -1
	deck_upgrade_selected_choice = -1
	_restore_deck_preview_parent()
	_rebuild_deck_overlay()
	deck_preview_overlay.visible = false
	deck_overlay.move_to_front()
	deck_overlay.visible = true
	_update_deck_button_state()

func _update_deck_button_state() -> void:
	if deck_button == null:
		return
	deck_button.text = "デッキ"
	deck_button.tooltip_text = "現在保有しているカードを見る"
	deck_button.visible = state == null or state.phase != "battle"
	_style_button(deck_button, "memory")
	if discard_pile_button != null:
		discard_pile_button.visible = false
		_style_button(discard_pile_button, "neutral")
	if exhaust_pile_button != null:
		exhaust_pile_button.visible = false
		_style_button(exhaust_pile_button, "danger")

func _battle_pile_cards(pile_kind: String) -> Array:
	if state == null or state.phase != "battle" or typeof(state.battle) != TYPE_DICTIONARY:
		return []
	var pile_key = "draw_pile" if pile_kind == "draw" else ("exhaust_pile" if pile_kind == "exhaust" else "discard_pile")
	return _ensure_array(state.battle.get(pile_key, []))

func _on_deck_overlay_close_pressed() -> void:
	if deck_delete_mode and director != null and state != null and state.phase == "card_delete":
		_execute_phase_command({"cmd": "cancel_delete"})
		director.save_run()
		_hide_deck_overlay()
		_refresh_ui()
		return
	if deck_upgrade_mode and director != null and state != null and state.phase == "card_upgrade":
		_execute_phase_command({"cmd": "cancel_upgrade"})
		director.save_run()
		_hide_deck_overlay()
		_refresh_ui()
		return
	_hide_deck_overlay()

func _show_card_delete_overlay() -> void:
	if state == null or state.phase != "card_delete":
		return
	deck_overlay_source = "deck"
	deck_delete_mode = true
	deck_upgrade_mode = false
	deck_delete_selected_choice = -1
	deck_upgrade_selected_choice = -1
	_rebuild_deck_overlay()
	deck_preview_overlay.visible = false
	deck_overlay.move_to_front()
	deck_overlay.visible = true
	_update_deck_button_state()

func _show_card_upgrade_overlay() -> void:
	if state == null or state.phase != "card_upgrade":
		return
	deck_overlay_source = "deck"
	deck_delete_mode = false
	deck_upgrade_mode = true
	deck_delete_selected_choice = -1
	deck_upgrade_selected_choice = -1
	_rebuild_deck_overlay()
	deck_preview_overlay.visible = false
	deck_overlay.move_to_front()
	deck_overlay.visible = true
	_update_deck_button_state()

func _rebuild_deck_overlay() -> void:
	for child in deck_canvas.get_children():
		deck_canvas.remove_child(child)
		child.queue_free()
	deck_card_buttons.clear()
	deck_card_visuals.clear()
	var cards = []
	if deck_delete_mode or deck_upgrade_mode:
		var pending_choices = state.pending_delete_choices if deck_delete_mode else state.pending_upgrade_choices
		for choice_index in range(pending_choices.size()):
			var deck_index = int(pending_choices[choice_index])
			if deck_index < 0 or deck_index >= state.deck.size():
				continue
			var choice_card = _ensure_dict(state.deck[deck_index]).duplicate(true)
			choice_card["_deck_choice_index"] = choice_index
			cards.append(choice_card)
	elif deck_overlay_source == "deck":
		for card_variant in state.deck:
			cards.append(_ensure_dict(card_variant).duplicate(true))
	else:
		for card_variant in _battle_pile_cards(deck_overlay_source):
			cards.append(_ensure_dict(card_variant).duplicate(true))
	cards.sort_custom(_deck_card_less)
	var groups = {}
	for card_variant in cards:
		var card = _ensure_dict(card_variant)
		var cost = int(card.get("cost", -1))
		if not groups.has(cost):
			groups[cost] = []
		groups[cost].append(card)
	var costs = groups.keys()
	costs.sort_custom(func(a, b): return _deck_cost_sort_value(int(a)) < _deck_cost_sort_value(int(b)))
	var card_size = Vector2(180, 240)
	var column_step = 205.0
	var overlap_step = card_size.y * 0.5
	var heading_height = 44.0
	var max_height = 300.0
	for column_index in range(costs.size()):
		var cost = int(costs[column_index])
		var column_cards = _ensure_array(groups[cost])
		var x = float(column_index) * column_step
		var heading = Label.new()
		heading.position = Vector2(x, 0)
		heading.size = Vector2(card_size.x, 36)
		heading.text = "%s COST  (%d枚)" % ["X" if cost < 0 else str(cost), column_cards.size()]
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		heading.add_theme_font_size_override("font_size", 18)
		heading.add_theme_color_override("font_color", GOLD)
		deck_canvas.add_child(heading)
		for card_index in range(column_cards.size()):
			var card = _ensure_dict(column_cards[card_index])
			var button = Button.new()
			button.position = Vector2(x, heading_height + float(card_index) * overlap_step)
			button.size = card_size
			button.custom_minimum_size = card_size
			button.z_index = card_index + 1
			button.focus_mode = Control.FOCUS_NONE
			button.tooltip_text = _battle_card_tooltip(card)
			button.set_meta("deck_card", card.duplicate(true))
			button.set_meta("deck_cost", cost)
			button.set_meta("deck_type_order", _deck_card_type_order(str(card.get("type", "skill"))))
			_style_button(button, _battle_card_tone(card))
			button.pressed.connect(_show_deck_card_preview.bind(card.duplicate(true), int(card.get("_deck_choice_index", -1))))
			deck_canvas.add_child(button)
			var visual = _attach_card_visual(button, false)
			_render_card_visual(visual, card, false)
			deck_card_buttons.append(button)
			deck_card_visuals.append(visual)
		max_height = maxf(max_height, heading_height + card_size.y + overlap_step * maxf(0.0, float(column_cards.size() - 1)))
	deck_canvas.custom_minimum_size = Vector2(maxf(620.0, float(costs.size()) * column_step - 25.0), max_height + 12.0)
	if cards.is_empty():
		var empty_label = Label.new()
		empty_label.position = Vector2(0, 54)
		empty_label.size = Vector2(620, 60)
		empty_label.text = "強化できるカードはありません。自動で前の画面へ戻ります。" if deck_upgrade_mode else "カードはありません"
		empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_label.add_theme_font_size_override("font_size", 20)
		empty_label.add_theme_color_override("font_color", TEXT_MUTE)
		deck_canvas.add_child(empty_label)
	var source_title = "山札" if deck_overlay_source == "draw" else ("捨て札" if deck_overlay_source == "discard" else ("廃棄札" if deck_overlay_source == "exhaust" else "保有デッキ"))
	deck_summary_label.text = "削除するカードを選択  %d枚" % cards.size() if deck_delete_mode else ("強化するカードを選択  %d枚" % cards.size() if deck_upgrade_mode else "%s  %d枚" % [source_title, cards.size()])
	deck_hint_label.text = "カードを選ぶと拡大します。内容を確認してから『このカードを削除』を押してください。" if deck_delete_mode else ("未強化カードから1枚選び、内容を確認して強化してください。キャンセルすると前の画面へ戻ります。" if deck_upgrade_mode else "コスト順。各コスト内は アタック → スキル → パワー。カードを押すと拡大します。")
	if deck_delete_mode:
		deck_close_button.text = "削除をやめる"
		deck_close_button.disabled = false
	elif deck_upgrade_mode:
		deck_close_button.text = "キャンセル"
		deck_close_button.disabled = false
	elif deck_overlay_source in ["draw", "discard", "exhaust"]:
		deck_close_button.text = "戦闘へ戻る"
		deck_close_button.disabled = false
	else:
		deck_close_button.text = "閉じる"
		deck_close_button.disabled = false

func _deck_card_less(a, b) -> bool:
	var card_a = _ensure_dict(a)
	var card_b = _ensure_dict(b)
	var cost_a = _deck_cost_sort_value(int(card_a.get("cost", -1)))
	var cost_b = _deck_cost_sort_value(int(card_b.get("cost", -1)))
	if cost_a != cost_b:
		return cost_a < cost_b
	var type_a = _deck_card_type_order(str(card_a.get("type", "skill")))
	var type_b = _deck_card_type_order(str(card_b.get("type", "skill")))
	if type_a != type_b:
		return type_a < type_b
	return str(card_a.get("name", card_a.get("id", ""))) < str(card_b.get("name", card_b.get("id", "")))

func _deck_cost_sort_value(cost: int) -> int:
	return 999 if cost < 0 else cost

func _deck_card_type_order(card_type: String) -> int:
	return {"attack": 0, "skill": 1, "power": 2}.get(card_type, 3)

func _show_deck_card_preview(card: Dictionary, deck_choice_index: int = -1) -> void:
	deck_delete_selected_choice = deck_choice_index if deck_delete_mode else -1
	deck_upgrade_selected_choice = deck_choice_index if deck_upgrade_mode else -1
	_configure_deck_preview_comparison(deck_upgrade_mode)
	_render_card_visual(deck_preview_visual, card, false)
	deck_preview_visual["cost"].add_theme_font_size_override("font_size", 25)
	deck_preview_visual["name"].add_theme_font_size_override("font_size", 22)
	deck_preview_visual["type"].add_theme_font_size_override("font_size", 17)
	deck_preview_visual["effect"].add_theme_font_size_override("normal_font_size", 19)
	deck_preview_visual["effect"].scroll_active = true
	deck_preview_visual["effect"].get_v_scroll_bar().value = 0.0
	_style_button(deck_preview_card, _battle_card_tone(card))
	if deck_upgrade_mode and director != null and director.data != null:
		var upgraded_card = director.data.upgrade_card(card)
		_render_card_visual(deck_preview_upgrade_visual, upgraded_card, false)
		deck_preview_upgrade_visual["cost"].add_theme_font_size_override("font_size", 25)
		deck_preview_upgrade_visual["name"].add_theme_font_size_override("font_size", 22)
		deck_preview_upgrade_visual["type"].add_theme_font_size_override("font_size", 17)
		deck_preview_upgrade_visual["effect"].add_theme_font_size_override("normal_font_size", 19)
		deck_preview_upgrade_visual["effect"].scroll_active = true
		deck_preview_upgrade_visual["effect"].get_v_scroll_bar().value = 0.0
		_style_button(deck_preview_upgrade_card, _battle_card_tone(upgraded_card))
	if deck_preview_delete_button != null:
		deck_preview_delete_button.visible = (deck_delete_mode and deck_delete_selected_choice >= 0) or (deck_upgrade_mode and deck_upgrade_selected_choice >= 0)
		var remove_cost = state.pending_shop_remove_cost if state != null else -1
		deck_preview_delete_button.text = "このカードを強化" if deck_upgrade_mode else ("MP %dでこのカードを削除" % remove_cost if remove_cost > 0 else "このカードを削除")
		_style_button(deck_preview_delete_button, "shop" if deck_upgrade_mode else "danger")
	if deck_preview_reward_button != null:
		deck_preview_reward_button.visible = card_reward_preview_choice >= 0
	deck_preview_overlay.move_to_front()
	deck_preview_overlay.visible = true

func _configure_deck_preview_comparison(show_comparison: bool) -> void:
	if deck_preview_card == null:
		return
	deck_preview_card.offset_left = -304 if show_comparison else -140
	deck_preview_card.offset_top = -187
	deck_preview_card.offset_right = -24 if show_comparison else 140
	deck_preview_card.offset_bottom = 187
	if deck_preview_upgrade_card != null:
		deck_preview_upgrade_card.visible = show_comparison
	if deck_preview_before_label != null:
		deck_preview_before_label.visible = show_comparison
	if deck_preview_after_label != null:
		deck_preview_after_label.visible = show_comparison
	if deck_preview_upgrade_arrow != null:
		deck_preview_upgrade_arrow.visible = show_comparison
	if deck_preview_close_button != null:
		deck_preview_close_button.offset_top = -320 if show_comparison else -245
		deck_preview_close_button.offset_bottom = -272 if show_comparison else -197

func _hide_deck_card_preview() -> void:
	deck_preview_text_scroll_active = false
	_configure_deck_preview_comparison(false)
	deck_delete_selected_choice = -1
	deck_upgrade_selected_choice = -1
	card_reward_preview_choice = -1
	if deck_preview_delete_button != null:
		deck_preview_delete_button.visible = false
	if deck_preview_reward_button != null:
		deck_preview_reward_button.visible = false
	deck_preview_overlay.visible = false
	_restore_deck_preview_parent()

func _restore_deck_preview_parent() -> void:
	if deck_preview_overlay != null and deck_overlay != null and deck_preview_overlay.get_parent() != deck_overlay:
		deck_preview_overlay.reparent(deck_overlay, false)

func _show_card_reward_preview(choice_index: int) -> void:
	if state == null or state.phase != "card_reward" or choice_index < 0 or choice_index >= state.pending_card_choices.size():
		return
	card_reward_preview_choice = choice_index
	_play_se("se_ui_panel_open", -3.0, 0.02)
	deck_delete_selected_choice = -1
	deck_delete_mode = false
	deck_upgrade_selected_choice = -1
	deck_upgrade_mode = false
	if deck_preview_overlay.get_parent() != self:
		deck_preview_overlay.reparent(self, false)
	_show_deck_card_preview(_ensure_dict(state.pending_card_choices[choice_index]))

func _confirm_card_reward_selection() -> void:
	if director == null or state == null or state.phase != "card_reward" or card_reward_preview_choice < 0:
		return
	var choice_index = card_reward_preview_choice
	_play_se("se_reward_card", -1.0, 0.025)
	_hide_deck_card_preview()
	_execute_phase_command({"cmd": "pick_card", "arg": choice_index})
	director.save_run()
	_refresh_ui()

func _confirm_deck_delete_selection() -> void:
	if director == null or state == null:
		return
	var choice_index = deck_upgrade_selected_choice if deck_upgrade_mode else deck_delete_selected_choice
	if deck_upgrade_mode:
		if state.phase != "card_upgrade" or choice_index < 0:
			return
		_play_se("se_card_upgrade", -1.0, 0.02)
	elif not deck_delete_mode or state.phase != "card_delete" or choice_index < 0:
		return
	else:
		_play_se("se_card_remove", -1.0, 0.02)
	deck_delete_selected_choice = -1
	deck_upgrade_selected_choice = -1
	if deck_upgrade_mode:
		_execute_phase_command({"cmd": "upgrade_card", "arg": choice_index})
	else:
		_execute_phase_command({"cmd": "delete_card", "arg": choice_index})
	director.save_run()
	_hide_deck_overlay()
	_refresh_ui()

func _on_deck_preview_effect_gui_input(event: InputEvent) -> void:
	var pressed = (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventScreenTouch and event.pressed)
	if not pressed:
		return
	deck_preview_text_scroll_active = true
	deck_preview_text_scroll_start_pointer = get_viewport().get_mouse_position()
	deck_preview_text_scroll_start_value = deck_preview_visual["effect"].get_v_scroll_bar().value
	deck_preview_visual["effect"].accept_event()

func _update_deck_preview_text_scroll(pointer_position: Vector2) -> void:
	if deck_preview_visual.is_empty():
		return
	var effect = deck_preview_visual.get("effect")
	if effect == null:
		return
	effect.get_v_scroll_bar().value = deck_preview_text_scroll_start_value + deck_preview_text_scroll_start_pointer.y - pointer_position.y

func _build_title_overlay() -> void:
	title_overlay = ColorRect.new()
	title_overlay.color = Color(0.02, 0.03, 0.06, 0.18)
	title_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(title_overlay)

	title_layout = Control.new()
	title_layout.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_overlay.add_child(title_layout)

	title_version_label = Label.new()
	title_version_label.text = "Ver 1.00"
	title_version_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	title_version_label.modulate = Color("f5f8fb")
	title_version_label.add_theme_font_size_override("font_size", 22)
	title_layout.add_child(title_version_label)

	title_logo_rect = TextureRect.new()
	title_logo_rect.texture = _load_image_texture(TITLE_LOGO_PATH)
	title_logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	title_logo_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	title_logo_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	title_logo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_layout.add_child(title_logo_rect)

	title_button_row = HBoxContainer.new()
	title_button_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_button_row.add_theme_constant_override("separation", 16)
	title_layout.add_child(title_button_row)

	title_status_label = Label.new()
	title_status_label.visible = false
	title_status_label.anchor_left = 0.0
	title_status_label.anchor_right = 1.0
	title_status_label.offset_left = 32
	title_status_label.offset_top = 856
	title_status_label.offset_right = -32
	title_status_label.offset_bottom = 890
	title_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_status_label.modulate = Color("e7f5ff")
	title_status_label.add_theme_font_size_override("font_size", 14)
	title_layout.add_child(title_status_label)

	title_quick_new_button = Button.new()
	title_quick_new_button.text = "New Game"
	title_quick_new_button.custom_minimum_size = Vector2(170, 61)
	title_quick_new_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(title_quick_new_button, "memory")
	title_quick_new_button.add_theme_font_size_override("font_size", 20)
	title_quick_new_button.pressed.connect(_start_single_new_game)
	title_button_row.add_child(title_quick_new_button)

	title_quick_continue_button = Button.new()
	title_quick_continue_button.text = "Continue"
	title_quick_continue_button.custom_minimum_size = Vector2(170, 61)
	title_quick_continue_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(title_quick_continue_button, "slot_1")
	title_quick_continue_button.add_theme_font_size_override("font_size", 20)
	title_quick_continue_button.pressed.connect(_start_slot.bind(SaveManagerClass.DEFAULT_SLOT, true))
	title_button_row.add_child(title_quick_continue_button)

	title_quick_config_button = Button.new()
	title_quick_config_button.text = "Config"
	title_quick_config_button.custom_minimum_size = Vector2(170, 61)
	title_quick_config_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(title_quick_config_button, "neutral")
	title_quick_config_button.add_theme_font_size_override("font_size", 20)
	title_quick_config_button.pressed.connect(_show_config_panel)
	title_button_row.add_child(title_quick_config_button)

	title_achievements_button = Button.new()
	title_achievements_button.text = "実績"
	title_achievements_button.custom_minimum_size = Vector2(170, 61)
	title_achievements_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(title_achievements_button, "shop")
	title_achievements_button.add_theme_font_size_override("font_size", 20)
	title_achievements_button.pressed.connect(_show_achievements_panel)
	title_button_row.add_child(title_achievements_button)

	tutorial_prompt_panel = PanelContainer.new()
	_apply_panel_style(tutorial_prompt_panel, Color("101c2d"), GOLD, 14)
	tutorial_prompt_panel.visible = false
	tutorial_prompt_panel.anchor_left = 0.08
	tutorial_prompt_panel.anchor_right = 0.92
	tutorial_prompt_panel.offset_top = 988
	tutorial_prompt_panel.offset_bottom = 1118
	title_layout.add_child(tutorial_prompt_panel)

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

	run_mode_prompt_panel = PanelContainer.new()
	_apply_panel_style(run_mode_prompt_panel, Color("101c2d"), GOLD, 14)
	run_mode_prompt_panel.visible = false
	run_mode_prompt_panel.anchor_left = 0.08
	run_mode_prompt_panel.anchor_right = 0.92
	run_mode_prompt_panel.offset_top = 988
	run_mode_prompt_panel.offset_bottom = 1188
	title_layout.add_child(run_mode_prompt_panel)

	var mode_box = VBoxContainer.new()
	mode_box.add_theme_constant_override("separation", 10)
	run_mode_prompt_panel.add_child(mode_box)

	run_mode_prompt_label = Label.new()
	run_mode_prompt_label.text = "プレイモードを選択してください。"
	run_mode_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	run_mode_prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	run_mode_prompt_label.modulate = TEXT_MAIN
	mode_box.add_child(run_mode_prompt_label)

	var mode_buttons = HBoxContainer.new()
	mode_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	mode_buttons.add_theme_constant_override("separation", 8)
	mode_box.add_child(mode_buttons)

	var normal_button = Button.new()
	normal_button.text = "Normal（推奨）\nテンポ重視の短い夜ルート"
	normal_button.tooltip_text = "物語・ボス・宝箱を維持し、夜のルートを短くします。"
	normal_button.custom_minimum_size = Vector2(230, 64)
	normal_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_button(normal_button, "memory")
	normal_button.pressed.connect(_start_pending_run_mode.bind("normal"))
	mode_buttons.add_child(normal_button)

	var hard_button = Button.new()
	hard_button.text = "Hard\n現行のフルルート"
	hard_button.tooltip_text = "より多くの戦闘・イベント・報酬を巡ります。"
	hard_button.custom_minimum_size = Vector2(210, 64)
	hard_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_button(hard_button, "danger")
	hard_button.pressed.connect(_start_pending_run_mode.bind("hard"))
	mode_buttons.add_child(hard_button)

	var mode_cancel_button = Button.new()
	mode_cancel_button.text = "キャンセル"
	mode_cancel_button.custom_minimum_size = Vector2(120, 64)
	mode_cancel_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_button(mode_cancel_button, "neutral")
	mode_cancel_button.pressed.connect(_cancel_run_mode_prompt)
	mode_buttons.add_child(mode_cancel_button)

	delete_confirm_panel = PanelContainer.new()
	_apply_panel_style(delete_confirm_panel, Color("1b1720"), RED, 14)
	delete_confirm_panel.visible = false
	delete_confirm_panel.anchor_left = 0.08
	delete_confirm_panel.anchor_right = 0.92
	delete_confirm_panel.offset_top = 988
	delete_confirm_panel.offset_bottom = 1118
	title_layout.add_child(delete_confirm_panel)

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

	slot_cards = []
	_build_achievements_panel()
	_apply_title_responsive_layout()

func _build_achievements_panel() -> void:
	achievements_overlay = ColorRect.new()
	achievements_overlay.color = Color(0.02, 0.03, 0.06, 0.88)
	achievements_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	achievements_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	achievements_overlay.visible = false
	achievements_overlay.z_index = 110
	title_layout.add_child(achievements_overlay)

	achievements_panel = PanelContainer.new()
	achievements_panel.anchor_left = 0.07
	achievements_panel.anchor_top = 0.06
	achievements_panel.anchor_right = 0.93
	achievements_panel.anchor_bottom = 0.94
	_apply_panel_style(achievements_panel, Color("0d1928"), GOLD, 18)
	achievements_overlay.add_child(achievements_panel)

	var scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	achievements_panel.add_child(scroll)

	var content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	scroll.add_child(content)

	var header = HBoxContainer.new()
	content.add_child(header)

	var heading = Label.new()
	heading.text = "実績"
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_theme_font_size_override("font_size", 30)
	heading.add_theme_color_override("font_color", TEXT_MAIN)
	header.add_child(heading)

	var close_button = Button.new()
	close_button.text = "閉じる"
	close_button.custom_minimum_size = Vector2(104, 42)
	_style_button(close_button, "neutral")
	close_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	close_button.pressed.connect(_hide_achievements_panel)
	header.add_child(close_button)

	achievements_progress_label = Label.new()
	achievements_progress_label.add_theme_color_override("font_color", GOLD)
	achievements_progress_label.add_theme_font_size_override("font_size", 18)
	content.add_child(achievements_progress_label)

	achievements_hint_status_label = Label.new()
	achievements_hint_status_label.add_theme_color_override("font_color", TEXT_SOFT)
	achievements_hint_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(achievements_hint_status_label)

	achievements_grid = GridContainer.new()
	achievements_grid.columns = 5
	achievements_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	achievements_grid.add_theme_constant_override("h_separation", 10)
	achievements_grid.add_theme_constant_override("v_separation", 10)
	content.add_child(achievements_grid)

	for index in range(ACHIEVEMENTS.size()):
		var achievement = ACHIEVEMENTS[index]
		var button = Button.new()
		button.custom_minimum_size = Vector2(142, 108)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.icon = _load_image_texture(str(achievement.get("icon", "")))
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 48)
		button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.add_theme_font_size_override("font_size", 14)
		button.pressed.connect(_on_achievement_pressed.bind(index))
		achievements_grid.add_child(button)
		achievement_buttons.append(button)

	var detail_panel = PanelContainer.new()
	detail_panel.custom_minimum_size = Vector2(0, 92)
	_apply_panel_style(detail_panel, Color("111f31"), PANEL_EDGE, 10)
	content.add_child(detail_panel)

	achievements_detail_label = Label.new()
	achievements_detail_label.text = "アイコンを選ぶと詳細を表示します。"
	achievements_detail_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	achievements_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	achievements_detail_label.add_theme_color_override("font_color", TEXT_MAIN)
	detail_panel.add_child(achievements_detail_label)

func _apply_title_responsive_layout() -> void:
	if title_layout == null:
		return
	var landscape = get_viewport_rect().size.x > get_viewport_rect().size.y
	if title_version_label != null:
		title_version_label.anchor_left = 1.0
		title_version_label.anchor_right = 1.0
		title_version_label.offset_left = -132
		title_version_label.offset_top = 28 if landscape else 39
		title_version_label.offset_right = -28
		title_version_label.offset_bottom = 61 if landscape else 72
	if title_logo_rect != null:
		title_logo_rect.anchor_left = 0.20 if landscape else 0.08
		title_logo_rect.anchor_right = 0.80 if landscape else 0.92
		title_logo_rect.offset_left = 0
		title_logo_rect.offset_top = 170 if landscape else 445
		title_logo_rect.offset_right = 0
		title_logo_rect.offset_bottom = 340 if landscape else 585
	if title_button_row != null:
		title_button_row.anchor_left = 0.20 if landscape else 0.0
		title_button_row.anchor_right = 0.80 if landscape else 1.0
		title_button_row.offset_left = 0 if landscape else 18
		title_button_row.offset_top = 535 if landscape else 905
		title_button_row.offset_right = 0 if landscape else -18
		title_button_row.offset_bottom = 596 if landscape else 966
	if title_status_label != null:
		title_status_label.anchor_left = 0.20 if landscape else 0.0
		title_status_label.anchor_right = 0.80 if landscape else 1.0
		title_status_label.offset_left = 0 if landscape else 32
		title_status_label.offset_top = 500 if landscape else 856
		title_status_label.offset_right = 0 if landscape else -32
		title_status_label.offset_bottom = 530 if landscape else 890
	if achievements_grid != null:
		achievements_grid.columns = 5 if landscape else 2
	for button in achievement_buttons:
		if button != null:
			button.custom_minimum_size = Vector2(128 if landscape else 142, 108)
	for dialog_panel in [tutorial_prompt_panel, delete_confirm_panel]:
		if dialog_panel == null:
			continue
		dialog_panel.anchor_left = 0.22 if landscape else 0.08
		dialog_panel.anchor_right = 0.78 if landscape else 0.92
		dialog_panel.offset_top = 365 if landscape else 988
		dialog_panel.offset_bottom = 515 if landscape else 1118
	if run_mode_prompt_panel != null:
		run_mode_prompt_panel.anchor_left = 0.18 if landscape else 0.05
		run_mode_prompt_panel.anchor_right = 0.82 if landscape else 0.95
		run_mode_prompt_panel.offset_top = 345 if landscape else 970
		run_mode_prompt_panel.offset_bottom = 535 if landscape else 1195

func _build_config_panel(parent: Control) -> void:
	config_overlay = ColorRect.new()
	config_overlay.color = Color(0.02, 0.03, 0.06, 0.72)
	config_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	config_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	config_overlay.visible = false
	config_overlay.z_index = 100
	parent.add_child(config_overlay)

	config_panel = PanelContainer.new()
	config_panel.anchor_left = 0.06
	config_panel.anchor_top = 0.05
	config_panel.anchor_right = 0.94
	config_panel.anchor_bottom = 0.95
	_apply_panel_style(config_panel, Color("0d1928"), TEAL, 18)
	config_overlay.add_child(config_panel)

	var config_scroll = ScrollContainer.new()
	config_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	config_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	config_panel.add_child(config_scroll)

	var margin = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_bottom", 24)
	config_scroll.add_child(margin)

	config_tutorial_skip_confirm_panel = PanelContainer.new()
	config_tutorial_skip_confirm_panel.visible = false
	config_tutorial_skip_confirm_panel.anchor_left = 0.1
	config_tutorial_skip_confirm_panel.anchor_top = 0.34
	config_tutorial_skip_confirm_panel.anchor_right = 0.9
	config_tutorial_skip_confirm_panel.anchor_bottom = 0.66
	_apply_panel_style(config_tutorial_skip_confirm_panel, Color("101c2d"), GOLD, 18)
	config_overlay.add_child(config_tutorial_skip_confirm_panel)

	var skip_confirm_margin = MarginContainer.new()
	skip_confirm_margin.add_theme_constant_override("margin_left", 24)
	skip_confirm_margin.add_theme_constant_override("margin_top", 24)
	skip_confirm_margin.add_theme_constant_override("margin_right", 24)
	skip_confirm_margin.add_theme_constant_override("margin_bottom", 24)
	config_tutorial_skip_confirm_panel.add_child(skip_confirm_margin)

	var skip_confirm_box = VBoxContainer.new()
	skip_confirm_box.alignment = BoxContainer.ALIGNMENT_CENTER
	skip_confirm_box.add_theme_constant_override("separation", 20)
	skip_confirm_margin.add_child(skip_confirm_box)

	config_tutorial_skip_confirm_label = Label.new()
	config_tutorial_skip_confirm_label.text = "チュートリアルのロックを解除して、本番モードを最初から開始します。\nチュートリアルのストーリーを完走せずに進めてもよろしいですか？"
	config_tutorial_skip_confirm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	config_tutorial_skip_confirm_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	config_tutorial_skip_confirm_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	config_tutorial_skip_confirm_label.modulate = TEXT_MAIN
	skip_confirm_box.add_child(config_tutorial_skip_confirm_label)

	var skip_confirm_buttons = HBoxContainer.new()
	skip_confirm_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	skip_confirm_buttons.add_theme_constant_override("separation", 12)
	skip_confirm_box.add_child(skip_confirm_buttons)

	var skip_confirm_ok = Button.new()
	skip_confirm_ok.text = "OK"
	skip_confirm_ok.custom_minimum_size = Vector2(150, 50)
	_style_button(skip_confirm_ok, "memory")
	skip_confirm_ok.pressed.connect(_confirm_skip_tutorial_new_game)
	skip_confirm_buttons.add_child(skip_confirm_ok)

	var skip_confirm_cancel = Button.new()
	skip_confirm_cancel.text = "キャンセル"
	skip_confirm_cancel.custom_minimum_size = Vector2(150, 50)
	_style_button(skip_confirm_cancel, "neutral")
	skip_confirm_cancel.pressed.connect(_cancel_skip_tutorial_new_game)
	skip_confirm_buttons.add_child(skip_confirm_cancel)

	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	margin.add_child(box)

	var title = Label.new()
	title.text = "Config"
	title.modulate = TEXT_MAIN
	title.add_theme_font_size_override("font_size", 30)
	box.add_child(title)

	var description = Label.new()
	description.text = "表示と演出、音声再生に使う音量を設定します。\nSE音量は操作・戦闘・記憶演出の効果音へ反映されます。"
	description.modulate = TEXT_MUTE
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size", 14)
	box.add_child(description)

	var audio_heading = Label.new()
	audio_heading.text = "Audio"
	audio_heading.modulate = GOLD
	audio_heading.add_theme_font_size_override("font_size", 19)
	box.add_child(audio_heading)

	var master_row = _make_config_slider_row(box, "Master", 80.0)
	config_master_slider = master_row["slider"]
	config_master_value = master_row["value"]
	var bgm_row = _make_config_slider_row(box, "BGM", 70.0)
	config_bgm_slider = bgm_row["slider"]
	config_bgm_value = bgm_row["value"]
	var se_row = _make_config_slider_row(box, "SE", 80.0)
	config_se_slider = se_row["slider"]
	config_se_value = se_row["value"]
	for slider in [config_master_slider, config_bgm_slider, config_se_slider]:
		slider.value_changed.connect(_on_config_slider_changed)

	var display_heading = Label.new()
	display_heading.text = "Display / Motion"
	display_heading.modulate = GOLD
	display_heading.add_theme_font_size_override("font_size", 19)
	box.add_child(display_heading)

	config_fullscreen_option = _make_config_option_row(box, "表示モード", [
		{"label": "ウィンドウ", "value": false},
		{"label": "フルスクリーン", "value": true}
	])
	config_window_size_option = _make_config_option_row(box, "ウィンドウサイズ", [
		{"label": "横 1280 × 720（標準）", "value": "1280x720"},
		{"label": "横 1600 × 900", "value": "1600x900"},
		{"label": "横 1920 × 1080", "value": "1920x1080"},
		{"label": "縦 540 × 960", "value": "540x960"},
		{"label": "縦 720 × 1280", "value": "720x1280"},
		{"label": "縦 900 × 1600", "value": "900x1600"}
	])
	config_animation_option = _make_config_option_row(box, "演出速度", [
		{"label": "ゆっくり", "value": 0.75},
		{"label": "標準", "value": 1.0},
		{"label": "速い", "value": 1.5},
		{"label": "最速", "value": 2.0},
		{"label": "演出なし", "value": 0.0}
	])
	config_repeat_run_assist_option = _make_config_option_row(box, "既読イベント", [
		{"label": "既読を短縮する", "value": true},
		{"label": "すべて通常表示", "value": false}
	])
	config_text_scale_option = _make_config_option_row(box, "文字サイズ", [
		{"label": "100%（標準）", "value": 1.0},
		{"label": "115%", "value": 1.15},
		{"label": "130%", "value": 1.3}
	])
	config_high_contrast_option = _make_config_option_row(box, "高コントラスト", [
		{"label": "標準", "value": false},
		{"label": "文字を強調", "value": true}
	])
	config_reduced_motion_option = _make_config_option_row(box, "演出軽減", [
		{"label": "標準", "value": false},
		{"label": "揺れ・点滅を抑える", "value": true}
	])
	for option in [config_fullscreen_option, config_window_size_option, config_animation_option, config_repeat_run_assist_option, config_text_scale_option, config_high_contrast_option, config_reduced_motion_option]:
		option.item_selected.connect(_on_config_option_changed)

	var history_heading = Label.new()
	history_heading.text = "Run History"
	history_heading.modulate = GOLD
	history_heading.add_theme_font_size_override("font_size", 19)
	box.add_child(history_heading)

	config_run_history_label = Label.new()
	config_run_history_label.text = "完走すると、周回ごとの所要時間と戦闘数がここに記録されます。"
	config_run_history_label.modulate = TEXT_MUTE
	config_run_history_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	config_run_history_label.add_theme_font_size_override("font_size", 14)
	config_run_history_label.custom_minimum_size = Vector2(0, 72)
	box.add_child(config_run_history_label)

	var tutorial_heading = Label.new()
	tutorial_heading.text = "Tutorial"
	tutorial_heading.modulate = GOLD
	tutorial_heading.add_theme_font_size_override("font_size", 19)
	box.add_child(tutorial_heading)

	config_tutorial_description = Label.new()
	config_tutorial_description.text = "チュートリアルを完走せずに、本番モードを最初から開始できます。"
	config_tutorial_description.modulate = TEXT_MUTE
	config_tutorial_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	config_tutorial_description.add_theme_font_size_override("font_size", 14)
	box.add_child(config_tutorial_description)

	config_tutorial_replay_button = Button.new()
	config_tutorial_replay_button.text = "再度チュートリアルをプレイ"
	config_tutorial_replay_button.custom_minimum_size = Vector2(280, 52)
	config_tutorial_replay_button.tooltip_text = "現在のループ番号とプロフィールを維持し、ランをチュートリアルとして最初から開始する。"
	_style_button(config_tutorial_replay_button, "memory")
	config_tutorial_replay_button.pressed.connect(_replay_tutorial_from_config)
	box.add_child(config_tutorial_replay_button)

	config_tutorial_skip_button = Button.new()
	config_tutorial_skip_button.text = "チュートリアルのロックを解除する"
	config_tutorial_skip_button.custom_minimum_size = Vector2(360, 52)
	config_tutorial_skip_button.tooltip_text = "チュートリアルを完走せずに、本番モードを最初から開始する。"
	_style_button(config_tutorial_skip_button, "neutral")
	config_tutorial_skip_button.pressed.connect(_show_skip_tutorial_new_game_confirm)
	box.add_child(config_tutorial_skip_button)

	config_status_label = Label.new()
	config_status_label.modulate = TEXT_MUTE
	config_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	config_status_label.text = "設定は user://settings.json に保存されます。"
	box.add_child(config_status_label)

	var button_row = HBoxContainer.new()
	button_row.alignment = BoxContainer.ALIGNMENT_CENTER
	button_row.add_theme_constant_override("separation", 12)
	box.add_child(button_row)

	var reset_button = Button.new()
	reset_button.text = "初期値に戻す"
	reset_button.custom_minimum_size = Vector2(180, 52)
	_style_button(reset_button, "neutral")
	reset_button.pressed.connect(_reset_config_defaults)
	button_row.add_child(reset_button)

	var save_button = Button.new()
	save_button.text = "保存して閉じる"
	save_button.custom_minimum_size = Vector2(210, 52)
	_style_button(save_button, "memory")
	save_button.pressed.connect(_save_and_close_config)
	button_row.add_child(save_button)

	var diagnostic_button = Button.new()
	diagnostic_button.text = "診断ZIPを出力"
	diagnostic_button.custom_minimum_size = Vector2(210, 52)
	diagnostic_button.tooltip_text = "保存データや物語本文を含まない、動作環境・集計値・直近操作の診断ZIPを作成する。"
	_style_button(diagnostic_button, "neutral")
	diagnostic_button.pressed.connect(_export_diagnostic_bundle)
	button_row.add_child(diagnostic_button)

func _make_config_slider_row(parent: VBoxContainer, label_text: String, default_value: float) -> Dictionary:
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var label = Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(120, 0)
	label.modulate = TEXT_MAIN
	row.add_child(label)
	var slider = HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.value = default_value
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(240, 36)
	row.add_child(slider)
	var value_label = Label.new()
	value_label.text = "%d" % int(default_value)
	value_label.custom_minimum_size = Vector2(48, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.modulate = TEXT_SOFT
	row.add_child(value_label)
	return {"slider": slider, "value": value_label}

func _make_config_option_row(parent: VBoxContainer, label_text: String, items: Array) -> OptionButton:
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var label = Label.new()
	label.text = label_text
	label.custom_minimum_size = Vector2(180, 0)
	label.modulate = TEXT_MAIN
	row.add_child(label)
	var option = OptionButton.new()
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	option.custom_minimum_size = Vector2(260, 44)
	for item_variant in items:
		var item = _ensure_dict(item_variant)
		option.add_item(str(item.get("label", "Option")))
		option.set_item_metadata(option.item_count - 1, item.get("value"))
	row.add_child(option)
	return option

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

	if title_text != "":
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

func _build_mobile_day_panel() -> void:
	mobile_day_panel = Control.new()
	mobile_day_panel.visible = false
	mobile_day_panel.custom_minimum_size = Vector2(0, 1000)
	mobile_day_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_shell.add_child(mobile_day_panel)

	mobile_day_home_map_rect = TextureRect.new()
	mobile_day_home_map_rect.anchor_right = 1.0
	mobile_day_home_map_rect.offset_bottom = 790
	mobile_day_home_map_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mobile_day_home_map_rect.stretch_mode = TextureRect.STRETCH_SCALE
	mobile_day_home_map_rect.texture = _load_image_texture(HOME_DAY_MAP_PATH)
	mobile_day_home_map_rect.modulate = Color(0.84, 0.86, 0.88, 0.84)
	mobile_day_home_map_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mobile_day_home_map_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mobile_day_panel.add_child(mobile_day_home_map_rect)

	mobile_day_map_rect = TextureRect.new()
	mobile_day_map_rect.anchor_right = 1.0
	mobile_day_map_rect.offset_bottom = 790
	mobile_day_map_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mobile_day_map_rect.stretch_mode = TextureRect.STRETCH_SCALE
	mobile_day_map_rect.texture = _load_image_texture(HOSPITAL_DAY_MAP_PATH)
	mobile_day_map_rect.modulate = Color(0.78, 0.86, 0.91, 0.82)
	mobile_day_map_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mobile_day_map_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mobile_day_panel.add_child(mobile_day_map_rect)

	var positions = [
		Vector2(226, 270),
		Vector2(518, 240),
		Vector2(372, 410),
		Vector2(242, 598),
		Vector2(502, 610)
	]
	for i in range(5):
		var button = Button.new()
		button.visible = false
		button.custom_minimum_size = Vector2(176, 168)
		button.size = Vector2(176, 168)
		button.position = positions[i]
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.z_index = 2
		button.pressed.connect(_on_mobile_day_action_pressed.bind(i))
		_style_day_action_icon_button(button, false, false)
		mobile_day_panel.add_child(button)
		mobile_day_buttons.append(button)
		mobile_day_button_visuals.append(_build_icon_button_content(button, 132, 138, TEXT_MAIN, Color("07121d", 0.52)))

	mobile_day_message_panel = PanelContainer.new()
	mobile_day_message_panel.anchor_left = 0.0
	mobile_day_message_panel.anchor_right = 1.0
	mobile_day_message_panel.offset_left = 0
	mobile_day_message_panel.offset_top = 792
	mobile_day_message_panel.offset_right = 0
	mobile_day_message_panel.offset_bottom = 1000
	_apply_panel_style(mobile_day_message_panel, Color("0a2932", 0.92), Color("18d8e6"), 10)
	mobile_day_panel.add_child(mobile_day_message_panel)

	var message_box = VBoxContainer.new()
	message_box.add_theme_constant_override("separation", 8)
	mobile_day_message_panel.add_child(message_box)

	mobile_day_message_text = RichTextLabel.new()
	mobile_day_message_text.fit_content = false
	mobile_day_message_text.scroll_active = true
	mobile_day_message_text.bbcode_enabled = false
	mobile_day_message_text.custom_minimum_size = Vector2(0, 94)
	mobile_day_message_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mobile_day_message_text.add_theme_font_size_override("normal_font_size", 22)
	mobile_day_message_text.modulate = TEXT_MAIN
	message_box.add_child(mobile_day_message_text)

	landscape_day_hud = _build_landscape_pixel_hud(mobile_day_panel)
	mobile_day_panel.resized.connect(_layout_mobile_day_actions)

func _style_day_action_icon_button(button: Button, disabled_state: bool, used_state: bool, environment_hotspot: bool = false) -> void:
	var normal = StyleBoxFlat.new()
	normal.bg_color = Color(0, 0, 0, 0)
	normal.border_color = Color(0, 0, 0, 0)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(0 if _pixel_art_prototype_enabled() else 14)
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	normal.content_margin_top = 10
	normal.content_margin_bottom = 10
	button.add_theme_stylebox_override("normal", normal)
	var hover = normal.duplicate()
	hover.bg_color = Color(0, 0, 0, 0) if disabled_state or used_state else Color("102d38", 0.25) if environment_hotspot else Color("f4f1ea", 0.08)
	hover.border_color = Color(0, 0, 0, 0) if disabled_state or used_state or not environment_hotspot else Color("6ccbd2", 0.72)
	button.add_theme_stylebox_override("hover", hover)
	var pressed = normal.duplicate()
	pressed.bg_color = Color(0, 0, 0, 0) if disabled_state or used_state else Color("16414b", 0.36) if environment_hotspot else Color("f4f1ea", 0.13)
	pressed.border_color = Color(0, 0, 0, 0) if disabled_state or used_state or not environment_hotspot else Color("85e1e5", 0.86)
	button.add_theme_stylebox_override("pressed", pressed)
	var disabled = normal.duplicate()
	disabled.bg_color = Color(0, 0, 0, 0)
	disabled.border_color = Color(0, 0, 0, 0)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_color_override("font_color", Color(0, 0, 0, 0) if environment_hotspot else TEXT_MAIN)
	button.add_theme_color_override("font_hover_color", TEXT_MAIN)
	button.add_theme_color_override("font_pressed_color", TEXT_MAIN)
	button.add_theme_color_override("font_disabled_color", Color(0, 0, 0, 0) if environment_hotspot else TEXT_MUTE)
	button.add_theme_constant_override("outline_size", 0)
	button.add_theme_font_size_override("font_size", 18 if environment_hotspot else 20)

func _build_mobile_adventure_panel() -> void:
	mobile_adv_panel = PanelContainer.new()
	mobile_adv_panel.visible = false
	mobile_adv_panel.custom_minimum_size = Vector2(0, 390)
	mobile_adv_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_panel_style(mobile_adv_panel, Color("0a2932", 0.94), Color("18d8e6"), 10)
	main_shell.add_child(mobile_adv_panel)

	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	mobile_adv_panel.add_child(box)
	landscape_adv_hud = _build_landscape_pixel_hud(box)

	mobile_adv_title_label = Label.new()
	mobile_adv_title_label.modulate = Color("f4fbff")
	mobile_adv_title_label.add_theme_font_size_override("font_size", 25)
	mobile_adv_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(mobile_adv_title_label)

	mobile_adv_body_text = RichTextLabel.new()
	mobile_adv_body_text.fit_content = false
	mobile_adv_body_text.scroll_active = true
	mobile_adv_body_text.bbcode_enabled = false
	mobile_adv_body_text.custom_minimum_size = Vector2(0, 170)
	mobile_adv_body_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mobile_adv_body_text.add_theme_font_size_override("normal_font_size", 22)
	mobile_adv_body_text.modulate = TEXT_MAIN
	box.add_child(mobile_adv_body_text)
	mobile_event_choice_preview = _build_event_choice_preview(box, true)

	var choice_box = VBoxContainer.new()
	choice_box.add_theme_constant_override("separation", 10)
	box.add_child(choice_box)
	mobile_adv_choice_rows = []
	for _index in range(5):
		mobile_adv_choice_rows.append(_build_centerable_choice_row(choice_box))

	for i in range(5):
		var button = Button.new()
		button.visible = false
		button.custom_minimum_size = Vector2(0, 72)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.pressed.connect(_on_mobile_adventure_choice_pressed.bind(i))
		_style_button(button, "event")
		button.add_theme_font_size_override("font_size", 18)
		var row_data = mobile_adv_choice_rows[i]
		var row = row_data["row"]
		row.add_child(button)
		row.move_child(button, row.get_child_count() - 2)
		mobile_adv_choice_buttons.append(button)

func _build_centerable_choice_row(parent: Control) -> Dictionary:
	var row = HBoxContainer.new()
	row.visible = false
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)

	var left_spacer = Control.new()
	left_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_spacer.size_flags_stretch_ratio = 0.5
	row.add_child(left_spacer)

	var right_spacer = Control.new()
	right_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_spacer.size_flags_stretch_ratio = 0.5
	row.add_child(right_spacer)
	return {"row": row, "left_spacer": left_spacer, "right_spacer": right_spacer}

func _build_card_reward_layout(parent: Control) -> Dictionary:
	var card_grid = GridContainer.new()
	card_grid.visible = false
	card_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_grid.add_theme_constant_override("h_separation", 10)
	card_grid.add_theme_constant_override("v_separation", 10)
	parent.add_child(card_grid)

	var footer_row = HBoxContainer.new()
	footer_row.visible = false
	footer_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(footer_row)
	return {"card_grid": card_grid, "footer_row": footer_row}

func _configure_choice_rows(buttons: Array, rows: Array, choice_count: int) -> void:
	if rows.is_empty():
		return
	var visible_count = clampi(choice_count, 0, mini(4, rows.size()))
	for row_index in range(rows.size()):
		var row_data = _ensure_dict(rows[row_index])
		var row = row_data.get("row")
		row.visible = row_index < visible_count
		row_data["left_spacer"].visible = false
		row_data["right_spacer"].visible = false
	for i in range(mini(visible_count, buttons.size())):
		var row_data = _ensure_dict(rows[i])
		var row = row_data.get("row")
		var button = buttons[i]
		if button.get_parent() != row:
			button.reparent(row, false)
		row.move_child(button, 1)

func _configure_rest_choice_rows() -> void:
	_restore_action_buttons_to_grid()
	if rest_choice_rows.size() < 2 or action_buttons.size() < 3:
		return
	var top_data = _ensure_dict(rest_choice_rows[0])
	var bottom_data = _ensure_dict(rest_choice_rows[1])
	var top_row: HBoxContainer = top_data["row"]
	var bottom_row: HBoxContainer = bottom_data["row"]
	top_row.visible = true
	bottom_row.visible = true
	top_data["left_spacer"].visible = true
	top_data["right_spacer"].visible = true
	bottom_data["left_spacer"].visible = false
	bottom_data["right_spacer"].visible = false
	action_buttons[0].reparent(top_row, false)
	top_row.move_child(action_buttons[0], 1)
	for index in range(1, 3):
		action_buttons[index].reparent(bottom_row, false)
		bottom_row.move_child(action_buttons[index], index)

func _restore_action_buttons_to_grid() -> void:
	for row_variant in action_choice_rows:
		var row_data = _ensure_dict(row_variant)
		row_data["row"].visible = false
	for row_variant in rest_choice_rows:
		var row_data = _ensure_dict(row_variant)
		row_data["row"].visible = false
	if not action_card_reward_layout.is_empty():
		action_card_reward_layout["card_grid"].visible = false
		action_card_reward_layout["footer_row"].visible = false
	for button in action_buttons:
		button.set_anchor(SIDE_LEFT, 0.0)
		button.set_anchor(SIDE_TOP, 0.0)
		button.set_anchor(SIDE_RIGHT, 0.0)
		button.set_anchor(SIDE_BOTTOM, 0.0)
		button.offset_left = 0.0
		button.offset_top = 0.0
		button.offset_right = 0.0
		button.offset_bottom = 0.0
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if button.get_parent() != action_grid:
			button.reparent(action_grid, false)

func _configure_card_reward_layout() -> void:
	_restore_action_buttons_to_grid()
	if action_card_reward_layout.is_empty():
		return
	var card_grid: GridContainer = action_card_reward_layout["card_grid"]
	var footer_row: HBoxContainer = action_card_reward_layout["footer_row"]
	card_grid.visible = true
	footer_row.visible = true
	card_grid.columns = 2 if _is_portrait_mock_view() else mini(3, maxi(1, state.pending_card_choices.size()))
	for i in range(current_actions.size()):
		var button = action_buttons[i]
		var item = _ensure_dict(current_actions[i])
		var destination: Node = footer_row if str(item.get("cmd", "")) == "skip_card" else card_grid
		button.reparent(destination, false)
		destination.move_child(button, destination.get_child_count() - 1)

func _configure_shop_layout() -> void:
	_restore_action_buttons_to_grid()
	if action_card_reward_layout.is_empty():
		return
	var shop_grid: GridContainer = action_card_reward_layout["card_grid"]
	var footer_row: HBoxContainer = action_card_reward_layout["footer_row"]
	shop_grid.visible = true
	footer_row.visible = true
	shop_grid.columns = 2 if _is_portrait_mock_view() else 3 if _is_compact_view() else 4
	for i in range(current_actions.size()):
		var button = action_buttons[i]
		var item = _ensure_dict(current_actions[i])
		var is_leave = str(item.get("cmd", "")) == "shop" and str(item.get("arg", "")) == "leave"
		var destination: Node = footer_row if is_leave else shop_grid
		button.reparent(destination, false)
		destination.move_child(button, destination.get_child_count() - 1)

func _build_event_choice_preview(parent: Control, mobile: bool) -> Dictionary:
	var panel = PanelContainer.new()
	panel.visible = false
	panel.z_index = 120
	panel.custom_minimum_size = Vector2(0, 0) if mobile else Vector2(330, 0)
	_apply_panel_style(panel, Color("101d2c", 0.98), GOLD, 14)
	if mobile:
		parent.add_child(panel)
	else:
		add_child(panel)

	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)

	var effect_label = Label.new()
	effect_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	effect_label.add_theme_font_size_override("font_size", 18 if mobile else 16)
	effect_label.add_theme_color_override("font_color", TEXT_MAIN)
	box.add_child(effect_label)

	var hint = Label.new()
	hint.text = "内容を確認してから実行してください。" if mobile else "クリックするとこの選択肢を実行します。"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 15 if mobile else 13)
	hint.add_theme_color_override("font_color", GOLD)
	box.add_child(hint)

	var center = CenterContainer.new()
	center.visible = false
	box.add_child(center)

	var card_button = Button.new()
	card_button.custom_minimum_size = Vector2(260, 347)
	card_button.focus_mode = Control.FOCUS_NONE
	_style_button(card_button, "memory")
	center.add_child(card_button)
	var visual = _attach_card_visual(card_button, true)
	var card_effect = visual.get("effect")
	if card_effect != null:
		card_effect.mouse_filter = Control.MOUSE_FILTER_STOP
		card_effect.scroll_active = true
		card_effect.gui_input.connect(_on_event_preview_effect_gui_input.bind(card_effect))

	var result = {"panel": panel, "effect_label": effect_label, "card_center": center, "card": card_button, "visual": visual}
	if mobile:
		var controls = HBoxContainer.new()
		controls.add_theme_constant_override("separation", 10)
		box.add_child(controls)

		var back_button = Button.new()
		back_button.text = "◀ 選び直す"
		back_button.custom_minimum_size = Vector2(0, 58)
		back_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		back_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		back_button.pressed.connect(_on_mobile_event_choice_back_pressed)
		_style_button(back_button, "neutral")
		controls.add_child(back_button)

		var execute_button = Button.new()
		execute_button.text = "▶ 決定して実行"
		execute_button.custom_minimum_size = Vector2(0, 58)
		execute_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		execute_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		execute_button.pressed.connect(_on_mobile_event_choice_execute_pressed)
		_style_button(execute_button, "shop")
		controls.add_child(execute_button)
		result["back_button"] = back_button
		result["execute_button"] = execute_button
	return result

func _build_mobile_night_panel() -> void:
	mobile_night_panel = Control.new()
	mobile_night_panel.visible = false
	mobile_night_panel.custom_minimum_size = Vector2(0, 1500)
	mobile_night_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_shell.add_child(mobile_night_panel)

	mobile_night_scroll = ScrollContainer.new()
	mobile_night_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mobile_night_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	mobile_night_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	mobile_night_scroll.scroll_deadzone = int(TOUCH_SCROLL_THRESHOLD)
	mobile_night_scroll.gui_input.connect(_on_mobile_night_scroll_gui_input)
	mobile_night_panel.add_child(mobile_night_scroll)

	mobile_night_canvas = Control.new()
	mobile_night_canvas.custom_minimum_size = Vector2.ZERO
	mobile_night_scroll.add_child(mobile_night_canvas)

	for i in range(64):
		var line = Line2D.new()
		line.visible = false
		line.width = 2.0
		line.default_color = NIGHT_ROUTE_PASSED_COLOR
		line.z_index = 0
		mobile_night_canvas.add_child(line)
		mobile_night_lines.append(line)

	for i in range(32):
		var button = Button.new()
		button.visible = false
		button.custom_minimum_size = MOBILE_NIGHT_NODE_SIZE
		button.size = MOBILE_NIGHT_NODE_SIZE
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.z_index = 1
		button.pressed.connect(_on_mobile_night_node_pressed.bind(i))
		button.gui_input.connect(_on_mobile_night_scroll_gui_input)
		_apply_route_button_style(button, Color("f3a08a", 0.93), Color("ff7045"))
		mobile_night_canvas.add_child(button)
		mobile_night_buttons.append(button)
		var button_visual = _build_icon_button_content(button, MOBILE_NIGHT_NODE_ICON_SIZE, 0, TEXT_MAIN, Color(0, 0, 0, 0), MOBILE_NIGHT_NODE_ICON_TOP)
		button_visual["label"].visible = false
		mobile_night_button_visuals.append(button_visual)

	landscape_night_hud = _build_landscape_pixel_hud(mobile_night_panel)
	mobile_night_panel.resized.connect(_render_mobile_night_map)

func _build_landscape_pixel_hud(parent: Control) -> Dictionary:
	var panel = PanelContainer.new()
	panel.visible = false
	panel.z_index = 120
	_apply_panel_style(panel, Color("0a1320", 0.96), Color("5c8295"), 0)
	parent.add_child(panel)
	var header_box = VBoxContainer.new()
	header_box.add_theme_constant_override("separation", 4)
	panel.add_child(header_box)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	header_box.add_child(row)
	var title_label = Label.new()
	title_label.custom_minimum_size = Vector2(205, 0)
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 20)
	title_label.add_theme_color_override("font_color", TEXT_MAIN)
	row.add_child(title_label)
	var resource_row = HBoxContainer.new()
	resource_row.add_theme_constant_override("separation", 12)
	resource_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(resource_row)
	var resource_values = {
		"hp": _make_landscape_battle_resource(resource_row, RESOURCE_ICON_HP, Color("de6b5b"), _resource_tooltip_text("hp"), 28, 20),
		"mp": _make_landscape_battle_resource(resource_row, RESOURCE_ICON_MP, Color("75d9c8"), _resource_tooltip_text("mp"), 28, 20),
		"backflow": _make_landscape_battle_resource(resource_row, RESOURCE_ICON_BACKFLOW, Color("c68ab8"), _resource_tooltip_text("backflow"), 28, 20),
		"count": _make_landscape_battle_resource(resource_row, RESOURCE_ICON_ENERGY, Color("b8b3a5"), _resource_tooltip_text("backflow_count"), 28, 20),
	}
	var resource_label = Label.new()
	resource_label.visible = false
	resource_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	resource_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	resource_label.add_theme_font_size_override("font_size", 18)
	resource_label.add_theme_color_override("font_color", TEXT_MAIN)
	row.add_child(resource_label)
	var distortion_icon = _make_landscape_distortion_icon(row, 34)
	var meta_label = Label.new()
	meta_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	meta_label.add_theme_font_size_override("font_size", 14)
	meta_label.add_theme_color_override("font_color", TEXT_MUTE)
	row.add_child(meta_label)
	var deck_button = Button.new()
	deck_button.text = "デッキ"
	deck_button.tooltip_text = "現在保有しているカードを見る"
	deck_button.custom_minimum_size = Vector2(64, 34)
	deck_button.pressed.connect(_on_deck_button_pressed)
	_style_button(deck_button, "memory")
	deck_button.add_theme_font_size_override("font_size", 14)
	row.add_child(deck_button)
	var config_button = Button.new()
	config_button.text = "⚙"
	config_button.tooltip_text = "設定"
	config_button.custom_minimum_size = Vector2(46, 34)
	config_button.pressed.connect(_show_config_panel)
	_style_button(config_button, "neutral")
	config_button.add_theme_font_size_override("font_size", 20)
	row.add_child(config_button)
	var title_button = Button.new()
	title_button.text = "↩"
	title_button.tooltip_text = "タイトルへ"
	title_button.custom_minimum_size = Vector2(42, 34)
	title_button.pressed.connect(_show_title_overlay)
	_style_button(title_button, "neutral")
	title_button.add_theme_font_size_override("font_size", 18)
	row.add_child(title_button)
	var route_guide = Label.new()
	route_guide.text = "◆ 現在地　▶ 移動可能　✓ 通過済み　— 未到達"
	route_guide.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	route_guide.add_theme_font_size_override("font_size", 13)
	route_guide.add_theme_color_override("font_color", TEXT_MUTE)
	header_box.add_child(route_guide)
	var relic_flow = _make_landscape_relic_strip(header_box, 0, 48)
	return {
		"panel": panel,
		"title": title_label,
		"resources": resource_label,
		"resource_values": resource_values,
		"distortion_icon": distortion_icon,
		"relic_flow": relic_flow,
		"meta": meta_label,
		"route_guide": route_guide,
	}

func _update_landscape_pixel_hud(hud: Dictionary, title_text: String) -> void:
	if hud.is_empty() or state == null:
		return
	var panel = hud.get("panel")
	if panel != null:
		panel.visible = true
	var title_label = hud.get("title")
	if title_label != null:
		title_label.text = title_text
	var resource_values = _ensure_dict(hud.get("resource_values", {}))
	if not resource_values.is_empty():
		resource_values["hp"].text = "%d/%d" % [state.hp, state.max_hp]
		resource_values["mp"].text = str(state.mp)
		resource_values["backflow"].text = "%d/100" % state.st
		resource_values["count"].text = str(state.backflow_total_count)
	var distortion_icon = hud.get("distortion_icon")
	if distortion_icon != null:
		distortion_icon.texture = _distortion_icon_texture()
		distortion_icon.tooltip_text = _distortion_icon_tooltip()
	_refresh_landscape_relic_strip(hud.get("relic_flow"), 48)
	var meta_label = hud.get("meta")
	if meta_label != null:
		meta_label.text = "LOOP %d  DAY %d" % [_display_loop_number(), state.day]

func _make_landscape_distortion_icon(parent: Node, icon_size: int) -> TextureRect:
	var icon = TextureRect.new()
	icon.custom_minimum_size = Vector2(icon_size, icon_size)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_PASS
	icon.mouse_default_cursor_shape = Control.CURSOR_HELP
	icon.tooltip_text = "歪み：安定"
	parent.add_child(icon)
	return icon

func _make_landscape_relic_strip(parent: Node, strip_width: int, button_size: int) -> HBoxContainer:
	var section = HBoxContainer.new()
	section.add_theme_constant_override("separation", 4)
	section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(section)
	var heading = Label.new()
	heading.text = "RELIC"
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 12)
	heading.add_theme_color_override("font_color", GOLD)
	section.add_child(heading)
	var scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(strip_width, button_size + 2)
	if strip_width <= 0:
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	section.add_child(scroll)
	var flow = HBoxContainer.new()
	flow.add_theme_constant_override("separation", 4)
	scroll.add_child(flow)
	return flow

func _refresh_landscape_relic_strip(flow, button_size: int) -> void:
	if flow == null or state == null:
		return
	var relic_ids = []
	for relic_id_variant in state.relics:
		relic_ids.append(str(relic_id_variant))
	var signature = "|".join(relic_ids) if not relic_ids.is_empty() else "__empty__"
	if str(flow.get_meta("relic_signature", "")) == signature:
		return
	flow.set_meta("relic_signature", signature)
	for child in flow.get_children():
		flow.remove_child(child)
		child.queue_free()
	if relic_ids.is_empty() or director == null:
		var empty_label = Label.new()
		empty_label.text = "なし"
		empty_label.custom_minimum_size = Vector2(42, button_size)
		empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty_label.add_theme_font_size_override("font_size", 13)
		empty_label.add_theme_color_override("font_color", TEXT_MUTE)
		flow.add_child(empty_label)
		return
	for relic_id in relic_ids:
		var relic = director.data.get_relic(relic_id)
		var button = Button.new()
		button.custom_minimum_size = Vector2(button_size, button_size)
		button.focus_mode = Control.FOCUS_NONE
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", button_size - 4)
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var texture = _load_image_texture(_relic_image_path(relic))
		if texture != null:
			button.icon = texture
		else:
			button.text = "◆"
		button.pressed.connect(_show_relic_detail_popup.bind(relic_id))
		_style_button(button, _tone_for_rarity(str(relic.get("rarity", "common"))))
		flow.add_child(button)

func _hide_landscape_pixel_hud(hud: Dictionary) -> void:
	if hud.is_empty():
		return
	var panel = hud.get("panel")
	if panel != null:
		panel.visible = false

func _build_icon_button_content(button: Button, icon_size: int, label_top: int, label_color: Color, backdrop_color: Color, icon_top: int = 5) -> Dictionary:
	button.text = ""
	button.icon = null
	var icon_backdrop = Panel.new()
	icon_backdrop.anchor_left = 0.5
	icon_backdrop.anchor_right = 0.5
	icon_backdrop.offset_left = -float(icon_size) * 0.5
	icon_backdrop.offset_top = icon_top
	icon_backdrop.offset_right = float(icon_size) * 0.5
	icon_backdrop.offset_bottom = icon_top + icon_size
	icon_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var backdrop_style = StyleBoxFlat.new()
	backdrop_style.bg_color = backdrop_color
	backdrop_style.set_corner_radius_all(0 if _pixel_art_prototype_enabled() else 6)
	icon_backdrop.add_theme_stylebox_override("panel", backdrop_style)
	button.add_child(icon_backdrop)

	var icon = TextureRect.new()
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 3
	icon.offset_top = 3
	icon.offset_right = -3
	icon.offset_bottom = -3
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_backdrop.add_child(icon)

	var label = Label.new()
	label.anchor_right = 1.0
	label.anchor_bottom = 1.0
	label.offset_left = 5
	label.offset_top = label_top
	label.offset_right = -5
	label.offset_bottom = -5
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", label_color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(label)
	return {"root": icon_backdrop, "icon": icon, "label": label}

func _build_mobile_battle_panel() -> void:
	mobile_battle_panel = Control.new()
	mobile_battle_panel.visible = false
	mobile_battle_panel.custom_minimum_size = Vector2(0, 940)
	mobile_battle_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_shell.add_child(mobile_battle_panel)

	var enemy_positions = [
		Vector2(0, 296), Vector2(240, 312), Vector2(480, 296),
		Vector2(120, 28), Vector2(360, 28)
	]
	for i in range(5):
		var button = Button.new()
		button.visible = false
		button.custom_minimum_size = Vector2(220, 230)
		button.size = Vector2(220, 230)
		button.position = enemy_positions[i]
		button.pressed.connect(_on_mobile_battle_enemy_pressed.bind(i))
		_style_battle_enemy_button(button, false, false)
		mobile_battle_panel.add_child(button)
		mobile_battle_enemy_buttons.append(button)
		mobile_battle_enemy_visuals.append(_attach_mobile_enemy_visual(button))

	mobile_battle_card_focus_scrim = ColorRect.new()
	mobile_battle_card_focus_scrim.visible = false
	mobile_battle_card_focus_scrim.color = Color(0, 0, 0, 0)
	mobile_battle_card_focus_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	mobile_battle_card_focus_scrim.z_index = 50
	mobile_battle_card_focus_scrim.gui_input.connect(_on_mobile_battle_card_focus_scrim_gui_input)
	mobile_battle_panel.add_child(mobile_battle_card_focus_scrim)

	mobile_battle_drag_hint = Label.new()
	mobile_battle_drag_hint.position = Vector2(0, 590)
	mobile_battle_drag_hint.size = Vector2(720, 34)
	mobile_battle_drag_hint.text = "タップで拡大　｜　拡大したカードを敵／自分欄へドラッグ"
	mobile_battle_drag_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mobile_battle_drag_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mobile_battle_drag_hint.add_theme_font_size_override("font_size", 17)
	mobile_battle_drag_hint.add_theme_color_override("font_color", TEXT_MUTE)
	mobile_battle_drag_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mobile_battle_panel.add_child(mobile_battle_drag_hint)

	for i in range(10):
		var button = Button.new()
		button.visible = false
		button.custom_minimum_size = Vector2(150, 200)
		button.size = Vector2(150, 200)
		button.pivot_offset = button.size * 0.5
		button.position = Vector2(0, 570)
		button.rotation_degrees = 0.0
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.button_down.connect(_on_mobile_battle_card_drag_started.bind(i))
		_style_button(button, "attack")
		mobile_battle_panel.add_child(button)
		mobile_battle_card_buttons.append(button)
		mobile_battle_card_visuals.append(_attach_card_visual(button, true))

	mobile_battle_player_drop_zone = ColorRect.new()
	mobile_battle_player_drop_zone.color = Color(0, 0, 0, 0)
	mobile_battle_player_drop_zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mobile_battle_player_drop_zone.tooltip_text = "防御・回復・パワーなど、自分対象のカードを自分側へドロップ"
	mobile_battle_panel.add_child(mobile_battle_player_drop_zone)
	mobile_battle_panel.move_child(mobile_battle_player_drop_zone, 0)

	mobile_battle_energy_label = Button.new()
	mobile_battle_energy_label.text = "0/0"
	mobile_battle_energy_label.icon = _load_image_texture(RESOURCE_ICON_ENERGY)
	mobile_battle_energy_label.expand_icon = true
	mobile_battle_energy_label.tooltip_text = "現在のEN"
	mobile_battle_energy_label.size = Vector2(82, 58)
	mobile_battle_energy_label.custom_minimum_size = Vector2(82, 58)
	mobile_battle_energy_label.focus_mode = Control.FOCUS_NONE
	mobile_battle_energy_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mobile_battle_energy_label.add_theme_constant_override("icon_max_width", 34)
	mobile_battle_energy_label.z_index = 80
	_style_button(mobile_battle_energy_label, "locked")
	if _pixel_art_prototype_enabled():
		mobile_battle_energy_label.add_theme_font_size_override("font_size", 16)
	mobile_battle_panel.add_child(mobile_battle_energy_label)

	mobile_battle_draw_pile_button = Button.new()
	mobile_battle_draw_pile_button.text = "0"
	mobile_battle_draw_pile_button.icon = _load_image_texture(BATTLE_ICON_DRAW)
	mobile_battle_draw_pile_button.expand_icon = true
	mobile_battle_draw_pile_button.add_theme_constant_override("icon_max_width", 34)
	mobile_battle_draw_pile_button.tooltip_text = "現在の山札を見る"
	mobile_battle_draw_pile_button.size = Vector2(72, 58)
	mobile_battle_draw_pile_button.custom_minimum_size = Vector2(72, 58)
	mobile_battle_draw_pile_button.z_index = 80
	mobile_battle_draw_pile_button.pressed.connect(_on_battle_pile_button_pressed.bind("draw"))
	_style_button(mobile_battle_draw_pile_button, "memory")
	if _pixel_art_prototype_enabled():
		mobile_battle_draw_pile_button.add_theme_font_size_override("font_size", 16)
	mobile_battle_panel.add_child(mobile_battle_draw_pile_button)

	mobile_battle_end_turn_button = Button.new()
	mobile_battle_end_turn_button.text = "ターン終了"
	mobile_battle_end_turn_button.icon = _load_image_texture(BATTLE_ICON_END_TURN)
	mobile_battle_end_turn_button.expand_icon = true
	mobile_battle_end_turn_button.add_theme_constant_override("icon_max_width", 28)
	mobile_battle_end_turn_button.custom_minimum_size = Vector2(142, 58)
	mobile_battle_end_turn_button.size = Vector2(142, 58)
	mobile_battle_end_turn_button.z_index = 80
	mobile_battle_end_turn_button.pressed.connect(_on_mobile_battle_end_turn_pressed)
	_style_button(mobile_battle_end_turn_button, "neutral")
	if _pixel_art_prototype_enabled():
		mobile_battle_end_turn_button.add_theme_font_size_override("font_size", 16)
	mobile_battle_panel.add_child(mobile_battle_end_turn_button)

	mobile_battle_discard_pile_button = Button.new()
	mobile_battle_discard_pile_button.text = "0"
	mobile_battle_discard_pile_button.icon = _load_image_texture(BATTLE_ICON_DISCARD)
	mobile_battle_discard_pile_button.expand_icon = true
	mobile_battle_discard_pile_button.add_theme_constant_override("icon_max_width", 34)
	mobile_battle_discard_pile_button.tooltip_text = "現在の捨て札を見る"
	mobile_battle_discard_pile_button.size = Vector2(72, 58)
	mobile_battle_discard_pile_button.custom_minimum_size = Vector2(72, 58)
	mobile_battle_discard_pile_button.z_index = 80
	mobile_battle_discard_pile_button.pressed.connect(_on_battle_pile_button_pressed.bind("discard"))
	_style_button(mobile_battle_discard_pile_button, "neutral")
	if _pixel_art_prototype_enabled():
		mobile_battle_discard_pile_button.add_theme_font_size_override("font_size", 16)
	mobile_battle_panel.add_child(mobile_battle_discard_pile_button)

	mobile_battle_exhaust_pile_button = Button.new()
	mobile_battle_exhaust_pile_button.text = "0"
	mobile_battle_exhaust_pile_button.icon = _load_image_texture(BATTLE_ICON_EXHAUST)
	mobile_battle_exhaust_pile_button.expand_icon = true
	mobile_battle_exhaust_pile_button.add_theme_constant_override("icon_max_width", 34)
	mobile_battle_exhaust_pile_button.tooltip_text = "この戦闘の廃棄札を見る"
	mobile_battle_exhaust_pile_button.size = Vector2(72, 58)
	mobile_battle_exhaust_pile_button.custom_minimum_size = Vector2(72, 58)
	mobile_battle_exhaust_pile_button.z_index = 80
	mobile_battle_exhaust_pile_button.pressed.connect(_on_battle_pile_button_pressed.bind("exhaust"))
	_style_button(mobile_battle_exhaust_pile_button, "danger")
	if _pixel_art_prototype_enabled():
		mobile_battle_exhaust_pile_button.add_theme_font_size_override("font_size", 16)
	mobile_battle_panel.add_child(mobile_battle_exhaust_pile_button)

	mobile_battle_player_hp_bar = ProgressBar.new()
	mobile_battle_player_hp_bar.show_percentage = false
	mobile_battle_player_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_apply_progress_style(mobile_battle_player_hp_bar, Color("bd4c50"))
	mobile_battle_panel.add_child(mobile_battle_player_hp_bar)

	mobile_battle_player_hp_label = Label.new()
	mobile_battle_player_hp_label.text = "HP 0 / 0"
	mobile_battle_player_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mobile_battle_player_hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mobile_battle_player_hp_label.add_theme_font_size_override("font_size", 14)
	mobile_battle_player_hp_label.add_theme_color_override("font_color", Color.WHITE)
	mobile_battle_player_hp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mobile_battle_player_hp_label.z_index = 2
	mobile_battle_panel.add_child(mobile_battle_player_hp_label)

	mobile_battle_player_block_panel = Panel.new()
	mobile_battle_player_block_panel.visible = false
	mobile_battle_player_block_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mobile_battle_player_block_panel.z_index = 3
	_apply_block_pill_style(mobile_battle_player_block_panel)
	mobile_battle_panel.add_child(mobile_battle_player_block_panel)

	var player_block_icon = TextureRect.new()
	player_block_icon.position = Vector2(4, 2)
	player_block_icon.size = Vector2(22, 22)
	player_block_icon.texture = _load_image_texture(RESOURCE_ICON_BLOCK)
	player_block_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	player_block_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	player_block_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	player_block_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mobile_battle_player_block_panel.add_child(player_block_icon)

	mobile_battle_player_block_label = Label.new()
	mobile_battle_player_block_label.position = Vector2(27, 1)
	mobile_battle_player_block_label.size = Vector2(43, 24)
	mobile_battle_player_block_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mobile_battle_player_block_label.add_theme_font_size_override("font_size", 14)
	mobile_battle_player_block_label.add_theme_color_override("font_color", Color("e4faff"))
	mobile_battle_player_block_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mobile_battle_player_block_panel.add_child(mobile_battle_player_block_label)

	mobile_battle_status_flow = HBoxContainer.new()
	mobile_battle_status_flow.alignment = BoxContainer.ALIGNMENT_CENTER
	mobile_battle_status_flow.add_theme_constant_override("separation", 4)
	mobile_battle_status_flow.z_index = 90
	mobile_battle_panel.add_child(mobile_battle_status_flow)
	for status_index in range(8):
		var status_button = Button.new()
		status_button.visible = false
		status_button.custom_minimum_size = Vector2(42, 42)
		status_button.focus_mode = Control.FOCUS_NONE
		status_button.expand_icon = true
		status_button.add_theme_constant_override("icon_max_width", 26)
		status_button.pressed.connect(_on_mobile_battle_status_pressed.bind(status_index))
		mobile_battle_status_flow.add_child(status_button)
		mobile_battle_status_buttons.append(status_button)

	mobile_battle_status_detail_panel = PanelContainer.new()
	mobile_battle_status_detail_panel.visible = false
	mobile_battle_status_detail_panel.z_index = 180
	_apply_panel_style(mobile_battle_status_detail_panel, Color("101b29", 0.98), GOLD, 12)
	mobile_battle_panel.add_child(mobile_battle_status_detail_panel)
	mobile_battle_status_detail_label = Label.new()
	mobile_battle_status_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mobile_battle_status_detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mobile_battle_status_detail_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mobile_battle_status_detail_label.add_theme_font_size_override("font_size", 14)
	mobile_battle_status_detail_label.add_theme_color_override("font_color", TEXT_MAIN)
	mobile_battle_status_detail_panel.add_child(mobile_battle_status_detail_label)

	landscape_battle_bottom_dock = PanelContainer.new()
	landscape_battle_bottom_dock.visible = false
	landscape_battle_bottom_dock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	landscape_battle_bottom_dock.z_index = -2
	_apply_panel_style(landscape_battle_bottom_dock, Color("07111a", 0.96), Color("827f74"), 8)
	mobile_battle_panel.add_child(landscape_battle_bottom_dock)
	mobile_battle_panel.move_child(landscape_battle_bottom_dock, 1)
	landscape_battle_bottom_dock.z_index = 0

	landscape_battle_top_bar = PanelContainer.new()
	landscape_battle_top_bar.visible = false
	landscape_battle_top_bar.z_index = 120
	_apply_panel_style(landscape_battle_top_bar, Color("07111a", 0.96), Color("827f74"), 8)
	var battle_hud_style = landscape_battle_top_bar.get_theme_stylebox("panel").duplicate()
	battle_hud_style.content_margin_left = 10
	battle_hud_style.content_margin_right = 10
	battle_hud_style.content_margin_top = 7
	battle_hud_style.content_margin_bottom = 7
	landscape_battle_top_bar.add_theme_stylebox_override("panel", battle_hud_style)
	mobile_battle_panel.add_child(landscape_battle_top_bar)
	var landscape_header_box = VBoxContainer.new()
	landscape_header_box.add_theme_constant_override("separation", 4)
	landscape_battle_top_bar.add_child(landscape_header_box)
	var landscape_top_row = HBoxContainer.new()
	landscape_top_row.add_theme_constant_override("separation", 16)
	landscape_header_box.add_child(landscape_top_row)
	landscape_battle_title_label = Label.new()
	landscape_battle_title_label.visible = false
	landscape_battle_title_label.custom_minimum_size = Vector2(0, 0)
	landscape_battle_title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	landscape_battle_title_label.add_theme_font_size_override("font_size", 20)
	landscape_battle_title_label.add_theme_color_override("font_color", TEXT_MAIN)
	landscape_top_row.add_child(landscape_battle_title_label)
	var landscape_resource_row = HBoxContainer.new()
	landscape_resource_row.add_theme_constant_override("separation", 14)
	landscape_resource_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	landscape_top_row.add_child(landscape_resource_row)
	landscape_battle_resource_values["hp"] = _make_landscape_battle_resource(landscape_resource_row, RESOURCE_ICON_HP, Color("de6b5b"), _resource_tooltip_text("hp"))
	landscape_battle_resource_values["mp"] = _make_landscape_battle_resource(landscape_resource_row, RESOURCE_ICON_MP, Color("75d9c8"), _resource_tooltip_text("mp"))
	landscape_battle_resource_values["backflow"] = _make_landscape_battle_resource(landscape_resource_row, RESOURCE_ICON_BACKFLOW, Color("c68ab8"), _resource_tooltip_text("backflow"))
	landscape_battle_resource_values["count"] = _make_landscape_battle_resource(landscape_resource_row, RESOURCE_ICON_ENERGY, Color("b8b3a5"), _resource_tooltip_text("backflow_count"))
	landscape_battle_resource_label = Label.new()
	landscape_battle_resource_label.visible = false
	landscape_battle_resource_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	landscape_battle_resource_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	landscape_battle_resource_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	landscape_battle_resource_label.add_theme_font_size_override("font_size", 18)
	landscape_battle_resource_label.add_theme_color_override("font_color", TEXT_MAIN)
	landscape_top_row.add_child(landscape_battle_resource_label)
	landscape_battle_meta_label = Label.new()
	landscape_battle_meta_label.visible = true
	landscape_battle_meta_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	landscape_battle_meta_label.add_theme_font_size_override("font_size", 16)
	landscape_battle_meta_label.add_theme_color_override("font_color", TEXT_MUTE)
	landscape_top_row.add_child(landscape_battle_meta_label)
	landscape_battle_distortion_icon = _make_landscape_distortion_icon(landscape_top_row, 38)
	landscape_top_row.move_child(landscape_battle_distortion_icon, landscape_battle_meta_label.get_index())
	var landscape_deck_button = Button.new()
	landscape_deck_button.text = "デッキ"
	landscape_deck_button.tooltip_text = "現在保有しているカードを見る"
	landscape_deck_button.custom_minimum_size = Vector2(66, 38)
	landscape_deck_button.pressed.connect(_on_deck_button_pressed)
	_style_button(landscape_deck_button, "memory")
	landscape_deck_button.add_theme_font_size_override("font_size", 14)
	landscape_top_row.add_child(landscape_deck_button)
	if _debug_tools_available():
		landscape_debug_defeat_enemy_button = Button.new()
		landscape_debug_defeat_enemy_button.text = "敵を一撃で倒す"
		landscape_debug_defeat_enemy_button.tooltip_text = "DEBUG: 選択中の敵を一撃で倒す"
		landscape_debug_defeat_enemy_button.custom_minimum_size = Vector2(154, 38)
		landscape_debug_defeat_enemy_button.focus_mode = Control.FOCUS_NONE
		landscape_debug_defeat_enemy_button.pressed.connect(_on_debug_defeat_enemy_pressed)
		_style_button(landscape_debug_defeat_enemy_button, "danger")
		landscape_debug_defeat_enemy_button.add_theme_font_size_override("font_size", 15)
		landscape_top_row.add_child(landscape_debug_defeat_enemy_button)
	var landscape_config_button = Button.new()
	landscape_config_button.text = "⚙"
	landscape_config_button.tooltip_text = "設定"
	landscape_config_button.custom_minimum_size = Vector2(52, 38)
	landscape_config_button.pressed.connect(_show_config_panel)
	_style_button(landscape_config_button, "neutral")
	landscape_config_button.add_theme_font_size_override("font_size", 24)
	landscape_config_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	landscape_top_row.add_child(landscape_config_button)
	var landscape_title_button = Button.new()
	landscape_title_button.text = "↩"
	landscape_title_button.tooltip_text = "タイトルへ"
	landscape_title_button.custom_minimum_size = Vector2(42, 38)
	landscape_title_button.pressed.connect(_show_title_overlay)
	_style_button(landscape_title_button, "neutral")
	landscape_title_button.add_theme_font_size_override("font_size", 19)
	landscape_title_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	landscape_top_row.add_child(landscape_title_button)
	landscape_battle_relic_flow = _make_landscape_relic_strip(landscape_header_box, 0, 48)
	mobile_battle_panel.resized.connect(_layout_mobile_battle_elements)

func _make_landscape_battle_resource(parent: HBoxContainer, icon_path: String, tint: Color, tooltip: String, icon_size: int = 34, font_size: int = 24) -> Label:
	var item = HBoxContainer.new()
	item.add_theme_constant_override("separation", 6)
	item.tooltip_text = tooltip
	item.mouse_default_cursor_shape = Control.CURSOR_HELP
	parent.add_child(item)
	var icon = TextureRect.new()
	icon.custom_minimum_size = Vector2(icon_size, icon_size)
	icon.texture = _load_image_texture(icon_path)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.modulate = tint
	icon.tooltip_text = tooltip
	icon.mouse_default_cursor_shape = Control.CURSOR_HELP
	item.add_child(icon)
	var value = Label.new()
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value.add_theme_font_size_override("font_size", font_size)
	value.add_theme_color_override("font_color", Color("e8e3d8"))
	value.tooltip_text = tooltip
	value.mouse_default_cursor_shape = Control.CURSOR_HELP
	item.add_child(value)
	return value

func _style_battle_enemy_button(button: Button, selected: bool, disabled_state: bool) -> void:
	var landscape_sprite = _use_landscape_pixel_battle()
	var fill = Color(0.02, 0.04, 0.06, 0.08) if landscape_sprite else (Color("101b29", 0.94) if not disabled_state else Color("171a20", 0.76))
	var edge = Color(0, 0, 0, 0) if landscape_sprite else (GOLD if selected else (Color("665d69") if disabled_state else RED.darkened(0.08)))
	var normal = StyleBoxFlat.new()
	normal.bg_color = fill
	normal.border_color = edge
	normal.set_border_width_all(0 if landscape_sprite else 2 if selected else 1)
	normal.set_corner_radius_all(0 if _pixel_art_prototype_enabled() else 14)
	normal.content_margin_left = 5
	normal.content_margin_right = 5
	normal.content_margin_top = 5
	normal.content_margin_bottom = 5
	button.add_theme_stylebox_override("normal", normal)
	var hover = normal.duplicate()
	hover.bg_color = fill.lightened(0.08)
	button.add_theme_stylebox_override("hover", hover)
	var pressed = normal.duplicate()
	pressed.bg_color = fill.darkened(0.1)
	button.add_theme_stylebox_override("pressed", pressed)
	var disabled = normal.duplicate()
	disabled.bg_color = fill.darkened(0.2)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_color_override("font_color", TEXT_MAIN)
	button.add_theme_color_override("font_disabled_color", TEXT_MUTE.darkened(0.25))

func _attach_mobile_enemy_visual(button: Button) -> Dictionary:
	var image = TextureRect.new()
	image.position = Vector2(44, 6)
	image.size = Vector2(168, 134)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(image)

	var status_column = VBoxContainer.new()
	status_column.position = Vector2(7, 8)
	status_column.size = Vector2(34, 132)
	status_column.add_theme_constant_override("separation", 2)
	status_column.mouse_filter = Control.MOUSE_FILTER_PASS
	button.add_child(status_column)
	var status_buttons = []
	for status_index in range(4):
		var status_button = Button.new()
		status_button.visible = false
		status_button.custom_minimum_size = Vector2(34, 31)
		status_button.focus_mode = Control.FOCUS_NONE
		status_button.mouse_filter = Control.MOUSE_FILTER_STOP
		status_button.expand_icon = true
		status_button.add_theme_constant_override("icon_max_width", 19)
		status_button.pressed.connect(_on_mobile_enemy_status_pressed.bind(status_button))
		status_column.add_child(status_button)
		status_buttons.append(status_button)

	var name_label = Label.new()
	name_label.position = Vector2(6, 142)
	name_label.size = Vector2(208, 22)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 16)
	name_label.add_theme_color_override("font_color", TEXT_MAIN)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(name_label)

	var hp_bar = ProgressBar.new()
	hp_bar.position = Vector2(8, 166)
	hp_bar.size = Vector2(138, 20)
	hp_bar.show_percentage = false
	hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hp_background = StyleBoxFlat.new()
	hp_background.bg_color = Color("071019", 0.96)
	hp_background.set_corner_radius_all(5)
	hp_bar.add_theme_stylebox_override("background", hp_background)
	var hp_fill = StyleBoxFlat.new()
	hp_fill.bg_color = Color("bd4c50")
	hp_fill.set_corner_radius_all(5)
	hp_bar.add_theme_stylebox_override("fill", hp_fill)
	button.add_child(hp_bar)

	var hp_label = Label.new()
	hp_label.position = Vector2(8, 166)
	hp_label.size = Vector2(138, 20)
	hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_label.add_theme_font_size_override("font_size", 14)
	hp_label.add_theme_color_override("font_color", Color.WHITE)
	hp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(hp_label)

	var block_panel = Panel.new()
	block_panel.position = Vector2(149, 164)
	block_panel.size = Vector2(63, 24)
	block_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block_panel.visible = false
	_apply_block_pill_style(block_panel)
	button.add_child(block_panel)

	var block_icon = TextureRect.new()
	block_icon.position = Vector2(3, 1)
	block_icon.size = Vector2(22, 22)
	block_icon.texture = _load_image_texture(RESOURCE_ICON_BLOCK)
	block_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	block_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	block_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	block_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block_panel.add_child(block_icon)

	var block_label = Label.new()
	block_label.position = Vector2(26, 1)
	block_label.size = Vector2(35, 22)
	block_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	block_label.add_theme_font_size_override("font_size", 14)
	block_label.add_theme_color_override("font_color", Color.WHITE)
	block_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block_panel.add_child(block_label)

	var intent_icon = TextureRect.new()
	intent_icon.position = Vector2(25, 190)
	intent_icon.size = Vector2(28, 28)
	intent_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	intent_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	intent_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	intent_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(intent_icon)

	var intent_label = Label.new()
	intent_label.position = Vector2(57, 190)
	intent_label.size = Vector2(155, 29)
	intent_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intent_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	intent_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intent_label.add_theme_font_size_override("font_size", 14)
	intent_label.add_theme_color_override("font_color", GOLD)
	intent_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(intent_label)

	return {
		"image": image,
		"status_buttons": status_buttons,
		"name": name_label,
		"hp_bar": hp_bar,
		"hp": hp_label,
		"block_panel": block_panel,
		"block_icon": block_icon,
		"block": block_label,
		"intent_icon": intent_icon,
		"intent": intent_label
	}

func _apply_responsive_layout() -> void:
	if game_margin == null:
		return
	var viewport_size = get_viewport_rect().size
	var window_size = DisplayServer.window_get_size()
	var width = min(viewport_size.x, float(window_size.x))
	var height = min(viewport_size.y, float(window_size.y))
	var compact = width < 1500.0 or height < 950.0
	var portrait_mock = _is_portrait_mock_view()
	var tight = width < 1280.0 or height < 820.0
	var landscape_pixel_surface = _use_landscape_pixel_surface()
	if main_shell != null:
		main_shell.add_theme_constant_override("separation", 0 if landscape_pixel_surface else 16)
	if game_scroll != null:
		game_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if landscape_pixel_surface else ScrollContainer.SCROLL_MODE_AUTO
	if landscape_pixel_surface:
		for side in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
			game_margin.add_theme_constant_override(side, 8)
		var landscape_panel = _landscape_pixel_panel()
		if landscape_panel != null:
			landscape_panel.custom_minimum_size = Vector2(0, maxf(560.0, height - 16.0))
		_order_columns_for_layout(false)
		return
	var margin = 14 if tight else 18 if compact else 24
	var separation = 10 if tight else 12 if compact else 16
	game_margin.add_theme_constant_override("margin_left", margin)
	game_margin.add_theme_constant_override("margin_top", margin)
	game_margin.add_theme_constant_override("margin_right", margin)
	game_margin.add_theme_constant_override("margin_bottom", margin)
	if header_top_row != null:
		header_top_row.vertical = portrait_mock
		header_top_row.add_theme_constant_override("separation", separation)
	if content_row != null:
		content_row.visible = not portrait_mock
		content_row.add_theme_constant_override("separation", separation)
	if left_col != null:
		var left_height = 210 + 160 + 170 + separation * 2 if compact else 250 + 220 + 190 + separation * 2
		left_col.custom_minimum_size = Vector2(0 if portrait_mock else 240 if tight else 260 if compact else 300, left_height)
		left_col.add_theme_constant_override("separation", separation)
	if center_col != null:
		var center_height = 155 + 220 + separation if compact else 280 + 260 + separation
		center_col.custom_minimum_size = Vector2(0, 320 if portrait_mock else center_height)
		center_col.add_theme_constant_override("separation", separation)
	if right_col != null:
		var right_height = 155 + 220 + separation if compact else 260 + 280 + separation
		right_col.custom_minimum_size = Vector2(0 if portrait_mock else 280 if tight else 300 if compact else 340, right_height)
		right_col.add_theme_constant_override("separation", separation)
	if action_grid != null:
		action_grid.columns = 3 if portrait_mock else 2 if compact else 3
		action_grid.add_theme_constant_override("h_separation", 8 if compact else 10)
		action_grid.add_theme_constant_override("v_separation", 8 if compact else 10)
	if action_scroll != null:
		action_scroll.custom_minimum_size = Vector2(0, 120 if compact else 220)
	for button in action_buttons:
		button.custom_minimum_size = Vector2(0, 92 if compact else 110)
		button.add_theme_font_size_override("font_size", 16 if portrait_mock else 13 if compact else 14)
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
	for slot_button in battle_enemy_slots:
		slot_button.custom_minimum_size = Vector2(138 if portrait_mock else 104 if compact else 126, 92 if portrait_mock else 92 if compact else 112)
	if protagonist_image_rect != null:
		protagonist_image_rect.custom_minimum_size = Vector2(0, 120 if compact else 180)
	if battle_enemy_image_rect != null:
		battle_enemy_image_rect.custom_minimum_size = Vector2(0, 110 if compact else 150)
	if battle_text != null:
		battle_text.custom_minimum_size = Vector2(0, 72 if compact else 130)
	if log_text != null:
		log_text.custom_minimum_size = Vector2(0, 112 if compact else 220)
	if relics_text != null:
		relics_text.custom_minimum_size = Vector2(0, 48 if compact else 68)
	if flags_text != null:
		flags_text.custom_minimum_size = Vector2(0, 48 if compact else 68)
	if pending_text != null:
		pending_text.custom_minimum_size = Vector2(0, 42 if compact else 56)
	if app_title_label != null:
		app_title_label.add_theme_font_size_override("font_size", 30 if portrait_mock else 26 if compact else 32)
	if app_subtitle_label != null:
		app_subtitle_label.visible = not compact and (state == null or state.phase != "battle")
	if header_blurb != null:
		header_blurb.add_theme_font_size_override("font_size", 18 if portrait_mock else 15 if compact else 18)
	if header_relic_detail_label != null:
		header_relic_detail_label.add_theme_font_size_override("font_size", 15 if portrait_mock else 13)
	if action_header_label != null:
		action_header_label.add_theme_font_size_override("font_size", 24 if portrait_mock else 20)
	if action_hint_label != null:
		action_hint_label.add_theme_font_size_override("font_size", 16 if portrait_mock else 13)
	if scene_title_label != null:
		scene_title_label.add_theme_font_size_override("font_size", 23 if compact else 28)
	if battle_title_label != null:
		battle_title_label.add_theme_font_size_override("font_size", 20 if compact else 22)
	_order_columns_for_layout(portrait_mock)

func _order_columns_for_layout(portrait_mock: bool) -> void:
	if main_shell == null or content_row == null:
		return
	if _use_landscape_pixel_surface():
		var landscape_panel = _landscape_pixel_panel()
		if landscape_panel != null and landscape_panel.get_parent() != main_shell:
			landscape_panel.reparent(main_shell, false)
		_move_main_shell_child(landscape_panel, 0)
		return
	if portrait_mock:
		_apply_mobile_panel_order(_screen_layout_kind())
	else:
		_restore_desktop_panel_parents()
		if content_row.get_parent() != main_shell:
			content_row.reparent(main_shell, false)
		if content_row.get_index() != 0:
			main_shell.move_child(content_row, 0)
		for column in [left_col, center_col, right_col]:
			if column != null and column.get_parent() != content_row:
				column.reparent(content_row, false)
		if left_col != null and left_col.get_index() != 0:
			content_row.move_child(left_col, 0)
		if center_col != null and center_col.get_index() != 1:
			content_row.move_child(center_col, 1)
		if right_col != null and right_col.get_index() != 2:
			content_row.move_child(right_col, 2)

func _apply_mobile_panel_order(kind: String) -> void:
	if main_shell == null:
		return
	var ordered_panels = _mobile_ordered_panels(kind)
	for panel in ordered_panels:
		if panel != null and panel.get_parent() != main_shell:
			panel.reparent(main_shell, false)
	for i in range(ordered_panels.size()):
		_move_main_shell_child(ordered_panels[i], i)
	if footer_label != null and footer_label.get_parent() == main_shell:
		main_shell.move_child(footer_label, main_shell.get_child_count() - 1)

func _mobile_ordered_panels(kind: String) -> Array:
	var phase = state.phase if state != null else ""
	match kind:
		"night":
			if phase == "night_map":
				return [mobile_night_panel]
			return [action_panel_node]
		"battle":
			return [mobile_battle_panel]
		"reward":
			return [action_panel_node]
		"story":
			return [mobile_adv_panel]
		"day":
			if ["shop", "card_delete", "card_upgrade"].has(phase):
				return [action_panel_node]
			return [mobile_day_panel]
	return [scene_panel_node, action_panel_node]

func _restore_desktop_panel_parents() -> void:
	_reparent_panel(player_panel_node, left_col)
	_reparent_panel(route_panel_node, left_col)
	_reparent_panel(memory_panel_node, left_col)
	_reparent_panel(scene_panel_node, center_col)
	_reparent_panel(battle_panel_node, right_col)
	_reparent_panel(log_panel_node, right_col)
	_reparent_panel(action_panel_node, main_shell)

func _reparent_panel(panel: Node, parent: Node) -> void:
	if panel == null or parent == null:
		return
	if panel.get_parent() != parent:
		panel.reparent(parent, false)

func _move_main_shell_child(node: Node, desired_index: int) -> void:
	if node == null or node.get_parent() != main_shell:
		return
	var max_index = maxi(0, main_shell.get_child_count() - 1)
	main_shell.move_child(node, clampi(desired_index, 0, max_index))

func _is_portrait_mock_view() -> bool:
	var viewport_size = get_viewport_rect().size
	var window_size = DisplayServer.window_get_size()
	var width = min(viewport_size.x, float(window_size.x))
	var height = min(viewport_size.y, float(window_size.y))
	return width <= 900.0 and height >= width

func _use_landscape_pixel_battle() -> bool:
	return _pixel_art_prototype_enabled() and state != null and state.phase == "battle" and not _is_portrait_mock_view()

func _use_landscape_pixel_day() -> bool:
	return _pixel_art_prototype_enabled() and state != null and state.phase == "day" and not _is_portrait_mock_view()

func _use_landscape_pixel_night_map() -> bool:
	return _pixel_art_prototype_enabled() and state != null and state.phase == "night_map" and not _is_portrait_mock_view()

func _use_landscape_pixel_story() -> bool:
	return _pixel_art_prototype_enabled() and state != null and ["event", "memory_choice", "final_choice", "ended"].has(state.phase) and not _is_portrait_mock_view()

func _use_landscape_pixel_action_surface() -> bool:
	return _pixel_art_prototype_enabled() and state != null and ["card_reward", "relic_reward", "shop", "card_delete", "card_upgrade", "rest"].has(state.phase) and not _is_portrait_mock_view()

func _use_landscape_pixel_surface() -> bool:
	return _use_landscape_pixel_battle() or _use_landscape_pixel_day() or _use_landscape_pixel_night_map() or _use_landscape_pixel_story() or _use_landscape_pixel_action_surface()

func _landscape_pixel_panel() -> Control:
	if _use_landscape_pixel_day():
		return mobile_day_panel
	if _use_landscape_pixel_night_map():
		return mobile_night_panel
	if _use_landscape_pixel_story():
		return mobile_adv_panel
	if _use_landscape_pixel_action_surface():
		return action_panel_node
	if _use_landscape_pixel_battle():
		return mobile_battle_panel
	return null

func _pixel_art_prototype_enabled() -> bool:
	if OS.has_environment("COGAME_PIXEL_ART_PROTOTYPE"):
		return OS.get_environment("COGAME_PIXEL_ART_PROTOTYPE") == "1"
	if OS.has_feature("pixel_art_prototype"):
		return true
	if OS.has_feature("web"):
		return false
	return bool(ProjectSettings.get_setting("cogame/pixel_art_default_enabled", false))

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
	return {"row": row, "label": label, "value": value, "bar": bar}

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

func _make_header_resource_chip(parent: Node, metric_name: String, icon_path: String, edge: Color) -> Dictionary:
	var panel = PanelContainer.new()
	var metric_id = {"HP": "hp", "MP": "mp", "EN": "energy", "逆流": "backflow", "": "block"}.get(metric_name, "")
	var tooltip = _resource_tooltip_text(metric_id)
	panel.tooltip_text = tooltip
	panel.mouse_default_cursor_shape = Control.CURSOR_HELP
	var style = StyleBoxFlat.new()
	style.bg_color = Color("101c2a", 0.9)
	style.border_color = edge.darkened(0.12)
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.content_margin_left = 7
	style.content_margin_right = 9
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)

	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	panel.add_child(row)
	if icon_path != "":
		var icon = TextureRect.new()
		icon.custom_minimum_size = Vector2(26, 26)
		icon.texture = _load_image_texture(icon_path)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.tooltip_text = tooltip
		icon.mouse_default_cursor_shape = Control.CURSOR_HELP
		row.add_child(icon)

	var name_label = Label.new()
	name_label.text = metric_name
	name_label.add_theme_font_size_override("font_size", 12)
	name_label.add_theme_color_override("font_color", TEXT_MUTE)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_label.tooltip_text = tooltip
	name_label.mouse_default_cursor_shape = Control.CURSOR_HELP
	row.add_child(name_label)

	var value = Label.new()
	value.text = "0"
	value.add_theme_font_size_override("font_size", 14)
	value.add_theme_color_override("font_color", TEXT_MAIN)
	value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	value.tooltip_text = tooltip
	value.mouse_default_cursor_shape = Control.CURSOR_HELP
	row.add_child(value)
	return {"panel": panel, "value": value}

func _make_distortion_badge(parent: Node) -> Dictionary:
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(58, 58)
	var style = StyleBoxFlat.new()
	style.bg_color = Color("1f2a36")
	style.border_color = Color("b9c8d3")
	style.set_border_width_all(1)
	style.set_corner_radius_all(18)
	style.set_content_margin_all(4)
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)

	var icon = TextureRect.new()
	icon.custom_minimum_size = Vector2(48, 48)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_child(icon)
	return {"panel": panel, "icon": icon}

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
	style.set_border_width_all(2 if _pixel_art_prototype_enabled() else 1)
	style.set_corner_radius_all(0 if _pixel_art_prototype_enabled() else radius)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	panel.add_theme_stylebox_override("panel", style)

func _apply_progress_style(bar: ProgressBar, fill_color: Color) -> void:
	var bg = StyleBoxFlat.new()
	bg.bg_color = Color("233448")
	bg.set_corner_radius_all(0 if _pixel_art_prototype_enabled() else 7)
	bg.content_margin_left = 0
	bg.content_margin_right = 0
	bg.content_margin_top = 0
	bg.content_margin_bottom = 0
	bar.add_theme_stylebox_override("background", bg)

	var fill = StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(0 if _pixel_art_prototype_enabled() else 7)
	bar.add_theme_stylebox_override("fill", fill)

func _style_button(button: Button, tone: String) -> void:
	var palette = _button_palette(tone)
	button.add_theme_color_override("font_color", palette["text"])
	button.add_theme_color_override("font_hover_color", palette["text"])
	button.add_theme_color_override("font_pressed_color", palette["text"])
	button.add_theme_color_override("font_disabled_color", palette["disabled_text"])
	button.add_theme_font_size_override("font_size", 12)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT

	var normal = StyleBoxFlat.new()
	normal.bg_color = palette["normal"]
	normal.border_color = palette["border"]
	normal.set_border_width_all(2 if _pixel_art_prototype_enabled() else 1)
	normal.set_corner_radius_all(0 if _pixel_art_prototype_enabled() else 18)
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

	var focus = hover.duplicate()
	focus.border_color = GOLD
	focus.set_border_width_all(3)
	focus.shadow_color = Color("09111d", 0.85)
	focus.shadow_size = 4
	button.add_theme_stylebox_override("focus", focus)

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
		"power":
			return {
				"normal": Color("352943"),
				"hover": Color("463556"),
				"pressed": Color("291f35"),
				"disabled": Color("1d1723"),
				"border": Color("c99ae8"),
				"disabled_border": Color("574764"),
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

func _show_title_overlay() -> void:
	if session_active and director != null:
		if not director.save_run():
			push_warning("タイトルへ移動できませんでした。オートセーブに失敗しています。")
			return
	_hide_deck_overlay()
	session_active = false
	state = null
	director = null
	title_overlay.visible = true
	if tutorial_prompt_panel != null:
		tutorial_prompt_panel.visible = false
	if run_mode_prompt_panel != null:
		run_mode_prompt_panel.visible = false
	if delete_confirm_panel != null:
		delete_confirm_panel.visible = false
	if config_panel != null:
		config_panel.visible = false
	if config_overlay != null:
		config_overlay.visible = false
	if achievements_overlay != null:
		achievements_overlay.visible = false
	pending_delete_slot = -1
	title_status_label.visible = false
	_refresh_title_overlay()
	_refresh_background_image()
	game_root.visible = false
	_sync_bgm_context()
	call_deferred("_apply_accessibility_settings")

func _refresh_title_overlay() -> void:
	_apply_title_progress_visuals()
	var summaries = save_manager.list_slots()
	var default_summary = summaries[SaveManagerClass.DEFAULT_SLOT - 1] if summaries.size() >= SaveManagerClass.DEFAULT_SLOT else {}
	var default_has_save = bool(default_summary.get("has_save", false))
	var default_can_continue = _save_summary_can_continue(default_summary)
	var default_ended = default_has_save and str(default_summary.get("phase", "")) == "ended"
	if title_quick_continue_button != null:
		title_quick_continue_button.visible = not default_ended
		title_quick_continue_button.disabled = not default_can_continue
		if default_can_continue:
			title_quick_continue_button.tooltip_text = "保存から再開する。"
		elif default_has_save:
			title_quick_continue_button.tooltip_text = "エンディング到達済みです。New Game から次のランを始めてください。"
		else:
			title_quick_continue_button.tooltip_text = "ロード可能な保存がない。"
	if title_quick_new_button != null:
		title_quick_new_button.tooltip_text = ("エンディングの記録を保持して、次のランを始める。" if default_ended else "現在の進行を最初から始める。チュートリアル完走などの記録は保持される。")
	if title_quick_config_button != null:
		title_quick_config_button.tooltip_text = "音量・表示・演出設定を開く。"
	if title_achievements_button != null:
		title_achievements_button.tooltip_text = "獲得した実績と、未到達の結末を確認する。"
	for i in range(slot_cards.size()):
		var info = slot_cards[i]
		var summary = summaries[i]
		var slot_id = int(summary.get("slot_id", i + 1))
		var has_save = bool(summary.get("has_save", false))
		var has_files = bool(summary.get("has_files", has_save))
		var is_corrupt = bool(summary.get("is_corrupt", false))
		var can_continue = _save_summary_can_continue(summary)
		var ended = has_save and str(summary.get("phase", "")) == "ended"
		info["slot_tag"].text = "現在プレイ中" if session_active and selected_slot == slot_id else ""
		info["summary"].text = _slot_summary_text(summary)
		info["meta"].text = _slot_meta_text(summary)
		info["body"].text = _slot_body_text(summary)
		info["continue"].visible = can_continue
		info["continue"].disabled = not can_continue
		info["continue"].tooltip_text = "保存から再開する。" if can_continue else ""
		info["new"].text = "破損データを置き換える" if is_corrupt else ("ニューゲームを始める" if ended else ("最初から始める" if has_save else "新しく始める"))
		info["new"].tooltip_text = "破損した保存を削除し、新しいプレイで置き換える。" if is_corrupt else ("現在のラン進行をリセットする。プロフィール記録は保持される。" if has_save else "Day 1 から新しいプレイを始める。")
		info["delete"].visible = has_files
		info["delete"].disabled = session_active and selected_slot == slot_id
		info["delete"].tooltip_text = "現在プレイ中の保存は削除できない。" if info["delete"].disabled else "保存を削除する。"

func _title_progress_stage() -> String:
	if not save_manager.has_save(SaveManagerClass.DEFAULT_SLOT):
		return "night"
	var payload = save_manager.load_game(SaveManagerClass.DEFAULT_SLOT)
	var profile = _ensure_dict(payload.get("profile", {}))
	var seen_endings = _ensure_array(profile.get("seen_endings", []))
	if seen_endings.has("ed_secret_margin"):
		return "courtyard"
	if bool(profile.get("tutorial_cleared", false)):
		return "hospital"
	return "night"

func _title_background_path() -> String:
	match _title_progress_stage():
		"hospital":
			return TITLE_BACKGROUND_HOSPITAL_PATH
		"courtyard":
			return TITLE_BACKGROUND_COURTYARD_PATH
		_:
			return TITLE_BACKGROUND_NIGHT_PATH

func _apply_title_progress_visuals() -> void:
	var stage = _title_progress_stage()
	if title_logo_rect != null:
		match stage:
			"hospital":
				title_logo_rect.modulate = Color(0.42, 0.50, 0.56, 0.72)
			"courtyard":
				title_logo_rect.modulate = Color(0.72, 0.80, 0.86, 0.74)
			_:
				title_logo_rect.modulate = Color(0.72, 0.78, 0.84, 0.74)
	if title_overlay != null:
		title_overlay.color = Color(0.015, 0.025, 0.045, 0.08 if stage == "night" else 0.025)
	if title_version_label != null:
		var bright_stage = stage != "night"
		title_version_label.modulate = Color("304351") if bright_stage else Color("e9f0f5")
		title_version_label.add_theme_color_override("font_shadow_color", Color(1, 1, 1, 0.7) if bright_stage else Color(0, 0, 0, 0.75))
		title_version_label.add_theme_constant_override("shadow_offset_x", 1)
		title_version_label.add_theme_constant_override("shadow_offset_y", 1)

func _save_summary_can_continue(summary: Dictionary) -> bool:
	return bool(summary.get("has_save", false)) and not bool(summary.get("is_corrupt", false)) and str(summary.get("phase", "")) != "ended"

func _slot_summary_text(summary: Dictionary) -> String:
	if bool(summary.get("is_corrupt", false)):
		return "保存データが破損しています"
	if not bool(summary.get("has_save", false)):
		return "空きスロット"
	var title = str(summary.get("ending_title", ""))
	var mode_label = _run_mode_label(summary.get("run_mode", "hard"))
	if title != "":
		return "Loop %d / Day %d / %s\nEnding: %s" % [int(summary.get("display_loop", 1)), int(summary.get("day", 1)), mode_label, title]
	return "Loop %d / Day %d / %s\n%s" % [int(summary.get("display_loop", 1)), int(summary.get("day", 1)), mode_label, _phase_title(str(summary.get("phase", "day")))]

func _slot_meta_text(summary: Dictionary) -> String:
	if bool(summary.get("is_corrupt", false)):
		return "メイン保存とバックアップを読み込めません。"
	if not bool(summary.get("has_save", false)):
		return "このスロットは未使用。"
	var updated = int(summary.get("updated_at_unix", 0))
	var updated_text = _format_timestamp(updated)
	var pending_backflow_count = int(summary.get("pending_backflow_count", 0))
	var backflow_text = "逆流値 %d  累計 %d回" % [int(summary.get("st", 0)), int(summary.get("backflow_total_count", 0))]
	if pending_backflow_count > 0:
		backflow_text += "  逆流予約 ×%d" % pending_backflow_count
	return "HP %d/%d  MP %d  記憶接触 %d  %s\n更新: %s" % [
		int(summary.get("hp", 0)),
		int(summary.get("max_hp", 0)),
		int(summary.get("mp", 0)),
		int(summary.get("touch_count", 0)),
		backflow_text,
		updated_text
	]

func _slot_body_text(summary: Dictionary) -> String:
	if bool(summary.get("is_corrupt", false)):
		return "続行はできません。削除するか、明示的に新しいプレイで置き換えてください。"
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

func _show_achievements_panel() -> void:
	if achievements_overlay == null:
		return
	_play_se("se_ui_panel_open", -3.0, 0.02)
	if tutorial_prompt_panel != null:
		tutorial_prompt_panel.visible = false
	if run_mode_prompt_panel != null:
		run_mode_prompt_panel.visible = false
	if delete_confirm_panel != null:
		delete_confirm_panel.visible = false
	if config_panel != null:
		config_panel.visible = false
	if config_overlay != null:
		config_overlay.visible = false
	if title_status_label != null:
		title_status_label.visible = false
	_refresh_achievements_panel()
	achievements_overlay.visible = true

func _hide_achievements_panel() -> void:
	if achievements_overlay == null:
		return
	_play_se("se_ui_cancel", -4.0, 0.01)
	achievements_overlay.visible = false

func _refresh_achievements_panel() -> void:
	var profile = _achievement_profile()
	var completed_loops = _achievement_completed_loops(profile)
	var unlocked_count = 0
	for index in range(ACHIEVEMENTS.size()):
		var achievement = ACHIEVEMENTS[index]
		var unlocked = _is_achievement_unlocked(achievement, profile)
		if unlocked:
			unlocked_count += 1
		if index >= achievement_buttons.size():
			continue
		var button = achievement_buttons[index]
		_style_button(button, "shop" if unlocked else "neutral")
		button.text = ("達成\n%s" % str(achievement.get("title", "実績"))) if unlocked else "未達成\n？？？"
		button.tooltip_text = str(achievement.get("description", "")) if unlocked else ("クリックでヒントを見る" if completed_loops >= ACHIEVEMENT_HINT_UNLOCK_LOOPS else "未達成の実績")
		var icon_color = Color.WHITE if unlocked else Color("263240")
		button.add_theme_color_override("icon_normal_color", icon_color)
		button.add_theme_color_override("icon_hover_color", Color("3d4c5c") if not unlocked else Color.WHITE)
		button.add_theme_color_override("icon_pressed_color", icon_color)
		button.add_theme_color_override("icon_focus_color", icon_color)
	if achievements_progress_label != null:
		achievements_progress_label.text = "達成 %d / %d　・　完了周回 %d" % [unlocked_count, ACHIEVEMENTS.size(), completed_loops]
	if achievements_hint_status_label != null:
		if completed_loops >= ACHIEVEMENT_HINT_UNLOCK_LOOPS:
			achievements_hint_status_label.text = "未達成のアイコンをクリックすると、ED到達条件のヒントを読めます。"
		else:
			var remaining = ACHIEVEMENT_HINT_UNLOCK_LOOPS - completed_loops
			achievements_hint_status_label.text = "EDヒントは %d 周完了後に解放（あと %d 周）。" % [ACHIEVEMENT_HINT_UNLOCK_LOOPS, remaining]
	if achievements_detail_label != null:
		achievements_detail_label.text = "アイコンを選ぶと詳細を表示します。未達成の実績はシルエットで表示されます。"

func _on_achievement_pressed(index: int) -> void:
	if index < 0 or index >= ACHIEVEMENTS.size() or achievements_detail_label == null:
		return
	var achievement = ACHIEVEMENTS[index]
	var profile = _achievement_profile()
	var unlocked = _is_achievement_unlocked(achievement, profile)
	if unlocked:
		_play_se("se_ui_confirm", -4.0, 0.01)
		achievements_detail_label.text = "達成済み｜%s\n%s" % [str(achievement.get("title", "実績")), str(achievement.get("description", ""))]
		return
	var completed_loops = _achievement_completed_loops(profile)
	if completed_loops >= ACHIEVEMENT_HINT_UNLOCK_LOOPS:
		_play_se("se_ui_panel_open", -5.0, 0.01)
		achievements_detail_label.text = "未達成｜ED条件のヒント\n%s" % str(achievement.get("hint", "まだ手がかりはない。"))
	else:
		_play_se("se_ui_cancel", -5.0, 0.01)
		achievements_detail_label.text = "ヒントは %d 周完了後に解放されます（現在 %d 周）。" % [ACHIEVEMENT_HINT_UNLOCK_LOOPS, completed_loops]

func _achievement_profile() -> Dictionary:
	if not save_manager.has_save(SaveManagerClass.DEFAULT_SLOT):
		return {}
	var payload = save_manager.load_game(SaveManagerClass.DEFAULT_SLOT)
	return _ensure_dict(payload.get("profile", {}))

func _achievement_completed_loops(profile: Dictionary) -> int:
	var profile_statistics = _ensure_dict(profile.get("statistics", {}))
	return maxi(0, int(profile_statistics.get("total_runs", 0)))

func _is_achievement_unlocked(achievement: Dictionary, profile: Dictionary) -> bool:
	var achievement_id = str(achievement.get("id", ""))
	var seen_endings = _ensure_array(profile.get("seen_endings", []))
	if achievement_id == "tutorial_clear":
		return bool(profile.get("tutorial_cleared", false)) or seen_endings.has("ed_hospital")
	return seen_endings.has(achievement_id)

func _show_config_panel() -> void:
	if config_panel == null or config_overlay == null:
		return
	_play_se("se_ui_panel_open", -3.0, 0.02)
	if tutorial_prompt_panel != null:
		tutorial_prompt_panel.visible = false
	if run_mode_prompt_panel != null:
		run_mode_prompt_panel.visible = false
	if delete_confirm_panel != null:
		delete_confirm_panel.visible = false
	if achievements_overlay != null:
		achievements_overlay.visible = false
	if title_status_label != null:
		title_status_label.visible = false
	_sync_config_controls(settings)
	_refresh_config_run_history()
	var tutorial_available = _tutorial_has_been_unlocked()
	if config_tutorial_description != null:
		config_tutorial_description.text = ("ループ数やED履歴を引き継いだまま、チュートリアルを再度開始します。\n現在プレイ中のラン進行は最初からになります。" if tutorial_available else "チュートリアルを完走せずに、本番モードを最初から開始できます。\n解除後の New Game も本番モードから始まります。")
	if config_tutorial_skip_button != null:
		config_tutorial_skip_button.visible = not tutorial_available
	if config_tutorial_replay_button != null:
		config_tutorial_replay_button.visible = tutorial_available
	if config_tutorial_skip_confirm_panel != null:
		config_tutorial_skip_confirm_panel.visible = false
	config_panel.visible = true
	config_overlay.visible = true

func _sync_config_controls(value: Dictionary) -> void:
	var normalized = settings_manager.normalize(value)
	config_master_slider.value = float(normalized["master_volume"])
	config_bgm_slider.value = float(normalized["bgm_volume"])
	config_se_slider.value = float(normalized["se_volume"])
	_select_config_option(config_fullscreen_option, bool(normalized["fullscreen"]))
	_select_config_option(config_window_size_option, str(normalized["window_size"]))
	_select_config_option(config_animation_option, float(normalized["animation_speed"]))
	_select_config_option(config_repeat_run_assist_option, bool(normalized["repeat_run_assist"]))
	_select_config_option(config_text_scale_option, float(normalized["text_scale"]))
	_select_config_option(config_high_contrast_option, bool(normalized["high_contrast"]))
	_select_config_option(config_reduced_motion_option, bool(normalized["reduced_motion"]))
	_refresh_config_labels()

func _select_config_option(option: OptionButton, value) -> void:
	if option == null:
		return
	for i in range(option.item_count):
		if option.get_item_metadata(i) == value:
			option.select(i)
			return

func _on_config_slider_changed(_value: float) -> void:
	_refresh_config_labels()

func _on_config_option_changed(_index: int) -> void:
	_refresh_config_labels()

func _refresh_config_labels() -> void:
	if config_master_value == null:
		return
	config_master_value.text = "%d" % int(config_master_slider.value)
	config_bgm_value.text = "%d" % int(config_bgm_slider.value)
	config_se_value.text = "%d" % int(config_se_slider.value)
	config_window_size_option.disabled = bool(config_fullscreen_option.get_selected_metadata())
	if config_status_label != null:
		config_status_label.text = "周回短縮は Loop 3 以降のみ。未読イベントと重要な初回演出は省略しません。"

func _config_from_controls() -> Dictionary:
	return settings_manager.normalize({
		"master_volume": config_master_slider.value,
		"bgm_volume": config_bgm_slider.value,
		"se_volume": config_se_slider.value,
		"fullscreen": bool(config_fullscreen_option.get_selected_metadata()),
		"window_size": str(config_window_size_option.get_selected_metadata()),
		"animation_speed": float(config_animation_option.get_selected_metadata()),
		"repeat_run_assist": bool(config_repeat_run_assist_option.get_selected_metadata()),
		"text_scale": float(config_text_scale_option.get_selected_metadata()),
		"high_contrast": bool(config_high_contrast_option.get_selected_metadata()),
		"reduced_motion": bool(config_reduced_motion_option.get_selected_metadata())
	})

func _reset_config_defaults() -> void:
	_sync_config_controls(settings_manager.default_settings())
	if config_status_label != null:
		config_status_label.text = "初期値を表示しています。保存して閉じると反映されます。"

func _save_and_close_config() -> void:
	settings = _config_from_controls()
	var saved = settings_manager.save_settings(settings)
	settings_manager.apply(settings)
	_apply_accessibility_settings()
	config_panel.visible = false
	config_overlay.visible = false
	_play_se("se_save_complete", -3.0, 0.02)
	if title_status_label != null:
		title_status_label.visible = true
		title_status_label.text = "設定を保存しました。" if saved else "設定の保存に失敗しました。"

func _export_diagnostic_bundle() -> void:
	var metrics = runtime_diagnostics.snapshot() if runtime_diagnostics != null else {}
	var output_path = DiagnosticBundleClass.default_output_path()
	var result = DiagnosticBundleClass.export_zip(output_path, state, director, settings, diagnostic_recorder, metrics)
	if bool(result.get("ok", false)):
		config_status_label.text = "診断ZIPを保存しました。\n%s" % str(result.get("absolute_path", output_path))
		_play_se("se_save_complete", -3.0, 0.02)
	else:
		diagnostic_recorder.record_warning(str(result.get("error", "diagnostic_export_failed")))
		config_status_label.text = "診断ZIPを作成できませんでした。（%s）" % str(result.get("error", "unknown"))
		_play_se("se_ui_locked", -2.0, 0.02)

func _show_skip_tutorial_new_game_confirm() -> void:
	if config_tutorial_skip_confirm_panel == null:
		return
	_play_se("se_ui_panel_open", -3.0, 0.02)
	config_panel.visible = false
	config_tutorial_skip_confirm_panel.visible = true

func _cancel_skip_tutorial_new_game() -> void:
	if config_tutorial_skip_confirm_panel != null:
		config_tutorial_skip_confirm_panel.visible = false
	if config_panel != null:
		config_panel.visible = true

func _confirm_skip_tutorial_new_game() -> void:
	settings = _config_from_controls()
	settings_manager.save_settings(settings)
	settings_manager.apply(settings)
	_apply_accessibility_settings()
	if config_tutorial_skip_confirm_panel != null:
		config_tutorial_skip_confirm_panel.visible = false
	config_panel.visible = false
	config_overlay.visible = false
	var slot_id = selected_slot if session_active else SaveManagerClass.DEFAULT_SLOT
	if session_active and director != null and state != null and director.current_slot() == slot_id:
		director.unlock_tutorial()
	else:
		state = RunState.new()
		director = RunDirector.new()
		director.setup(state, slot_id, save_manager.has_save(slot_id))
		director.unlock_tutorial()
	_enter_game_from_config(slot_id)

func _replay_tutorial_from_config() -> void:
	settings = _config_from_controls()
	settings_manager.save_settings(settings)
	settings_manager.apply(settings)
	_apply_accessibility_settings()
	var slot_id = selected_slot if session_active else SaveManagerClass.DEFAULT_SLOT
	if session_active and director != null and state != null and director.current_slot() == slot_id:
		director.begin_tutorial_replay()
	else:
		state = RunState.new()
		director = RunDirector.new()
		if save_manager.has_save(slot_id):
			director.setup(state, slot_id, true)
			director.begin_tutorial_replay()
		else:
			director.setup(state, slot_id, false)
			director.begin_new_run(true)
	_enter_game_from_config(slot_id)

func _tutorial_has_been_unlocked() -> bool:
	if session_active and director != null:
		return director.tutorial_cleared or director.tutorial_unlocked
	if not save_manager.has_save(SaveManagerClass.DEFAULT_SLOT):
		return false
	var payload = save_manager.load_game(SaveManagerClass.DEFAULT_SLOT)
	var profile = payload.get("profile", {})
	return bool(profile.get("tutorial_cleared", false)) or bool(profile.get("tutorial_unlocked", false))

func _enter_game_from_config(slot_id: int) -> void:
	selected_slot = slot_id
	session_active = true
	config_panel.visible = false
	config_overlay.visible = false
	title_overlay.visible = false
	game_root.visible = true
	_refresh_ui()
	_reset_game_scroll_to_top()
	_animate_reveal()

func _animation_speed() -> float:
	return float(settings.get("animation_speed", 1.0))

func _motion_effects_enabled() -> bool:
	return not bool(settings.get("reduced_motion", false)) and _animation_speed() > 0.0

func _flash_effects_enabled() -> bool:
	return not bool(settings.get("reduced_motion", false)) and _animation_speed() > 0.0

func _apply_accessibility_settings() -> void:
	if theme == null:
		return
	var text_scale = float(settings.get("text_scale", 1.0))
	if not [1.0, 1.15, 1.3].has(text_scale):
		text_scale = 1.0
	if not has_meta("accessibility_default_font_size"):
		set_meta("accessibility_default_font_size", theme.default_font_size if theme.default_font_size > 0 else 16)
	var base_default_size = int(get_meta("accessibility_default_font_size", 16))
	theme.default_font_size = maxi(1, int(round(float(base_default_size) * text_scale)))
	var high_contrast = bool(settings.get("high_contrast", false))
	for control_type in ["Label", "RichTextLabel", "Button", "OptionButton", "CheckBox", "LineEdit"]:
		theme.set_constant("outline_size", control_type, 2 if high_contrast else 0)
		theme.set_color("font_outline_color", control_type, Color("000000", 0.96))
	_apply_accessibility_to_node(self, text_scale)
	if background_scrim != null:
		if high_contrast:
			var contrast_color = background_scrim.color
			contrast_color.a = maxf(contrast_color.a, 0.62)
			background_scrim.color = contrast_color
		else:
			_refresh_background_image()

func _apply_accessibility_to_node(node: Node, text_scale: float) -> void:
	var control = node as Control
	if control != null:
		for font_key in ACCESSIBILITY_FONT_SIZE_KEYS:
			var metadata_key = "accessibility_base_%s" % font_key
			if control.has_theme_font_size_override(font_key) and not control.has_meta(metadata_key):
				control.set_meta(metadata_key, control.get_theme_font_size(font_key))
			if control.has_meta(metadata_key):
				var base_size = int(control.get_meta(metadata_key, 0))
				control.add_theme_font_size_override(font_key, maxi(1, int(round(float(base_size) * text_scale))))
	for child in node.get_children():
		_apply_accessibility_to_node(child, text_scale)

func _distortion_icon_texture() -> Texture2D:
	var value = clampi(int(state.distortion) if state != null else 0, 0, DISTORTION_ICON_MAX_LEVEL)
	return _load_image_texture(DISTORTION_ICON_PATH % value)

func _distortion_icon_tooltip() -> String:
	if state == null:
		return "歪み：安定"
	var value = int(state.distortion)
	if value <= 0:
		return "歪み：安定"
	if value <= 2:
		return "歪み：かすかな違和感"
	if value <= 4:
		return "歪み：違和感"
	if value <= 6:
		return "歪み：強い違和感"
	if value <= 9:
		return "歪み：危険"
	return "歪み：現実感が大きく歪んでいる"

func _st_tooltip_text() -> String:
	var value = int(state.st) if state != null else 0
	var pending = int(state.pending_backflow_count) if state != null else 0
	var pending_text = "\n逆流予約 ×%d：次の戦闘開始時に発生します。" % pending if pending > 0 else ""
	var total = int(state.backflow_total_count) if state != null else 0
	return "逆流値 %d/100　累計 %d回\n100に達すると100消費して逆流が1回発生します。\nターン終了時、持ち越さず失うEN × Dayだけ増加します。%s" % [value, total, pending_text]

func _resource_tooltip_text(metric_id: String) -> String:
	match metric_id:
		"hp":
			return "HP（体力）\n現在値 / 最大値。0になると戦闘に敗北します。"
		"mp":
			return "MP（記憶ポイント）\nショップなどで使う所持金です。所持上限はありません。"
		"energy":
			return "EN（エナジー）\nカードを使うために消費します。基本的にターン開始時に最大値まで回復します。"
		"backflow":
			return "逆流値\n100に達すると100消費して逆流が1回発生します。\nターン終了時、持ち越さず失うEN × Dayだけ増加します。"
		"backflow_count":
			return "逆流の累計発生回数\nこの周回で逆流が発生した合計回数です。"
		"block":
			return "ブロック\n受けるダメージを軽減し、基本的に次のターンへ持ち越しません。"
	return ""

func _backflow_status_text() -> String:
	if state == null:
		return "逆流 0/100"
	var text = "逆流 %d/100 累計%d回" % [state.st, state.backflow_total_count]
	if state.pending_backflow_count > 0:
		text += " 予約×%d" % state.pending_backflow_count
	return text

func _max_energy_for_ui() -> int:
	if state == null:
		return 3
	if state.phase == "battle" and typeof(state.battle) == TYPE_DICTIONARY:
		return maxi(1, int(state.battle.get("max_energy", state.energy)))
	return maxi(1, int(state.energy))

func _current_energy_for_ui() -> int:
	if state == null:
		return 0
	if state.phase == "battle" and typeof(state.battle) == TYPE_DICTIONARY:
		return maxi(0, int(state.battle.get("energy", 0)))
	return maxi(0, int(state.energy))

func _start_slot(slot_id: int, continue_existing: bool) -> void:
	if continue_existing:
		var summary = save_manager.slot_summary(slot_id)
		if bool(summary.get("is_corrupt", false)) or not bool(summary.get("has_save", false)):
			if title_status_label != null:
				title_status_label.text = "保存データを読み込めません。削除するか、新しいプレイで置き換えてください。"
				title_status_label.visible = true
			_refresh_title_overlay()
			return
	if continue_existing and _slot_save_has_ended(slot_id):
		_show_run_mode_prompt(slot_id)
		return
	_start_slot_with_tutorial(slot_id, continue_existing, true)

func _slot_save_has_ended(slot_id: int) -> bool:
	if not save_manager.has_save(slot_id):
		return false
	var payload = save_manager.load_game(slot_id)
	return str(payload.get("meta", {}).get("phase", "")) == "ended"

func _start_single_new_game() -> void:
	_show_run_mode_prompt(SaveManagerClass.DEFAULT_SLOT)

func _show_run_mode_prompt(slot_id: int) -> void:
	pending_run_mode_slot = slot_id
	if tutorial_prompt_panel != null:
		tutorial_prompt_panel.visible = false
	if delete_confirm_panel != null:
		delete_confirm_panel.visible = false
	pending_delete_slot = -1
	if run_mode_prompt_panel == null:
		_start_slot_with_tutorial(slot_id, false, null, "normal")
		return
	if save_manager.has_save(slot_id):
		run_mode_prompt_label.text = "ランを最初から始めます。現在の続きは消えますが、プロフィール記録は保持されます。\nプレイモードを選択してください。"
	else:
		run_mode_prompt_label.text = "新しく始めます。プレイモードを選択してください。"
	run_mode_prompt_panel.visible = true

func _start_pending_run_mode(run_mode: String) -> void:
	_start_slot_with_tutorial(pending_run_mode_slot, false, null, run_mode)

func _cancel_run_mode_prompt() -> void:
	if run_mode_prompt_panel != null:
		run_mode_prompt_panel.visible = false

func _show_tutorial_prompt(slot_id: int) -> void:
	pending_tutorial_slot = slot_id
	if run_mode_prompt_panel != null:
		run_mode_prompt_panel.visible = false
	if delete_confirm_panel != null:
		delete_confirm_panel.visible = false
	pending_delete_slot = -1
	if tutorial_prompt_panel == null:
		_start_slot_with_tutorial(slot_id, false, true)
		return
	if save_manager.has_save(slot_id):
		tutorial_prompt_label.text = "ランを最初から始めます。\n現在の続きは消えますが、プロフィール記録は保持されます。チュートリアルをプレイしますか。"
	else:
		tutorial_prompt_label.text = "新しく始めます。\nチュートリアルをプレイしますか。"
	tutorial_prompt_panel.visible = true

func _start_pending_tutorial_choice(play_tutorial: bool) -> void:
	_start_slot_with_tutorial(pending_tutorial_slot, false, play_tutorial)

func _start_slot_with_tutorial(slot_id: int, continue_existing: bool, play_tutorial, run_mode = null) -> void:
	selected_slot = slot_id
	state = RunState.new()
	director = RunDirector.new()
	var has_existing_profile = save_manager.has_save(slot_id)
	if continue_existing and has_existing_profile:
		director.setup(state, slot_id, true)
	else:
		# A New Game replaces only the active run. Profile data such as
		# tutorial_cleared, endings, statistics, and persistent memories survives.
		director.setup(state, slot_id, has_existing_profile)
		var resolved_run_mode = "normal" if run_mode == null else str(run_mode)
		if play_tutorial == null:
			director.begin_new_game(resolved_run_mode)
		elif bool(play_tutorial) and has_existing_profile:
			director.begin_tutorial_replay(resolved_run_mode)
		else:
			director.begin_new_run(bool(play_tutorial), false, resolved_run_mode)
	session_active = true
	if tutorial_prompt_panel != null:
		tutorial_prompt_panel.visible = false
	if run_mode_prompt_panel != null:
		run_mode_prompt_panel.visible = false
	if delete_confirm_panel != null:
		delete_confirm_panel.visible = false
	pending_delete_slot = -1
	title_overlay.visible = false
	game_root.visible = true
	_refresh_ui()
	_reset_game_scroll_to_top()
	_animate_reveal()

func _apply_auto_phase_from_env() -> void:
	if not OS.has_environment("COGAME_AUTO_PHASE") or director == null or state == null:
		return
	match OS.get_environment("COGAME_AUTO_PHASE"):
		"title":
			_show_title_overlay()
			_refresh_background_image()
			return
		"run_mode":
			_show_title_overlay()
			_show_run_mode_prompt(SaveManagerClass.DEFAULT_SLOT)
			_refresh_background_image()
			return
		"day":
			state.phase = "day"
			state.day_actions_left = maxi(1, state.day_actions_left)
		"event_day":
			_open_auto_event("ev_loop2_day1_room", "day")
		"event_night":
			_open_auto_event("ev_white_corridor", "night_map")
		"night_map":
			director._open_night_map()
		"rest":
			state.phase = "rest"
			state.pending_return_phase = "night_map"
		"battle":
			var templates = _ensure_array(director.data.encounter_templates)
			if not templates.is_empty():
				var template = _ensure_dict(templates[0])
				director.debug_start_encounter_template(str(template.get("id", "")))
		"shop":
			director._enter_shop(true)
		"card_reward":
			director._open_card_reward("night_map", false, 3, "commonPlus")
		"relic_reward":
			director._open_relic_reward("night_map", false, 3, "elite", ["common", "uncommon", "rare"])
		"memory_choice":
			state.day = 2
			state.phase = "memory_choice"
			state.pending_return_phase = "night_map"
		"final_choice":
			state.day = 7
			state.phase = "final_choice"
			state.pending_return_phase = "night_map"
		"ended":
			state.phase = "ended"
			state.ending_id = "ed_hospital"
			state.ending_title = "白い天井"
			state.ending_text = "目を開ける。白い天井は、まだそこにある。"
		_:
			return
	director.save_run()
	_refresh_ui()
	_reset_game_scroll_to_top()

func _open_auto_event(event_id: String, return_phase: String) -> void:
	var event = director.data.get_event(event_id)
	if event.is_empty():
		return
	director._open_event(event, return_phase, false)

func _delete_slot(slot_id: int) -> void:
	if session_active and selected_slot == slot_id:
		return
	pending_delete_slot = slot_id
	if tutorial_prompt_panel != null:
		tutorial_prompt_panel.visible = false
	if run_mode_prompt_panel != null:
		run_mode_prompt_panel.visible = false
	if delete_confirm_panel == null:
		save_manager.delete_save(slot_id)
		_refresh_title_overlay()
		return
	delete_confirm_label.text = "保存を削除します。\nこの操作は戻せません。"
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
	var speed = _animation_speed()
	if not _motion_effects_enabled():
		for node in reveal_nodes:
			node.modulate.a = 1.0
		return
	var duration = 0.22 / speed
	var tween = create_tween()
	tween.set_parallel(true)
	for node in reveal_nodes:
		node.modulate.a = 0.0
		node.position.y += 12.0
		tween.tween_property(node, "modulate:a", 1.0, duration)
		tween.tween_property(node, "position:y", node.position.y - 12.0, duration)

func _refresh_ui() -> void:
	if not session_active or director == null or state == null:
		game_root.visible = false
		_refresh_background_image()
		_sync_bgm_context()
		call_deferred("_apply_accessibility_settings")
		return
	_sync_event_choice_confirmation_state()
	game_root.visible = true
	# Returning to the title is always available; Continue restores this exact autosave.
	title_button.visible = true
	_update_deck_button_state()
	if debug_toggle_button != null:
		debug_toggle_button.visible = state.phase != "battle"
		debug_toggle_button.text = "DEBUG: %s" % ("ON" if debug_mode_enabled else "OFF")
		_style_button(debug_toggle_button, "danger" if debug_mode_enabled else "locked")
	if debug_defeat_enemy_button != null:
		debug_defeat_enemy_button.visible = state.phase == "battle"
	if not slot_badge.is_empty():
		slot_badge["panel"].visible = false
	phase_badge["label"].text = _phase_title(state.phase)
	loop_badge["label"].text = "Loop %d / Day %d / %s" % [_display_loop_number(), state.day, _run_mode_label(state.run_mode)]
	var battle_header = state.phase == "battle"
	if app_title_label != null:
		app_title_label.visible = not battle_header
	if app_subtitle_label != null:
		app_subtitle_label.visible = not battle_header and not _is_compact_view()
	if header_blurb != null:
		header_blurb.visible = not battle_header
	if not distortion_badge.is_empty():
		var distortion_tooltip = _distortion_icon_tooltip()
		distortion_badge["icon"].texture = _distortion_icon_texture()
		distortion_badge["icon"].tooltip_text = distortion_tooltip
		distortion_badge["panel"].tooltip_text = distortion_tooltip
	header_blurb.text = state.last_message
	_set_header_resource_value("hp", "%d/%d" % [state.hp, state.max_hp])
	_set_header_resource_value("mp", str(state.mp))
	_set_header_resource_value("energy", "%d/%d" % [_current_energy_for_ui(), _max_energy_for_ui()])
	_set_header_resource_value("backflow", "%d/100  累計%d回" % [state.st, state.backflow_total_count])
	var energy_metric = _ensure_dict(header_resource_values.get("energy", {}))
	var energy_panel = energy_metric.get("panel")
	if energy_panel != null:
		energy_panel.visible = not battle_header
	var block_metric = _ensure_dict(header_resource_values.get("block", {}))
	var block_panel = block_metric.get("panel")
	if block_panel != null:
		block_panel.visible = state.phase == "battle" and not _is_portrait_mock_view()
	if state.phase == "battle":
		_set_header_resource_value("block", "B%d" % int(state.battle.get("player_block", 0)))
	_refresh_header_relics()
	_refresh_enemy_defeat_effect()

	_update_metric(hp_metric, state.hp, state.max_hp, "%d / %d" % [state.hp, state.max_hp])
	var backflow_value_text = "%d / 100  累計 %d回" % [state.st, state.backflow_total_count]
	if state.pending_backflow_count > 0:
		backflow_value_text += "  予約 ×%d" % state.pending_backflow_count
	_update_metric(st_metric, state.st, 100, backflow_value_text)
	if not st_metric.is_empty():
		st_metric["row"].tooltip_text = _st_tooltip_text()
		st_metric["value"].tooltip_text = _st_tooltip_text()
		if st_metric["bar"] != null:
			st_metric["bar"].tooltip_text = _st_tooltip_text()
	mp_value.text = str(state.mp)
	touch_value.text = str(state.touch_count)
	energy_value.text = str(state.energy)

	_refresh_route_preview()
	_refresh_collection_panel()
	_refresh_scene_panel()
	_refresh_battle_panel()
	_refresh_event_choice_previews()
	_refresh_backflow_effect()
	_refresh_book_completion_effect()
	log_text.text = _visible_log_text()
	footer_label.text = "Autosave: user://saves/slot_1.json"
	_refresh_background_image()
	_apply_screen_layout()
	_render_actions()
	call_deferred("_apply_accessibility_settings")
	_refresh_input_prompt()
	call_deferred("_ensure_phase_focus")
	_sync_bgm_context()
	_refresh_enemy_attack_effect()
	_refresh_block_absorb_effect()
	_refresh_hp_damage_effect()
	_sync_card_delete_overlay()
	_refresh_tutorial_overlay()
	_try_schedule_seen_event_advance()

func _sync_bgm_context() -> void:
	if bgm_player == null:
		return
	if title_overlay != null and title_overlay.visible:
		bgm_player.request_phase("__title__")
		return
	if state == null:
		bgm_player.request_context("")
		return
	var battle_kind = str(state.battle.get("kind", "")) if state.phase == "battle" else ""
	bgm_player.request_phase(str(state.phase), battle_kind)

func _repeat_run_assist_active() -> bool:
	return state != null and state.loop_index >= 3 and bool(settings.get("repeat_run_assist", true))

func _current_event_is_seen_repeat() -> bool:
	return state != null and state.phase == "event" and bool(state.current_event.get("_seen_before", false))

func _try_schedule_seen_event_advance() -> void:
	if not _repeat_run_assist_active() or not _current_event_is_seen_repeat():
		return
	var choices = _ensure_array(state.current_event.get("choices", []))
	if choices.size() != 1:
		return
	var event_id = str(state.current_event.get("id", ""))
	call_deferred("_auto_advance_seen_event", event_id)

func _auto_advance_seen_event(event_id: String) -> void:
	if director == null or state == null or not _repeat_run_assist_active():
		return
	if state.phase != "event" or str(state.current_event.get("id", "")) != event_id or not _current_event_is_seen_repeat():
		return
	if _ensure_array(state.current_event.get("choices", [])).size() != 1:
		return
	var before = _audio_snapshot()
	_reset_event_choice_confirmation()
	_execute_phase_command({"cmd": "event_choice", "arg": 0})
	director.save_run()
	_refresh_ui()
	_play_audio_after_action(before, "event_choice")

func _refresh_tutorial_overlay() -> void:
	if tutorial_overlay == null or state == null or director == null or not _is_tutorial_loop() or state.day != 1:
		_hide_tutorial_overlay()
		return
	var hint = _current_tutorial_hint()
	if hint.is_empty():
		_hide_tutorial_overlay()
		return
	var hint_id = str(hint.get("id", ""))
	if bool(state.tutorial_hints_seen.get(hint_id, false)):
		_hide_tutorial_overlay()
		return
	tutorial_active_hint_id = hint_id
	tutorial_guide_kicker.text = str(hint.get("kicker", "TUTORIAL"))
	tutorial_guide_label.text = str(hint.get("text", ""))
	tutorial_guide_button.text = str(hint.get("button", "OK"))
	tutorial_focus_targets = _tutorial_targets_for_hint(hint_id)
	tutorial_overlay.visible = true
	call_deferred("_position_tutorial_focus_ring")

func _current_tutorial_hint() -> Dictionary:
	match state.phase:
		"day":
			return {
				"id": "day_intro",
				"kicker": "TUTORIAL  1/4 ・ 昼パート",
				"text": "上の表示が現在の状態です。\nHPは体力、MPは昼の選択や報酬に使う資源、ENはカードを使う力。逆流値は100で『逆流』が起き、夢の展開が乱れます。右の歪みアイコンは、現実感の危うさを段階で示します。\n\n昼は絵の中の場所をタップするとイベントが発生。1日に2回行動できます。"
			}
		"night_map":
			return {
				"id": "night_map",
				"kicker": "TUTORIAL  2/4 ・ 夜パート",
				"text": "夜は夢の迷宮を進みます。淡い金色で浮かぶ場所をタップすると、その場所の出来事が始まります。\n\n今夜の最初の2地点は一本道の戦闘です。まずは『戦闘・基本』をタップしてください。"
			}
		"battle":
			var step = int(state.battle.get("tutorial_step", 0))
			if step == 1:
				return {
					"id": "battle_basic",
					"kicker": "TUTORIAL  3/4 ・ 戦闘の基本",
					"text": "カードは左上のコストぶんENを使います。攻撃カードは敵へ、防御カードは自分側へ使いましょう。ENがなくなったらターン終了です。\n\nガードなどで得るブロックは、そのターンに受けるダメージを先に肩代わりします。敵の予告を見て、攻撃と防御を選んでください。"
				}
			if step == 2:
				return {
					"id": "battle_formation",
					"kicker": "TUTORIAL  4/4 ・ 前列と後列",
					"text": "敵には前列と後列があります。前列が後列を守っている間、通常の単体攻撃では奥を狙えません。\n\n『列』攻撃は、選んだ敵と同じ列をまとめて攻撃します。手札の『列を切る』を使い、対象表示と当たる範囲を確かめてみましょう。",
					"button": "OK"
				}
	return {}

func _tutorial_targets_for_hint(hint_id: String) -> Array:
	match hint_id:
		"day_intro":
			return [header_resource_flow, distortion_badge.get("panel")]
		"night_map":
			if _is_portrait_mock_view():
				var night_targets = []
				for button in mobile_night_buttons:
					if button.visible and not button.disabled:
						night_targets.append(button)
				return night_targets
			return [route_panel_node]
		"battle_basic":
			if _is_portrait_mock_view():
				var basic_targets = [mobile_battle_energy_label]
				for button in mobile_battle_card_buttons:
					if button.visible:
						basic_targets.append(button)
				return basic_targets
			return [battle_hand_dock]
		"battle_formation":
			if _is_portrait_mock_view():
				var formation_targets = []
				for button in mobile_battle_enemy_buttons:
					if button.visible:
						formation_targets.append(button)
				return formation_targets
			return [battle_stage_enemy_row]
	return []

func _position_tutorial_focus_ring() -> void:
	if tutorial_overlay == null or not tutorial_overlay.visible or tutorial_focus_ring == null:
		return
	var focus_rect = Rect2()
	var found = false
	for target_variant in tutorial_focus_targets:
		var target = target_variant as Control
		if target == null or not target.is_visible_in_tree() or target.size.x <= 0.0 or target.size.y <= 0.0:
			continue
		var target_rect = target.get_global_rect()
		focus_rect = target_rect if not found else focus_rect.merge(target_rect)
		found = true
	if not found:
		tutorial_focus_ring.visible = false
		return
	var padding = Vector2(10, 10)
	tutorial_focus_ring.visible = true
	tutorial_focus_ring.position = focus_rect.position - tutorial_overlay.global_position - padding
	tutorial_focus_ring.size = focus_rect.size + padding * 2.0

func _on_tutorial_guide_confirmed() -> void:
	if state == null or tutorial_active_hint_id == "":
		return
	state.tutorial_hints_seen[tutorial_active_hint_id] = true
	tutorial_active_hint_id = ""
	tutorial_overlay.visible = false
	director.save_run()
	_refresh_ui()

func _hide_tutorial_overlay() -> void:
	if tutorial_overlay != null:
		tutorial_overlay.visible = false
	tutorial_active_hint_id = ""
	tutorial_focus_targets = []

func _set_header_resource_value(metric_id: String, text_value: String) -> void:
	var metric = _ensure_dict(header_resource_values.get(metric_id, {}))
	var value = metric.get("value")
	if value != null:
		value.text = text_value

func _sync_card_delete_overlay() -> void:
	if state != null and state.phase == "card_delete":
		if not deck_delete_mode or deck_overlay == null or not deck_overlay.visible:
			_show_card_delete_overlay()
	elif state != null and state.phase == "card_upgrade":
		if not deck_upgrade_mode or deck_overlay == null or not deck_overlay.visible:
			_show_card_upgrade_overlay()
	elif deck_delete_mode or deck_upgrade_mode:
		_hide_deck_overlay()

func _refresh_header_relics() -> void:
	if header_relic_section == null or header_relic_flow == null or state == null or director == null:
		return
	var relic_ids = []
	for relic_id_variant in state.relics:
		relic_ids.append(str(relic_id_variant))
	header_relic_section.visible = true
	var signature = "|".join(relic_ids) if not relic_ids.is_empty() else "__empty__"
	if signature == header_relic_signature:
		return
	header_relic_signature = signature
	for child in header_relic_flow.get_children():
		header_relic_flow.remove_child(child)
		child.queue_free()
	header_relic_buttons.clear()
	if relic_ids.is_empty():
		header_selected_relic_id = ""
		if header_relic_detail_label != null:
			header_relic_detail_label.visible = false
		var empty_label = Label.new()
		empty_label.text = "なし"
		empty_label.custom_minimum_size = Vector2(54, 46)
		empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty_label.add_theme_font_size_override("font_size", 14)
		empty_label.add_theme_color_override("font_color", TEXT_MUTE)
		header_relic_flow.add_child(empty_label)
		return
	if not relic_ids.has(header_selected_relic_id):
		header_selected_relic_id = ""
		if header_relic_detail_label != null:
			header_relic_detail_label.visible = false
	for relic_id in relic_ids:
		var relic = director.data.get_relic(relic_id)
		var rarity = str(relic.get("rarity", "common"))
		var button = Button.new()
		button.custom_minimum_size = Vector2(58, 58)
		button.size = Vector2(58, 58)
		button.focus_mode = Control.FOCUS_NONE
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 52)
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.set_meta("relic_id", relic_id)
		button.set_meta("rarity", rarity)
		var texture = _load_image_texture(_relic_image_path(relic))
		if texture != null:
			button.icon = texture
		else:
			button.text = "◆"
		button.pressed.connect(_on_header_relic_pressed.bind(relic_id))
		header_relic_flow.add_child(button)
		header_relic_buttons.append(button)
	_refresh_header_relic_button_styles()

func _on_header_relic_pressed(relic_id: String) -> void:
	_show_relic_detail_popup(relic_id)

func _refresh_header_relic_button_styles() -> void:
	for button in header_relic_buttons:
		var relic_id = str(button.get_meta("relic_id", ""))
		var rarity = str(button.get_meta("rarity", "common"))
		_style_button(button, "event" if relic_id == header_selected_relic_id else _tone_for_rarity(rarity))

func _refresh_backflow_effect() -> void:
	if state == null:
		return
	if observed_backflow_serial < 0:
		observed_backflow_serial = state.backflow_trigger_serial
		return
	if observed_backflow_serial == state.backflow_trigger_serial:
		return
	observed_backflow_serial = state.backflow_trigger_serial
	if state.phase != "battle":
		return
	_play_se("se_backflow_trigger", -1.0)
	backflow_alert_generation += 1
	var generation = backflow_alert_generation
	if backflow_alert_panel != null:
		backflow_alert_label.text = "逆流発生\n%s" % state.last_backflow_result
		backflow_alert_panel.modulate = Color.WHITE
		backflow_alert_panel.visible = true
	var speed = _animation_speed()
	for panel in [battle_panel_node, mobile_battle_panel]:
		if panel != null and panel.visible:
			if _flash_effects_enabled():
				panel.modulate = Color("d98cc6")
				var flash_tween = create_tween()
				flash_tween.tween_property(panel, "modulate", Color.WHITE, 0.45 / speed)
			else:
				panel.modulate = Color.WHITE
	if not _motion_effects_enabled():
		get_tree().create_timer(2.0).timeout.connect(_hide_backflow_alert.bind(generation))
		return
	var alert_tween = create_tween()
	alert_tween.tween_interval(1.5 / speed)
	alert_tween.tween_property(backflow_alert_panel, "modulate:a", 0.0, 0.35 / speed)
	alert_tween.tween_callback(_hide_backflow_alert.bind(generation))

func _refresh_block_absorb_effect() -> void:
	if state == null or state.phase != "battle":
		observed_block_absorb_serial = -1
		return
	var serial = int(state.battle.get("block_absorb_serial", 0))
	if observed_block_absorb_serial < 0 or serial <= 0 or serial < observed_block_absorb_serial:
		observed_block_absorb_serial = serial
		return
	if serial == observed_block_absorb_serial:
		return
	observed_block_absorb_serial = serial
	var flash_target: CanvasItem = null
	var block_broken = false
	if str(state.battle.get("last_block_absorb_side", "")) == "enemy":
		var enemy_index = int(state.battle.get("last_block_absorb_enemy_index", -1))
		var enemies = _battle_enemies()
		if enemy_index >= 0 and enemy_index < enemies.size():
			block_broken = int(_ensure_dict(enemies[enemy_index]).get("block", 0)) <= 0
			var slot_index = int(_ensure_dict(enemies[enemy_index]).get("slot_index", enemy_index))
			if slot_index >= 0 and slot_index < mobile_battle_enemy_visuals.size():
				var block_panel = _ensure_dict(mobile_battle_enemy_visuals[slot_index]).get("block_panel")
				if block_panel != null and block_panel.visible:
					flash_target = block_panel
			if flash_target == null and not _pending_hp_damage_flash_matches("enemy", enemy_index):
				flash_target = _enemy_flash_target(enemy_index)
	else:
		block_broken = int(state.battle.get("player_block", 0)) <= 0
		if mobile_battle_player_block_panel != null and mobile_battle_player_block_panel.visible:
			flash_target = mobile_battle_player_block_panel
		elif not _pending_hp_damage_flash_matches("player", -1):
			flash_target = _player_flash_target()
	_flash_combat_item(flash_target, COMBAT_BLOCK_FLASH)
	if block_broken:
		_play_se("se_block_break", -2.0, 0.025)

func _refresh_enemy_attack_effect() -> void:
	if state == null or state.phase != "battle":
		observed_enemy_attack_effect_serial = -1
		return
	var serial = int(state.battle.get("enemy_attack_effect_serial", 0))
	var pending_now = _ensure_array(state.battle.get("pending_enemy_attack_effects", []))
	if observed_enemy_attack_effect_serial < 0:
		observed_enemy_attack_effect_serial = serial
		if pending_now.is_empty():
			return
	elif serial < observed_enemy_attack_effect_serial:
		observed_enemy_attack_effect_serial = serial
		return
	if serial == observed_enemy_attack_effect_serial:
		if pending_now.is_empty():
			return
	else:
		observed_enemy_attack_effect_serial = serial
	var effect_queue = _ensure_array(state.battle.get("pending_enemy_attack_effects", [])).duplicate(true)
	state.battle["pending_enemy_attack_effects"] = []
	if effect_queue.is_empty():
		return
	# The queued sequence owns these impact flashes, so the legacy aggregate flash
	# must not fire early and hide which enemy launched the attack.
	observed_block_absorb_serial = int(state.battle.get("block_absorb_serial", 0))
	observed_hp_damage_serial = int(state.battle.get("hp_damage_serial", 0))
	_play_enemy_attack_sequence(effect_queue)

func _play_enemy_attack_sequence(effect_queue: Array) -> void:
	await get_tree().process_frame
	for effect_variant in effect_queue:
		await _play_enemy_attack_event(_ensure_dict(effect_variant))

func _play_enemy_attack_event(effect_data: Dictionary) -> void:
	var source = _enemy_attack_source_target(int(effect_data.get("source_slot_index", -1)))
	var target = _player_attack_impact_target()
	if target == null:
		return
	var hp_damage = int(effect_data.get("hp_damage", 0))
	var speed = _animation_speed()
	if not _motion_effects_enabled():
		_play_se("se_enemy_attack", -2.0, 0.025)
		if hp_damage > 0:
			_play_se("se_hp_damage_player", -1.0, 0.025)
		elif bool(effect_data.get("block_broken", false)):
			_play_se("se_block_break", -2.0, 0.025)
		return
	if source != null:
		_flash_combat_item(source, Color("ff9a63"))
	_play_se("se_enemy_attack", -2.0, 0.025)
	if source != null:
		await _play_enemy_attack_lunge(source, target, speed)
	else:
		await get_tree().create_timer(ENEMY_ATTACK_ANTICIPATION_SECONDS / speed).timeout

	var impact_color = COMBAT_ATTACK_FLASH if hp_damage > 0 else COMBAT_BLOCK_FLASH
	_flash_combat_item(target, impact_color)
	if hp_damage > 0:
		_play_se("se_hp_damage_player", -1.0, 0.025)
	elif bool(effect_data.get("block_broken", false)):
		_play_se("se_block_break", -2.0, 0.025)
	if source != null:
		await _recover_enemy_attack_lunge(source, speed)
	else:
		await get_tree().create_timer(ENEMY_ATTACK_RECOVERY_SECONDS / speed).timeout

func _play_enemy_attack_lunge(source: Control, target: Control, speed: float) -> void:
	var origin = source.position
	source.set_meta("enemy_attack_lunge_origin", origin)
	var source_center = source.global_position + source.size * 0.5
	var target_center = target.global_position + target.size * 0.5
	var attack_direction = source_center.direction_to(target_center)
	if attack_direction.is_zero_approx():
		attack_direction = Vector2.DOWN
	var windup_position = origin - attack_direction * ENEMY_ATTACK_WINDUP_DISTANCE
	var lunge_position = origin + attack_direction * ENEMY_ATTACK_LUNGE_DISTANCE
	var windup_seconds = ENEMY_ATTACK_ANTICIPATION_SECONDS * 0.34
	var lunge_seconds = ENEMY_ATTACK_ANTICIPATION_SECONDS - windup_seconds
	var lunge_tween = create_tween()
	lunge_tween.tween_property(source, "position", windup_position, windup_seconds / speed) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	lunge_tween.tween_property(source, "position", lunge_position, lunge_seconds / speed) \
		.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	await lunge_tween.finished

func _recover_enemy_attack_lunge(source: Control, speed: float) -> void:
	var origin = source.get_meta("enemy_attack_lunge_origin", source.position) as Vector2
	var recovery_tween = create_tween()
	recovery_tween.tween_property(source, "position", origin, ENEMY_ATTACK_RECOVERY_SECONDS / speed) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await recovery_tween.finished
	source.remove_meta("enemy_attack_lunge_origin")

func _enemy_attack_source_target(slot_index: int) -> Control:
	if slot_index >= 0 and slot_index < mobile_battle_enemy_buttons.size():
		var mobile_source = mobile_battle_enemy_buttons[slot_index]
		if mobile_source.visible:
			return mobile_source
	for desktop_button in battle_enemy_slots:
		if int(desktop_button.get_meta("slot_index", -1)) == slot_index and desktop_button.visible:
			return desktop_button
	return null

func _player_attack_impact_target() -> Control:
	if mobile_battle_player_drop_zone != null and mobile_battle_player_drop_zone.visible:
		return mobile_battle_player_drop_zone
	if player_panel_node != null and player_panel_node.visible:
		return player_panel_node
	return _player_flash_target() as Control

func _refresh_hp_damage_effect() -> void:
	if state == null or state.phase != "battle":
		observed_hp_damage_serial = -1
		return
	var serial = int(state.battle.get("hp_damage_serial", 0))
	if observed_hp_damage_serial < 0 or serial <= 0 or serial < observed_hp_damage_serial:
		observed_hp_damage_serial = serial
		return
	if serial == observed_hp_damage_serial:
		return
	observed_hp_damage_serial = serial
	var damaged_side = str(state.battle.get("last_hp_damage_side", ""))
	if damaged_side == "enemy":
		_play_se("se_hp_damage_enemy", -1.0, 0.035)
		var enemy_index = int(state.battle.get("last_hp_damage_enemy_index", -1))
		_flash_combat_item(_enemy_flash_target(enemy_index), COMBAT_ATTACK_FLASH)
	elif damaged_side == "player":
		_play_se("se_hp_damage_player", -1.0, 0.025)
		_flash_combat_item(_player_flash_target(), COMBAT_ATTACK_FLASH)

func _refresh_enemy_defeat_effect() -> void:
	if state == null:
		return
	var serial = int(state.enemy_defeat_effect_serial)
	if observed_enemy_defeat_effect_serial < 0 or serial < observed_enemy_defeat_effect_serial:
		observed_enemy_defeat_effect_serial = serial
		return
	if serial == observed_enemy_defeat_effect_serial:
		return
	observed_enemy_defeat_effect_serial = serial
	var effect_queue = _ensure_array(state.pending_enemy_defeat_effects).duplicate(true)
	state.pending_enemy_defeat_effects.clear()
	if effect_queue.is_empty():
		effect_queue.append(state.last_enemy_defeat_effect)
	for effect_variant in effect_queue:
		_play_enemy_defeat_effect(_ensure_dict(effect_variant))

func _play_enemy_defeat_effect(effect_data: Dictionary) -> void:
	if effect_data.is_empty():
		return
	_play_se("se_enemy_defeat", -1.0, 0.035)
	if not _motion_effects_enabled():
		return
	var effect_kind = str(effect_data.get("effect_kind", "common"))
	var effect_color = Color("a7efff")
	if effect_kind == "elite":
		effect_color = Color("b98cff")
	elif effect_kind == "boss":
		effect_color = Color("ffd66b")
	var slot_index = int(effect_data.get("slot_index", 1))
	var source_control: Control = null
	if (_is_portrait_mock_view() or _use_landscape_pixel_battle()) and slot_index >= 0 and slot_index < mobile_battle_enemy_buttons.size():
		source_control = mobile_battle_enemy_buttons[slot_index]
	else:
		for desktop_button in battle_enemy_slots:
			if int(desktop_button.get_meta("slot_index", -1)) == slot_index:
				source_control = desktop_button
				break
	var effect_rect = Rect2((get_viewport_rect().size - Vector2(220, 230)) * 0.5, Vector2(220, 230))
	if source_control != null:
		effect_rect = Rect2(source_control.get_screen_position(), source_control.size)
	var effect_root = Control.new()
	effect_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	effect_root.z_index = 1200
	effect_root.size = effect_rect.size
	effect_root.pivot_offset = effect_rect.size * 0.5
	add_child(effect_root)
	effect_root.global_position = effect_rect.position

	var card_panel = Panel.new()
	card_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card_style = StyleBoxFlat.new()
	card_style.bg_color = Color("101b29", 0.94)
	card_style.border_color = effect_color
	card_style.set_border_width_all(2)
	card_style.set_corner_radius_all(14)
	card_panel.add_theme_stylebox_override("panel", card_style)
	effect_root.add_child(card_panel)

	var enemy_image = TextureRect.new()
	enemy_image.position = Vector2(10, 8)
	enemy_image.size = effect_rect.size - Vector2(20, 16)
	enemy_image.texture = _load_image_texture(_enemy_image_path(_ensure_dict(effect_data.get("enemy", {}))))
	enemy_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	enemy_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	enemy_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	effect_root.add_child(enemy_image)

	var white_flash = Panel.new()
	white_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	white_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var flash_style = StyleBoxFlat.new()
	flash_style.bg_color = Color(1, 1, 1, 0.72)
	flash_style.border_color = Color.WHITE
	flash_style.set_border_width_all(3)
	flash_style.set_corner_radius_all(14)
	white_flash.add_theme_stylebox_override("panel", flash_style)
	effect_root.add_child(white_flash)

	_spawn_enemy_defeat_fragments(effect_rect, effect_color)
	var speed = maxf(0.01, _animation_speed())
	var flash_tween = create_tween()
	flash_tween.tween_property(white_flash, "modulate:a", 0.0, 0.12 / speed)
	var dissolve_tween = create_tween()
	dissolve_tween.set_parallel(true)
	dissolve_tween.tween_property(enemy_image, "modulate", effect_color, 0.22 / speed)
	dissolve_tween.tween_property(effect_root, "scale", Vector2(0.88, 0.88), 0.52 / speed)
	dissolve_tween.tween_property(effect_root, "position:y", effect_root.position.y - 18.0, 0.52 / speed)
	dissolve_tween.tween_property(effect_root, "modulate:a", 0.0, 0.52 / speed).set_delay(0.10 / speed)
	dissolve_tween.chain().tween_callback(effect_root.queue_free)
	if effect_kind == "boss":
		_play_boss_defeat_shake()

func _spawn_enemy_defeat_fragments(effect_rect: Rect2, color: Color) -> void:
	var offsets = [
		Vector2(-54, -38), Vector2(-28, -58), Vector2(6, -64), Vector2(42, -48),
		Vector2(-62, -8), Vector2(-22, -28), Vector2(24, -34), Vector2(58, -14)
	]
	var center = effect_rect.position + effect_rect.size * 0.5
	for offset in offsets:
		var fragment = ColorRect.new()
		fragment.color = color
		fragment.size = Vector2(5, 5)
		fragment.position = center - fragment.size * 0.5
		fragment.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fragment.z_index = 1201
		add_child(fragment)
		var fragment_tween = create_tween()
		fragment_tween.set_parallel(true)
		fragment_tween.tween_property(fragment, "position", fragment.position + offset, 0.46 / maxf(0.01, _animation_speed()))
		fragment_tween.tween_property(fragment, "modulate:a", 0.0, 0.38 / maxf(0.01, _animation_speed())).set_delay(0.08 / maxf(0.01, _animation_speed()))
		fragment_tween.chain().tween_callback(fragment.queue_free)

func _play_boss_defeat_shake() -> void:
	if game_root == null or not _motion_effects_enabled():
		return
	var origin = game_root.position
	var duration = 0.035 / _animation_speed()
	var shake_tween = create_tween()
	shake_tween.tween_property(game_root, "position", origin + Vector2(6, -3), duration)
	shake_tween.tween_property(game_root, "position", origin + Vector2(-6, 3), duration)
	shake_tween.tween_property(game_root, "position", origin + Vector2(4, 2), duration)
	shake_tween.tween_property(game_root, "position", origin + Vector2(-3, -2), duration)
	shake_tween.tween_property(game_root, "position", origin, duration)

func _pending_hp_damage_flash_matches(side: String, enemy_index: int) -> bool:
	if state == null or int(state.battle.get("hp_damage_serial", 0)) <= observed_hp_damage_serial:
		return false
	if str(state.battle.get("last_hp_damage_side", "")) != side:
		return false
	return side != "enemy" or int(state.battle.get("last_hp_damage_enemy_index", -1)) == enemy_index

func _enemy_flash_target(enemy_index: int) -> CanvasItem:
	var enemies = _battle_enemies()
	if enemy_index < 0 or enemy_index >= enemies.size():
		return null
	var slot_index = int(_ensure_dict(enemies[enemy_index]).get("slot_index", enemy_index))
	if slot_index >= 0 and slot_index < mobile_battle_enemy_buttons.size():
		var mobile_button = mobile_battle_enemy_buttons[slot_index]
		if mobile_button.visible:
			return mobile_button
	for desktop_button in battle_enemy_slots:
		if int(desktop_button.get_meta("slot_index", -1)) == slot_index and desktop_button.visible:
			return desktop_button
	return battle_stage_box if battle_stage_box != null and battle_stage_box.visible else null

func _player_flash_target() -> CanvasItem:
	if mobile_battle_player_hp_bar != null and mobile_battle_player_hp_bar.visible:
		return mobile_battle_player_hp_bar
	var hp_metric_ui = _ensure_dict(header_resource_values.get("hp", {}))
	var hp_panel = hp_metric_ui.get("panel")
	if hp_panel != null and hp_panel.visible:
		return hp_panel
	return player_panel_node if player_panel_node != null and player_panel_node.visible else null

func _player_block_flash_target() -> CanvasItem:
	if mobile_battle_player_drop_zone != null and mobile_battle_player_drop_zone.visible:
		return mobile_battle_player_drop_zone
	if player_panel_node != null and player_panel_node.visible:
		return player_panel_node
	var block_metric_ui = _ensure_dict(header_resource_values.get("block", {}))
	var block_panel = block_metric_ui.get("panel")
	if block_panel != null and block_panel.visible:
		return block_panel
	return _player_flash_target()

func _flash_combat_item(target: CanvasItem, flash_color: Color) -> void:
	if target == null or not target.visible:
		return
	var speed = _animation_speed()
	if not _flash_effects_enabled():
		target.modulate = Color.WHITE
		return
	var target_control = target as Control
	if target_control == null:
		target.modulate = flash_color
		var fallback_tween = create_tween()
		fallback_tween.tween_property(target, "modulate", Color.WHITE, 0.38 / speed)
		return
	var glow = Panel.new()
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.z_index = 500
	target_control.add_child(glow)
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var glow_style = StyleBoxFlat.new()
	glow_style.bg_color = Color(flash_color.r, flash_color.g, flash_color.b, 0.52)
	glow_style.border_color = Color(flash_color.r, flash_color.g, flash_color.b, 0.96)
	glow_style.set_border_width_all(4)
	glow_style.set_corner_radius_all(10)
	glow.add_theme_stylebox_override("panel", glow_style)
	var flash_tween = create_tween()
	flash_tween.tween_interval(0.08 / speed)
	flash_tween.tween_property(glow, "modulate:a", 0.0, 0.52 / speed)
	flash_tween.tween_callback(glow.queue_free)

func _hide_backflow_alert(generation: int) -> void:
	if generation != backflow_alert_generation or backflow_alert_panel == null:
		return
	backflow_alert_panel.visible = false
	backflow_alert_panel.modulate = Color.WHITE

func _refresh_book_completion_effect() -> void:
	if state == null:
		return
	var current_books = _ensure_array(state.completed_books).duplicate()
	if not observed_completed_books_initialized:
		observed_completed_books = current_books
		observed_completed_books_initialized = true
		return
	var newly_completed = []
	for book_id_variant in current_books:
		var book_id = str(book_id_variant)
		if not observed_completed_books.has(book_id):
			newly_completed.append(book_id)
	observed_completed_books = current_books
	if newly_completed.is_empty():
		return
	var book_id = str(newly_completed.back())
	var book = director.data.get_book(book_id)
	var relic_id = str(book.get("completion_relic_id", ""))
	var relic = director.data.get_relic(relic_id)
	book_completion_alert_generation += 1
	var generation = book_completion_alert_generation
	book_completion_alert_label.text = "読了：『%s』\n専用レリック『%s』を獲得\n%s" % [
		str(book.get("title", book_id)),
		str(relic.get("name", relic_id)),
		str(relic.get("desc", "小さな加護を得た。"))
	]
	book_completion_alert_panel.modulate = Color.WHITE
	book_completion_alert_panel.visible = true
	var speed = _animation_speed()
	if speed <= 0.0:
		get_tree().create_timer(3.0).timeout.connect(_hide_book_completion_alert.bind(generation))
		return
	var tween = create_tween()
	tween.tween_interval(2.6 / speed)
	tween.tween_property(book_completion_alert_panel, "modulate:a", 0.0, 0.4 / speed)
	tween.tween_callback(_hide_book_completion_alert.bind(generation))

func _hide_book_completion_alert(generation: int) -> void:
	if generation != book_completion_alert_generation or book_completion_alert_panel == null:
		return
	book_completion_alert_panel.visible = false
	book_completion_alert_panel.modulate = Color.WHITE

func _update_metric(metric: Dictionary, value: int, max_value: int, text_value: String) -> void:
	metric["value"].text = text_value
	if metric["bar"] != null:
		metric["bar"].max_value = max_value
		metric["bar"].value = value

func _visible_log_text() -> String:
	if director == null:
		return ""
	var full_text = director.log_text()
	if state == null or state.phase != "battle":
		return full_text
	var lines = full_text.split("\n", false)
	var start = maxi(0, lines.size() - 8)
	var visible = []
	for i in range(start, lines.size()):
		visible.append(lines[i])
	return "\n".join(visible)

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
	if index == _night_current_location_index():
		fill = Color("102c36", 0.96)
		edge = NIGHT_NODE_CURRENT_COLOR
	elif _available_route_indices().has(index):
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
		"treasure":
			return "CHEST"
		"elite", "elite_option":
			return "E"
		"boss":
			return "BOSS"
		"final":
			return "FINAL"
		_:
			return "?"

func _route_node_icon(node: Dictionary) -> String:
	var token = str(node.get("token", ""))
	match token:
		"C":
			return "剣"
		"R", "REST":
			return "休"
		"E?":
			return "強"
		"BOSS":
			return "王"
		"FINAL":
			return "扉"
		"CHEST":
			return "宝"
	match str(node.get("kind", "event")):
		"combat":
			return "剣"
		"rest":
			return "休"
		"treasure":
			return "宝"
		"elite", "elite_option":
			return "強"
		"boss":
			return "王"
		"final":
			return "扉"
	return "？"

func _route_kind_edge(kind: String) -> Color:
	match kind:
		"combat":
			return RED
		"rest":
			return TEAL
		"treasure":
			return GOLD
		"elite", "elite_option":
			return GOLD
		"boss", "final":
			return RED.lightened(0.1)
		_:
			return BLUE

func _route_node_image_path(node: Dictionary) -> String:
	match str(node.get("kind", "event")):
		"combat":
			return "res://assets/icons/map/map_combat.png"
		"rest":
			return "res://assets/icons/map/map_rest.png"
		"treasure":
			return "res://assets/icons/map/map_treasure.png"
		"elite", "elite_option":
			return "res://assets/icons/map/map_elite.png"
		"boss":
			return "res://assets/icons/map/map_boss.png"
		"final":
			return "res://assets/icons/map/map_final.png"
	return "res://assets/icons/map/map_event.png"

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

func _night_current_location_index() -> int:
	if state == null:
		return -1
	var current_index = -1
	var current_depth = -1
	for i in range(state.night_nodes.size()):
		var node = _ensure_dict(state.night_nodes[i])
		if not bool(node.get("visited", false)) and not bool(node.get("cleared", false)):
			continue
		var depth = int(node.get("depth", i))
		if depth > current_depth:
			current_depth = depth
			current_index = i
	return current_index

func _make_route_node_button(parent: Node, index: int, node: Dictionary, visual: Dictionary, enabled: bool, depth: int) -> Button:
	var button = Button.new()
	button.text = _route_node_short_label(node)
	button.icon = _load_image_texture(_route_node_image_path(node))
	button.expand_icon = true
	button.tooltip_text = "列 %d: %s" % [depth, str(node.get("label", node.get("token", "node")))]
	button.focus_mode = Control.FOCUS_NONE
	button.disabled = not enabled
	button.custom_minimum_size = Vector2(72, 68)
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
	normal.set_corner_radius_all(0 if _pixel_art_prototype_enabled() else 18)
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

func _apply_landscape_night_node_style(button: Button, edge: Color, enabled: bool) -> void:
	var normal = StyleBoxFlat.new()
	normal.bg_color = Color(0, 0, 0, 0)
	normal.border_color = Color(0, 0, 0, 0)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(0)
	normal.content_margin_left = 4
	normal.content_margin_right = 4
	normal.content_margin_top = 4
	normal.content_margin_bottom = 4
	button.add_theme_stylebox_override("normal", normal)

	var hover = normal.duplicate()
	hover.bg_color = Color("091a23", 0.54) if enabled else Color(0, 0, 0, 0)
	hover.border_color = Color(edge.r, edge.g, edge.b, 0.88) if enabled else Color(0, 0, 0, 0)
	button.add_theme_stylebox_override("hover", hover)

	var pressed = hover.duplicate()
	pressed.bg_color = Color("102b35", 0.68) if enabled else Color(0, 0, 0, 0)
	button.add_theme_stylebox_override("pressed", pressed)

	var disabled = normal.duplicate()
	button.add_theme_stylebox_override("disabled", disabled)

func _refresh_collection_panel() -> void:
	var relic_icons = []
	for relic_id_variant in state.relics:
		var relic = director.data.get_relic(str(relic_id_variant))
		var image_path = _relic_image_path(relic)
		if _image_asset_exists(image_path):
			relic_icons.append("[img=32x32]%s[/img]" % image_path)
	var relic_text = "Relics\n%s\n%s" % [" ".join(relic_icons), director.data.relic_summary(state.relics)] if not state.relics.is_empty() else "Relics\nなし"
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
	_refresh_scene_visual()
	_refresh_battle_stage()
	var battle_mode = state != null and state.phase == "battle"
	if battle_stage_box != null:
		battle_stage_box.visible = battle_mode
	for node in [scene_title_label, scene_detail_text, scene_body_text]:
		if node != null:
			node.visible = not battle_mode
	if battle_mode:
		return
	scene_title_label.text = _scene_title()
	scene_detail_text.text = _scene_detail()
	scene_body_text.text = _scene_body_text()

func _refresh_battle_panel() -> void:
	_refresh_battle_visual()
	if state.phase == "battle":
		battle_title_label.text = "Battle Details: %s" % _battle_enemy_group_label()
		battle_intent_label.text = _battle_pile_summary()
		battle_text.text = director.battle_summary_text()
	else:
		battle_title_label.text = "Deck / Route Notes"
		battle_intent_label.text = "デッキ枚数 %d  |  昼行動 %d" % [state.deck.size(), state.day_actions_left]
		battle_text.text = director.deck_text()

func _refresh_battle_stage() -> void:
	if battle_stage_box == null or state == null or state.phase != "battle":
		return
	var battle = state.battle
	var enemy = battle.get("enemy", {})
	var enemy_name = _battle_enemy_group_label()
	var kind = str(battle.get("kind", "battle")).capitalize()
	battle_stage_title_label.text = "%s / %s" % [kind, enemy_name]
	_refresh_enemy_slots()
	battle_stage_enemy_status_label.text = _selected_enemy_summary_text()
	battle_stage_intent_label.text = "Intent: %s" % str(battle.get("next_intent", "待機"))
	battle_stage_player_status_label.text = _player_battle_status_line()
	battle_stage_player_status_label.tooltip_text = _player_battle_status_tooltip()
	battle_stage_piles_label.text = _battle_pile_summary()
	if battle_stage_debug_label != null:
		battle_stage_debug_label.visible = _debug_tools_available() and debug_mode_enabled
		battle_stage_debug_label.text = _battle_debug_summary_text() if battle_stage_debug_label.visible else ""

func _refresh_enemy_slots() -> void:
	var enemies = _battle_enemies()
	var selected = int(state.battle.get("selected_enemy_index", 0))
	for i in range(battle_enemy_slots.size()):
		var button = battle_enemy_slots[i]
		var slot_index = int(button.get_meta("slot_index", i))
		var enemy_index = _enemy_index_for_slot_index(enemies, slot_index)
		if enemy_index < 0:
			button.visible = false
			button.icon = null
			continue
		var enemy_state = enemies[enemy_index]
		var enemy = _ensure_dict(enemy_state.get("data", {}))
		var alive = bool(enemy_state.get("alive", true)) and int(enemy_state.get("hp", 0)) > 0
		if not alive:
			button.visible = false
			button.icon = null
			button.text = ""
			continue
		var row_label = _enemy_row_label(str(enemy_state.get("row", _enemy_row_for_slot_index(slot_index))))
		var blocked = _enemy_target_blocked_for_ui(enemy_index)
		var debug_line = "\nslot %d %s/%s role:%s guard:%s taunt:%s" % [
			int(enemy_state.get("slot_index", i)),
			str(enemy_state.get("row", "")),
			str(enemy_state.get("column", "")),
			str(enemy.get("combat_role", "-")),
			str(enemy_state.get("guarding", false)),
			str(enemy_state.get("taunt", false))
		] if _debug_tools_available() and debug_mode_enabled else ""
		button.visible = true
		button.disabled = not alive
		button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if _pixel_art_prototype_enabled() else CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var guard_line = "GUARD\n" if blocked and alive and debug_mode_enabled else ""
		var intent_text = str(enemy_state.get("next_intent", "待機"))
		button.text = "%s%s[%s] %s\nHP %d/%d  B%d\n%s%s" % [
			"TARGET\n" if enemy_index == selected and alive else "",
			guard_line,
			row_label,
			str(enemy.get("name", "敵")),
			int(enemy_state.get("hp", 0)),
			int(enemy_state.get("max_hp", 0)),
			int(enemy_state.get("block", 0)),
			intent_text,
			debug_line
		]
		button.icon = _load_image_texture(_enemy_image_path(enemy))
		button.add_theme_font_size_override("font_size", 11 if _is_compact_view() else 12)
		_apply_route_button_style(button, Color("332019") if enemy_index == selected and alive else Color("1a2738"), GOLD if enemy_index == selected and alive else (Color("667085") if blocked else _route_kind_edge("combat")))

func _battle_enemies() -> Array:
	if state == null or typeof(state.battle) != TYPE_DICTIONARY:
		return []
	var enemies = state.battle.get("enemies", [])
	if typeof(enemies) == TYPE_ARRAY and not enemies.is_empty():
		return enemies
	var enemy = _ensure_dict(state.battle.get("enemy", {}))
	if enemy.is_empty():
		return []
	return [{
		"data": enemy,
			"hp": int(state.battle.get("enemy_hp", 0)),
			"max_hp": int(state.battle.get("enemy_max_hp", 0)),
			"block": int(state.battle.get("enemy_block", 0)),
			"slot_index": 1,
			"row": "front",
			"column": "center",
			"row_label": _enemy_row_label("front"),
			"alive": true,
			"next_intent": str(state.battle.get("next_intent", "待機"))
		}]

func _battle_enemy_group_label() -> String:
	var names = []
	for enemy_state_variant in _battle_enemies():
		var enemy_state = _ensure_dict(enemy_state_variant)
		if bool(enemy_state.get("alive", true)) and int(enemy_state.get("hp", 0)) > 0:
			names.append(str(_ensure_dict(enemy_state.get("data", {})).get("name", "敵")))
	return " / ".join(names) if not names.is_empty() else "敵"

func _selected_enemy_summary_text() -> String:
	var enemies = _battle_enemies()
	var selected = int(state.battle.get("selected_enemy_index", 0))
	if selected < 0 or selected >= enemies.size():
		return "Enemy: none"
	var enemy_state = _ensure_dict(enemies[selected])
	var enemy = _ensure_dict(enemy_state.get("data", {}))
	var base = "Target: [%s] %s   HP %d / %d   Block %d" % [
		_enemy_row_label(str(enemy_state.get("row", _enemy_row_for_slot(selected, enemies.size())))),
		str(enemy.get("name", "敵")),
		int(enemy_state.get("hp", 0)),
		int(enemy_state.get("max_hp", 0)),
		int(enemy_state.get("block", 0))
	]
	if _debug_tools_available() and debug_mode_enabled:
		return "%s\nslot:%d row:%s column:%s role:%s guard:%s taunt:%s" % [
			base,
			int(enemy_state.get("slot_index", -1)),
			str(enemy_state.get("row", "")),
			str(enemy_state.get("column", "")),
			str(enemy.get("combat_role", "")),
			str(enemy_state.get("guarding", false)),
			str(enemy_state.get("taunt", false))
		]
	return base

func _enemy_row_for_slot(index: int, count: int) -> String:
	if count <= 3:
		return "front"
	return "front" if index < 3 else "back"

func _enemy_slot_index(row: String, column: int) -> int:
	if row == "back":
		return 3 + clampi(column, 0, 1)
	return clampi(column, 0, 2)

func _enemy_row_for_slot_index(slot_index: int) -> String:
	match clampi(slot_index, 0, 4):
		0, 1, 2:
			return "front"
		_:
			return "back"

func _enemy_index_for_slot_index(enemies: Array, slot_index: int) -> int:
	var defeated_match = -1
	for i in range(enemies.size()):
		var enemy_state = _ensure_dict(enemies[i])
		if int(enemy_state.get("slot_index", i)) == slot_index:
			if bool(enemy_state.get("alive", true)) and int(enemy_state.get("hp", 0)) > 0:
				return i
			defeated_match = i
	return defeated_match

func _enemy_target_blocked_for_ui(enemy_index: int) -> bool:
	var enemies = _battle_enemies()
	if enemy_index < 0 or enemy_index >= enemies.size():
		return false
	var enemy_state = _ensure_dict(enemies[enemy_index])
	if str(enemy_state.get("row", "")) != "back":
		return false
	for front_state_variant in enemies:
		var front_state = _ensure_dict(front_state_variant)
		if str(front_state.get("row", "")) == "front" and bool(front_state.get("alive", true)) and int(front_state.get("hp", 0)) > 0:
			return true
	return false

func _enemy_row_label(row: String) -> String:
	match row:
		"front":
			return "前列"
		"back":
			return "後列"
		_:
			return "前列"

func _battle_pile_summary() -> String:
	if state == null or state.phase != "battle":
		return ""
	var battle = state.battle
	return "Draw %d   Hand %d   Discard %d   Exhaust %d   Turn %d" % [
		battle.get("draw_pile", []).size(),
		battle.get("hand", []).size(),
		battle.get("discard_pile", []).size(),
		battle.get("exhaust_pile", []).size(),
		int(battle.get("turn", 1))
	]

func _battle_debug_summary_text() -> String:
	if state == null or state.phase != "battle":
		return ""
	var lines = [
		"template=%s attack_mul=%.2f selected=%d" % [
			str(state.battle.get("encounter_template_id", "")),
			float(state.battle.get("enemy_attack_multiplier", 1.0)),
			int(state.battle.get("selected_enemy_index", 0))
		]
	]
	for enemy_state_variant in _battle_enemies():
		var enemy_state = _ensure_dict(enemy_state_variant)
		var enemy = _ensure_dict(enemy_state.get("data", {}))
		lines.append("slot:%d row:%s col:%s role:%s guard:%s taunt:%s alive:%s id:%s" % [
			int(enemy_state.get("slot_index", -1)),
			str(enemy_state.get("row", "")),
			str(enemy_state.get("column", "")),
			str(enemy.get("combat_role", "")),
			str(enemy_state.get("guarding", false)),
			str(enemy_state.get("taunt", false)),
			str(enemy_state.get("alive", true)),
			str(enemy.get("id", ""))
		])
	return "\n".join(lines)

func _refresh_scene_visual() -> void:
	if protagonist_image_rect == null:
		return
	var path = _protagonist_image_path()
	if path == "":
		protagonist_image_rect.visible = false
		protagonist_image_rect.texture = null
		return
	var texture = _load_image_texture(path)
	protagonist_image_rect.texture = texture
	protagonist_image_rect.visible = texture != null

func _refresh_battle_visual() -> void:
	if battle_enemy_image_rect != null:
		battle_enemy_image_rect.visible = false
		battle_enemy_image_rect.texture = null
	if state == null or state.phase != "battle":
		for button in battle_enemy_slots:
			button.icon = null
			button.visible = false
		return
	_refresh_enemy_slots()

func _refresh_background_image() -> void:
	if background_image_rect == null:
		return
	var path = _background_image_path()
	var pixel_night_map = _use_landscape_pixel_night_map()
	if background_map_overlay_rect != null:
		background_map_overlay_rect.visible = state != null and state.phase == "night_map" and not pixel_night_map and (title_overlay == null or not title_overlay.visible)
	if background_scrim != null:
		var bright_background = state != null and ["day", "event"].has(state.phase) and (title_overlay == null or not title_overlay.visible)
		if title_overlay != null and title_overlay.visible:
			match _title_progress_stage():
				"hospital":
					background_scrim.color = Color(0.04, 0.07, 0.09, 0.06)
				"courtyard":
					background_scrim.color = Color(0.02, 0.07, 0.09, 0.08)
				_:
					background_scrim.color = Color(0.01, 0.025, 0.05, 0.18)
		elif _use_landscape_pixel_battle():
			background_scrim.color = Color(0.02, 0.05, 0.07, 0.10)
		elif pixel_night_map:
			background_scrim.color = Color(0.02, 0.05, 0.08, 0.08)
		else:
			background_scrim.color = Color(0.02, 0.05, 0.08, 0.12) if bright_background else Color(0.03, 0.06, 0.10, 0.42)
	if background_image_rect != null:
		var title_visible = title_overlay != null and title_overlay.visible
		background_image_rect.modulate = Color(1, 1, 1, 1.0 if title_visible or pixel_night_map else 0.92 if _use_landscape_pixel_battle() else 0.68 if _pixel_art_prototype_enabled() else 0.42)
	if path == current_background_path:
		return
	current_background_path = path
	if path == "" or not _image_asset_exists(path):
		background_image_rect.texture = null
		return
	var texture = _load_image_texture(path)
	if texture is Texture2D:
		background_image_rect.texture = texture
	else:
		background_image_rect.texture = null
		current_background_path = ""

func _image_asset_exists(path: String) -> bool:
	var runtime_path = _runtime_image_path(path)
	return ResourceLoader.exists(runtime_path) or FileAccess.file_exists(runtime_path)

func _runtime_image_path(path: String) -> String:
	return _runtime_image_path_for_platform(path, OS.has_feature("web"))

func _runtime_image_path_for_platform(path: String, web_enabled: bool) -> String:
	var resolved_path = _pixel_runtime_image_path(path)
	if web_enabled and resolved_path.begins_with("res://assets/generated/"):
		var generated_web_path = resolved_path.replace("res://assets/generated/", "res://assets_web/generated/").get_basename() + ".webp"
		if ResourceLoader.exists(generated_web_path) or FileAccess.file_exists(generated_web_path):
			return generated_web_path
	if not web_enabled or not resolved_path.begins_with("res://assets/images/"):
		return resolved_path
	return resolved_path.replace("res://assets/images/", "res://assets_web/images/").get_basename() + ".webp"

func _pixel_runtime_image_path(path: String) -> String:
	if not _pixel_art_prototype_enabled() or not path.begins_with("res://assets/") or path.begins_with("res://assets/generated/"):
		return path
	var relative_path = path.trim_prefix("res://assets/")
	var pixel_path = "%s%s" % [PIXEL_RUNTIME_ASSET_ROOT, relative_path]
	if ResourceLoader.exists(pixel_path) or FileAccess.file_exists(pixel_path):
		return pixel_path
	return path

func _load_image_texture(path: String) -> Texture2D:
	if path == "":
		return null
	var runtime_path = _runtime_image_path(path)
	if background_texture_cache.has(runtime_path):
		return background_texture_cache[runtime_path]
	var loaded = ResourceLoader.load(runtime_path) if ResourceLoader.exists(runtime_path) else null
	if loaded is Texture2D:
		background_texture_cache[runtime_path] = loaded
		return loaded
	var image = Image.new()
	if image.load(runtime_path) != OK:
		return null
	var texture = ImageTexture.create_from_image(image)
	background_texture_cache[runtime_path] = texture
	return texture

func _protagonist_image_path() -> String:
	# The player character is never shown from outside; every scene uses a first-person viewpoint.
	return ""

func _enemy_image_path(enemy: Dictionary) -> String:
	var enemy_id = str(enemy.get("id", ""))
	if _pixel_art_prototype_enabled() and PIXEL_PROTOTYPE_ENEMY_PATHS.has(enemy_id):
		return str(PIXEL_PROTOTYPE_ENEMY_PATHS[enemy_id])
	var configured_path = str(enemy.get("image_path", ""))
	if configured_path != "":
		return configured_path
	if enemy_id == "":
		return ""
	if enemy_id.begins_with("boss"):
		return "res://assets/images/bosses/%s.png" % enemy_id
	return "res://assets/images/enemies/%s.png" % enemy_id

func _card_image_path(card: Dictionary) -> String:
	var card_id = str(card.get("id", ""))
	if _pixel_art_prototype_enabled() and PIXEL_PROTOTYPE_CARD_PATHS.has(card_id):
		return str(PIXEL_PROTOTYPE_CARD_PATHS[card_id])
	var configured_path = str(card.get("image_path", ""))
	if configured_path != "":
		return configured_path
	if card_id == "":
		return ""
	return "res://assets/images/cards/%s.png" % card_id

func _relic_image_path(relic: Dictionary) -> String:
	var configured_path = str(relic.get("image_path", ""))
	if configured_path != "":
		return configured_path
	var relic_id = str(relic.get("id", ""))
	if relic_id == "":
		return ""
	return "res://assets/images/relics/%s.png" % relic_id

func _background_image_path() -> String:
	if title_overlay != null and title_overlay.visible:
		return _title_background_path()
	if state == null:
		return "res://assets/images/key/title1.png"
	match state.phase:
		"day":
			return _day_background_path()
		"shop":
			return "res://assets/images/ui/ui_shop_backdrop.png"
		"card_delete", "card_upgrade":
			return "res://assets/images/backgrounds/day_record_desk.png"
		"night_map":
			return _night_map_background_path()
		"rest":
			return "res://assets/images/backgrounds/night_stairwell.png"
		"battle":
			return _battle_background_path()
		"event":
			return _event_background_path()
		"card_reward":
			return "res://assets/images/ui/ui_reward_backdrop.png"
		"relic_reward":
			return "res://assets/images/ui/ui_reward_backdrop.png"
		"memory_choice":
			return "res://assets/images/backgrounds/night_key_room.png"
		"final_choice":
			return "res://assets/images/backgrounds/night_final_gate.png"
		"ended":
			return _ending_background_path()
	return "res://assets/images/backgrounds/night_noise_space.png"

func _day_background_path() -> String:
	if _is_tutorial_loop():
		return LOOP1_DAY_BACKGROUND_PATH
	var day_backgrounds = [
		"day_room", "day_window", "day_dayroom", "day_corridor",
		"day_nurse_station", "day_courtyard", "day_record_desk"
	]
	var index = clampi(state.day - 1, 0, day_backgrounds.size() - 1)
	return "res://assets/images/backgrounds/%s.png" % day_backgrounds[index]

func _night_map_background_path() -> String:
	if _pixel_art_prototype_enabled():
		return NIGHT_ROUTE_MAP_PATH
	if state.current_node_index >= 0 and state.current_node_index < state.night_nodes.size():
		var node = state.night_nodes[state.current_node_index]
		var kind = str(node.get("kind", ""))
		if kind == "final":
			return "res://assets/images/backgrounds/night_final_gate.png"
		if kind == "boss":
			return "res://assets/images/backgrounds/night_key_room.png" if state.day >= 5 else "res://assets/images/backgrounds/night_mirror_room.png"
		if kind == "elite":
			return "res://assets/images/backgrounds/night_noise_space.png"
		if kind == "rest":
			return "res://assets/images/backgrounds/night_stairwell.png"
	return "res://assets/images/backgrounds/yoru.png"

func _battle_background_path() -> String:
	var kind = str(state.battle.get("kind", "common"))
	if _pixel_art_prototype_enabled() and kind == "common":
		return PIXEL_PROTOTYPE_BACKGROUND
	if kind == "final":
		var enemy_ids = []
		for enemy_state_variant in _battle_enemies():
			var enemy = _ensure_dict(_ensure_dict(enemy_state_variant).get("data", {}))
			enemy_ids.append(str(enemy.get("id", "")))
		var joined_ids = " ".join(enemy_ids)
		if joined_ids.contains("boss7_true_"):
			return "res://assets/images/backgrounds/battle_final_true.png"
		if joined_ids.contains("boss7_fiction_"):
			return "res://assets/images/backgrounds/battle_final_fiction.png"
		return "res://assets/images/backgrounds/battle_final_normal.png"
	if kind == "boss":
		return "res://assets/images/backgrounds/battle_boss.png"
	if kind == "elite":
		return "res://assets/images/backgrounds/battle_elite.png"
	return "res://assets/images/backgrounds/battle_common.png"

func _event_background_path() -> String:
	var event_id = str(state.current_event.get("id", ""))
	if event_id != "":
		var day_path = "res://assets/images/events/day/%s.png" % event_id
		if _image_asset_exists(day_path):
			return day_path
		var night_path = "res://assets/images/events/night/%s.png" % event_id
		if _image_asset_exists(night_path):
			return night_path
	if state.pending_return_phase == "night_map":
		return "res://assets/images/backgrounds/night_corridor.png"
	if _is_tutorial_loop():
		return LOOP1_DAY_BACKGROUND_PATH
	if _pixel_art_prototype_enabled():
		return PIXEL_STORY_BACKGROUND
	return "res://assets/images/backgrounds/day_corridor.png"

func _ending_background_path() -> String:
	var ending_id = str(state.ending_id)
	if ending_id != "":
		var path = "res://assets/images/endings/%s.png" % ending_id
		if _image_asset_exists(path):
			return path
	return "res://assets/images/endings/ed_hospital.png"

func _apply_screen_layout() -> void:
	if main_shell == null or content_row == null:
		return
	var kind = _screen_layout_kind()
	var kind_changed = kind != last_screen_layout_kind
	last_screen_layout_kind = kind
	_place_action_panel_for_layout(kind)
	_show_core_panels(kind)
	_apply_responsive_layout()
	_apply_screen_panel_sizes(kind)
	if kind_changed and game_scroll != null:
		game_scroll.scroll_vertical = 0

func _place_action_panel_for_layout(kind: String) -> void:
	if main_shell == null or action_panel_node == null or content_row == null:
		return
	if action_panel_node.get_parent() != main_shell:
		action_panel_node.reparent(main_shell, false)
	var phase = state.phase if state != null else ""
	var bottom_actions = kind == "battle" or kind == "story" or kind == "reward" or phase == "night_map" or phase == "rest"
	var target_index = 1
	if bottom_actions:
		main_shell.remove_child(action_panel_node)
		main_shell.add_child(action_panel_node)
		target_index = main_shell.get_child_count() - 1
		if footer_label != null and footer_label.get_parent() == main_shell:
			target_index = footer_label.get_index()
	if action_panel_node.get_index() != target_index:
		main_shell.move_child(action_panel_node, target_index)

func _screen_layout_kind() -> String:
	if state == null:
		return "day"
	match state.phase:
		"day", "shop", "card_delete", "card_upgrade":
			return "day"
		"night_map", "rest":
			return "night"
		"battle":
			return "battle"
		"card_reward", "relic_reward":
			return "reward"
		"event", "memory_choice", "final_choice", "ended":
			return "story"
	return "story"

func _show_core_panels(kind: String) -> void:
	var landscape_pixel_surface = _use_landscape_pixel_surface()
	if header_panel_node != null:
		header_panel_node.visible = not landscape_pixel_surface
	if footer_label != null:
		footer_label.visible = not landscape_pixel_surface
	if landscape_pixel_surface:
		if content_row != null:
			content_row.visible = false
		for column in [left_col, center_col, right_col]:
			if column != null:
				column.visible = false
		for panel in [player_panel_node, route_panel_node, memory_panel_node, scene_panel_node, action_panel_node, battle_panel_node, log_panel_node]:
			if panel != null:
				panel.visible = false
		if action_panel_node != null:
			action_panel_node.visible = _use_landscape_pixel_action_surface()
		if mobile_day_panel != null:
			mobile_day_panel.visible = false
		if mobile_adv_panel != null:
			mobile_adv_panel.visible = _use_landscape_pixel_story()
		if mobile_night_panel != null:
			mobile_night_panel.visible = false
		if mobile_battle_panel != null:
			mobile_battle_panel.visible = _use_landscape_pixel_battle()
		if mobile_day_panel != null:
			mobile_day_panel.visible = _use_landscape_pixel_day()
		if mobile_night_panel != null:
			mobile_night_panel.visible = _use_landscape_pixel_night_map()
		return
	if _is_portrait_mock_view():
		_show_mobile_core_panels(kind)
		return
	if left_col != null:
		left_col.visible = ["day", "night", "reward"].has(kind)
	if center_col != null:
		center_col.visible = true
	if right_col != null:
		right_col.visible = ["day", "night", "battle", "story"].has(kind)
	for panel in [player_panel_node, route_panel_node, memory_panel_node, scene_panel_node, action_panel_node, battle_panel_node, log_panel_node]:
		if panel != null:
			panel.visible = false
	if action_panel_node != null:
		action_panel_node.visible = true
	if scene_panel_node != null:
		scene_panel_node.visible = true
	match kind:
		"day":
			if memory_panel_node != null:
				memory_panel_node.visible = true
			if battle_panel_node != null:
				battle_panel_node.visible = true
			if log_panel_node != null:
				log_panel_node.visible = true
		"night":
			if route_panel_node != null:
				route_panel_node.visible = true
			if memory_panel_node != null:
				memory_panel_node.visible = true
			if battle_panel_node != null:
				battle_panel_node.visible = true
			if log_panel_node != null:
				log_panel_node.visible = true
		"battle":
			if battle_panel_node != null:
				battle_panel_node.visible = true
			if log_panel_node != null:
				log_panel_node.visible = true
		"reward":
			if memory_panel_node != null:
				memory_panel_node.visible = true
			if battle_panel_node != null:
				battle_panel_node.visible = true
		"story":
			if log_panel_node != null:
				log_panel_node.visible = true

func _show_mobile_core_panels(kind: String) -> void:
	for column in [left_col, center_col, right_col]:
		if column != null:
			column.visible = false
	if content_row != null:
		content_row.visible = false
	for panel in [player_panel_node, route_panel_node, memory_panel_node, scene_panel_node, action_panel_node, battle_panel_node, log_panel_node]:
		if panel != null:
			panel.visible = false
	if mobile_day_panel != null:
		mobile_day_panel.visible = false
	if mobile_adv_panel != null:
		mobile_adv_panel.visible = false
	if mobile_night_panel != null:
		mobile_night_panel.visible = false
	if mobile_battle_panel != null:
		mobile_battle_panel.visible = false
	var phase = state.phase if state != null else ""
	if action_panel_node != null:
		action_panel_node.visible = true
	match kind:
		"night":
			if phase == "night_map":
				if action_panel_node != null:
					action_panel_node.visible = false
				if mobile_night_panel != null:
					mobile_night_panel.visible = true
			else:
				if action_panel_node != null:
					action_panel_node.visible = true
		"battle":
			if action_panel_node != null:
				action_panel_node.visible = false
			if mobile_battle_panel != null:
				mobile_battle_panel.visible = true
		"reward":
			pass
		"story":
			if action_panel_node != null:
				action_panel_node.visible = false
			if mobile_adv_panel != null:
				mobile_adv_panel.visible = true
		"day":
			if ["shop", "card_delete", "card_upgrade"].has(phase):
				return
			if action_panel_node != null:
				action_panel_node.visible = false
			if mobile_day_panel != null:
				mobile_day_panel.visible = true

func _apply_screen_panel_sizes(kind: String) -> void:
	var viewport_size = get_viewport_rect().size
	var window_size = DisplayServer.window_get_size()
	var width = min(viewport_size.x, float(window_size.x))
	var height = min(viewport_size.y, float(window_size.y))
	var compact = width < 1500.0 or height < 950.0
	var portrait_mock = _is_portrait_mock_view()
	var surface = _action_surface_kind()
	if _use_landscape_pixel_surface():
		var landscape_panel = _landscape_pixel_panel()
		if landscape_panel != null:
			landscape_panel.custom_minimum_size = Vector2(0, maxf(560.0, height - 16.0))
		return
	if portrait_mock:
		_apply_mobile_panel_sizes(kind, surface)
		return
	if center_col != null:
		center_col.custom_minimum_size = Vector2(0 if portrait_mock else 520 if kind == "battle" else 0, center_col.custom_minimum_size.y)
	if right_col != null and kind == "battle":
		right_col.custom_minimum_size = Vector2(0 if portrait_mock else 280 if compact else 320, right_col.custom_minimum_size.y)
	if action_panel_node != null:
		match surface:
			"day_hub":
				action_panel_node.custom_minimum_size = Vector2(0, 230 if compact else 250)
			"shop_shelf":
				action_panel_node.custom_minimum_size = Vector2(0, 340 if not compact else 280)
			"reward_cards":
				action_panel_node.custom_minimum_size = Vector2(0, 280 if compact else 320)
			"adv_choices":
				action_panel_node.custom_minimum_size = Vector2(0, 120)
			"night_map":
				action_panel_node.custom_minimum_size = Vector2(0, 150)
			"option_list":
				action_panel_node.custom_minimum_size = Vector2(0, 330 if compact else 360)
			"battle_hand":
				action_panel_node.custom_minimum_size = Vector2(0, 230 if portrait_mock else 320 if not compact else 260)
			_:
				action_panel_node.custom_minimum_size = Vector2(0, 220)
	if scene_panel_node != null:
		scene_panel_node.custom_minimum_size = Vector2(0, 430 if portrait_mock and kind == "battle" else 400 if kind == "battle" and not compact else 360 if kind == "story" else 300 if kind == "reward" else 310 if kind == "battle" else 220)
	if battle_panel_node != null:
		battle_panel_node.custom_minimum_size = Vector2(0, 240 if kind == "battle" else 220)
	if log_panel_node != null:
		log_panel_node.custom_minimum_size = Vector2(0, 180 if kind == "battle" else 220)
	if memory_panel_node != null:
		memory_panel_node.custom_minimum_size = Vector2(0, 220)
	if route_panel_node != null:
		route_panel_node.custom_minimum_size = Vector2(0, 320 if kind == "night" and not compact else 240 if kind == "night" else 180)
	if protagonist_image_rect != null:
		match kind:
			"story":
				protagonist_image_rect.custom_minimum_size = Vector2(0, 220 if compact else 300)
			"day":
				protagonist_image_rect.custom_minimum_size = Vector2(0, 120 if compact else 160)
			_:
				protagonist_image_rect.custom_minimum_size = Vector2(0, 120 if compact else 180)
	if kind == "battle":
		if action_grid != null:
			action_grid.columns = 5 if portrait_mock else 3 if compact else 4
		if action_scroll != null:
			action_scroll.custom_minimum_size = Vector2(0, 180 if portrait_mock else 150 if compact else 210)
		for button in action_buttons:
			button.custom_minimum_size = Vector2(0, 136 if portrait_mock else 88 if compact else 120)

func _apply_mobile_panel_sizes(kind: String, surface: String) -> void:
	if mobile_day_panel != null:
		mobile_day_panel.custom_minimum_size = Vector2(0, 1000)
	if mobile_adv_panel != null:
		var preview_card = _event_choice_preview_card()
		var preview_height = 850 if not preview_card.is_empty() else 500 if event_choice_confirm_index >= 0 and state != null and ["event", "memory_choice", "final_choice"].has(state.phase) else 390
		mobile_adv_panel.custom_minimum_size = Vector2(0, preview_height)
	if mobile_night_panel != null:
		mobile_night_panel.custom_minimum_size = Vector2(0, 1500)
	if mobile_battle_panel != null:
		mobile_battle_panel.custom_minimum_size = Vector2(0, 940)
	if scene_panel_node != null:
		match kind:
			"battle":
				scene_panel_node.custom_minimum_size = Vector2(0, 680)
			"story":
				scene_panel_node.custom_minimum_size = Vector2(0, 760)
			_:
				scene_panel_node.custom_minimum_size = Vector2(0, 620)
	if route_panel_node != null:
		route_panel_node.custom_minimum_size = Vector2(0, 760)
	if action_panel_node != null:
		match surface:
			"day_hub":
				action_panel_node.custom_minimum_size = Vector2(0, 430)
			"battle_hand":
				action_panel_node.custom_minimum_size = Vector2(0, 300)
			"shop_shelf", "reward_cards":
				action_panel_node.custom_minimum_size = Vector2(0, 900)
			"option_list":
				action_panel_node.custom_minimum_size = Vector2(0, 460)
			"adv_choices":
				action_panel_node.custom_minimum_size = Vector2(0, 180)
			"night_map":
				action_panel_node.custom_minimum_size = Vector2(0, 240)
			_:
				action_panel_node.custom_minimum_size = Vector2(0, 300)
	if scene_body_text != null:
		scene_body_text.custom_minimum_size = Vector2(0, 360 if kind == "story" else 160)
	if action_scroll != null:
		match surface:
			"day_hub":
				action_scroll.custom_minimum_size = Vector2(0, 320)
			"battle_hand":
				action_scroll.custom_minimum_size = Vector2(0, 210)
			"shop_shelf", "reward_cards":
				action_scroll.custom_minimum_size = Vector2(0, 760)
			"option_list":
				action_scroll.custom_minimum_size = Vector2(0, 350)
			"adv_choices":
				action_scroll.custom_minimum_size = Vector2(0, 96)
			"night_map":
				action_scroll.custom_minimum_size = Vector2(0, 130)
			_:
				action_scroll.custom_minimum_size = Vector2(0, 220)
	if protagonist_image_rect != null:
		protagonist_image_rect.custom_minimum_size = Vector2(0, 220)
	for slot_button in battle_enemy_slots:
		slot_button.custom_minimum_size = Vector2(260, 118)
	if battle_stage_enemy_row != null:
		battle_stage_enemy_row.add_theme_constant_override("separation", 12)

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
			return _ending_result_detail()
		_:
			return state.last_message

func _scene_body_text() -> String:
	if state == null or director == null:
		return ""
	_sync_story_paginator()
	if _story_pagination_active():
		return story_paginator.current_text()
	if state.phase != "ended":
		return director.narrative_text()
	return "結末本文\n\n%s" % state.ending_text

func _sync_story_paginator() -> void:
	if state == null or director == null or not _story_phase_supported() or _story_repeat_assist_bypass():
		story_paginator.clear("phase:%s" % (str(state.phase) if state != null else "none"))
		return
	story_paginator.configure(_story_identity(), _story_source_text())

func _story_phase_supported() -> bool:
	return state != null and str(state.phase) in ["event", "memory_choice", "final_choice", "ended"]

func _story_repeat_assist_bypass() -> bool:
	return state != null and state.phase == "event" and _repeat_run_assist_active() and _current_event_is_seen_repeat()

func _story_pagination_active() -> bool:
	return _story_phase_supported() and not _story_repeat_assist_bypass() and story_paginator.pages.size() > 1

func _story_identity() -> String:
	if state == null:
		return "none"
	match str(state.phase):
		"event":
			return "event:%s" % str(state.current_event.get("id", "anonymous"))
		"memory_choice":
			return "memory:%d:%s" % [state.day, str(state.pending_memory_boss.get("id", "memory"))]
		"final_choice":
			return "final:%d:%s" % [state.day, str(state.final_route_id)]
		"ended":
			return "ending:%s" % str(state.ending_id)
	return "phase:%s" % str(state.phase)

func _story_source_text() -> String:
	match str(state.phase):
		"event":
			return str(state.current_event.get("text", ""))
		"memory_choice":
			return _memory_choice_detail_text()
		"final_choice":
			return str(state.last_message)
		"ended":
			return "%s\n\n結末本文\n\n%s" % [_ending_result_detail(), state.ending_text]
	return ""

func _story_navigation_actions() -> Array:
	var actions = []
	if story_paginator.has_previous():
		actions.append(_action("前のページへ\n%d / %d" % [story_paginator.page_index, story_paginator.pages.size()], "story_previous", "", false, "neutral", "直前の本文ページへ戻ります。", "◀"))
	if story_paginator.has_next():
		actions.append(_action("次のページへ\n%d / %d" % [story_paginator.page_index + 2, story_paginator.pages.size()], "story_next", "", false, "memory", "本文の続きを表示します。", "▶"))
	return actions

func _change_story_page(direction: int) -> void:
	var changed = story_paginator.previous() if direction < 0 else story_paginator.next()
	if not changed:
		return
	_reset_event_choice_confirmation()
	_play_se("se_ui_cancel" if direction < 0 else "se_ui_confirm", -4.0, 0.01)
	_refresh_ui()
	_animate_story_page()

func _animate_story_page() -> void:
	if _animation_speed() <= 0.0:
		return
	for node in [scene_body_text, mobile_adv_body_text]:
		if node == null or not node.visible:
			continue
		node.modulate.a = 0.35
		var tween = create_tween()
		tween.tween_property(node, "modulate:a", 1.0, 0.16 / _animation_speed())

func _ending_result_detail() -> String:
	if state == null:
		return ""
	var result = _ending_result_copy(str(state.ending_id))
	return "%s\n%s\n\nLoop %d / Day %d / %s　HP %d/%d　MP %d\nデッキ %d枚　レリック %d個　逆流累計 %d回　戦闘 %d回\n実プレイ %s（戦闘 %s / 物語・選択 %s）%s" % [
		str(result.get("headline", "結末")),
		str(result.get("reason", "この周回の結末が記録された。")),
		_display_loop_number(),
		state.day,
		_run_mode_label(state.run_mode),
		state.hp,
		state.max_hp,
		state.mp,
		state.deck.size(),
		state.relics.size(),
		state.backflow_total_count,
		state.run_battle_count,
		_format_play_duration(state.active_play_seconds),
		_format_play_duration(float(state.phase_play_seconds.get("battle", 0.0))),
		_format_play_duration(_story_play_seconds()),
		_run_history_comparison_text()
	]

func _story_play_seconds() -> float:
	if state == null:
		return 0.0
	var total = 0.0
	for phase_id in ["event", "memory_choice", "final_choice", "card_reward", "relic_reward"]:
		total += float(state.phase_play_seconds.get(phase_id, 0.0))
	return total

func _format_play_duration(seconds: float) -> String:
	var total_seconds = maxi(0, int(round(seconds)))
	var hours = int(total_seconds / 3600)
	var minutes = int((total_seconds % 3600) / 60)
	var remaining_seconds = total_seconds % 60
	if hours > 0:
		return "%d:%02d:%02d" % [hours, minutes, remaining_seconds]
	return "%02d:%02d" % [minutes, remaining_seconds]

func _run_history_comparison_text() -> String:
	if director == null:
		return ""
	var parts = []
	var loop2_average = director.run_history_average("loop2")
	var loop3_average = director.run_history_average("loop3_plus")
	if int(loop2_average.get("count", 0)) > 0:
		parts.append("Loop2 %s / %.1f戦" % [
			_format_play_duration(float(loop2_average.get("active_play_seconds", 0.0))),
			float(loop2_average.get("battle_count", 0.0))
		])
	if int(loop3_average.get("count", 0)) > 0:
		parts.append("Loop3+ %s / %.1f戦" % [
			_format_play_duration(float(loop3_average.get("active_play_seconds", 0.0))),
			float(loop3_average.get("battle_count", 0.0))
		])
	if parts.is_empty():
		return ""
	return "\n履歴平均：%s" % "　".join(parts)

func _refresh_config_run_history() -> void:
	if config_run_history_label == null:
		return
	var history = _run_history_entries()
	if history.is_empty():
		config_run_history_label.text = "完走すると、Loop 2 / Loop 3+ の平均と直近5周がここに記録されます。"
		return
	var lines = []
	var loop2_average = _run_history_average_from_entries(history, "loop2")
	var loop3_average = _run_history_average_from_entries(history, "loop3_plus")
	if int(loop2_average.get("count", 0)) > 0:
		lines.append("Loop 2 平均　%s / %.1f戦（n=%d）" % [
			_format_play_duration(float(loop2_average.get("active_play_seconds", 0.0))),
			float(loop2_average.get("battle_count", 0.0)),
			int(loop2_average.get("count", 0))
		])
	if int(loop3_average.get("count", 0)) > 0:
		lines.append("Loop 3+ 平均　%s / %.1f戦（n=%d）" % [
			_format_play_duration(float(loop3_average.get("active_play_seconds", 0.0))),
			float(loop3_average.get("battle_count", 0.0)),
			int(loop3_average.get("count", 0))
		])
	lines.append("")
	lines.append("直近の完走")
	var first_index = maxi(0, history.size() - 5)
	for index in range(history.size() - 1, first_index - 1, -1):
		var item = _ensure_dict(history[index])
		var loop_label = _run_history_loop_label(item)
		var ending_label = _run_history_ending_label(item)
		lines.append("%s　%s　%s / %d戦" % [
			loop_label,
			ending_label,
			_format_play_duration(float(item.get("active_play_seconds", 0.0))),
			int(item.get("battle_count", 0))
		])
	config_run_history_label.text = "\n".join(lines)

func _run_history_entries() -> Array:
	if session_active and director != null:
		return director.run_history.duplicate(true)
	var profile = _achievement_profile()
	return _ensure_array(profile.get("run_history", [])).duplicate(true)

func _run_history_average_from_entries(history: Array, group: String) -> Dictionary:
	var count = 0
	var active_total = 0.0
	var battle_count_total = 0.0
	for item_variant in history:
		var item = _ensure_dict(item_variant)
		if str(item.get("group", "")) != group:
			continue
		count += 1
		active_total += float(item.get("active_play_seconds", 0.0))
		battle_count_total += float(item.get("battle_count", 0.0))
	if count <= 0:
		return {"count": 0}
	return {
		"count": count,
		"active_play_seconds": active_total / count,
		"battle_count": battle_count_total / count
	}

func _run_history_loop_label(item: Dictionary) -> String:
	var group = str(item.get("group", ""))
	var loop_label = "Tutorial"
	if group == "loop2":
		loop_label = "Loop 2"
	elif group != "tutorial":
		loop_label = "Loop %d" % maxi(3, int(item.get("loop_index", 3)))
	return "%s / %s" % [loop_label, _run_mode_label(item.get("run_mode", "hard"))]

func _run_mode_label(value) -> String:
	return "Hard" if str(value).to_lower() == "hard" else "Normal"

func _run_history_ending_label(item: Dictionary) -> String:
	var stored_title = str(item.get("ending_title", ""))
	if stored_title != "":
		return stored_title
	var ending_id = str(item.get("ending_id", ""))
	for achievement in ACHIEVEMENTS:
		if str(achievement.get("id", "")) == ending_id:
			return str(achievement.get("title", ending_id))
	return ending_id if ending_id != "" else "Ending"

func _display_loop_number() -> int:
	if director == null:
		return 1
	return director.display_loop_number()

func _ending_result_copy(ending_id: String) -> Dictionary:
	if director != null and director.data != null:
		var ending_info = _ensure_dict(director.data.ending_texts.get(ending_id, {}))
		if not ending_info.is_empty():
			return {
				"headline": str(ending_info.get("result_label", "結末")),
				"reason": str(ending_info.get("result_reason", "この周回の結末が記録された。"))
			}
	return {
		"headline": "結末",
		"reason": "この周回の結末が記録された。"
	}

func _render_actions() -> void:
	current_actions = _build_actions()
	var landscape_action = _use_landscape_pixel_action_surface()
	if landscape_action:
		_update_landscape_pixel_hud(landscape_action_hud, _phase_title(state.phase).to_upper())
		action_panel_node.custom_minimum_size = Vector2(0, maxf(560.0, get_viewport_rect().size.y - 16.0))
		_apply_panel_style(action_panel_node, Color("081923", 0.96), Color("18d8e6"), 0)
		action_scroll.custom_minimum_size = Vector2(0, 430)
	else:
		_hide_landscape_pixel_hud(landscape_action_hud)
	action_header_label.text = _phase_title(state.phase)
	action_hint_label.text = _action_hint()
	_apply_action_surface_layout()
	_refresh_battle_hand_hud()
	for i in range(action_buttons.size()):
		var button = action_buttons[i]
		var card_visual = _ensure_dict(action_card_visuals[i]) if i < action_card_visuals.size() else {}
		var icon_label_visual = _ensure_dict(action_icon_label_visuals[i]) if i < action_icon_label_visuals.size() else {}
		if i < current_actions.size():
			var item = _ensure_dict(current_actions[i])
			if state.phase == "battle" and str(item.get("cmd", "")) == "battle_end_turn":
				button.visible = false
				button.icon = null
				button.tooltip_text = ""
				_hide_card_visual(card_visual)
				_hide_action_icon_label_visual(icon_label_visual)
				continue
			button.visible = true
			button.tooltip_text = str(item.get("tooltip", ""))
			button.disabled = bool(item.get("disabled", false))
			_style_button(button, str(item.get("tone", "neutral")))
			if state.phase == "event" and i == event_choice_confirm_index:
				_style_button(button, "memory")
			_style_action_button_for_surface(button, item)
			var card = _ensure_dict(item.get("card", {}))
			if card.is_empty():
				_hide_card_visual(card_visual)
				if ["rest", "relic_reward"].has(state.phase):
					button.text = ""
					button.icon = null
					_render_action_icon_label_visual(icon_label_visual, item)
				else:
					_hide_action_icon_label_visual(icon_label_visual)
					button.text = _action_button_text(item)
					button.icon = _action_button_texture(item)
			else:
				_hide_action_icon_label_visual(icon_label_visual)
				button.text = ""
				button.icon = null
				var shop_price_mp = -1
				if state.phase == "shop" and str(item.get("cmd", "")) == "shop" and str(item.get("arg", "")).begins_with("buy_card_"):
					shop_price_mp = director.shop_card_cost(card)
				_render_card_visual(card_visual, card, button.disabled, shop_price_mp)
		else:
			button.visible = false
			button.icon = null
			button.tooltip_text = ""
			_hide_card_visual(card_visual)
			_hide_action_icon_label_visual(icon_label_visual)
	_render_mobile_day_actions()
	_render_mobile_adventure()
	_render_mobile_night_map()
	_render_mobile_battle()

func _refresh_battle_hand_hud() -> void:
	var in_battle = state != null and state.phase == "battle"
	if battle_hand_left_rail != null:
		battle_hand_left_rail.visible = in_battle
	if battle_hand_right_rail != null:
		battle_hand_right_rail.visible = in_battle
	if not in_battle:
		return
	var energy = int(state.battle.get("energy", 0))
	var max_energy = maxi(1, int(state.battle.get("max_energy", state.energy)))
	var draw_count = _battle_pile_cards("draw").size()
	var discard_count = _battle_pile_cards("discard").size()
	var exhaust_count = _battle_pile_cards("exhaust").size()
	if battle_energy_label != null:
		battle_energy_label.text = "%d/%d" % [energy, max_energy]
	if battle_draw_pile_button != null:
		battle_draw_pile_button.text = str(draw_count)
	if battle_discard_pile_button != null:
		battle_discard_pile_button.text = str(discard_count)
	if battle_exhaust_pile_button != null:
		battle_exhaust_pile_button.text = str(exhaust_count)
	if mobile_battle_energy_label != null:
		mobile_battle_energy_label.text = "%d/%d" % [energy, max_energy]
	if mobile_battle_draw_pile_button != null:
		mobile_battle_draw_pile_button.text = str(draw_count)
	if mobile_battle_discard_pile_button != null:
		mobile_battle_discard_pile_button.text = str(discard_count)
	if mobile_battle_exhaust_pile_button != null:
		mobile_battle_exhaust_pile_button.text = str(exhaust_count)
	_refresh_mobile_player_status_hud()

func _refresh_mobile_player_status_hud() -> void:
	if state == null or state.phase != "battle":
		return
	if mobile_battle_player_hp_bar != null:
		mobile_battle_player_hp_bar.max_value = maxi(1, state.max_hp)
		mobile_battle_player_hp_bar.value = clampi(state.hp, 0, state.max_hp)
	if mobile_battle_player_hp_label != null:
		mobile_battle_player_hp_label.text = "HP  %d / %d" % [state.hp, state.max_hp]
	var player_block = int(state.battle.get("player_block", 0))
	if mobile_battle_player_block_panel != null:
		mobile_battle_player_block_panel.visible = player_block > 0
	if mobile_battle_player_block_label != null:
		mobile_battle_player_block_label.text = "B%d" % player_block
	var entries = _player_status_icon_entries()
	var selected_still_exists = false
	for index in range(mobile_battle_status_buttons.size()):
		var button = mobile_battle_status_buttons[index]
		if index >= entries.size():
			button.visible = false
			button.set_meta("status_id", "")
			continue
		var entry = _ensure_dict(entries[index])
		var status_id = str(entry.get("id", ""))
		var status_key = "player:%s" % status_id
		button.visible = true
		button.text = str(entry.get("value_text", ""))
		button.icon = _load_image_texture(str(entry.get("icon", "")))
		button.tooltip_text = str(entry.get("detail", ""))
		button.set_meta("status_id", status_key)
		button.set_meta("status_detail", str(entry.get("detail", "")))
		_style_status_icon_button(button, str(entry.get("kind", "buff")), status_key == mobile_battle_selected_status_id)
		if status_key == mobile_battle_selected_status_id:
			selected_still_exists = true
	if mobile_battle_selected_status_id.begins_with("player:") and not selected_still_exists:
		mobile_battle_selected_status_id = ""
		if mobile_battle_status_detail_panel != null:
			mobile_battle_status_detail_panel.visible = false

func _player_status_icon_entries() -> Array:
	var entries = []
	var statuses = _ensure_dict(state.battle.get("player_statuses", {}))
	var status_ids = statuses.keys()
	status_ids.sort()
	for status_id_variant in status_ids:
		var status_id = str(status_id_variant)
		var value = int(statuses.get(status_id, 0))
		if value <= 0:
			continue
		var kind = "debuff" if ["weak", "vulnerable", "sedate"].has(status_id) else "buff"
		entries.append(_make_player_status_icon_entry(status_id, kind, str(value), "%dターン" % value))
	var buffs = _ensure_dict(state.battle.get("player_buffs", {}))
	var buff_ids = buffs.keys()
	buff_ids.sort()
	for buff_id_variant in buff_ids:
		var buff_id = str(buff_id_variant)
		var buff = _ensure_dict(buffs.get(buff_id, {}))
		var turns = int(buff.get("turns", 0))
		var amount = int(buff.get("amount", 0))
		var value_text = "×%.1f" % float(buff.get("mul", 1.0)) if buff.has("mul") else str(amount if amount != 0 else turns)
		var duration_text = "%dターン" % turns if turns > 0 else "戦闘中"
		if ["offense", "defense"].has(buff_id):
			duration_text = "ターン終了時 -1"
		entries.append(_make_player_status_icon_entry(buff_id, "buff", value_text, duration_text))
	return entries

func _enemy_status_icon_entries(enemy_state: Dictionary) -> Array:
	var entries = []
	var statuses = _ensure_dict(enemy_state.get("statuses", {}))
	var status_ids = statuses.keys()
	status_ids.sort()
	for status_id_variant in status_ids:
		var status_id = str(status_id_variant)
		var value = int(statuses.get(status_id, 0))
		if value <= 0:
			continue
		var kind = "debuff" if ["weak", "vulnerable", "sedate"].has(status_id) else "buff"
		entries.append(_make_player_status_icon_entry(status_id, kind, str(value), "%dターン" % value))
	var buffs = _ensure_dict(enemy_state.get("buffs", {}))
	var buff_ids = buffs.keys()
	buff_ids.sort()
	for buff_id_variant in buff_ids:
		var buff_id = str(buff_id_variant)
		var buff = _ensure_dict(buffs.get(buff_id, {}))
		var turns = int(buff.get("turns", 0))
		var amount = int(buff.get("amount", 0))
		var value_text = "×%.1f" % float(buff.get("mul", 1.0)) if buff.has("mul") else str(amount if amount != 0 else turns)
		var duration_text = "%dターン" % turns if turns > 0 else "戦闘中"
		if ["offense", "defense"].has(buff_id):
			duration_text = "ターン終了時 -1"
		entries.append(_make_player_status_icon_entry(buff_id, "buff", value_text, duration_text))
	return entries

func _make_player_status_icon_entry(status_id: String, kind: String, value_text: String, duration_text: String) -> Dictionary:
	var label = _status_label_for_ui(status_id)
	return {
		"id": status_id,
		"kind": kind,
		"value_text": value_text,
		"icon": _player_status_icon_path(status_id),
		"detail": "%s　%s\n%s" % [label, duration_text, _player_status_description(status_id)]
	}

func _player_status_icon_path(status_id: String) -> String:
	var icon_names = {
		"weak": "status_weak",
		"vulnerable": "status_vulnerable",
		"sedate": "status_sedate",
		"reflect": "status_reflect",
		"fury": "status_fury",
		"pursuit": "status_pursuit",
		"offense": "status_offense",
		"defense": "status_defense",
		"next_turn_energy_add": "status_next_energy",
		"next_turn_draw_add": "status_next_draw",
		"hand_limit_add": "status_hand_limit",
		"enemy_damage_mul": "status_enemy_damage"
	}
	return "res://assets/icons/status/%s.png" % str(icon_names.get(status_id, "status_fury"))

func _player_status_description(status_id: String) -> String:
	var descriptions = {
		"weak": "与える攻撃ダメージが25%減少します。",
		"vulnerable": "受ける攻撃ダメージが50%増加します。",
		"sedate": "次のターンに得るENが1減少します。",
		"reflect": "攻撃を受けたとき、蓄積値に応じてダメージを返します。",
		"fury": "攻撃ダメージを増やす強化状態です。",
		"pursuit": "次の攻撃に蓄積値ぶんの追加ダメージを与えます。",
		"offense": "攻撃の各ヒットで与えるダメージが増加します。自分のターン終了時に1減少します。",
		"defense": "ブロックを得るたび、その取得量が増加します。自分のターン終了時に1減少します。",
		"next_turn_energy_add": "次のターン開始時のENが増加します。",
		"next_turn_draw_add": "次のターン開始時に引くカードが増加します。",
		"hand_limit_add": "この戦闘中の手札上限が増加します。",
		"enemy_damage_mul": "敵から受けるダメージの倍率を変化させます。",
		"damage_taken_mul": "次に受けるダメージの倍率を変化させます。"
	}
	return str(descriptions.get(status_id, "戦闘中に適用されている状態効果です。"))

func _style_status_icon_button(button: Button, kind: String, selected: bool, compact: bool = false) -> void:
	var edge = GOLD if selected else (Color("75d6bd") if kind == "buff" else Color("d87378"))
	var style = StyleBoxFlat.new()
	style.bg_color = Color("162b32", 0.98) if kind == "buff" else Color("321d29", 0.98)
	style.border_color = edge
	style.set_border_width_all(2 if selected else 1)
	style.set_corner_radius_all(6 if compact else 10)
	style.content_margin_left = 2 if compact else 4
	style.content_margin_right = 2 if compact else 4
	style.content_margin_top = 2 if compact else 4
	style.content_margin_bottom = 2 if compact else 4
	button.add_theme_stylebox_override("normal", style)
	var hover = style.duplicate()
	hover.bg_color = style.bg_color.lightened(0.09)
	button.add_theme_stylebox_override("hover", hover)
	var pressed = style.duplicate()
	pressed.bg_color = style.bg_color.darkened(0.08)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_color_override("font_color", TEXT_MAIN)
	button.add_theme_font_size_override("font_size", 9 if compact else 11)

func _apply_block_pill_style(panel: Panel) -> void:
	var style = StyleBoxFlat.new()
	style.bg_color = Color("123b50", 0.98)
	style.border_color = Color("65cce8")
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	panel.add_theme_stylebox_override("panel", style)

func _on_mobile_battle_status_pressed(button_index: int) -> void:
	if button_index < 0 or button_index >= mobile_battle_status_buttons.size():
		return
	var button = mobile_battle_status_buttons[button_index]
	var status_id = str(button.get_meta("status_id", ""))
	if status_id == "":
		return
	if mobile_battle_selected_status_id == status_id and mobile_battle_status_detail_panel.visible:
		mobile_battle_selected_status_id = ""
		mobile_battle_status_detail_panel.visible = false
	else:
		mobile_battle_selected_status_id = status_id
		mobile_battle_status_detail_label.text = str(button.get_meta("status_detail", ""))
		mobile_battle_status_detail_panel.visible = true
	_refresh_mobile_player_status_hud()
	_render_mobile_battle_enemies()

func _on_mobile_enemy_status_pressed(status_button: Button) -> void:
	if status_button == null:
		return
	var status_id = str(status_button.get_meta("status_id", ""))
	if status_id == "":
		return
	if mobile_battle_selected_status_id == status_id and mobile_battle_status_detail_panel.visible:
		mobile_battle_selected_status_id = ""
		mobile_battle_status_detail_panel.visible = false
	else:
		mobile_battle_selected_status_id = status_id
		mobile_battle_status_detail_label.text = str(status_button.get_meta("status_detail", ""))
		mobile_battle_status_detail_panel.visible = true
	_refresh_mobile_player_status_hud()
	_render_mobile_battle_enemies()

func _render_mobile_day_actions() -> void:
	if mobile_day_panel == null:
		return
	var landscape_pixel = _use_landscape_pixel_day()
	var active = (_is_portrait_mock_view() or landscape_pixel) and state != null and state.phase == "day"
	if mobile_day_home_map_rect != null:
		mobile_day_home_map_rect.visible = active and not _is_loop2_plus()
	if mobile_day_map_rect != null:
		mobile_day_map_rect.visible = active and _is_loop2_plus()
	if not active:
		_hide_landscape_pixel_hud(landscape_day_hud)
		for button in mobile_day_buttons:
			button.visible = false
		return
	if landscape_pixel:
		_update_landscape_pixel_hud(landscape_day_hud, "DAY // 自宅内行動" if _is_tutorial_loop() else "DAY // 病棟内行動")
	else:
		_hide_landscape_pixel_hud(landscape_day_hud)
	_layout_mobile_day_actions()
	for i in range(mobile_day_buttons.size()):
		var button = mobile_day_buttons[i]
		if i >= current_actions.size():
			button.visible = false
			continue
		var item = _ensure_dict(current_actions[i])
		var label = str(item.get("label", "行動"))
		var label_lines = label.split("\n", false)
		var visual = _ensure_dict(mobile_day_button_visuals[i])
		var environment_hotspot = true
		visual["root"].visible = not environment_hotspot
		visual["label"].visible = not environment_hotspot
		visual["label"].text = label_lines[0] if not label_lines.is_empty() else label
		visual["icon"].texture = null if environment_hotspot else _action_button_texture(item)
		button.text = label_lines[0] if environment_hotspot and not label_lines.is_empty() else label if environment_hotspot else ""
		button.tooltip_text = str(item.get("tooltip", ""))
		button.disabled = bool(item.get("disabled", false))
		button.visible = true
		var used = state.day_actions_used.has(str(item.get("arg", "")))
		_style_day_action_icon_button(button, button.disabled, used, environment_hotspot)
		visual["icon"].modulate = Color(1, 1, 1, 0.42 if button.disabled or used else 1.0)
		visual["label"].modulate = Color(1, 1, 1, 0.58 if button.disabled or used else 1.0)
		button.modulate = Color.WHITE
	if mobile_day_message_text != null:
		mobile_day_message_text.text = _mobile_day_message()

func _layout_mobile_day_actions() -> void:
	if _use_landscape_pixel_day():
		var panel_width = mobile_day_panel.size.x
		var panel_height = mobile_day_panel.size.y
		if panel_width <= 0.0:
			panel_width = maxf(960.0, get_viewport_rect().size.x - 16.0)
		if panel_height <= 0.0:
			panel_height = maxf(560.0, get_viewport_rect().size.y - 16.0)
		for map_rect in [mobile_day_home_map_rect, mobile_day_map_rect]:
			if map_rect != null:
				map_rect.anchor_right = 0.0
				map_rect.position = Vector2(8, 62)
				map_rect.size = Vector2(panel_width - 16.0, panel_height - 220.0)
				map_rect.modulate = Color(0.90, 0.94, 0.96, 0.92)
		var map_position = Vector2(8, 62)
		map_position = Vector2(8, 100)
		var map_size = Vector2(panel_width - 16.0, panel_height - 258.0)
		# Each invisible button follows a landmark painted directly into the scene.
		# Loop 1: entrance, bed, kitchen/laundry, journal desk, bookshelf.
		# Loop 2+: corridor, bed, service cart, records desk, bookshelf.
		var hotspot_rects = [
			Rect2(0.01, 0.05, 0.19, 0.60),
			Rect2(0.20, 0.06, 0.20, 0.64),
			Rect2(0.41, 0.08, 0.22, 0.62),
			Rect2(0.65, 0.08, 0.17, 0.54),
			Rect2(0.82, 0.05, 0.17, 0.63)
		] if not _is_loop2_plus() else [
			Rect2(0.01, 0.05, 0.18, 0.52),
			Rect2(0.19, 0.06, 0.18, 0.51),
			Rect2(0.40, 0.17, 0.17, 0.40),
			Rect2(0.63, 0.17, 0.17, 0.40),
			Rect2(0.82, 0.05, 0.17, 0.52)
		]
		for i in range(mini(mobile_day_buttons.size(), hotspot_rects.size())):
			var hotspot: Rect2 = hotspot_rects[i]
			var button = mobile_day_buttons[i]
			button.custom_minimum_size = Vector2.ZERO
			button.position = map_position + hotspot.position * map_size
			button.size = hotspot.size * map_size
		if mobile_day_message_panel != null:
			mobile_day_message_panel.anchor_right = 0.0
			mobile_day_message_panel.position = Vector2(8, panel_height - 150.0)
			mobile_day_message_panel.size = Vector2(panel_width - 16.0, 142.0)
			_apply_panel_style(mobile_day_message_panel, Color("081923", 0.96), Color("18d8e6"), 0)
		var hud_panel = landscape_day_hud.get("panel")
		if hud_panel != null:
			hud_panel.position = Vector2(8, 8)
			hud_panel.size = Vector2(panel_width - 16.0, 84.0)
		return
	for map_rect in [mobile_day_home_map_rect, mobile_day_map_rect]:
		if map_rect != null:
			map_rect.anchor_right = 1.0
			map_rect.offset_left = 0.0
			map_rect.offset_right = 0.0
			map_rect.offset_top = 0.0
			map_rect.offset_bottom = 790.0
	if mobile_day_message_panel != null:
		mobile_day_message_panel.anchor_right = 1.0
		mobile_day_message_panel.offset_left = 0.0
		mobile_day_message_panel.offset_right = 0.0
		mobile_day_message_panel.offset_top = 792.0
		mobile_day_message_panel.offset_bottom = 1000.0
	var positions = [
		Vector2(170, 82),
		Vector2(500, 178),
		Vector2(92, 306),
		Vector2(58, 520),
		Vector2(486, 526)
	]
	if _is_loop2_plus():
		# walk: corridor, nap: patient room, chores: linen room,
		# notes: lounge, book: library/reading room.
		positions = [
			Vector2(682, 238),
			Vector2(478, 72),
			Vector2(94, 382),
			Vector2(126, 606),
			Vector2(694, 522)
		]
	for i in range(mini(mobile_day_buttons.size(), positions.size())):
		var button = mobile_day_buttons[i]
		var panel_width = mobile_day_panel.size.x
		if panel_width <= 0.0:
			panel_width = maxf(320.0, get_viewport_rect().size.x - 28.0)
		var button_width = maxf(button.size.x, button.custom_minimum_size.x)
		var safe_x = clampf(positions[i].x, 8.0, maxf(8.0, panel_width - button_width - 8.0))
		button.position = Vector2(safe_x, positions[i].y)

func _mobile_day_message() -> String:
	if state == null:
		return ""
	var lines = [
		"残り行動 %d" % state.day_actions_left,
		state.last_message
	]
	if _is_tutorial_loop():
		lines.append("1周目は本棚や記録ノートが日付で解放されます。")
	return "\n".join(lines)

func _sync_event_choice_confirmation_state() -> void:
	if state == null:
		_reset_event_choice_confirmation()
		return
	var confirmation_id = ""
	if state.phase == "event":
		confirmation_id = str(state.current_event.get("id", ""))
	elif ["memory_choice", "final_choice"].has(state.phase):
		confirmation_id = "__%s__" % state.phase
	else:
		_reset_event_choice_confirmation()
		return
	if event_choice_confirm_event_id != "" and event_choice_confirm_event_id != confirmation_id:
		_reset_event_choice_confirmation()

func _reset_event_choice_confirmation() -> void:
	event_choice_confirm_index = -1
	event_choice_confirm_event_id = ""
	event_preview_text_scroll_active = false
	event_preview_scroll_effect = null

func _selected_event_choice() -> Dictionary:
	if state == null or state.phase != "event":
		return {}
	var choices = _ensure_array(state.current_event.get("choices", []))
	if event_choice_confirm_index < 0 or event_choice_confirm_index >= choices.size():
		return {}
	return _ensure_dict(choices[event_choice_confirm_index])

func _event_choice_preview_card() -> Dictionary:
	if state != null and state.phase == "memory_choice" and event_choice_confirm_index >= 0 and event_choice_confirm_index < current_actions.size():
		var memory_action = _ensure_dict(current_actions[event_choice_confirm_index])
		if str(memory_action.get("arg", "")) == "touch":
			return _memory_touch_card()
	var choice = _selected_event_choice()
	for effect_variant in _ensure_array(choice.get("effects", [])):
		var effect = _ensure_dict(effect_variant)
		if str(effect.get("op", "")) != "card_add":
			continue
		var card = director.data.get_card(str(effect.get("card_id", ""))) if director != null else {}
		if not card.is_empty():
			return card
	return {}

func _refresh_event_choice_previews() -> void:
	var choice = _selected_event_choice()
	var card = _event_choice_preview_card()
	var effect_text = _effects_summary(choice.get("effects", []), true) if not choice.is_empty() else ""
	if str(choice.get("goto", "")) == "__open_shop__":
		effect_text = "ショップへ"
	var has_confirmation = not choice.is_empty()
	var confirmation_label = "選択効果："
	if state != null and state.phase == "memory_choice" and event_choice_confirm_index >= 0 and event_choice_confirm_index < current_actions.size():
		var memory_action = _ensure_dict(current_actions[event_choice_confirm_index])
		var memory_choice = director.memory_choice_spec(str(memory_action.get("arg", ""))) if director != null else {}
		var memory_effect_text = _memory_effect_summary(memory_choice)
		if str(memory_action.get("arg", "")) == "touch":
			var touch_card_name = _memory_touch_card_name()
			if touch_card_name != "":
				memory_effect_text += "\n記憶カード：「%s」" % touch_card_name
		effect_text = "%s\n%s\n%s" % [
			str(memory_choice.get("label", memory_action.get("label", "選択"))),
			str(memory_choice.get("subtext", "")),
			memory_effect_text
		]
		has_confirmation = true
		confirmation_label = "選択内容："
	elif state != null and state.phase == "final_choice" and event_choice_confirm_index >= 0 and event_choice_confirm_index < current_actions.size():
		var final_action = _ensure_dict(current_actions[event_choice_confirm_index])
		effect_text = "扉の先を見て、結末を受け入れます。" if str(final_action.get("arg", "")) == "see" else "扉を閉じ、夜明けを見ずに進みます。"
		has_confirmation = true
		confirmation_label = "選択内容："
	for preview_variant in [mobile_event_choice_preview, desktop_event_choice_preview]:
		var preview = _ensure_dict(preview_variant)
		if preview.is_empty():
			continue
		var is_mobile_preview = preview == mobile_event_choice_preview
		var uses_mobile_adventure_surface = _is_portrait_mock_view() or _use_landscape_pixel_story()
		var should_show = has_confirmation and (is_mobile_preview == uses_mobile_adventure_surface)
		preview["panel"].visible = should_show
		if not should_show:
			continue
		preview["effect_label"].text = "%s%s" % [confirmation_label, effect_text]
		var show_preview_card = not card.is_empty()
		preview["card_center"].visible = show_preview_card
		if card.is_empty():
			continue
		var visual = _ensure_dict(preview["visual"])
		_render_card_visual(visual, card, false)
		var compact_landscape_card = is_mobile_preview and _use_landscape_pixel_story()
		preview["card"].custom_minimum_size = Vector2(210, 280) if compact_landscape_card else Vector2(260, 347)
		visual["cost"].add_theme_font_size_override("font_size", 21 if compact_landscape_card else 25)
		visual["name"].add_theme_font_size_override("font_size", 18 if compact_landscape_card else 22)
		visual["type"].add_theme_font_size_override("font_size", 14 if compact_landscape_card else 17)
		visual["effect"].add_theme_font_size_override("normal_font_size", 16 if compact_landscape_card else 19)
		visual["effect"].scroll_active = true
		_style_button(preview["card"], _battle_card_tone(card))

func _select_event_choice_for_preview(index: int) -> bool:
	if state == null or state.phase != "event":
		return false
	var choices = _ensure_array(state.current_event.get("choices", []))
	if index < 0 or index >= choices.size():
		return false
	event_choice_confirm_index = index
	event_choice_confirm_event_id = str(state.current_event.get("id", ""))
	for preview_variant in [mobile_event_choice_preview, desktop_event_choice_preview]:
		var preview = _ensure_dict(preview_variant)
		if preview.is_empty():
			continue
		var effect = _ensure_dict(preview.get("visual", {})).get("effect")
		if effect != null:
			effect.get_v_scroll_bar().value = 0.0
	return true

func _select_adventure_action_for_confirmation(index: int) -> bool:
	if state == null or not ["memory_choice", "final_choice"].has(state.phase):
		return false
	if index < 0 or index >= current_actions.size():
		return false
	event_choice_confirm_index = index
	event_choice_confirm_event_id = "__%s__" % state.phase
	return true

func _event_choice_requires_confirmation(index: int) -> bool:
	if state == null or state.phase != "event":
		return false
	var choices = _ensure_array(state.current_event.get("choices", []))
	if index < 0 or index >= choices.size():
		return false
	var choice = _ensure_dict(choices[index])
	if _repeat_run_assist_active() and _current_event_is_seen_repeat():
		return false
	return not _ensure_array(choice.get("effects", [])).is_empty() or str(choice.get("goto", "")) != ""

func _on_action_hovered(index: int) -> void:
	if _is_portrait_mock_view() or index < 0 or index >= current_actions.size():
		return
	var item = _ensure_dict(current_actions[index])
	_play_se("se_ui_hover", -7.0, 0.025)
	if str(item.get("cmd", "")) != "event_choice":
		return
	if _select_event_choice_for_preview(int(item.get("arg", "-1"))):
		_refresh_event_choice_previews()
		_position_desktop_event_choice_preview(index)

func _on_action_unhovered(index: int) -> void:
	if _is_portrait_mock_view() or state == null or state.phase != "event":
		return
	if index < 0 or index >= current_actions.size():
		return
	var item = _ensure_dict(current_actions[index])
	if str(item.get("cmd", "")) != "event_choice":
		return
	if event_choice_confirm_index == int(item.get("arg", "-1")):
		_reset_event_choice_confirmation()
		_refresh_event_choice_previews()

func _position_desktop_event_choice_preview(action_index: int) -> void:
	if desktop_event_choice_preview.is_empty() or action_index < 0 or action_index >= action_buttons.size():
		return
	var panel = desktop_event_choice_preview.get("panel")
	var button = action_buttons[action_index]
	if panel == null or button == null:
		return
	var viewport_size = get_viewport_rect().size
	var button_rect = button.get_global_rect()
	var popup_size = Vector2(maxf(330.0, panel.size.x), maxf(460.0, panel.size.y))
	var popup_x = button_rect.end.x + 12.0
	if popup_x + popup_size.x > viewport_size.x - 12.0:
		popup_x = button_rect.position.x - popup_size.x - 12.0
	popup_x = clampf(popup_x, 12.0, maxf(12.0, viewport_size.x - popup_size.x - 12.0))
	var popup_y = clampf(button_rect.position.y - 90.0, 12.0, maxf(12.0, viewport_size.y - popup_size.y - 12.0))
	panel.position = Vector2(popup_x, popup_y) - global_position

func _on_event_preview_effect_gui_input(event: InputEvent, effect) -> void:
	var pressed = (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventScreenTouch and event.pressed)
	if not pressed:
		return
	event_preview_text_scroll_active = true
	event_preview_scroll_effect = effect
	event_preview_text_scroll_start_pointer = get_viewport().get_mouse_position()
	event_preview_text_scroll_start_value = effect.get_v_scroll_bar().value
	effect.accept_event()

func _update_event_preview_text_scroll(pointer_position: Vector2) -> void:
	if event_preview_scroll_effect == null:
		return
	event_preview_scroll_effect.get_v_scroll_bar().value = event_preview_text_scroll_start_value + event_preview_text_scroll_start_pointer.y - pointer_position.y

func _render_mobile_adventure() -> void:
	if mobile_adv_panel == null:
		return
	var landscape_pixel = _use_landscape_pixel_story()
	var active = (_is_portrait_mock_view() or landscape_pixel) and state != null and ["event", "memory_choice", "final_choice", "ended"].has(state.phase)
	if not active:
		_hide_landscape_pixel_hud(landscape_adv_hud)
		for button in mobile_adv_choice_buttons:
			button.visible = false
		return
	if landscape_pixel:
		var phase_title = {"event": "EVENT", "memory_choice": "MEMORY", "final_choice": "FINAL CHOICE", "ended": "ENDING"}.get(state.phase, "STORY")
		_update_landscape_pixel_hud(landscape_adv_hud, "%s // %s" % [phase_title, _scene_title()])
		mobile_adv_panel.custom_minimum_size = Vector2(0, maxf(560.0, get_viewport_rect().size.y - 16.0))
		_apply_panel_style(mobile_adv_panel, Color("081923", 0.96), Color("18d8e6"), 0)
		mobile_adv_title_label.add_theme_font_size_override("font_size", 22)
		mobile_adv_body_text.add_theme_font_size_override("normal_font_size", 22)
	else:
		_hide_landscape_pixel_hud(landscape_adv_hud)
	if mobile_adv_title_label != null:
		mobile_adv_title_label.visible = not landscape_pixel
		mobile_adv_title_label.text = _scene_title()
	if mobile_adv_body_text != null:
		mobile_adv_body_text.text = _mobile_adventure_body()
		mobile_adv_body_text.custom_minimum_size = Vector2(0, 80 if landscape_pixel and event_choice_confirm_index >= 0 else 170)
	for i in range(mobile_adv_choice_buttons.size()):
		var button = mobile_adv_choice_buttons[i]
		if i >= current_actions.size():
			button.visible = false
			continue
		var item = _ensure_dict(current_actions[i])
		var action_label = str(item.get("label", "選択"))
		var is_cancel_action = str(item.get("cmd", "")) == "cancel_day_action"
		var is_selected = ["event", "memory_choice", "final_choice"].has(state.phase) and i == event_choice_confirm_index
		if landscape_pixel:
			if is_cancel_action:
				button.text = "◀ 戻る　%s" % action_label
			elif is_selected:
				button.text = "✓ 選択中　%s" % action_label
			else:
				button.text = action_label
		else:
			button.text = action_label
		button.icon = _action_button_texture(item)
		var icon_max_width = int(item.get("icon_max_width", 0))
		button.remove_theme_constant_override("icon_max_width")
		if icon_max_width > 0:
			button.add_theme_constant_override("icon_max_width", icon_max_width)
		button.expand_icon = false
		button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if str(item.get("cmd", "")) == "memory" else CanvasItem.TEXTURE_FILTER_NEAREST
		button.disabled = bool(item.get("disabled", false))
		button.tooltip_text = str(item.get("tooltip", ""))
		button.visible = true
		_style_button(button, "memory" if is_selected else str(item.get("tone", "event")))
		button.add_theme_font_size_override("font_size", 18)
	_configure_choice_rows(mobile_adv_choice_buttons, mobile_adv_choice_rows, mini(current_actions.size(), mobile_adv_choice_buttons.size()))

func _mobile_adventure_body() -> String:
	if state == null or director == null:
		return ""
	_sync_story_paginator()
	if _story_pagination_active():
		return story_paginator.current_text()
	match state.phase:
		"event":
			return director.narrative_text()
		"memory_choice":
			return _memory_choice_detail_text()
		"final_choice":
			return state.last_message
		"ended":
			return "%s\n\n結末本文\n\n%s" % [_ending_result_detail(), state.ending_text]
	return state.last_message

func _render_mobile_night_map() -> void:
	if mobile_night_panel == null:
		return
	var landscape_pixel = _use_landscape_pixel_night_map()
	var active = (_is_portrait_mock_view() or landscape_pixel) and state != null and state.phase == "night_map"
	if not active:
		_hide_landscape_pixel_hud(landscape_night_hud)
		for button in mobile_night_buttons:
			button.visible = false
		for line in mobile_night_lines:
			line.visible = false
		return
	if landscape_pixel:
		_update_landscape_pixel_hud(landscape_night_hud, "NIGHT // 夢路")
		var hud_panel = landscape_night_hud.get("panel")
		if hud_panel != null:
			hud_panel.position = Vector2(8, 8)
			var panel_width = maxf(maxf(960.0, get_viewport_rect().size.x - 16.0), mobile_night_panel.size.x)
			hud_panel.size = Vector2(panel_width - 16.0, 108.0)
	else:
		_hide_landscape_pixel_hud(landscape_night_hud)
	var nodes = state.night_nodes
	var positions = {}
	var max_depth = 0
	var lanes_by_depth = {}
	for i in range(nodes.size()):
		var node = _ensure_dict(nodes[i])
		var depth = int(node.get("depth", i))
		max_depth = maxi(max_depth, depth)
		if not lanes_by_depth.has(depth):
			lanes_by_depth[depth] = []
		lanes_by_depth[depth].append(i)
	for depth_key in lanes_by_depth.keys():
		var list = _ensure_array(lanes_by_depth[depth_key])
		list.sort_custom(func(a, b): return int(_ensure_dict(nodes[int(a)]).get("lane", int(a))) < int(_ensure_dict(nodes[int(b)]).get("lane", int(b))))
		lanes_by_depth[depth_key] = list
	if mobile_night_scroll != null and mobile_night_canvas != null:
		if landscape_pixel:
			var viewport_width = maxf(960.0, mobile_night_scroll.size.x)
			var canvas_width = maxf(viewport_width * 1.55, 240.0 + float(max_depth) * 170.0)
			var canvas_height = maxf(560.0, mobile_night_panel.size.y)
			mobile_night_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
			mobile_night_canvas.custom_minimum_size = Vector2(canvas_width, canvas_height)
			mobile_night_canvas.size = Vector2(canvas_width, canvas_height)
		else:
			mobile_night_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			mobile_night_canvas.custom_minimum_size = Vector2(maxf(720.0, mobile_night_scroll.size.x), 1500.0)
			mobile_night_canvas.size = mobile_night_canvas.custom_minimum_size
	for i in range(nodes.size()):
		var node = _ensure_dict(nodes[i])
		var depth = int(node.get("depth", i))
		var lane_list = _ensure_array(lanes_by_depth.get(depth, [i]))
		var lane_index = maxi(0, lane_list.find(i))
		positions[i] = _mobile_night_node_position(depth, max_depth, lane_index, lane_list.size())
	_render_mobile_night_buttons(nodes, positions)
	_render_mobile_night_lines(nodes, positions)
	var available = _available_route_indices()
	var focus_index = int(available[0]) if not available.is_empty() else -1
	if landscape_pixel and focus_index != mobile_night_last_focus_index:
		mobile_night_last_focus_index = focus_index
		call_deferred("_scroll_mobile_night_to_index", focus_index)

func _mobile_night_node_position(depth: int, max_depth: int, lane_index: int, lane_count: int) -> Vector2:
	if _use_landscape_pixel_night_map():
		var panel_width = maxf(960.0, mobile_night_canvas.size.x if mobile_night_canvas != null else mobile_night_panel.size.x)
		var panel_height = maxf(560.0, mobile_night_panel.size.y)
		var node_size = Vector2(132, 116)
		var depth_t = float(depth) / float(maxi(1, max_depth))
		var x = lerpf(84.0, panel_width - node_size.x - 84.0, depth_t)
		var centers = [0.5]
		match lane_count:
			2:
				centers = [0.34, 0.66]
			3:
				centers = [0.22, 0.50, 0.78]
			_:
				if lane_count >= 4:
					centers = [0.14, 0.38, 0.62, 0.86]
		var center_ratio = float(centers[clampi(lane_index, 0, centers.size() - 1)])
		var map_top = 124.0
		var map_bottom = panel_height - 30.0
		return Vector2(x, lerpf(map_top, map_bottom, center_ratio) - node_size.y * 0.5)
	var t = float(depth) / float(maxi(1, max_depth))
	var y = lerpf(1340.0, 70.0, t)
	var viewport_width = get_viewport_rect().size.x
	var panel_width = maxf(maxf(720.0, viewport_width - 48.0), mobile_night_panel.size.x if mobile_night_panel != null else 720.0)
	var button_width = MOBILE_NIGHT_NODE_SIZE.x
	var centers = [0.5]
	match lane_count:
		2:
			centers = [0.36, 0.64]
		3:
			centers = [0.25, 0.50, 0.75]
		_:
			if lane_count >= 4:
				centers = [0.18, 0.39, 0.61, 0.82]
	var center_ratio = float(centers[clampi(lane_index, 0, centers.size() - 1)])
	return Vector2(panel_width * center_ratio - button_width * 0.5, y)

func _render_mobile_night_lines(nodes: Array, positions: Dictionary) -> void:
	var available = _available_route_indices()
	var current_location = _night_current_location_index()
	for line in mobile_night_lines:
		line.visible = false
		line.width = 2.0 if _use_landscape_pixel_night_map() else 10.0
	var edges = []
	for i in range(nodes.size()):
		var node = _ensure_dict(nodes[i])
		for next_variant in _ensure_array(node.get("next", [])):
			var next_index = int(next_variant)
			if not positions.has(i) or not positions.has(next_index):
				continue
			var next_node = _ensure_dict(nodes[next_index])
			var from_passed = bool(node.get("visited", false)) or bool(node.get("cleared", false))
			var to_passed = bool(next_node.get("visited", false)) or bool(next_node.get("cleared", false))
			var route_state = 2 if i == current_location and available.has(next_index) else (1 if from_passed and to_passed else 0)
			edges.append({"from": i, "to": next_index, "state": route_state})
	edges.sort_custom(func(a, b): return int(a.get("state", 0)) < int(b.get("state", 0)))
	var line_index = 0
	for edge_variant in edges:
		if line_index >= mobile_night_lines.size():
			break
		var edge = _ensure_dict(edge_variant)
		var from_index = int(edge.get("from", -1))
		var next_index = int(edge.get("to", -1))
		var route_state = int(edge.get("state", 0))
		var line = mobile_night_lines[line_index]
		line.clear_points()
		var from_half = mobile_night_buttons[from_index].size * 0.5 if from_index < mobile_night_buttons.size() else Vector2(84, 75)
		var to_half = mobile_night_buttons[next_index].size * 0.5 if next_index < mobile_night_buttons.size() else Vector2(84, 75)
		var from_center = _ensure_vec2(positions[from_index]) + from_half
		var to_center = _ensure_vec2(positions[next_index]) + to_half
		line.add_point(_night_line_rect_edge(from_center, to_center, from_half))
		line.add_point(_night_line_rect_edge(to_center, from_center, to_half))
		line.default_color = NIGHT_ROUTE_AVAILABLE_COLOR if route_state == 2 else (NIGHT_ROUTE_PASSED_COLOR if route_state == 1 else NIGHT_ROUTE_FUTURE_COLOR)
		if _use_landscape_pixel_night_map():
			line.width = 4.0 if route_state == 2 else (3.0 if route_state == 1 else 2.0)
		line.visible = true
		line_index += 1

func _night_line_rect_edge(center: Vector2, target: Vector2, half_size: Vector2) -> Vector2:
	var direction = target - center
	if direction.length_squared() <= 0.001:
		return center
	var x_scale = INF if absf(direction.x) <= 0.001 else half_size.x / absf(direction.x)
	var y_scale = INF if absf(direction.y) <= 0.001 else half_size.y / absf(direction.y)
	return center + direction * minf(x_scale, y_scale)

func _render_mobile_night_buttons(nodes: Array, positions: Dictionary) -> void:
	var available = _available_route_indices()
	var current_location = _night_current_location_index()
	for i in range(mobile_night_buttons.size()):
		var button = mobile_night_buttons[i]
		if i >= nodes.size() or not positions.has(i):
			button.visible = false
			continue
		var node = _ensure_dict(nodes[i])
		var enabled = available.has(i)
		var visual = _route_node_visual(i, node)
		var button_visual = _ensure_dict(mobile_night_button_visuals[i])
		if _use_landscape_pixel_night_map():
			button.custom_minimum_size = Vector2(132, 116)
			button.size = Vector2(132, 116)
			button_visual["label"].visible = true
			var node_label = str(node.get("label", _route_node_short_label(node)))
			if i == current_location:
				button_visual["label"].text = "◆ 現在地\n%s" % node_label
			elif enabled:
				button_visual["label"].text = "▶ 移動可能\n%s" % node_label
			elif bool(node.get("visited", false)) or bool(node.get("cleared", false)):
				button_visual["label"].text = "✓ 通過済み\n%s" % node_label
			else:
				button_visual["label"].text = node_label
			button_visual["label"].vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			button_visual["label"].add_theme_font_size_override("font_size", 13)
		else:
			button.custom_minimum_size = MOBILE_NIGHT_NODE_SIZE
			button.size = MOBILE_NIGHT_NODE_SIZE
			button_visual["label"].visible = false
		button.position = _ensure_vec2(positions[i])
		button_visual["icon"].texture = _load_image_texture(_route_node_image_path(node))
		button_visual["icon"].texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var passed = bool(node.get("visited", false)) or bool(node.get("cleared", false))
		var node_color = NIGHT_NODE_CURRENT_COLOR if i == current_location else (NIGHT_NODE_AVAILABLE_COLOR if enabled else (NIGHT_NODE_PASSED_COLOR if passed else NIGHT_NODE_FUTURE_COLOR))
		button_visual["icon"].modulate = node_color
		button_visual["label"].modulate = node_color
		button.disabled = not enabled
		button.visible = true
		button.set_meta("route_index", i)
		button.add_theme_font_size_override("font_size", 18)
		_apply_route_button_style(button, visual["fill"], visual["edge"])
		if _use_landscape_pixel_night_map():
			_apply_landscape_night_node_style(button, visual["edge"], enabled)

func _scroll_mobile_night_to_index(index: int) -> void:
	if mobile_night_scroll == null or index < 0 or index >= mobile_night_buttons.size():
		return
	var button = mobile_night_buttons[index]
	var target_center = button.position.x + button.size.x * 0.5
	# Keep the current node and a useful stretch of travelled route on screen,
	# while still placing the next choices in the direction of travel.
	mobile_night_scroll.scroll_horizontal = maxi(0, roundi(target_center - mobile_night_scroll.size.x * 0.58))

func _on_mobile_night_scroll_gui_input(event: InputEvent) -> void:
	if mobile_night_scroll == null:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			mobile_night_scroll.scroll_horizontal += 120
			mobile_night_scroll.accept_event()
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			mobile_night_scroll.scroll_horizontal -= 120
			mobile_night_scroll.accept_event()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				mobile_night_scroll_dragging = true
				mobile_night_scroll_drag_moved = false
				mobile_night_scroll_drag_start_pointer = event.global_position if not event.global_position.is_zero_approx() else event.position
				mobile_night_scroll_drag_start_value = mobile_night_scroll.scroll_horizontal
			else:
				mobile_night_scroll_dragging = false
				mobile_night_scroll.mouse_default_cursor_shape = Control.CURSOR_ARROW
	elif event is InputEventMouseMotion and mobile_night_scroll_dragging:
		var pointer_position = event.global_position if not event.global_position.is_zero_approx() else event.position
		var drag_delta = pointer_position.x - mobile_night_scroll_drag_start_pointer.x
		if absf(drag_delta) >= MOBILE_NIGHT_SCROLL_DRAG_THRESHOLD:
			mobile_night_scroll_drag_moved = true
			mobile_night_scroll.scroll_horizontal = _night_scroll_drag_target(mobile_night_scroll_drag_start_value, mobile_night_scroll_drag_start_pointer.x, pointer_position.x)
			mobile_night_scroll.mouse_default_cursor_shape = Control.CURSOR_DRAG
			mobile_night_scroll.accept_event()
	elif event is InputEventScreenTouch:
		if event.pressed and (mobile_night_scroll_touch_index < 0 or event.index == mobile_night_scroll_touch_index):
			mobile_night_scroll_touch_index = event.index
			mobile_night_scroll_drag_moved = false
			mobile_night_scroll_touch_start_pointer = event.position
			mobile_night_scroll_touch_start_value = mobile_night_scroll.scroll_horizontal
		elif event.index == mobile_night_scroll_touch_index:
			mobile_night_scroll_touch_index = -1
	elif event is InputEventScreenDrag and event.index == mobile_night_scroll_touch_index:
		var drag_delta = event.position.x - mobile_night_scroll_touch_start_pointer.x
		if absf(drag_delta) >= MOBILE_NIGHT_SCROLL_DRAG_THRESHOLD:
			mobile_night_scroll_drag_moved = true
			mobile_night_scroll.scroll_horizontal = _night_scroll_drag_target(mobile_night_scroll_touch_start_value, mobile_night_scroll_touch_start_pointer.x, event.position.x)
			mobile_night_scroll.accept_event()

func _night_scroll_drag_target(start_scroll: int, start_pointer_x: float, current_pointer_x: float) -> int:
	return maxi(0, start_scroll - roundi(current_pointer_x - start_pointer_x))

func _render_mobile_battle() -> void:
	if mobile_battle_panel == null:
		return
	var active = (_is_portrait_mock_view() or _use_landscape_pixel_battle()) and state != null and state.phase == "battle"
	if not active:
		if landscape_battle_top_bar != null:
			landscape_battle_top_bar.visible = false
		if landscape_battle_bottom_dock != null:
			landscape_battle_bottom_dock.visible = false
		mobile_battle_selected_card_index = -1
		for button in mobile_battle_enemy_buttons:
			button.visible = false
		for button in mobile_battle_card_buttons:
			button.visible = false
		if mobile_battle_end_turn_button != null:
			mobile_battle_end_turn_button.visible = false
		for control in [mobile_battle_energy_label, mobile_battle_draw_pile_button, mobile_battle_discard_pile_button, mobile_battle_exhaust_pile_button]:
			if control != null:
				control.visible = false
		for control in [mobile_battle_player_hp_bar, mobile_battle_player_hp_label, mobile_battle_player_block_panel, mobile_battle_status_flow, mobile_battle_status_detail_panel]:
			if control != null:
				control.visible = false
		return
	_render_mobile_battle_enemies()
	_render_mobile_battle_cards()
	if landscape_battle_top_bar != null:
		landscape_battle_top_bar.visible = _use_landscape_pixel_battle()
	if landscape_battle_bottom_dock != null:
		landscape_battle_bottom_dock.visible = _use_landscape_pixel_battle()
	if landscape_battle_title_label != null:
		var alive_enemy_count = 0
		for enemy_state_variant in _battle_enemies():
			var enemy_state = _ensure_dict(enemy_state_variant)
			if bool(enemy_state.get("alive", true)) and int(enemy_state.get("hp", 0)) > 0:
				alive_enemy_count += 1
		landscape_battle_title_label.text = "BATTLE // %s" % (_battle_enemy_group_label() if alive_enemy_count <= 1 else "敵編成 ×%d" % alive_enemy_count)
	if landscape_battle_resource_label != null:
		landscape_battle_resource_label.text = "HP %d/%d   ◆ MP %d   ◉ 逆流 %d/100   ↻ %d" % [
			state.hp,
			state.max_hp,
			state.mp,
			state.st,
			state.backflow_total_count
		]
	if landscape_battle_meta_label != null:
		landscape_battle_meta_label.text = "LOOP %d  DAY %d" % [_display_loop_number(), state.day]
	if not landscape_battle_resource_values.is_empty():
		landscape_battle_resource_values["hp"].text = "%d/%d" % [state.hp, state.max_hp]
		landscape_battle_resource_values["mp"].text = str(state.mp)
		landscape_battle_resource_values["backflow"].text = "%d/100" % state.st
		landscape_battle_resource_values["count"].text = str(state.backflow_total_count)
	if landscape_battle_distortion_icon != null:
		landscape_battle_distortion_icon.texture = _distortion_icon_texture()
		landscape_battle_distortion_icon.tooltip_text = _distortion_icon_tooltip()
	_refresh_landscape_relic_strip(landscape_battle_relic_flow, 48)
	_layout_mobile_battle_elements()
	if mobile_battle_end_turn_button != null:
		mobile_battle_end_turn_button.visible = true
		mobile_battle_end_turn_button.disabled = false
	for control in [mobile_battle_energy_label, mobile_battle_draw_pile_button, mobile_battle_discard_pile_button, mobile_battle_exhaust_pile_button]:
		if control != null:
			control.visible = true
	for control in [mobile_battle_player_hp_bar, mobile_battle_player_hp_label, mobile_battle_status_flow]:
		if control != null:
			control.visible = true
	if _use_landscape_pixel_battle():
		if mobile_battle_player_hp_bar != null:
			mobile_battle_player_hp_bar.visible = false
		if mobile_battle_player_hp_label != null:
			mobile_battle_player_hp_label.visible = false

func _layout_mobile_battle_elements() -> void:
	if mobile_battle_panel == null:
		return
	var panel_width = mobile_battle_panel.size.x
	if panel_width <= 0.0:
		return
	if _use_landscape_pixel_battle():
		_layout_landscape_pixel_battle_elements(panel_width, mobile_battle_panel.size.y)
		return
	var enemy_width = 220.0
	var enemy_gap = 12.0
	var front_buttons = []
	var back_buttons = []
	for slot_index in range(mobile_battle_enemy_buttons.size()):
		var enemy_button = mobile_battle_enemy_buttons[slot_index]
		enemy_button.scale = Vector2.ONE
		enemy_button.z_index = 0
		if not enemy_button.visible:
			continue
		if slot_index < 3:
			front_buttons.append(enemy_button)
		else:
			back_buttons.append(enemy_button)
	_layout_mobile_enemy_row(back_buttons, panel_width, enemy_width, enemy_gap, 20.0, false)
	_layout_mobile_enemy_row(front_buttons, panel_width, enemy_width, enemy_gap, 260.0, true)

	var visible_cards = []
	for card_button in mobile_battle_card_buttons:
		if card_button.visible:
			visible_cards.append(card_button)
	var card_width = 150.0
	var card_side_inset = 18.0
	var card_step = 0.0
	if visible_cards.size() > 1:
		card_step = minf(112.0, (panel_width - card_side_inset * 2.0 - card_width) / float(visible_cards.size() - 1))
	var cards_width = card_width + card_step * maxf(0.0, float(visible_cards.size() - 1))
	var card_start_x = (panel_width - cards_width) * 0.5
	var card_center_index = float(visible_cards.size() - 1) * 0.5
	for card_index in range(visible_cards.size()):
		var card_button = visible_cards[card_index]
		if mobile_battle_drag_active and card_button == mobile_battle_card_buttons[mobile_battle_drag_button_index]:
			continue
		var button_index = mobile_battle_card_buttons.find(card_button)
		var selected = button_index == mobile_battle_selected_card_index
		_apply_mobile_battle_card_focus_style(button_index, selected)
		if selected:
			card_button.position = Vector2((panel_width - card_button.size.x) * 0.5, 408.0)
			card_button.rotation = 0.0
			continue
		var center_offset = float(card_index) - card_center_index
		card_button.position = Vector2(card_start_x + float(card_index) * card_step, 570.0 + absf(center_offset) * 8.0)
		card_button.rotation_degrees = center_offset * 5.5
	if mobile_battle_drag_hint != null:
		mobile_battle_drag_hint.position.x = 0.0
		mobile_battle_drag_hint.position.y = 532.0
		mobile_battle_drag_hint.size.x = panel_width
		mobile_battle_drag_hint.text = "カード全体を敵／自分欄へドラッグ　｜　外側タップで戻る" if mobile_battle_selected_card_index >= 0 else "タップで拡大　｜　拡大したカードを敵／自分欄へドラッグ"
	if mobile_battle_card_focus_scrim != null:
		mobile_battle_card_focus_scrim.position = Vector2.ZERO
		mobile_battle_card_focus_scrim.size = mobile_battle_panel.size
		mobile_battle_card_focus_scrim.visible = mobile_battle_selected_card_index >= 0
	if mobile_battle_player_drop_zone != null:
		mobile_battle_player_drop_zone.position = Vector2(0, 812)
		mobile_battle_player_drop_zone.size = Vector2(panel_width, 128)
	if mobile_battle_energy_label != null:
		mobile_battle_energy_label.position = Vector2(12.0, 842.0)
	if mobile_battle_draw_pile_button != null:
		mobile_battle_draw_pile_button.position = Vector2(102.0, 842.0)
	if mobile_battle_end_turn_button != null:
		mobile_battle_end_turn_button.position = Vector2(panel_width - mobile_battle_end_turn_button.size.x - 12.0, 812.0)
	if mobile_battle_discard_pile_button != null:
		mobile_battle_discard_pile_button.position = Vector2(panel_width - 154.0, 872.0)
	if mobile_battle_exhaust_pile_button != null:
		mobile_battle_exhaust_pile_button.position = Vector2(panel_width - 80.0, 872.0)
	var center_left = 184.0
	var center_right = panel_width - 166.0
	var center_width = maxf(150.0, center_right - center_left)
	var player_block_visible = mobile_battle_player_block_panel != null and mobile_battle_player_block_panel.visible
	var block_pill_width = 74.0 if player_block_visible else 0.0
	var hp_width = center_width - block_pill_width - (6.0 if player_block_visible else 0.0)
	if mobile_battle_player_hp_bar != null:
		mobile_battle_player_hp_bar.position = Vector2(center_left, 812.0)
		mobile_battle_player_hp_bar.size = Vector2(hp_width, 26.0)
	if mobile_battle_player_hp_label != null:
		mobile_battle_player_hp_label.position = Vector2(center_left, 812.0)
		mobile_battle_player_hp_label.size = Vector2(hp_width, 26.0)
	if mobile_battle_player_block_panel != null:
		mobile_battle_player_block_panel.position = Vector2(center_left + hp_width + 6.0, 812.0)
		mobile_battle_player_block_panel.size = Vector2(block_pill_width, 26.0)
	if mobile_battle_status_flow != null:
		mobile_battle_status_flow.position = Vector2(center_left, 844.0)
		mobile_battle_status_flow.size = Vector2(center_width, 46.0)
	if mobile_battle_status_detail_panel != null:
		mobile_battle_status_detail_panel.position = Vector2((panel_width - 460.0) * 0.5, 680.0)
		mobile_battle_status_detail_panel.size = Vector2(460.0, 88.0)

func _layout_landscape_pixel_battle_elements(panel_width: float, panel_height: float) -> void:
	var back_buttons = []
	var front_buttons = []
	for slot_index in range(mobile_battle_enemy_buttons.size()):
		var enemy_button = mobile_battle_enemy_buttons[slot_index]
		if not enemy_button.visible:
			continue
		enemy_button.rotation = 0.0
		if slot_index < 3:
			enemy_button.z_index = 2
			front_buttons.append(enemy_button)
		else:
			enemy_button.z_index = 1
			back_buttons.append(enemy_button)
	var has_back_row = not back_buttons.is_empty()
	var front_scale = 0.72 if has_back_row else 1.0 if front_buttons.size() <= 2 else 0.94
	if has_back_row:
		_layout_landscape_pixel_enemy_row(back_buttons, panel_width, 122.0, 0.62)
	_layout_landscape_pixel_enemy_row(front_buttons, panel_width, 238.0 if has_back_row else 154.0, front_scale)

	var visible_cards = []
	for card_button in mobile_battle_card_buttons:
		if card_button.visible:
			visible_cards.append(card_button)
	var card_width = 165.0
	var hand_left = 250.0
	var hand_right = panel_width - 250.0
	var hand_width = maxf(card_width, hand_right - hand_left)
	var card_step = card_width + 8.0
	if visible_cards.size() > 1:
		card_step = minf(card_step, (hand_width - card_width) / float(visible_cards.size() - 1))
	var card_row_width = card_width + card_step * float(maxi(0, visible_cards.size() - 1))
	var card_start_x = hand_left + (hand_width - card_row_width) * 0.5
	var card_y = maxf(370.0, panel_height - 240.0)
	for card_index in range(visible_cards.size()):
		var card_button = visible_cards[card_index]
		if mobile_battle_drag_active and card_button == mobile_battle_card_buttons[mobile_battle_drag_button_index]:
			continue
		var button_index = mobile_battle_card_buttons.find(card_button)
		var selected = button_index == mobile_battle_selected_card_index
		_apply_mobile_battle_card_focus_style(button_index, selected)
		card_button.scale = Vector2.ONE
		if selected:
			card_button.position = Vector2((panel_width - card_button.size.x) * 0.5, maxf(88.0, card_y - 178.0))
			card_button.rotation = 0.0
		else:
			card_button.position = Vector2(card_start_x + float(card_index) * card_step, card_y)
			card_button.rotation = 0.0

	if landscape_battle_bottom_dock != null:
		landscape_battle_bottom_dock.position = Vector2(0.0, card_y + 16.0)
		landscape_battle_bottom_dock.size = Vector2(panel_width, panel_height - card_y - 16.0)
	if landscape_battle_top_bar != null:
		landscape_battle_top_bar.position = Vector2(0, 0)
		landscape_battle_top_bar.size = Vector2(panel_width, 96.0)
	if mobile_battle_drag_hint != null:
		mobile_battle_drag_hint.position = Vector2(0, card_y - 24.0)
		mobile_battle_drag_hint.size = Vector2(panel_width, 28)
		mobile_battle_drag_hint.text = "" if mobile_battle_selected_card_index < 0 else "敵／自分へドラッグ　｜　外側タップで戻る"
		mobile_battle_drag_hint.add_theme_font_size_override("font_size", 14)
	if mobile_battle_card_focus_scrim != null:
		mobile_battle_card_focus_scrim.position = Vector2.ZERO
		mobile_battle_card_focus_scrim.size = mobile_battle_panel.size
		mobile_battle_card_focus_scrim.visible = mobile_battle_selected_card_index >= 0
	if mobile_battle_player_drop_zone != null:
		mobile_battle_player_drop_zone.position = Vector2(0, card_y - 8.0)
		mobile_battle_player_drop_zone.size = Vector2(panel_width, panel_height - card_y + 8.0)
	if mobile_battle_energy_label != null:
		mobile_battle_energy_label.position = Vector2(22.0, card_y + 28.0)
		mobile_battle_energy_label.size = Vector2(104.0, 102.0)
	if mobile_battle_draw_pile_button != null:
		mobile_battle_draw_pile_button.position = Vector2(22.0, card_y + 136.0)
		mobile_battle_draw_pile_button.size = Vector2(104.0, 66.0)
	if mobile_battle_end_turn_button != null:
		mobile_battle_end_turn_button.position = Vector2(panel_width - 154.0, card_y + 28.0)
		mobile_battle_end_turn_button.size = Vector2(132.0, 82.0)
	if mobile_battle_discard_pile_button != null:
		mobile_battle_discard_pile_button.position = Vector2(panel_width - 166.0, card_y + 118.0)
		mobile_battle_discard_pile_button.size = Vector2(72.0, 66.0)
	if mobile_battle_exhaust_pile_button != null:
		mobile_battle_exhaust_pile_button.position = Vector2(panel_width - 86.0, card_y + 118.0)
		mobile_battle_exhaust_pile_button.size = Vector2(72.0, 66.0)
	var center_left = 18.0
	var center_width = 194.0
	var player_block_visible = mobile_battle_player_block_panel != null and mobile_battle_player_block_panel.visible
	if mobile_battle_player_block_panel != null:
		mobile_battle_player_block_panel.position = Vector2(52.0, card_y + 184.0)
		mobile_battle_player_block_panel.size = Vector2(74.0 if player_block_visible else 0.0, 26.0)
	if mobile_battle_status_flow != null:
		mobile_battle_status_flow.position = Vector2(center_left, card_y + 184.0)
		mobile_battle_status_flow.size = Vector2(center_width, 46.0)
	if mobile_battle_status_detail_panel != null:
		mobile_battle_status_detail_panel.position = Vector2((panel_width - 460.0) * 0.5, card_y - 112.0)
		mobile_battle_status_detail_panel.size = Vector2(460.0, 78.0)

func _layout_landscape_pixel_enemy_row(buttons: Array, panel_width: float, y: float, display_scale: float) -> void:
	if buttons.is_empty():
		return
	var display_width = 230.0 * display_scale
	var gap = 54.0
	var row_width = display_width * float(buttons.size()) + gap * float(maxi(0, buttons.size() - 1))
	var start_x = (panel_width - row_width) * 0.5
	for index in range(buttons.size()):
		var button = buttons[index]
		button.scale = Vector2(display_scale, display_scale)
		button.custom_minimum_size = Vector2(230, 245)
		button.size = Vector2(230, 245)
		button.position = Vector2(start_x + float(index) * (display_width + gap), y)
		_apply_landscape_enemy_visual(button)

func _apply_landscape_enemy_visual(button: Button) -> void:
	var slot_index = mobile_battle_enemy_buttons.find(button)
	if slot_index < 0 or slot_index >= mobile_battle_enemy_visuals.size():
		return
	var visual = _ensure_dict(mobile_battle_enemy_visuals[slot_index])
	visual["image"].position = Vector2(-17, -18)
	visual["image"].size = Vector2(264, 208)
	visual["name"].visible = false
	visual["hp_bar"].position = Vector2(28, 184)
	visual["hp_bar"].size = Vector2(174, 15)
	visual["hp"].position = Vector2(28, 162)
	visual["hp"].size = Vector2(174, 22)
	visual["hp"].add_theme_font_size_override("font_size", 17)
	visual["block_panel"].position = Vector2(158, 202)
	visual["intent_icon"].position = Vector2(66, 206)
	visual["intent_icon"].size = Vector2(26, 26)
	visual["intent"].position = Vector2(94, 204)
	visual["intent"].size = Vector2(92, 30)
	visual["intent"].add_theme_font_size_override("font_size", 16)
	var status_column = visual["status_buttons"][0].get_parent() if not visual["status_buttons"].is_empty() else null
	if status_column != null:
		status_column.position = Vector2(2, 18)

func _apply_mobile_battle_card_focus_style(button_index: int, selected: bool) -> void:
	if button_index < 0 or button_index >= mobile_battle_card_buttons.size():
		return
	var button = mobile_battle_card_buttons[button_index]
	var normal_size = Vector2(165, 220) if _use_landscape_pixel_battle() else Vector2(150, 200)
	button.custom_minimum_size = Vector2(280, 373) if selected else normal_size
	button.size = Vector2(280, 373) if selected else normal_size
	button.pivot_offset = button.size * 0.5
	button.z_index = 60 if selected else 0
	button.modulate = Color.WHITE if selected or mobile_battle_selected_card_index < 0 else Color(0.66, 0.66, 0.70, 0.82)
	var visual = _ensure_dict(mobile_battle_card_visuals[button_index]) if button_index < mobile_battle_card_visuals.size() else {}
	if visual.is_empty():
		return
	var pixel_selection = visual.get("pixel_selection")
	if pixel_selection != null:
		pixel_selection.visible = selected and _pixel_art_prototype_enabled()
	var pixel_mode = _pixel_art_prototype_enabled()
	visual["cost"].add_theme_font_size_override("font_size", 28 if selected else 20 if pixel_mode else 17)
	visual["name"].add_theme_font_size_override("font_size", 24 if selected else 18 if pixel_mode else 15)
	visual["type"].add_theme_font_size_override("font_size", 20 if selected else 16 if pixel_mode else 11)
	visual["effect"].add_theme_font_size_override("normal_font_size", 20 if selected else 16 if pixel_mode else 12)
	visual["effect"].scroll_active = selected

func _layout_mobile_enemy_row(buttons: Array, panel_width: float, button_width: float, gap: float, y: float, arc: bool) -> void:
	if buttons.is_empty():
		return
	button_width = minf(button_width, (panel_width - gap * float(buttons.size() - 1)) / float(buttons.size()))
	var row_width = button_width * float(buttons.size()) + gap * float(buttons.size() - 1)
	var start_x = (panel_width - row_width) * 0.5
	var center_index = float(buttons.size() - 1) * 0.5
	for index in range(buttons.size()):
		var button = buttons[index]
		button.custom_minimum_size.x = button_width
		button.size.x = button_width
		var center_offset = absf(float(index) - center_index)
		button.position = Vector2(start_x + float(index) * (button_width + gap), y + (16.0 - center_offset * 16.0 if arc else 0.0))

func _render_mobile_battle_enemies() -> void:
	var enemies = _battle_enemies()
	var selected = int(state.battle.get("selected_enemy_index", 0))
	for button_index in range(mobile_battle_enemy_buttons.size()):
		var button = mobile_battle_enemy_buttons[button_index]
		button.visible = false
		button.disabled = true
		button.set_meta("enemy_index", -1)
		if button_index < mobile_battle_enemy_visuals.size():
			var hidden_visual = _ensure_dict(mobile_battle_enemy_visuals[button_index])
			var hidden_image = hidden_visual.get("image")
			if hidden_image != null:
				hidden_image.texture = null
			var hidden_intent_icon = hidden_visual.get("intent_icon")
			if hidden_intent_icon != null:
				hidden_intent_icon.texture = null
			var hidden_block_panel = hidden_visual.get("block_panel")
			if hidden_block_panel != null:
				hidden_block_panel.visible = false
			for status_button_variant in _ensure_array(hidden_visual.get("status_buttons", [])):
				var status_button = status_button_variant as Button
				if status_button != null:
					status_button.visible = false
					status_button.icon = null
	for enemy_index in range(enemies.size()):
		var enemy_state = _ensure_dict(enemies[enemy_index])
		var alive = bool(enemy_state.get("alive", true)) and int(enemy_state.get("hp", 0)) > 0
		if not alive:
			continue
		var slot_index = int(enemy_state.get("slot_index", enemy_index))
		if slot_index < 0 or slot_index >= mobile_battle_enemy_buttons.size():
			continue
		var button = mobile_battle_enemy_buttons[slot_index]
		var enemy = _ensure_dict(enemy_state.get("data", {}))
		var row_label = _enemy_row_label(str(enemy_state.get("row", _enemy_row_for_slot_index(slot_index))))
		var blocked = _enemy_target_blocked_for_ui(enemy_index)
		var intent_text = str(enemy_state.get("next_intent", state.battle.get("next_intent", "待機")))
		var hp = int(enemy_state.get("hp", 0))
		var max_hp = maxi(1, int(enemy_state.get("max_hp", 0)))
		var block = int(enemy_state.get("block", 0))
		var visual = _ensure_dict(mobile_battle_enemy_visuals[slot_index]) if slot_index < mobile_battle_enemy_visuals.size() else {}
		var image = visual.get("image")
		var status_buttons = _ensure_array(visual.get("status_buttons", []))
		var name_label = visual.get("name")
		var hp_bar = visual.get("hp_bar")
		var hp_label = visual.get("hp")
		var block_panel = visual.get("block_panel")
		var block_icon = visual.get("block_icon")
		var block_label = visual.get("block")
		var intent_icon = visual.get("intent_icon")
		var intent_label = visual.get("intent")
		if image != null:
			image.texture = _load_image_texture(_enemy_image_path(enemy))
			image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if _pixel_art_prototype_enabled() else CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			image.modulate = Color.WHITE
		var status_entries = _enemy_status_icon_entries(enemy_state)
		for status_index in range(status_buttons.size()):
			var status_button = status_buttons[status_index] as Button
			if status_button == null:
				continue
			if status_index >= status_entries.size():
				status_button.visible = false
				status_button.icon = null
				continue
			var status_entry = _ensure_dict(status_entries[status_index])
			var status_key = "enemy:%d:%s" % [enemy_index, str(status_entry.get("id", ""))]
			status_button.visible = true
			status_button.text = str(status_entry.get("value_text", ""))
			status_button.icon = _load_image_texture(str(status_entry.get("icon", "")))
			status_button.tooltip_text = str(status_entry.get("detail", ""))
			status_button.set_meta("status_id", status_key)
			status_button.set_meta("status_detail", str(status_entry.get("detail", "")))
			_style_status_icon_button(status_button, str(status_entry.get("kind", "buff")), status_key == mobile_battle_selected_status_id, true)
		if name_label != null:
			name_label.text = "%s  [%s]" % [str(enemy.get("name", row_label + "敵")), row_label]
		if hp_bar != null:
			hp_bar.max_value = max_hp
			hp_bar.value = clampi(hp, 0, max_hp)
		if hp_label != null:
			hp_label.text = "HP %d / %d" % [hp, max_hp]
		if block_panel != null:
			block_panel.visible = block > 0
		if block_label != null:
			block_label.text = "B%d" % block
		if intent_icon != null:
			intent_icon.texture = _load_image_texture(_intent_icon_path(str(enemy_state.get("next_intent_type", "special"))))
		if intent_label != null:
			intent_label.text = intent_text
		button.tooltip_text = "%s / %s%s" % [
			row_label,
			intent_text,
			" / TARGET不可" if blocked else ""
		]
		button.text = ""
		button.icon = null
		button.disabled = false
		button.visible = true
		button.set_meta("enemy_index", enemy_index)
		_style_battle_enemy_button(button, enemy_index == selected, false)

func _render_mobile_battle_cards() -> void:
	var hand = _ensure_array(state.battle.get("hand", []))
	if mobile_battle_selected_card_index >= hand.size():
		mobile_battle_selected_card_index = -1
	for i in range(mobile_battle_card_buttons.size()):
		var button = mobile_battle_card_buttons[i]
		var card_visual = _ensure_dict(mobile_battle_card_visuals[i]) if i < mobile_battle_card_visuals.size() else {}
		if i >= hand.size():
			button.visible = false
			button.disabled = true
			button.set_meta("action_index", -1)
			_hide_card_visual(card_visual)
			continue
		var card = _ensure_dict(hand[i])
		var unavailable = _battle_card_unavailable_reason(card, false)
		var disabled = unavailable != ""
		button.text = ""
		button.icon = null
		button.tooltip_text = _battle_card_tooltip(card)
		button.disabled = disabled
		button.visible = true
		button.set_meta("action_index", i)
		_style_button(button, str(_battle_card_tone(card)))
		_render_card_visual(card_visual, card, disabled)

func _mobile_battle_message() -> String:
	var lines = [
		_player_battle_status_line(),
		_selected_enemy_summary_text(),
		state.last_message
	]
	if state.backflow_trigger_serial > 0 and state.last_backflow_result != "":
		lines.append("【直近の逆流】%s" % state.last_backflow_result)
	lines.append(_battle_pile_summary())
	return "\n".join(lines)

func _player_battle_status_line() -> String:
	if state == null or typeof(state.battle) != TYPE_DICTIONARY:
		return ""
	var battle = state.battle
	return "HP %d/%d  Block %d  EN %d/%d  状態: %s" % [
		state.hp,
		state.max_hp,
		int(battle.get("player_block", 0)),
		int(battle.get("energy", 0)),
		maxi(1, int(battle.get("max_energy", state.energy))),
		_player_status_summary()
	]

func _player_status_summary() -> String:
	if director != null and director.has_method("_status_summary_for_ui"):
		return director._status_summary_for_ui("player")
	return "なし"

func _player_battle_status_tooltip() -> String:
	return "Block: このターンの被ダメージを先に受け止める防御値。通常はターン終了時に消えます。\nバフ/デバフ: プレイヤー側に付与されている強化・弱体です。\n現在の状態: %s" % _player_status_summary()

func _intent_icon_path(intent_id: String) -> String:
	var icon_id = intent_id
	if icon_id == "heal":
		icon_id = "buff"
	elif icon_id == "mixed" or not ["attack", "defend", "buff", "debuff", "special"].has(icon_id):
		icon_id = "special"
	return "res://assets/icons/intent/intent_%s.png" % icon_id

func _ensure_vec2(value) -> Vector2:
	return value if typeof(value) == TYPE_VECTOR2 else Vector2.ZERO

func _apply_action_surface_layout() -> void:
	var surface = _action_surface_kind()
	var portrait_mock = _is_portrait_mock_view()
	if state != null and state.phase == "card_reward":
		_configure_card_reward_layout()
	elif state != null and state.phase == "shop":
		_configure_shop_layout()
	elif surface == "adv_choices":
		_configure_choice_rows(action_buttons, action_choice_rows, current_actions.size())
	else:
		_restore_action_buttons_to_grid()
	match surface:
		"day_hub":
			action_grid.columns = 2 if portrait_mock else 5
			action_scroll.custom_minimum_size = Vector2(0, 320 if portrait_mock else 190)
		"battle_hand":
			action_grid.columns = 5 if portrait_mock else 3 if _is_compact_view() else 4
			action_scroll.custom_minimum_size = Vector2(0, 210 if portrait_mock else 150 if _is_compact_view() else 220)
		"reward_cards":
			if state != null and state.phase == "card_reward":
				action_grid.columns = 1
				var card_row_height = 280 if portrait_mock else 188 if _is_compact_view() else 230
				var card_columns = 2 if portrait_mock else mini(3, maxi(1, state.pending_card_choices.size()))
				var card_rows = ceili(float(state.pending_card_choices.size()) / float(card_columns))
				action_scroll.custom_minimum_size = Vector2(0, card_row_height * card_rows + 10 * maxi(0, card_rows - 1) + 58)
			else:
				action_grid.columns = 2 if portrait_mock else 3
				action_scroll.custom_minimum_size = Vector2(0, 760 if portrait_mock else 220 if _is_compact_view() else 280)
		"shop_shelf":
			action_grid.columns = 1 if state != null and state.phase == "shop" else 2 if portrait_mock else 3 if _is_compact_view() else 4
			action_scroll.custom_minimum_size = Vector2(0, 760 if portrait_mock else 260 if _is_compact_view() else 320)
		"adv_choices":
			action_grid.columns = 1
			var visible_choice_count = mini(4, current_actions.size())
			action_scroll.custom_minimum_size = Vector2(0, visible_choice_count * 64 + maxi(0, visible_choice_count - 1) * 10)
		"night_map":
			action_grid.columns = 2 if portrait_mock or _is_compact_view() else 3
			action_scroll.custom_minimum_size = Vector2(0, 130 if portrait_mock else 96 if _is_compact_view() else 130)
		"option_list":
			action_grid.columns = 1
			action_scroll.custom_minimum_size = Vector2(0, 350 if portrait_mock else 286 if _is_compact_view() else 316)
		_:
			action_grid.columns = 2 if _is_compact_view() else 3
			action_scroll.custom_minimum_size = Vector2(0, 220)

func _style_action_button_for_surface(button: Button, item: Dictionary) -> void:
	var surface = _action_surface_kind()
	var portrait_mock = _is_portrait_mock_view()
	var is_card = not _ensure_dict(item.get("card", {})).is_empty()
	var icon_max_width = int(item.get("icon_max_width", 0))
	button.expand_icon = not is_card and str(item.get("image_path", "")) != "" and icon_max_width <= 0
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.remove_theme_constant_override("icon_max_width")
	if icon_max_width > 0:
		button.add_theme_constant_override("icon_max_width", icon_max_width)
		button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if str(item.get("cmd", "")) == "memory" else CanvasItem.TEXTURE_FILTER_NEAREST
	match surface:
		"day_hub":
			button.custom_minimum_size = Vector2(0, 128 if portrait_mock else 150)
			button.add_theme_font_size_override("font_size", 14)
			button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		"battle_hand":
			button.custom_minimum_size = Vector2(0, 150 if portrait_mock else 88 if _is_compact_view() else 120)
			button.add_theme_font_size_override("font_size", 10 if portrait_mock else 11 if _is_compact_view() else 12)
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		"reward_cards":
			var is_card_reward_skip = str(item.get("cmd", "")) == "skip_card"
			button.custom_minimum_size = Vector2(0, 48) if is_card_reward_skip else Vector2(0, 280 if portrait_mock else 188 if _is_compact_view() else 230)
			button.add_theme_font_size_override("font_size", 14 if is_card_reward_skip or portrait_mock else 11 if _is_compact_view() else 12)
			button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		"shop_shelf":
			var is_shop_leave = str(item.get("cmd", "")) == "shop" and str(item.get("arg", "")) == "leave"
			button.custom_minimum_size = Vector2(0, 64) if is_shop_leave else Vector2(0, 280 if portrait_mock else 168 if _is_compact_view() else 190)
			button.add_theme_font_size_override("font_size", 18 if is_shop_leave else 18 if portrait_mock else 16 if _is_compact_view() else 17)
			button.alignment = HORIZONTAL_ALIGNMENT_CENTER if is_shop_leave else HORIZONTAL_ALIGNMENT_LEFT
		"adv_choices":
			button.custom_minimum_size = Vector2(0, 64)
			button.add_theme_font_size_override("font_size", 18)
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		"night_map":
			button.custom_minimum_size = Vector2(0, 86 if portrait_mock else 70 if _is_compact_view() else 92)
			button.add_theme_font_size_override("font_size", 12)
			button.alignment = HORIZONTAL_ALIGNMENT_CENTER
		"option_list":
			button.custom_minimum_size = Vector2(0, 104 if portrait_mock else 88 if _is_compact_view() else 98)
			button.add_theme_font_size_override("font_size", 16)
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if is_card:
		button.custom_minimum_size = Vector2(180 if portrait_mock else 152, 210 if surface == "battle_hand" else 280 if portrait_mock else 230)
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER

func _action_surface_kind() -> String:
	if state == null:
		return "default"
	return PhaseRegistry.surface(str(state.phase))

func _is_compact_view() -> bool:
	var viewport_size = get_viewport_rect().size
	var window_size = DisplayServer.window_get_size()
	return min(viewport_size.x, float(window_size.x)) < 1500.0 or min(viewport_size.y, float(window_size.y)) < 950.0

func _ensure_dict(value) -> Dictionary:
	if typeof(value) == TYPE_DICTIONARY:
		return value
	return {}

func _ensure_array(value) -> Array:
	if typeof(value) == TYPE_ARRAY:
		return value
	return []

func _build_actions() -> Array:
	if not session_active:
		return []
	_sync_story_paginator()
	var phase_actions = _build_phase_actions()
	if not _story_pagination_active():
		return phase_actions
	var navigation = _story_navigation_actions()
	if not story_paginator.is_last_page():
		return navigation
	return phase_actions + navigation

func _build_phase_actions() -> Array:
	match state.phase:
		"event":
			var event_actions = []
			for i in range(state.current_event.get("choices", []).size()):
				var choice = state.current_event.get("choices", [])[i]
				var completed_book = _event_choice_is_completed_book(choice)
				var choice_label = "%s\n読了済み" % _event_choice_label(choice) if completed_book else _event_choice_label(choice)
				event_actions.append(_action(choice_label, "event_choice", str(i), completed_book, "neutral" if completed_book else "event", _event_choice_tooltip(choice), _event_choice_icon(choice)))
			if director != null and director.can_cancel_day_action():
				event_actions.append(_action("昼行動選択に戻る", "cancel_day_action", "", false, "neutral", "この昼行動を取り消し、行動回数を戻します。", "戻"))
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
				_action(_shop_remove_label(), "shop", "remove", _shop_remove_disabled(), "danger", _shop_remove_tooltip(), "削", "res://assets/icons/shop/shop_remove_v2.png", 72),
				_action(_shop_upgrade_label(), "shop", "upgrade", _shop_upgrade_disabled(), "shop", _shop_upgrade_tooltip(), "強", "res://assets/icons/shop/shop_upgrade.png", 72)
			]
			for i in range(6):
				var card = _shop_card_offer(i)
				var card_disabled = card.is_empty() or _shop_card_unavailable_reason(card) != ""
				var card_label = "売り切れ" if card.is_empty() else _shop_card_label(card)
				var card_tone = "neutral" if card_disabled else _tone_for_rarity(str(card.get("rarity", "common")))
				var card_action = _action(card_label, "shop", "buy_card_%d" % i, card_disabled, card_tone, _shop_card_tooltip(card), "札", _card_image_path(card))
				card_action["card"] = card
				shop_actions.append(card_action)
			for i in range(3):
				var relic = _shop_relic_offer(i)
				var disabled = relic.is_empty() or _shop_relic_unavailable_reason(relic) != ""
				var label = "売り切れ" if relic.is_empty() else _shop_relic_label(relic)
				var tone = "neutral" if disabled else _tone_for_rarity(str(relic.get("rarity", "common")))
				shop_actions.append(_action(label, "shop", "buy_relic_%d" % i, disabled, tone, _shop_relic_tooltip(relic), "宝", _relic_image_path(relic), 32))
			shop_actions.append(_action("夢日記を閉じる\n買い物を終了", "shop", "leave", false, "neutral", "夢日記を閉じて買い物を終えます。", "×", "res://assets/icons/shop/action_close.png", 28))
			return shop_actions
		"night_map":
			var actions = []
			for index_variant in _available_route_indices():
				var route_index = int(index_variant)
				var node = state.night_nodes[route_index]
				var depth = int(node.get("depth", route_index)) + 1
				var prefix = "列%d  " % depth
				actions.append(_action(prefix + str(node.get("label", node.get("token", "node"))), "night_node", str(route_index), false, _tone_for_node(str(node.get("kind", "event"))), "", _route_node_icon(node), _route_node_image_path(node)))
			return actions
		"rest":
			return [
				_option_list_action("休憩コマンド", "最大HPの30%回復", "rest", "heal", "rest", "res://assets/icons/map/map_rest.png"),
				_option_list_action("不要札の削除", "不要札を1枚消す", "rest", "delete", "danger", "res://assets/icons/shop/shop_remove_v2.png"),
				_option_list_action("報酬コマンド", "カード3択を見る", "rest", "card", "shop", "res://assets/images/ui/ui_card_back.png")
			]
		"final_choice":
			return [
				_action("見る\n扉の先を受け入れる", "final", "see", false, "memory", "", "扉"),
				_action("閉じる\n夜明けを見ないで進む", "final", "close", false, "danger", "", "閉")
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
				var card_action = _action(_battle_card_label(card, prefix, label_suffix), "battle_card", str(i), disabled, _battle_card_tone(card), _battle_card_tooltip(card), _battle_card_icon(card), _card_image_path(card))
				card_action["card"] = card
				battle_actions.append(card_action)
			battle_actions.append(_action("ターン終了\n敵の行動へ進む", "battle_end_turn", "", false, "neutral", "", "終"))
			return battle_actions
		"card_reward":
			var reward_actions = []
			for i in range(state.pending_card_choices.size()):
				var card = state.pending_card_choices[i]
				var card_action = _action(_reward_card_label(card), "pick_card", str(i), false, _tone_for_rarity(str(card.get("rarity", "common"))), _card_tooltip(card), "札", _card_image_path(card))
				card_action["card"] = card
				reward_actions.append(card_action)
			reward_actions.append(_action("見送る", "skip_card", "", false, "neutral"))
			return reward_actions
		"relic_reward":
			var relic_actions = []
			for i in range(state.pending_relic_choices.size()):
				var relic = state.pending_relic_choices[i]
				var rarity = str(relic.get("rarity", "common"))
				relic_actions.append(_option_list_action(
					str(relic.get("name", "Unknown")),
					str(relic.get("desc", "")),
					"pick_relic",
					str(i),
					_tone_for_rarity(rarity),
					_relic_image_path(relic),
					rarity.to_upper()
				))
			return relic_actions
		"card_delete":
			var delete_actions = []
			for i in range(state.pending_delete_choices.size()):
				var deck_index = int(state.pending_delete_choices[i])
				var card_to_delete = state.deck[deck_index]
				delete_actions.append(_action("削除\n%s" % str(card_to_delete.get("name", "Unknown")), "delete_card", str(i), false, "danger", "", "削"))
			delete_actions.append(_action("やめる", "cancel_delete", "", false, "neutral", "", "×"))
			return delete_actions
		"card_upgrade":
			var upgrade_actions = []
			for i in range(state.pending_upgrade_choices.size()):
				var deck_index = int(state.pending_upgrade_choices[i])
				var card_to_upgrade = state.deck[deck_index]
				upgrade_actions.append(_action("強化\n%s" % str(card_to_upgrade.get("name", "Unknown")), "upgrade_card", str(i), false, "shop", "", "強"))
			return upgrade_actions
		"memory_choice":
			return [
				_action(_memory_action_label("seal"), "memory", "seal", false, "rest", "", "封", MEMORY_CHOICE_ICON_SEAL, 48),
				_action(_memory_action_label("touch"), "memory", "touch", false, "memory", "", "触", MEMORY_CHOICE_ICON_TOUCH, 48),
				_action(_memory_action_label("write"), "memory", "write", false, "shop", "", "書", MEMORY_CHOICE_ICON_WRITE, 48)
			]
		"ended":
			if director != null and director.is_tutorial_run():
				return [
					_action("タイトルへ戻る", "back_to_title", "", false, "memory", "", "家")
				]
			return [
				_action("次のループを始める", "new_run", "", false, "memory", "", "↻"),
				_action("タイトルへ戻る", "back_to_title", "", false, "neutral", "", "家")
			]
		_:
			return []

func _action(label: String, cmd: String, arg: String, disabled: bool = false, tone: String = "neutral", tooltip: String = "", icon: String = "", image_path: String = "", icon_max_width: int = 0) -> Dictionary:
	return {"label": label, "cmd": cmd, "arg": arg, "disabled": disabled, "tone": tone, "tooltip": tooltip, "icon": icon, "image_path": image_path, "icon_max_width": icon_max_width}

func _option_list_action(title: String, detail: String, cmd: String, arg: String, tone: String, image_path: String, badge: String = "") -> Dictionary:
	var item = _action("%s\n%s" % [title, detail], cmd, arg, false, tone, "", "", image_path, 64)
	item["list_title"] = title
	item["list_detail"] = detail
	item["list_badge"] = badge
	return item

func _append_debug_template_actions(actions: Array) -> Array:
	if not _debug_tools_available() or not debug_mode_enabled or director == null:
		return actions
	for template_variant in director.data.encounter_templates:
		var template = _ensure_dict(template_variant)
		var template_id = str(template.get("id", ""))
		if template_id == "":
			continue
		actions.append(_action(
			"DBG %s\n%s / %d体" % [template_id, str(template.get("kind", "common")), _ensure_array(template.get("slots", [])).size()],
			"debug_template",
			template_id,
			false,
			"danger",
			"encounter_template\n%s" % JSON.stringify(template),
			"DBG"
		))
	return actions

func _action_button_text(item: Dictionary) -> String:
	var icon = str(item.get("icon", ""))
	var label = str(item.get("label", "Action"))
	if str(item.get("image_path", "")) != "":
		return label
	if icon == "":
		return label
	return "%s\n%s" % [icon, label]

func _action_button_texture(item: Dictionary) -> Texture2D:
	return _load_image_texture(str(item.get("image_path", "")))

func _attach_action_icon_label_visual(button: Button) -> Dictionary:
	var margin = MarginContainer.new()
	margin.visible = false
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_bottom", 8)
	button.add_child(margin)

	var row = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 18)
	margin.add_child(row)

	var image = TextureRect.new()
	image.custom_minimum_size = Vector2(64, 64)
	image.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(image)

	var copy = VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	copy.add_theme_constant_override("separation", 2)
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(copy)

	var title = Label.new()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", TEXT_MAIN)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy.add_child(title)

	var detail = Label.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	detail.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.add_theme_font_size_override("font_size", 18)
	detail.add_theme_color_override("font_color", TEXT_MUTE)
	detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copy.add_child(detail)

	var badge = Label.new()
	badge.custom_minimum_size = Vector2(104, 0)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 15)
	badge.add_theme_color_override("font_color", GOLD)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(badge)
	return {"root": margin, "image": image, "title": title, "detail": detail, "badge": badge}

func _render_action_icon_label_visual(visual: Dictionary, item: Dictionary) -> void:
	if visual.is_empty():
		return
	var label_parts = str(item.get("label", "")).split("\n", true, 1)
	visual["root"].visible = true
	visual["image"].texture = _action_button_texture(item)
	visual["title"].text = str(item.get("list_title", label_parts[0] if not label_parts.is_empty() else ""))
	visual["detail"].text = str(item.get("list_detail", label_parts[1] if label_parts.size() > 1 else ""))
	visual["badge"].text = str(item.get("list_badge", ""))
	visual["badge"].visible = visual["badge"].text != ""

func _hide_action_icon_label_visual(visual: Dictionary) -> void:
	if visual.is_empty():
		return
	visual["root"].visible = false
	visual["image"].texture = null
	visual["title"].text = ""
	visual["detail"].text = ""
	visual["badge"].text = ""

func _attach_card_visual(button: Button, compact: bool) -> Dictionary:
	var aspect = AspectRatioContainer.new()
	aspect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	aspect.ratio = 0.75
	aspect.stretch_mode = AspectRatioContainer.STRETCH_FIT
	aspect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(aspect)

	var root = Control.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.clip_contents = true
	root.visible = false
	aspect.add_child(root)

	var pixel_frame = Panel.new()
	pixel_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pixel_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pixel_frame.visible = false
	root.add_child(pixel_frame)

	var pixel_header = ColorRect.new()
	_set_card_visual_rect(pixel_header, 0.025, 0.025, 0.975, 0.17)
	pixel_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pixel_header.visible = false
	root.add_child(pixel_header)

	var pixel_art_border = Panel.new()
	_set_card_visual_rect(pixel_art_border, 0.06, 0.18, 0.94, 0.62)
	pixel_art_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pixel_art_border.visible = false
	root.add_child(pixel_art_border)

	var art = TextureRect.new()
	art.anchor_left = 0.09
	art.anchor_top = 0.15
	art.anchor_right = 0.91
	art.anchor_bottom = 0.61
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(art)

	var pixel_type_bar = ColorRect.new()
	_set_card_visual_rect(pixel_type_bar, 0.06, 0.59, 0.94, 0.70)
	pixel_type_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pixel_type_bar.visible = false
	root.add_child(pixel_type_bar)

	var frame = TextureRect.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(frame)

	var cost = _make_card_visual_label(root, 15 if compact else 18, HORIZONTAL_ALIGNMENT_CENTER)
	_set_card_visual_rect(cost, 0.015, 0.015, 0.235, 0.17)
	var name = _make_card_visual_label(root, 13 if compact else 17, HORIZONTAL_ALIGNMENT_CENTER)
	_set_card_visual_rect(name, 0.22, 0.035, 0.95, 0.16)
	var type_label = _make_card_visual_label(root, 10 if compact else 12, HORIZONTAL_ALIGNMENT_CENTER)
	_set_card_visual_rect(type_label, 0.19, 0.62, 0.81, 0.71)
	var shop_price = _make_card_visual_label(root, 14 if compact else 16, HORIZONTAL_ALIGNMENT_CENTER)
	_set_card_visual_rect(shop_price, 0.60, 0.18, 0.94, 0.30)
	shop_price.visible = false
	shop_price.add_theme_color_override("font_color", Color("f4d06f"))
	var shop_price_style = StyleBoxFlat.new()
	shop_price_style.bg_color = Color("08131c", 0.94)
	shop_price_style.border_color = Color("f4d06f")
	shop_price_style.set_border_width_all(2)
	shop_price_style.set_corner_radius_all(3)
	shop_price.add_theme_stylebox_override("normal", shop_price_style)
	var effect = RichTextLabel.new()
	effect.bbcode_enabled = false
	effect.fit_content = false
	effect.scroll_active = false
	effect.scroll_following = false
	effect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	effect.add_theme_font_size_override("normal_font_size", 11 if compact else 13)
	effect.add_theme_color_override("default_color", Color("f7efe3"))
	effect.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.03, 0.95))
	effect.add_theme_constant_override("shadow_offset_x", 1)
	effect.add_theme_constant_override("shadow_offset_y", 1)
	root.add_child(effect)
	_set_card_visual_rect(effect, 0.105, 0.72, 0.895, 0.96)

	var pixel_selection = Panel.new()
	pixel_selection.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pixel_selection.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pixel_selection.visible = false
	var selection_style = StyleBoxFlat.new()
	selection_style.bg_color = Color(0, 0, 0, 0)
	selection_style.border_color = Color("f4d06f")
	selection_style.set_border_width_all(4)
	selection_style.set_corner_radius_all(0)
	pixel_selection.add_theme_stylebox_override("panel", selection_style)
	root.add_child(pixel_selection)

	return {
		"root": root,
		"art": art,
		"frame": frame,
		"cost": cost,
		"name": name,
		"type": type_label,
		"shop_price": shop_price,
		"effect": effect,
		"pixel_frame": pixel_frame,
		"pixel_header": pixel_header,
		"pixel_art_border": pixel_art_border,
		"pixel_type_bar": pixel_type_bar,
		"pixel_selection": pixel_selection
	}

func _make_card_visual_label(parent: Control, font_size: int, alignment: HorizontalAlignment) -> Label:
	var label = Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("f7efe3"))
	label.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.03, 0.95))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	parent.add_child(label)
	return label

func _set_card_visual_rect(control: Control, left: float, top: float, right: float, bottom: float) -> void:
	control.anchor_left = left
	control.anchor_top = top
	control.anchor_right = right
	control.anchor_bottom = bottom
	control.offset_left = 0
	control.offset_top = 0
	control.offset_right = 0
	control.offset_bottom = 0

func _render_card_visual(visual: Dictionary, card: Dictionary, disabled: bool, shop_price_mp: int = -1) -> void:
	if visual.is_empty():
		return
	var card_type = str(card.get("type", "skill"))
	if card_type == "curse" or str(card.get("rarity", "")) == "curse":
		card_type = "curse"
	var frame_path = "res://assets/images/card_frames/frame_skill.png" if _pixel_art_prototype_enabled() else "res://assets/images/card_frames/frame_%s.png" % card_type
	visual["root"].visible = true
	visual["root"].modulate = Color(0.58, 0.58, 0.62, 0.85) if disabled else Color.WHITE
	if _pixel_art_prototype_enabled():
		_set_card_visual_rect(visual["art"], 0.09, 0.16, 0.91, 0.62)
	else:
		_set_card_visual_rect(visual["art"], 0.09, 0.15, 0.91, 0.61)
	visual["art"].texture = _load_image_texture(_card_image_path(card))
	visual["art"].texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if _pixel_art_prototype_enabled() else CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visual["frame"].texture = _load_image_texture(frame_path)
	visual["frame"].texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if _pixel_art_prototype_enabled() else CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visual["frame"].modulate = Color("d8ccb5") if _pixel_art_prototype_enabled() else Color.WHITE
	_apply_pixel_card_frame(visual, card_type)
	visual["cost"].text = "X" if int(card.get("cost", -1)) < 0 else str(int(card.get("cost", 0)))
	visual["name"].text = str(card.get("name", "Card"))
	visual["type"].text = "%s / %s" % [_card_type_label(card_type), _card_target_badge(card).trim_prefix("対象:")]
	visual["effect"].text = str(card.get("text", ""))
	var shop_price = visual.get("shop_price")
	if shop_price != null:
		shop_price.visible = shop_price_mp >= 0
		shop_price.text = "MP %d" % shop_price_mp if shop_price_mp >= 0 else ""

func _apply_pixel_card_frame(visual: Dictionary, card_type: String) -> void:
	var active = _pixel_art_prototype_enabled()
	for key in ["pixel_frame", "pixel_header", "pixel_art_border", "pixel_type_bar"]:
		var node = visual.get(key)
		if node != null:
			node.visible = false
	if not active:
		var inactive_selection = visual.get("pixel_selection")
		if inactive_selection != null:
			inactive_selection.visible = false
		return
	var palette = {
		"attack": {"edge": Color("d9685d"), "header": Color("542329"), "body": Color("211318")},
		"skill": {"edge": Color("72d5c4"), "header": Color("173f42"), "body": Color("10242a")},
		"power": {"edge": Color("d5a45f"), "header": Color("4b3420"), "body": Color("251c14")},
		"memory": {"edge": Color("bd83d6"), "header": Color("432a52"), "body": Color("24182d")},
		"curse": {"edge": Color("8f4b55"), "header": Color("351b23"), "body": Color("1b1318")}
	}.get(card_type, {"edge": Color("7895a5"), "header": Color("263742"), "body": Color("131e25")})
	var frame_style = StyleBoxFlat.new()
	frame_style.bg_color = palette["body"]
	frame_style.border_color = palette["edge"]
	frame_style.set_border_width_all(2)
	frame_style.set_corner_radius_all(0)
	visual["pixel_frame"].add_theme_stylebox_override("panel", frame_style)
	visual["pixel_header"].color = palette["header"]
	visual["pixel_type_bar"].color = palette["header"].lightened(0.08)
	var art_style = StyleBoxFlat.new()
	art_style.bg_color = Color("071019")
	art_style.border_color = palette["edge"].darkened(0.18)
	art_style.set_border_width_all(2)
	art_style.set_corner_radius_all(0)
	visual["pixel_art_border"].add_theme_stylebox_override("panel", art_style)

func _hide_card_visual(visual: Dictionary) -> void:
	if not visual.is_empty() and visual.has("root"):
		visual["root"].visible = false

func _card_type_label(card_type: String) -> String:
	return {
		"attack": "アタック",
		"skill": "スキル",
		"power": "パワー",
		"memory": "記憶",
		"curse": "呪い"
	}.get(card_type, card_type)

func _event_choice_label(choice: Dictionary) -> String:
	return str(choice.get("label", "選択"))

func _event_choice_tooltip(choice: Dictionary) -> String:
	var book_id = _event_choice_book_id(choice)
	if book_id != "" and state != null and state.completed_books.has(book_id):
		return "この周回では読了済みです。"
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

func _event_choice_book_id(choice: Dictionary) -> String:
	for effect_variant in _ensure_array(choice.get("effects", [])):
		var effect = _ensure_dict(effect_variant)
		if str(effect.get("op", "")) != "flag_add":
			continue
		var flag_id = str(effect.get("flag_id", ""))
		if ["book_sleep", "book_key", "book_mirror"].has(flag_id):
			return flag_id
	return ""

func _event_choice_is_completed_book(choice: Dictionary) -> bool:
	var book_id = _event_choice_book_id(choice)
	return book_id != "" and state != null and state.completed_books.has(book_id)

func _event_choice_icon(choice: Dictionary) -> String:
	for effect_variant in choice.get("effects", []):
		if typeof(effect_variant) != TYPE_DICTIONARY:
			continue
		var effect = effect_variant
		match str(effect.get("op", "")):
			"hp_damage", "hp_heal":
				return "HP"
			"mp_add":
				return "MP"
			"st_add", "st_sub", "pressure_add":
				return "逆流値"
			"card_add", "card_upgrade":
				return "札"
			"distortion_add", "distortion_sub":
				return "歪"
			"flag_add":
				return "本"
	return "選"

func _card_tooltip(card: Dictionary) -> String:
	var lines = [
		str(card.get("name", "Unknown")),
		"Rarity: %s / Cost: %s / Type: %s" % [
			str(card.get("rarity", "common")),
			_card_cost_label(card),
			str(card.get("type", "card"))
			],
			"%s / Role: %s / BackRow: %s" % [_card_target_badge(card), str(card.get("role", "none")), str(bool(card.get("can_target_back_row", false)))]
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
	var backflow_st_delta = 0
	for effect_variant in effects_value:
		if typeof(effect_variant) != TYPE_DICTIONARY:
			continue
		backflow_st_delta += _effect_backflow_st_delta(effect_variant)
	var backflow_summary_added = false
	for effect_variant in effects_value:
		if typeof(effect_variant) == TYPE_DICTIONARY and str(effect_variant.get("op", "")) in ["pressure_add", "st_add", "st_sub"]:
			if not backflow_summary_added and backflow_st_delta != 0:
				parts.append("逆流値 %s%d" % ["+" if backflow_st_delta > 0 else "", backflow_st_delta])
				backflow_summary_added = true
			continue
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
		"st_add":
			return "逆流値 +%d" % amount
		"pressure_add":
			var st_delta = _effect_backflow_st_delta(effect)
			return "逆流値 %s%d" % ["+" if st_delta > 0 else "", st_delta]
		"st_sub":
			return "逆流値 -%d" % amount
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

func _effect_backflow_st_delta(effect: Dictionary) -> int:
	var amount = int(effect.get("amount", 0))
	match str(effect.get("op", "")):
		"pressure_add":
			var multiplier = 6
			if director != null and director.data != null:
				multiplier = max(1, int(director.data.backflow_events.get("pressure_to_st_multiplier", multiplier)))
			return amount * multiplier
		"st_add":
			return amount
		"st_sub":
			return -amount
	return 0

func _buff_effect_summary(effect: Dictionary) -> String:
	var meta = effect.get("meta", {})
	if typeof(meta) != TYPE_DICTIONARY:
		meta = {}
	var amount = int(meta.get("amount", 1))
	match str(effect.get("buff_id", "")):
		"next_night_block_start":
			return "次戦開始時 Block＋%d" % amount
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
	var lines = ["%s の記憶をどう扱うか選ぶ。" % boss_name]
	var memory_data = director.current_memory_choice_data()
	var prompt_lines = memory_data.get("prompt_lines", [])
	if typeof(prompt_lines) == TYPE_ARRAY:
		for line in prompt_lines:
			lines.append(str(line))
	return "\n".join(lines)

func _memory_action_label(choice_id: String) -> String:
	var choice = director.memory_choice_spec(choice_id)
	return "%s\n%s / %s" % [
		choice_id,
		str(choice.get("label", choice_id)),
		str(choice.get("subtext", ""))
	]

func _memory_effect_summary(choice: Dictionary) -> String:
	var explicit = str(choice.get("effect_summary", ""))
	if explicit != "":
		return explicit
	var effects = choice.get("effects", {})
	if typeof(effects) != TYPE_DICTIONARY:
		effects = {}
	var parts = [
		"逆流値 %+d" % int(effects.get("st", 0)),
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
		"offense":
			return "攻勢"
		"defense":
			return "守勢"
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
	var card = _memory_touch_card()
	return str(card.get("name", ""))

func _memory_touch_card() -> Dictionary:
	if state == null or director == null:
		return {}
	var boss = state.pending_memory_boss
	var options = boss.get("victory_memory_choice", {})
	if typeof(options) != TYPE_DICTIONARY:
		return {}
	var touch_data = options.get("touch", {})
	if typeof(touch_data) != TYPE_DICTIONARY:
		return {}
	var card_id = str(touch_data.get("get_card", ""))
	if card_id == "":
		return {}
	return director.data.get_card(card_id)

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
			if _debug_tools_available():
				return "カードをドラッグ。敵対象は敵へ、自分対象は下のメッセージ欄へ。上部の『敵を一撃で倒す』で選択中の敵を倒せる。"
			return "カードをドラッグ。攻撃・弱体は敵へ、ガード・回復・パワーは下のメッセージ欄へドロップする。"
		"shop":
			return "店ではカード6枠、レリック3枠、削除、強化をまとめて扱える。閉じるまで店内に残る。"
		"card_reward":
			return "候補を押すと拡大表示。内容を確認してから取得するか、見送る。"
		"relic_reward":
			if state.pending_return_phase == "__boss_memory__":
				return "Day2 / Day4 / Day6 ボス報酬。各プールから抽選された 3択から 1 つ選ぶ。"
			return "エリート報酬。レリックを 1 つ選ぶ。"
		"memory_choice":
			return "ボス勝利後の分岐。封じると安定、触れると伸びるが逆流しやすい。"
		_:
			return "画面下のボタンから現在フェーズの処理を進める。"

func _execute_phase_command(command: Dictionary) -> bool:
	if director == null or state == null:
		return false
	var before_phase = str(state.phase)
	var rng_state = director.rng.state
	var handled = phase_command_bus.execute(director, state, command)
	if handled:
		diagnostic_recorder.record_command(
			before_phase,
			str(command.get("cmd", "")),
			command.get("arg"),
			str(state.phase),
			rng_state
		)
	return handled

func _on_action_pressed(index: int) -> void:
	if index >= current_actions.size() or director == null:
		return
	var item = _ensure_dict(current_actions[index])
	if bool(item.get("disabled", false)):
		_play_se("se_ui_locked", -2.0, 0.02)
		return
	var command = str(item.get("cmd", ""))
	if command == "story_previous" or command == "story_next":
		_change_story_page(-1 if command == "story_previous" else 1)
		return
	var before = _audio_snapshot()
	_play_action_se_before(item)
	if command == "pick_card":
		_show_card_reward_preview(int(item.get("arg", "0")))
		return
	if command == "back_to_title":
		_show_title_overlay()
		return
	if command in ["event_choice", "cancel_day_action"]:
		_reset_event_choice_confirmation()
	var handled = false
	if command == "debug_win_battle":
		if _debug_tools_available() and debug_mode_enabled:
			director.debug_win_battle()
			handled = true
	elif command == "debug_template":
		if _debug_tools_available() and debug_mode_enabled and director.has_method("debug_start_encounter_template"):
			director.debug_start_encounter_template(str(item.get("arg", "")))
			handled = true
	elif command == "new_run":
		director.begin_new_run()
		handled = true
	else:
		var command_arg = item.get("arg")
		if command == "final":
			command_arg = str(command_arg) == "see"
		handled = _execute_phase_command({"cmd": command, "arg": command_arg})
	if not handled:
		return
	director.save_run()
	_refresh_ui()
	_play_audio_after_action(before, command)

func _on_mobile_day_action_pressed(index: int) -> void:
	if state == null or state.phase != "day" or index < 0 or index >= current_actions.size():
		return
	if bool(_ensure_dict(current_actions[index]).get("disabled", false)):
		return
	_on_action_pressed(index)

func _on_mobile_adventure_choice_pressed(index: int) -> void:
	if index >= 0 and index < current_actions.size():
		var item = _ensure_dict(current_actions[index])
		if str(item.get("cmd", "")) in ["story_previous", "story_next"]:
			_on_action_pressed(index)
			return
	if state != null and state.phase == "event":
		if index < 0 or index >= current_actions.size():
			return
		var item = _ensure_dict(current_actions[index])
		if str(item.get("cmd", "")) == "cancel_day_action":
			_on_action_pressed(index)
			return
		if str(item.get("cmd", "")) != "event_choice":
			return
		var choice_index = int(item.get("arg", "-1"))
		if not _event_choice_requires_confirmation(choice_index):
			_on_action_pressed(index)
			return
		if _select_event_choice_for_preview(choice_index):
			_refresh_ui()
		return
	if state != null and ["memory_choice", "final_choice"].has(state.phase):
		if _select_adventure_action_for_confirmation(index):
			_refresh_ui()
		return
	_on_action_pressed(index)

func _on_mobile_event_choice_back_pressed() -> void:
	_reset_event_choice_confirmation()
	_refresh_ui()

func _on_mobile_event_choice_execute_pressed() -> void:
	if director == null or state == null:
		return
	var index = event_choice_confirm_index
	if ["memory_choice", "final_choice"].has(state.phase):
		if index < 0 or index >= current_actions.size():
			return
		_reset_event_choice_confirmation()
		_on_action_pressed(index)
		return
	if state.phase != "event":
		return
	var choices = _ensure_array(state.current_event.get("choices", []))
	if index < 0 or index >= choices.size():
		return
	_reset_event_choice_confirmation()
	_on_action_pressed(index)

func _on_mobile_night_node_pressed(button_index: int) -> void:
	if mobile_night_scroll_drag_moved:
		mobile_night_scroll_drag_moved = false
		return
	if button_index < 0 or button_index >= mobile_night_buttons.size():
		return
	var route_index = int(mobile_night_buttons[button_index].get_meta("route_index", -1))
	if route_index < 0:
		return
	_on_route_node_pressed(route_index)

func _on_route_node_pressed(index: int) -> void:
	if director == null or state == null or state.phase != "night_map":
		return
	var before = _audio_snapshot()
	_play_se("se_map_node_select", -1.0, 0.02)
	_execute_phase_command({"cmd": "night_node", "arg": index})
	director.save_run()
	_refresh_ui()
	_play_audio_after_action(before, "night_node")

func _on_enemy_slot_pressed(slot_index: int) -> void:
	if director == null or state == null or state.phase != "battle":
		return
	var enemy_index = _enemy_index_for_slot_index(_battle_enemies(), slot_index)
	if enemy_index < 0:
		return
	_execute_phase_command({"cmd": "select_enemy_target", "arg": enemy_index})
	_refresh_ui()

func _on_mobile_battle_enemy_pressed(button_index: int) -> void:
	if director == null or state == null or state.phase != "battle":
		return
	if button_index < 0 or button_index >= mobile_battle_enemy_buttons.size():
		return
	var enemy_index = int(mobile_battle_enemy_buttons[button_index].get_meta("enemy_index", -1))
	if enemy_index < 0:
		return
	_execute_phase_command({"cmd": "select_enemy_target", "arg": enemy_index})
	_refresh_ui()

func _on_mobile_battle_card_drag_started(button_index: int) -> void:
	if director == null or state == null or state.phase != "battle":
		return
	if button_index < 0 or button_index >= mobile_battle_card_buttons.size():
		return
	var button = mobile_battle_card_buttons[button_index]
	var action_index = int(button.get_meta("action_index", -1))
	if action_index < 0 or button.disabled:
		return
	mobile_battle_drag_button_index = button_index
	mobile_battle_drag_origin_position = button.position
	mobile_battle_drag_origin_rotation = button.rotation
	mobile_battle_drag_start_pointer = get_viewport().get_mouse_position()
	mobile_battle_drag_scroll_vertical = game_scroll.scroll_vertical if game_scroll != null else 0
	mobile_battle_drag_active = false
	mobile_battle_text_scroll_active = false

func _on_mobile_battle_card_focus_scrim_gui_input(event: InputEvent) -> void:
	var pressed = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	pressed = pressed or (event is InputEventScreenTouch and event.pressed)
	if not pressed or mobile_battle_selected_card_index < 0:
		return
	mobile_battle_selected_card_index = -1
	_layout_mobile_battle_elements()
	accept_event()

func _update_mobile_battle_card_text_scroll(pointer_position: Vector2) -> void:
	if mobile_battle_drag_button_index < 0 or mobile_battle_drag_button_index >= mobile_battle_card_visuals.size():
		return
	var visual = _ensure_dict(mobile_battle_card_visuals[mobile_battle_drag_button_index])
	var effect = visual.get("effect")
	if effect == null:
		return
	effect.get_v_scroll_bar().value = mobile_battle_text_scroll_start_value + mobile_battle_drag_start_pointer.y - pointer_position.y

func _update_mobile_battle_card_drag(pointer_position: Vector2) -> void:
	if mobile_battle_drag_button_index < 0 or mobile_battle_drag_button_index >= mobile_battle_card_buttons.size():
		return
	if game_scroll != null:
		game_scroll.scroll_vertical = mobile_battle_drag_scroll_vertical
	var button = mobile_battle_card_buttons[mobile_battle_drag_button_index]
	if not mobile_battle_drag_active:
		if pointer_position.distance_to(mobile_battle_drag_start_pointer) < 10.0:
			return
		mobile_battle_drag_active = true
		button.rotation = 0.0
		button.z_index = 100
		_set_mobile_battle_drop_highlights(true, _mobile_battle_drag_targets_actor())
	button.global_position = pointer_position - button.size * 0.5

func _finish_mobile_battle_card_drag(pointer_position: Vector2) -> void:
	if mobile_battle_drag_button_index < 0 or mobile_battle_drag_button_index >= mobile_battle_card_buttons.size():
		_reset_mobile_battle_card_drag()
		return
	var button = mobile_battle_card_buttons[mobile_battle_drag_button_index]
	var action_index = int(button.get_meta("action_index", -1))
	var was_dragged = mobile_battle_drag_active
	var was_text_scrolled = mobile_battle_text_scroll_active
	var targets_actor = _mobile_battle_drag_targets_actor()
	button.position = mobile_battle_drag_origin_position
	button.rotation = mobile_battle_drag_origin_rotation
	button.z_index = 0
	button.set_pressed_no_signal(false)
	_set_mobile_battle_drop_highlights(false, targets_actor)
	_reset_mobile_battle_card_drag()
	if was_text_scrolled:
		return
	if not was_dragged:
		_toggle_mobile_battle_card_focus(mobile_battle_card_buttons.find(button))
		return
	if action_index < 0 or state == null or state.phase != "battle":
		return
	var hand = _ensure_array(state.battle.get("hand", []))
	if action_index >= hand.size():
		return
	var card = _ensure_dict(hand[action_index])
	if targets_actor:
		if mobile_battle_player_drop_zone == null or not mobile_battle_player_drop_zone.get_global_rect().has_point(pointer_position):
			state.log_event("自分対象のカードは画面下側の自分欄へドロップする。")
			_refresh_ui()
			return
	else:
		var enemy_index = _mobile_battle_enemy_at_point(pointer_position)
		if enemy_index < 0:
			state.log_event("敵対象のカードは使用する敵へドロップする。")
			_refresh_ui()
			return
		_execute_phase_command({"cmd": "select_enemy_target", "arg": enemy_index})
		var target_reason = _battle_card_unavailable_reason(card)
		if target_reason != "":
			state.log_event(target_reason)
			director.save_run()
			_refresh_ui()
			return
	mobile_battle_selected_card_index = -1
	var before = _audio_snapshot()
	_play_card_type_se(card)
	_execute_phase_command({"cmd": "battle_card", "arg": action_index})
	director.save_run()
	_refresh_ui()
	_play_audio_after_action(before, "battle_card")

func _toggle_mobile_battle_card_focus(button_index: int) -> void:
	if button_index < 0 or button_index >= mobile_battle_card_buttons.size():
		return
	if not mobile_battle_card_buttons[button_index].visible:
		return
	mobile_battle_selected_card_index = -1 if mobile_battle_selected_card_index == button_index else button_index
	if mobile_battle_selected_card_index >= 0 and mobile_battle_selected_card_index < mobile_battle_card_visuals.size():
		var visual = _ensure_dict(mobile_battle_card_visuals[mobile_battle_selected_card_index])
		var effect = visual.get("effect")
		if effect != null:
			effect.get_v_scroll_bar().value = 0.0
	_layout_mobile_battle_elements()

func _mobile_battle_drag_targets_actor() -> bool:
	if state == null or typeof(state.battle) != TYPE_DICTIONARY:
		return false
	if mobile_battle_drag_button_index < 0 or mobile_battle_drag_button_index >= mobile_battle_card_buttons.size():
		return false
	var action_index = int(mobile_battle_card_buttons[mobile_battle_drag_button_index].get_meta("action_index", -1))
	var hand = _ensure_array(state.battle.get("hand", []))
	if action_index < 0 or action_index >= hand.size():
		return false
	return str(_ensure_dict(hand[action_index]).get("target", "target")) == "actor"

func _mobile_battle_enemy_at_point(pointer_position: Vector2) -> int:
	for button in mobile_battle_enemy_buttons:
		if button.visible and not button.disabled and button.get_global_rect().has_point(pointer_position):
			return int(button.get_meta("enemy_index", -1))
	return -1

func _set_mobile_battle_drop_highlights(active: bool, targets_actor: bool) -> void:
	if mobile_battle_player_drop_zone != null:
		mobile_battle_player_drop_zone.color = Color("79d2be", 0.12) if active and targets_actor else Color(0, 0, 0, 0)
	for button in mobile_battle_enemy_buttons:
		button.modulate = Color("fff1b8") if active and not targets_actor and button.visible and not button.disabled else Color.WHITE

func _reset_mobile_battle_card_drag() -> void:
	mobile_battle_drag_button_index = -1
	mobile_battle_drag_active = false
	mobile_battle_text_scroll_active = false

func _on_mobile_battle_end_turn_pressed() -> void:
	if director == null or state == null or state.phase != "battle":
		return
	for i in range(current_actions.size()):
		var item = _ensure_dict(current_actions[i])
		if str(item.get("cmd", "")) == "battle_end_turn":
			_on_action_pressed(i)
			return
	var before = _audio_snapshot()
	_play_se("se_turn_end", -1.0, 0.015)
	_execute_phase_command({"cmd": "battle_end_turn"})
	director.save_run()
	_refresh_ui()
	_play_audio_after_action(before, "battle_end_turn")

func _toggle_debug_mode() -> void:
	debug_mode_enabled = not debug_mode_enabled
	_refresh_ui()

func _on_debug_defeat_enemy_pressed() -> void:
	if not _debug_tools_available() or director == null or state == null or state.phase != "battle":
		return
	director.debug_defeat_current_enemy()
	director.save_run()
	_refresh_ui()

func _phase_title(phase: String) -> String:
	if phase == "shop" and _is_loop2_plus():
		return "Record Notes"
	return PhaseRegistry.title(phase)

func _debug_tools_available() -> bool:
	return OS.is_debug_build()

func _is_tutorial_loop() -> bool:
	return director != null and director.is_tutorial_run()

func _is_loop2_plus() -> bool:
	return state != null and not _is_tutorial_loop() and state.loop_index >= 2

func _card_cost_label(card: Dictionary) -> String:
	var cost = int(card.get("cost", -1))
	if cost < 0:
		return "X"
	return "%dE" % cost

func _card_target_badge(card: Dictionary) -> String:
	var label = str(card.get("target_label", ""))
	if label != "":
		return "対象:%s" % label
	var target = str(card.get("target", "actor"))
	return "対象:%s" % {
		"target": "単体",
		"actor": "自分",
		"all_enemies": "全体",
		"random_enemy": "ランダム",
		"front_enemy": "前列",
		"same_row": "列",
		"back_enemy": "後列可",
		"lowest_hp_enemy": "低HP",
		"highest_attack_enemy": "高攻撃"
	}.get(target, target)

func _battle_card_label(card: Dictionary, prefix: String, suffix: String) -> String:
	var text = str(card.get("text", ""))
	if text.length() > 34:
		text = text.substr(0, 33) + "..."
	return "%s%s\n%s  %s%s" % [
		prefix,
		str(card.get("name", "Card")),
		_card_target_badge(card),
		text,
		suffix
	]

func _reward_card_label(card: Dictionary) -> String:
	var text = str(card.get("text", ""))
	if text.length() > 42:
		text = text.substr(0, 41) + "..."
	return "%s\n[%s / %s / %s]\n%s" % [
		str(card.get("name", "Unknown")),
		str(card.get("rarity", "common")),
		_card_cost_label(card),
		_card_target_badge(card),
		text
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
	var desc = str(relic.get("desc", ""))
	if desc.length() > 46:
		desc = desc.substr(0, 45) + "..."
	return "%s\n[%s / MP %d]\n%s" % [
		str(relic.get("name", "Unknown")),
		str(relic.get("rarity", "common")),
		director.shop_relic_cost(relic),
		desc
	] + suffix

func _shop_remove_label() -> String:
	var remaining = director.shop_remove_remaining()
	var cost = director.shop_remove_cost()
	var cost_text = "無料" if cost == 0 else "MP %d" % cost
	var reason = _shop_remove_unavailable_reason()
	var suffix = "\n%s" % reason if reason != "" else ""
	return "カード削除\nデッキから1枚削除\n%s / 残り %d%s" % [cost_text, remaining, suffix]

func _shop_upgrade_label() -> String:
	var shop = director.data.run_config.get("shop", {})
	var cost = int(shop.get("upgrade_cost_mp", 2))
	var reason = _shop_upgrade_unavailable_reason()
	var suffix = "\n%s" % reason if reason != "" else ""
	return "カード強化\n未強化カードを1枚強化\nMP %d%s" % [cost, suffix]

func _day_action_button(action: String, copy: Dictionary, lock_reason: String) -> Dictionary:
	var reason = _day_action_unavailable_reason(action, lock_reason)
	var disabled = reason != ""
	var tone = str(copy.get("tone", "day")) if not disabled else "locked"
	var tooltip = "%s\n%s" % [reason, str(copy.get("detail", ""))] if reason != "" else str(copy.get("detail", ""))
	return _action(_day_action_button_label(copy, reason), "day_action", action, disabled, tone, tooltip, _day_action_icon(action), _day_action_image_path(action))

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
	var text = str(card.get("text", ""))
	if text.length() > 38:
		text = text.substr(0, 37) + "..."
	return "%s\n[%s / %s / MP %d]\n%s%s" % [
		str(card.get("name", "Unknown")),
		str(card.get("rarity", "common")),
		_card_cost_label(card),
		director.shop_card_cost(card),
		text,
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
	var base = "未強化カードから1枚選んで強化する。"
	return base if reason == "" else "%s\n%s" % [reason, base]

func _upgradable_deck_count() -> int:
	var count = 0
	for card_variant in state.deck:
		var card = card_variant if typeof(card_variant) == TYPE_DICTIONARY else {}
		if not bool(card.get("upgraded", false)) and typeof(card.get("upgrade", null)) == TYPE_DICTIONARY:
			count += 1
	return count

func _battle_card_unavailable_reason(card: Dictionary, check_target: bool = true) -> String:
	if bool(card.get("locked", false)):
		return "使用不可: LOCK"
	var cost = int(card.get("cost", -1))
	if cost < 0:
		return "使用不可"
	var energy = int(state.battle.get("energy", 0))
	if cost > energy:
		return "Energy不足 %d/%d" % [energy, cost]
	if check_target and director != null and director.has_method("enemy_target_blocked_reason"):
		var selected = int(state.battle.get("selected_enemy_index", 0))
		var target_reason = director.enemy_target_blocked_reason(selected, card)
		if target_reason != "":
			return target_reason
	return ""

func _battle_card_tooltip(card: Dictionary) -> String:
	var reason = _battle_card_unavailable_reason(card)
	var tooltip = _card_tooltip(card)
	if reason != "":
		return "%s\n\n%s" % [reason, tooltip]
	return tooltip

func _battle_card_icon(card: Dictionary) -> String:
	if bool(card.get("locked", false)):
		return "鍵"
	match str(card.get("type", "")):
		"attack":
			return "剣"
		"skill":
			return "盾"
		"power":
			return "力"
		"memory":
			return "記"
	return "札"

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
	return "%s\n%s" % [title, _short_label_line(detail, 20)]

func _short_label_line(text: String, max_chars: int) -> String:
	var line = text.split("\n", false)[0] if text.find("\n") >= 0 else text
	if line.length() <= max_chars:
		return line
	return line.substr(0, max_chars - 1) + "..."

func _day_action_icon(action: String) -> String:
	match action:
		"walk":
			return "歩"
		"nap":
			return "休"
		"chores":
			return "手"
		"shop":
			return "記"
		"book":
			return "本"
	return "・"

func _day_action_image_path(action: String) -> String:
	var loop_directory = "loop2" if _is_loop2_plus() else "loop1"
	match action:
		"walk":
			return "res://assets/icons/day/%s/day_walk.png" % loop_directory
		"nap":
			return "res://assets/icons/day/%s/day_rest.png" % loop_directory
		"chores":
			return "res://assets/icons/day/%s/day_chores.png" % loop_directory
		"shop":
			return "res://assets/icons/day/%s/day_notes.png" % loop_directory
		"book":
			return "res://assets/icons/day/%s/day_book.png" % loop_directory
	return ""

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
		var reads_required = director.book_reads_required(book_id)
		if state.completed_books.has(book_id) or progress >= reads_required:
			parts.append("%s 読了" % _book_title_for_ui(book_id))
		else:
			parts.append("%s あと%d回" % [_book_title_for_ui(book_id), reads_required - progress])
	return "\n".join(parts)

func _tone_for_node(kind: String) -> String:
	match kind:
		"combat":
			return "attack"
		"rest":
			return "rest"
		"treasure":
			return "shop"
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
		"CHEST":
			return "treasure"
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
		"power":
			return "power"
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
