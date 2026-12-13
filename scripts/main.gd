extends Control

const GameInputRouter = preload("res://scripts/ui/game_input_router.gd")
const ResponsiveLayout = preload("res://scripts/ui/layout/responsive_layout.gd")
const ScreenLayout = preload("res://scripts/ui/layout/screen_layout.gd")
const MobileBattleLayout = preload("res://scripts/ui/layout/mobile_battle_layout.gd")
const GameShellBuilder = preload("res://scripts/ui/builders/game_shell_builder.gd")
const OverlayBuilder = preload("res://scripts/ui/builders/overlay_builder.gd")
const TitleBuilder = preload("res://scripts/ui/builders/title_builder.gd")
const ConfigBuilder = preload("res://scripts/ui/builders/config_builder.gd")
const CardWidgets = preload("res://scripts/ui/builders/card_widgets.gd")
const UiWidgets = preload("res://scripts/ui/builders/ui_widgets.gd")
const UiStyles = preload("res://scripts/ui/builders/ui_styles.gd")
const RunState = preload("res://scripts/core/run_state.gd")
const RunDirector = preload("res://scripts/core/run_director.gd")
const SaveManagerClass = preload("res://scripts/core/save_manager.gd")
const SettingsManagerClass = preload("res://scripts/core/settings_manager.gd")
const SePlayerClass = preload("res://scripts/core/se_player.gd")
const PhaseRegistry = preload("res://scripts/core/phase_registry.gd")
const StoryRendererClass = preload("res://scripts/ui/story_renderer.gd")
const StoryScreenViewClass = preload("res://scripts/ui/views/story_screen_view.gd")
const TitleScreenViewClass = preload("res://scripts/ui/views/title_screen_view.gd")
const DayScreenViewClass = preload("res://scripts/ui/views/day_screen_view.gd")
const ConfigScreenViewClass = preload("res://scripts/ui/views/config_screen_view.gd")
const InputModeManagerClass = preload("res://scripts/core/input_mode_manager.gd")
const BgmPlayerClass = preload("res://scripts/core/bgm_player.gd")
const PhaseCommandBusClass = preload("res://scripts/core/phase_command_bus.gd")
const DiagnosticRecorderClass = preload("res://scripts/core/diagnostic_recorder.gd")
const DiagnosticBundleClass = preload("res://scripts/core/diagnostic_bundle.gd")
const RuntimeDiagnosticsClass = preload("res://scripts/core/runtime_diagnostics.gd")
const PhaseActionPresenterClass = preload("res://scripts/ui/presenters/phase_action_presenter.gd")
const PhaseCopyPresenterClass = preload("res://scripts/ui/presenters/phase_copy_presenter.gd")
const RunHistoryPresenterClass = preload("res://scripts/ui/presenters/run_history_presenter.gd")
const TitleSlotPresenterClass = preload("res://scripts/ui/presenters/title_slot_presenter.gd")
const CardCopyPresenterClass = preload("res://scripts/ui/presenters/card_copy_presenter.gd")
const DesktopBattleRendererClass = preload("res://scripts/ui/battle/desktop_battle_renderer.gd")
const MobileBattleRendererClass = preload("res://scripts/ui/battle/mobile_battle_renderer.gd")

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
var story_renderer = StoryRendererClass.new()
var story_paginator = story_renderer.paginator
var story_screen_view = StoryScreenViewClass.new()
var title_screen_view = TitleScreenViewClass.new()
var day_screen_view = DayScreenViewClass.new()
var config_screen_view = ConfigScreenViewClass.new()
var input_mode_manager = InputModeManagerClass.new()
var phase_command_bus = PhaseCommandBusClass.new()
var phase_action_presenter = PhaseActionPresenterClass.new()
var phase_copy_presenter = PhaseCopyPresenterClass.new()
var run_history_presenter = RunHistoryPresenterClass.new()
var title_slot_presenter = TitleSlotPresenterClass.new()
var card_copy_presenter = CardCopyPresenterClass.new()
var desktop_battle_renderer = DesktopBattleRendererClass.new()
var mobile_battle_renderer = MobileBattleRendererClass.new()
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
var background_crossfade_tween = null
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
	_advance_story_reveal(delta)
	_clamp_game_root_to_viewport()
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
	GameInputRouter.route(self, event)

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
	GameInputRouter.ensure_phase_focus(self)

func _refresh_input_prompt() -> void:
	if action_hint_label == null or state == null:
		return
	var base_hint = _action_hint()
	var prompt = input_mode_manager.prompt()
	action_hint_label.text = base_hint if prompt == "" else "%s\n%s" % [base_hint, prompt]

func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	GameShellBuilder.build_background(self)
	GameShellBuilder.build_game_root(self)
	TitleBuilder.build_title_overlay(self)
	ConfigBuilder.build_config_panel(self)
	OverlayBuilder.build_tutorial_overlay(self)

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

func _apply_title_responsive_layout() -> void:
	title_screen_view.apply_responsive_layout(self)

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
		resource_values["count"].text = _backflow_compact_count_text()
	var distortion_icon = hud.get("distortion_icon")
	if distortion_icon != null:
		distortion_icon.texture = _distortion_icon_texture()
		distortion_icon.tooltip_text = _distortion_icon_tooltip()
	_refresh_landscape_relic_strip(hud.get("relic_flow"), 48)
	var meta_label = hud.get("meta")
	if meta_label != null:
		meta_label.text = "LOOP %d  DAY %d" % [_display_loop_number(), state.day]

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

func _apply_responsive_layout() -> void:
	ResponsiveLayout.apply_responsive_layout(self)

func _is_portrait_mock_view() -> bool:
	return ResponsiveLayout.is_portrait_mock_view(self)

func _use_landscape_pixel_battle() -> bool:
	return ResponsiveLayout.use_landscape_pixel_battle(self)

func _use_landscape_pixel_day() -> bool:
	return ResponsiveLayout.use_landscape_pixel_day(self)

func _use_landscape_pixel_night_map() -> bool:
	return ResponsiveLayout.use_landscape_pixel_night_map(self)

func _use_landscape_pixel_story() -> bool:
	return ResponsiveLayout.use_landscape_pixel_story(self)

func _use_landscape_pixel_action_surface() -> bool:
	return ResponsiveLayout.use_landscape_pixel_action_surface(self)

func _pixel_art_prototype_enabled() -> bool:
	if OS.has_environment("COGAME_PIXEL_ART_PROTOTYPE"):
		return OS.get_environment("COGAME_PIXEL_ART_PROTOTYPE") == "1"
	if OS.has_feature("pixel_art_prototype"):
		return true
	if OS.has_feature("web"):
		return false
	return bool(ProjectSettings.get_setting("cogame/pixel_art_default_enabled", false))

func _attach_card_visual(button: Button, compact: bool) -> Dictionary:
	return CardWidgets.attach_card_visual(button, compact)

func _set_card_visual_rect(control: Control, left: float, top: float, right: float, bottom: float) -> void:
	CardWidgets.set_card_visual_rect(control, left, top, right, bottom)

func _style_day_action_icon_button(button: Button, disabled_state: bool, used_state: bool, environment_hotspot: bool = false) -> void:
	UiStyles.style_day_action_icon_button(self, button, disabled_state, used_state, environment_hotspot)

func _style_battle_enemy_button(button: Button, selected: bool, disabled_state: bool) -> void:
	UiStyles.style_battle_enemy_button(self, button, selected, disabled_state)

func _apply_panel_style(panel: PanelContainer, bg: Color, edge: Color, radius: int) -> void:
	UiStyles.apply_panel_style(self, panel, bg, edge, radius)

func _style_button(button: Button, tone: String) -> void:
	UiStyles.style_button(self, button, tone)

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
	title_screen_view.refresh(self)

func _default_save_slot() -> int:
	return SaveManagerClass.DEFAULT_SLOT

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
	return title_slot_presenter.can_continue(summary)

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
	config_screen_view.refresh_labels(self)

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

func _blocked_by_newer_save(slot_id: int, from_config: bool = false) -> bool:
	if not save_manager.has_newer_save(slot_id):
		return false
	var message = "新しいバージョンの保存データがあります。ゲームを更新してください。"
	if from_config:
		_cancel_skip_tutorial_new_game()
		config_status_label.text = message
	else:
		_cancel_run_mode_prompt()
		if tutorial_prompt_panel != null:
			tutorial_prompt_panel.visible = false
		title_status_label.text = message
		title_status_label.visible = true
	return true

func _confirm_skip_tutorial_new_game() -> void:
	var slot_id = selected_slot if session_active else SaveManagerClass.DEFAULT_SLOT
	if _blocked_by_newer_save(slot_id, true):
		return
	settings = _config_from_controls()
	settings_manager.save_settings(settings)
	settings_manager.apply(settings)
	_apply_accessibility_settings()
	if config_tutorial_skip_confirm_panel != null:
		config_tutorial_skip_confirm_panel.visible = false
	config_panel.visible = false
	config_overlay.visible = false
	if session_active and director != null and state != null and director.current_slot() == slot_id:
		director.unlock_tutorial()
	else:
		state = RunState.new()
		director = RunDirector.new()
		director.setup(state, slot_id, save_manager.has_save(slot_id))
		director.unlock_tutorial()
	_enter_game_from_config(slot_id)

func _replay_tutorial_from_config() -> void:
	var slot_id = selected_slot if session_active else SaveManagerClass.DEFAULT_SLOT
	if _blocked_by_newer_save(slot_id, true):
		return
	settings = _config_from_controls()
	settings_manager.save_settings(settings)
	settings_manager.apply(settings)
	_apply_accessibility_settings()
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
	return "逆流値 %d/100　%s\n100に達すると100消費して逆流が1回発生します。\nターン終了時、持ち越さず失うEN × Dayだけ増加します。%s\n\n%s" % [value, _backflow_cumulative_text(), pending_text, _backflow_count_tooltip()]

func _backflow_risk_thresholds() -> Dictionary:
	var defaults = {"stable_max": 7, "caution_max": 14, "danger_max": 24, "critical_min": 25}
	if director == null or director.data == null:
		return defaults
	var rules = _ensure_dict(director.data.ending_rules)
	var routes = _ensure_dict(rules.get("routes", {}))
	var true_route = _ensure_dict(routes.get("true", {}))
	var normal_route = _ensure_dict(routes.get("normal", {}))
	var fiction_route = _ensure_dict(routes.get("fiction", {}))
	var backflow_rules = _ensure_dict(rules.get("backflow", {}))
	var values = [
		true_route.get("backflow_max", defaults["stable_max"]),
		normal_route.get("backflow_max", defaults["caution_max"]),
		fiction_route.get("backflow_max", defaults["danger_max"]),
		backflow_rules.get("bad_min", defaults["critical_min"])
	]
	for value in values:
		if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
			return defaults
	var stable_max = int(values[0])
	var caution_max = int(values[1])
	var danger_max = int(values[2])
	var critical_min = int(values[3])
	if stable_max < 0 or caution_max <= stable_max or danger_max <= caution_max or critical_min != danger_max + 1:
		return defaults
	return {"stable_max": stable_max, "caution_max": caution_max, "danger_max": danger_max, "critical_min": critical_min}

func _backflow_risk_state(count: int = -1) -> Dictionary:
	var total = maxi(0, int(state.backflow_total_count) if count < 0 and state != null else count)
	if state != null and bool(state.tutorial_mode):
		return {"id": "tutorial", "label": "", "color": TEXT_MUTE, "next_threshold": -1, "next_label": "", "remaining": -1}
	var thresholds = _backflow_risk_thresholds()
	var stable_max = int(thresholds["stable_max"])
	var caution_max = int(thresholds["caution_max"])
	var danger_max = int(thresholds["danger_max"])
	if total <= stable_max:
		return {"id": "stable", "label": "安定", "color": TEAL, "next_threshold": stable_max + 1, "next_label": "注意", "remaining": stable_max + 1 - total}
	if total <= caution_max:
		return {"id": "caution", "label": "注意", "color": GOLD, "next_threshold": caution_max + 1, "next_label": "危険", "remaining": caution_max + 1 - total}
	if total <= danger_max:
		return {"id": "danger", "label": "危険", "color": RED, "next_threshold": danger_max + 1, "next_label": "臨界", "remaining": danger_max + 1 - total}
	return {"id": "critical", "label": "臨界", "color": Color("d98cc6"), "next_threshold": -1, "next_label": "", "remaining": -1}

func _backflow_cumulative_text(count: int = -1) -> String:
	var total = maxi(0, int(state.backflow_total_count) if count < 0 and state != null else count)
	var text = "累計%d回" % total
	var risk = _backflow_risk_state(total)
	if str(risk.get("label", "")) == "":
		return text
	text += "　%s" % str(risk.get("label", ""))
	if int(risk.get("remaining", -1)) == 1:
		text += "・あと1回で%s" % str(risk.get("next_label", ""))
	return text

func _backflow_compact_count_text(count: int = -1) -> String:
	var total = maxi(0, int(state.backflow_total_count) if count < 0 and state != null else count)
	var risk = _backflow_risk_state(total)
	if str(risk.get("label", "")) == "":
		return str(total)
	var text = "%d %s" % [total, str(risk.get("label", ""))]
	if int(risk.get("remaining", -1)) == 1:
		text += "・残1"
	return text

func _backflow_count_tooltip() -> String:
	var base = "逆流の累計発生回数\nこの周回で逆流が発生した合計回数です。"
	if state != null and bool(state.tutorial_mode):
		return base
	var thresholds = _backflow_risk_thresholds()
	var stable_max = int(thresholds["stable_max"])
	var caution_max = int(thresholds["caution_max"])
	var danger_max = int(thresholds["danger_max"])
	var text = "%s\n本編では累計回数が結末の方向に影響します。\n安定 0–%d / 注意 %d–%d / 危険 %d–%d / 臨界 %d以上" % [base, stable_max, stable_max + 1, caution_max, caution_max + 1, danger_max, danger_max + 1]
	var risk = _backflow_risk_state()
	if int(risk.get("remaining", -1)) == 1:
		text += "\nあと1回の逆流で「%s」に入ります。" % str(risk.get("next_label", ""))
	return text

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
			return _backflow_count_tooltip()
		"block":
			return "ブロック\n受けるダメージを軽減し、基本的に次のターンへ持ち越しません。"
	return ""

func _backflow_status_text() -> String:
	if state == null:
		return "逆流 0/100"
	var text = "逆流 %d/100 %s" % [state.st, _backflow_cumulative_text()]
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
		if str(summary.get("phase", "")) == "ended":
			_show_run_mode_prompt(slot_id)
			return
	_start_slot_with_tutorial(slot_id, continue_existing, true)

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
	if _blocked_by_newer_save(slot_id):
		return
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
	_set_header_resource_value("backflow", "%d/100  %s" % [state.st, _backflow_cumulative_text()])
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
	var backflow_value_text = "%d / 100  %s" % [state.st, _backflow_cumulative_text()]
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
	_apply_backflow_risk_presentation()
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

func _apply_backflow_risk_presentation() -> void:
	if state == null:
		return
	var risk = _backflow_risk_state()
	var color = risk.get("color", TEXT_MUTE)
	var tooltip = _backflow_count_tooltip()
	var header_metric = _ensure_dict(header_resource_values.get("backflow", {}))
	var header_panel = header_metric.get("panel")
	var header_value = header_metric.get("value")
	if header_panel != null:
		header_panel.tooltip_text = tooltip
	if header_value != null:
		header_value.tooltip_text = tooltip
		header_value.add_theme_color_override("font_color", color)
	if not st_metric.is_empty():
		var metric_value = st_metric.get("value")
		if metric_value != null:
			metric_value.add_theme_color_override("font_color", color)
	for hud_variant in [landscape_night_hud, landscape_day_hud, landscape_adv_hud, landscape_action_hud]:
		var hud = _ensure_dict(hud_variant)
		var count_label = _ensure_dict(hud.get("resource_values", {})).get("count")
		if count_label != null:
			count_label.tooltip_text = tooltip
			count_label.add_theme_color_override("font_color", color)
	if not landscape_battle_resource_values.is_empty():
		var battle_count_label = landscape_battle_resource_values.get("count")
		if battle_count_label != null:
			battle_count_label.tooltip_text = tooltip
			battle_count_label.add_theme_color_override("font_color", color)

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
			var chip = UiWidgets.make_chip(self, template_column, str(token_variant), Color("20334b"), _route_kind_edge(_kind_for_token(str(token_variant))))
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
		var chip = UiWidgets.make_chip(self, route_flow, "Day Hub", Color("20334b"), TEAL)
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
	scene_body_text.visible_characters = story_renderer.visible_character_count() if _story_presentation_active() else -1

func _refresh_battle_panel() -> void:
	desktop_battle_renderer.render_panel(self)

func _refresh_battle_stage() -> void:
	desktop_battle_renderer.render_stage(self)

func _refresh_enemy_slots() -> void:
	desktop_battle_renderer.render_enemies(self)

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
	var title_visible = title_overlay != null and title_overlay.visible
	var target_modulate = Color(1, 1, 1, 1.0 if title_visible or pixel_night_map else 0.92 if _use_landscape_pixel_battle() else 0.68 if _pixel_art_prototype_enabled() else 0.42)
	if path == current_background_path:
		if background_crossfade_tween == null:
			background_image_rect.modulate = target_modulate
		return
	var had_previous_texture = background_image_rect.texture != null
	current_background_path = path
	if path == "" or not _image_asset_exists(path):
		background_image_rect.texture = null
		_clear_background_crossfade(target_modulate)
		return
	var texture = _load_image_texture(path)
	if texture is Texture2D:
		background_image_rect.texture = texture
		_start_background_crossfade(had_previous_texture, target_modulate)
	else:
		background_image_rect.texture = null
		current_background_path = ""
		_clear_background_crossfade(target_modulate)

func _start_background_crossfade(had_previous_texture: bool, target_modulate: Color) -> void:
	_clear_background_crossfade(target_modulate)
	if not had_previous_texture or not _motion_effects_enabled():
		return
	background_image_rect.modulate = Color(target_modulate.r, target_modulate.g, target_modulate.b, minf(0.12, target_modulate.a))
	background_crossfade_tween = create_tween()
	background_crossfade_tween.tween_property(background_image_rect, "modulate:a", target_modulate.a, 0.28 / _animation_speed())
	background_crossfade_tween.finished.connect(_finish_background_crossfade.bind(target_modulate))

func _clear_background_crossfade(target_modulate: Color) -> void:
	if background_crossfade_tween != null and background_crossfade_tween.is_valid():
		background_crossfade_tween.kill()
	background_crossfade_tween = null
	if background_image_rect != null:
		background_image_rect.modulate = target_modulate

func _finish_background_crossfade(target_modulate: Color) -> void:
	background_crossfade_tween = null
	if background_image_rect != null:
		background_image_rect.modulate = target_modulate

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
	ScreenLayout.apply_screen_layout(self)

func _clamp_game_root_to_viewport() -> void:
	ScreenLayout.clamp_game_root_to_viewport(self)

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
	return phase_copy_presenter.scene_detail(self)

func _scene_body_text() -> String:
	if state == null or director == null:
		return ""
	_sync_story_paginator()
	if _story_presentation_active():
		return story_renderer.current_text()
	if state.phase != "ended":
		return director.narrative_text()
	return "結末本文\n\n%s" % state.ending_text

func _sync_story_paginator() -> void:
	if state == null or director == null or not _story_phase_supported() or _story_repeat_assist_bypass():
		story_renderer.clear("phase:%s" % (str(state.phase) if state != null else "none"))
		return
	story_renderer.configure(_story_identity(), _story_source_text(), _motion_effects_enabled())

func _story_phase_supported() -> bool:
	return state != null and str(state.phase) in ["event", "memory_choice", "final_choice", "ended"]

func _story_repeat_assist_bypass() -> bool:
	return state != null and state.phase == "event" and _repeat_run_assist_active() and _current_event_is_seen_repeat()

func _story_pagination_active() -> bool:
	return _story_phase_supported() and not _story_repeat_assist_bypass() and story_paginator.pages.size() > 1

func _story_presentation_active() -> bool:
	return _story_phase_supported() and not _story_repeat_assist_bypass()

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
	var changed = story_renderer.previous(_motion_effects_enabled()) if direction < 0 else story_renderer.next(_motion_effects_enabled())
	if not changed:
		return
	_reset_event_choice_confirmation()
	_play_se("se_ui_cancel" if direction < 0 else "se_ui_confirm", -4.0, 0.01)
	_refresh_ui()
	_animate_story_page()

func _complete_story_reveal() -> void:
	if not story_renderer.reveal_all():
		return
	_apply_story_reveal_to_labels()
	_refresh_ui()
	_apply_screen_layout()

func _advance_story_reveal(delta: float) -> void:
	if not story_renderer.is_revealing():
		return
	var was_revealing = true
	if not story_renderer.advance(delta, StoryRendererClass.DEFAULT_CHARACTERS_PER_SECOND * maxf(0.25, _animation_speed())):
		return
	_apply_story_reveal_to_labels()
	if was_revealing and not story_renderer.is_revealing():
		_refresh_ui()
		_apply_screen_layout()

func _apply_story_reveal_to_labels() -> void:
	var visible_count = story_renderer.visible_character_count()
	for node in [scene_body_text, mobile_adv_body_text]:
		if node != null:
			node.visible_characters = visible_count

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
	return "%s\n%s\n\nLoop %d / Day %d / %s　HP %d/%d　MP %d\nデッキ %d枚　レリック %d個　逆流累計 %d回　戦闘 %d回　Retire %d回\n実プレイ %s（戦闘 %s / 物語・選択 %s）%s" % [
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
		state.retire_count,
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
	return run_history_presenter.format_duration(seconds)

func _run_history_comparison_text() -> String:
	if director == null or state == null:
		return ""
	return run_history_presenter.comparison_text(_run_history_entries(), state.run_mode)

func _refresh_config_run_history() -> void:
	config_screen_view.refresh_run_history(self)

func _achievement_definitions() -> Array:
	return ACHIEVEMENTS

func _run_history_entries() -> Array:
	if session_active and director != null:
		return director.run_history.duplicate(true)
	var profile = _achievement_profile()
	return _ensure_array(profile.get("run_history", [])).duplicate(true)

func _run_mode_label(value) -> String:
	return "Hard" if str(value).to_lower() == "hard" else "Normal"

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
	day_screen_view.render(self)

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
	story_screen_view.render(self)

func _mobile_adventure_body() -> String:
	return story_screen_view.body_text(self)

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
	mobile_battle_renderer.render(self)

func _layout_mobile_battle_elements() -> void:
	MobileBattleLayout.layout_mobile_battle_elements(self)

func _render_mobile_battle_enemies() -> void:
	mobile_battle_renderer.render_enemies(self)

func _render_mobile_battle_cards() -> void:
	mobile_battle_renderer.render_cards(self)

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
	return ResponsiveLayout.is_compact(ResponsiveLayout.available_size(self))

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
	if not _story_presentation_active():
		return phase_actions
	var navigation = _story_navigation_actions()
	return story_renderer.actions(phase_actions, navigation)

func _build_phase_actions() -> Array:
	return phase_action_presenter.build(self)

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
	return card_copy_presenter.type_label(card_type)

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
	return card_copy_presenter.card_tooltip(card, self)

func _effects_summary(effects_value, include_empty: bool = false) -> String:
	return card_copy_presenter.effects_summary(effects_value, include_empty, self)

func _effect_summary(effect_value) -> String:
	return card_copy_presenter.effect_summary(effect_value, self)

func _effect_backflow_st_delta(effect: Dictionary) -> int:
	return card_copy_presenter._effect_backflow_st_delta(effect, self)

func _buff_effect_summary(effect: Dictionary) -> String:
	return card_copy_presenter._buff_effect_summary(effect)

func _flag_effect_summary(flag_id: String) -> String:
	return card_copy_presenter._flag_effect_summary(flag_id, self)

func _book_title_for_ui(book_id: String) -> String:
	return card_copy_presenter._book_title(book_id, self)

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
	return card_copy_presenter.distortion_effect_label(amount)

func _status_label_for_ui(status_id: String) -> String:
	return card_copy_presenter.status_label(status_id)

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
	return phase_copy_presenter.action_hint(self)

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
	if command == "story_reveal":
		_complete_story_reveal()
		return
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
	return phase_copy_presenter.title(phase, self)

func _debug_tools_available() -> bool:
	return OS.is_debug_build()

func _is_tutorial_loop() -> bool:
	return director != null and director.is_tutorial_run()

func _is_loop2_plus() -> bool:
	return state != null and not _is_tutorial_loop() and state.loop_index >= 2

func _card_cost_label(card: Dictionary) -> String:
	return card_copy_presenter.cost_label(card)

func _card_target_badge(card: Dictionary) -> String:
	return card_copy_presenter.target_badge(card)

func _battle_card_label(card: Dictionary, prefix: String, suffix: String) -> String:
	return card_copy_presenter.battle_label(card, prefix, suffix)

func _reward_card_label(card: Dictionary) -> String:
	return card_copy_presenter.reward_label(card)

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
	return card_copy_presenter.shop_label(card, self)

func _shop_card_unavailable_reason(card: Dictionary) -> String:
	if card.is_empty():
		return "売り切れ"
	var cost = director.shop_card_cost(card)
	if state.mp < cost:
		return "MP不足 %d/%d" % [state.mp, cost]
	return ""

func _shop_card_tooltip(card: Dictionary) -> String:
	return card_copy_presenter.shop_tooltip(card, self)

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
	return director.battle_card_unavailable_reason(card, check_target)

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
