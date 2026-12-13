extends RefCounted

const COMBAT_ATTACK_FLASH = Color("ff4f5e")
const COMBAT_BLOCK_FLASH = Color("4acfff")
const ENEMY_ATTACK_ANTICIPATION_SECONDS = 0.36
const ENEMY_ATTACK_RECOVERY_SECONDS = 0.34
const ENEMY_ATTACK_WINDUP_DISTANCE = 10.0
const ENEMY_ATTACK_LUNGE_DISTANCE = 52.0

const BACKFLOW_EFFECTS = {
	"mp_leak": "MP -%d",
	"weak": "弱体 +%d",
	"vulnerable": "脆弱 +%d",
	"sedate": "次ターンEN -%d",
	"combat_curse": "捨て札に一時的な呪い +%d枚",
}

var backflow_count := 0
var backflow_amounts := {}
var backflow_fade: Tween
var backflow_alert_generation = 0
var observed_block_absorb_serial = -1
var observed_hp_damage_serial = -1
var observed_enemy_attack_effect_serial = -1
var observed_enemy_defeat_effect_serial = -1

var host

func _init(scene) -> void:
	host = scene

# Multiple draws can resolve between renders. Only live draws reach this buffer.
func record_backflow(kind: String, amount: int) -> void:
	backflow_count += 1
	backflow_amounts[kind] = int(backflow_amounts.get(kind, 0)) + amount

func reset_backflow() -> void:
	backflow_count = 0
	backflow_amounts.clear()
	backflow_alert_generation += 1
	if backflow_fade != null and backflow_fade.is_valid():
		backflow_fade.kill()
	_hide_backflow_alert(backflow_alert_generation)

func _backflow_text() -> String:
	# At turn end the next hand may already have consumed the penalty.
	var applied = backflow_amounts.has("sedate") and host.director.battle_effects.status_value("player", "sedate") == 0
	if backflow_count == 1:
		if applied:
			return "逆流発生\n思考が止まる。このターンのエナジー -1。"
		return "逆流発生\n%s" % host.state.last_backflow_result
	var parts = []
	for kind in backflow_amounts:
		if kind == "mp_leak" and backflow_amounts[kind] == 0:
			parts.append("MP減少なし")
		else:
			var phrase = "このターンEN -%d" if kind == "sedate" and applied else BACKFLOW_EFFECTS[kind]
			parts.append(phrase % backflow_amounts[kind])
	return "逆流発生 ×%d\n%s" % [backflow_count, "　".join(parts)]

func refresh_backflow_effect() -> void:
	if host.state == null or host.state.phase != "battle":
		if backflow_count > 0 or host.backflow_alert_panel.visible:
			reset_backflow()
		return
	if backflow_count == 0:
		return
	var message = _backflow_text()
	reset_backflow()
	host._play_se("se_backflow_trigger", -1.0)
	var generation = backflow_alert_generation
	if host.backflow_alert_panel != null:
		host.backflow_alert_label.text = message
		host.backflow_alert_panel.modulate = Color.WHITE
		host.backflow_alert_panel.visible = true
	var speed = host._animation_speed()
	for panel in [host.battle_panel_node, host.mobile_battle_panel]:
		if panel != null and panel.visible:
			if host._flash_effects_enabled():
				panel.modulate = Color("d98cc6")
				var flash_tween = host.create_tween()
				flash_tween.tween_property(panel, "modulate", Color.WHITE, 0.45 / speed)
			else:
				panel.modulate = Color.WHITE
	if not host._motion_effects_enabled():
		host.get_tree().create_timer(2.0).timeout.connect(_hide_backflow_alert.bind(generation))
		return
	backflow_fade = host.create_tween()
	backflow_fade.tween_interval(1.5 / speed)
	backflow_fade.tween_property(host.backflow_alert_panel, "modulate:a", 0.0, 0.35 / speed)
	backflow_fade.tween_callback(_hide_backflow_alert.bind(generation))

func refresh_block_absorb_effect() -> void:
	if host.state == null or host.state.phase != "battle":
		observed_block_absorb_serial = -1
		return
	var serial = int(host.state.battle.get("block_absorb_serial", 0))
	if observed_block_absorb_serial < 0 or serial <= 0 or serial < observed_block_absorb_serial:
		observed_block_absorb_serial = serial
		return
	if serial == observed_block_absorb_serial:
		return
	observed_block_absorb_serial = serial
	var flash_target: CanvasItem = null
	var block_broken = false
	if str(host.state.battle.get("last_block_absorb_side", "")) == "enemy":
		var enemy_index = int(host.state.battle.get("last_block_absorb_enemy_index", -1))
		var enemies = host._battle_enemies()
		if enemy_index >= 0 and enemy_index < enemies.size():
			block_broken = int(host._ensure_dict(enemies[enemy_index]).get("block", 0)) <= 0
			var slot_index = int(host._ensure_dict(enemies[enemy_index]).get("slot_index", enemy_index))
			if slot_index >= 0 and slot_index < host.mobile_battle_enemy_visuals.size():
				var block_panel = host._ensure_dict(host.mobile_battle_enemy_visuals[slot_index]).get("block_panel")
				if block_panel != null and block_panel.visible:
					flash_target = block_panel
			if flash_target == null and not _pending_hp_damage_flash_matches("enemy", enemy_index):
				flash_target = _enemy_flash_target(enemy_index)
	else:
		block_broken = int(host.state.battle.get("player_block", 0)) <= 0
		if host.mobile_battle_player_block_panel != null and host.mobile_battle_player_block_panel.visible:
			flash_target = host.mobile_battle_player_block_panel
		elif not _pending_hp_damage_flash_matches("player", -1):
			flash_target = _player_flash_target()
	_flash_combat_item(flash_target, COMBAT_BLOCK_FLASH)
	if block_broken:
		host._play_se("se_block_break", -2.0, 0.025)

func refresh_enemy_attack_effect() -> void:
	if host.state == null or host.state.phase != "battle":
		observed_enemy_attack_effect_serial = -1
		return
	var serial = int(host.state.battle.get("enemy_attack_effect_serial", 0))
	var pending_now = host._ensure_array(host.state.battle.get("pending_enemy_attack_effects", []))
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
	var effect_queue = host._ensure_array(host.state.battle.get("pending_enemy_attack_effects", [])).duplicate(true)
	host.state.battle["pending_enemy_attack_effects"] = []
	if effect_queue.is_empty():
		return
	# The queued sequence owns these impact flashes, so the legacy aggregate flash
	# must not fire early and hide which enemy launched the attack.
	observed_block_absorb_serial = int(host.state.battle.get("block_absorb_serial", 0))
	observed_hp_damage_serial = int(host.state.battle.get("hp_damage_serial", 0))
	_play_enemy_attack_sequence(effect_queue)

func _play_enemy_attack_sequence(effect_queue: Array) -> void:
	var battle = host.state.battle
	await host.get_tree().process_frame
	for effect_variant in effect_queue:
		# The player can leave or resume the run before the queued frame.
		if not is_instance_valid(host) or host.state == null or not is_same(host.state.battle, battle):
			return
		await _play_enemy_attack_event(host._ensure_dict(effect_variant))

func _play_enemy_attack_event(effect_data: Dictionary) -> void:
	var source = _enemy_attack_source_target(int(effect_data.get("source_slot_index", -1)))
	var target = _player_attack_impact_target()
	if target == null:
		return
	var hp_damage = int(effect_data.get("hp_damage", 0))
	var speed = host._animation_speed()
	if not host._motion_effects_enabled():
		host._play_se("se_enemy_attack", -2.0, 0.025)
		if hp_damage > 0:
			host._play_se("se_hp_damage_player", -1.0, 0.025)
		elif bool(effect_data.get("block_broken", false)):
			host._play_se("se_block_break", -2.0, 0.025)
		return
	if source != null:
		_flash_combat_item(source, Color("ff9a63"))
	host._play_se("se_enemy_attack", -2.0, 0.025)
	if source != null:
		await _play_enemy_attack_lunge(source, target, speed)
	else:
		await host.get_tree().create_timer(ENEMY_ATTACK_ANTICIPATION_SECONDS / speed).timeout

	var impact_color = COMBAT_ATTACK_FLASH if hp_damage > 0 else COMBAT_BLOCK_FLASH
	_flash_combat_item(target, impact_color)
	if hp_damage > 0:
		host._play_se("se_hp_damage_player", -1.0, 0.025)
	elif bool(effect_data.get("block_broken", false)):
		host._play_se("se_block_break", -2.0, 0.025)
	if source != null:
		await _recover_enemy_attack_lunge(source, speed)
	else:
		await host.get_tree().create_timer(ENEMY_ATTACK_RECOVERY_SECONDS / speed).timeout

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
	var lunge_tween = host.create_tween()
	lunge_tween.tween_property(source, "position", windup_position, windup_seconds / speed) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	lunge_tween.tween_property(source, "position", lunge_position, lunge_seconds / speed) \
		.set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	await lunge_tween.finished

func _recover_enemy_attack_lunge(source: Control, speed: float) -> void:
	var origin = source.get_meta("enemy_attack_lunge_origin", source.position) as Vector2
	var recovery_tween = host.create_tween()
	recovery_tween.tween_property(source, "position", origin, ENEMY_ATTACK_RECOVERY_SECONDS / speed) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await recovery_tween.finished
	source.remove_meta("enemy_attack_lunge_origin")

func _enemy_attack_source_target(slot_index: int) -> Control:
	if slot_index >= 0 and slot_index < host.mobile_battle_enemy_buttons.size():
		var mobile_source = host.mobile_battle_enemy_buttons[slot_index]
		if mobile_source.visible:
			return mobile_source
	for desktop_button in host.battle_enemy_slots:
		if int(desktop_button.get_meta("slot_index", -1)) == slot_index and desktop_button.visible:
			return desktop_button
	return null

func _player_attack_impact_target() -> Control:
	if host.mobile_battle_player_drop_zone != null and host.mobile_battle_player_drop_zone.visible:
		return host.mobile_battle_player_drop_zone
	if host.player_panel_node != null and host.player_panel_node.visible:
		return host.player_panel_node
	return _player_flash_target() as Control

func refresh_hp_damage_effect() -> void:
	if host.state == null or host.state.phase != "battle":
		observed_hp_damage_serial = -1
		return
	var serial = int(host.state.battle.get("hp_damage_serial", 0))
	if observed_hp_damage_serial < 0 or serial <= 0 or serial < observed_hp_damage_serial:
		observed_hp_damage_serial = serial
		return
	if serial == observed_hp_damage_serial:
		return
	observed_hp_damage_serial = serial
	var damaged_side = str(host.state.battle.get("last_hp_damage_side", ""))
	if damaged_side == "enemy":
		host._play_se("se_hp_damage_enemy", -1.0, 0.035)
		var enemy_index = int(host.state.battle.get("last_hp_damage_enemy_index", -1))
		_flash_combat_item(_enemy_flash_target(enemy_index), COMBAT_ATTACK_FLASH)
	elif damaged_side == "player":
		host._play_se("se_hp_damage_player", -1.0, 0.025)
		_flash_combat_item(_player_flash_target(), COMBAT_ATTACK_FLASH)

func refresh_enemy_defeat_effect() -> void:
	if host.state == null:
		return
	var serial = int(host.state.enemy_defeat_effect_serial)
	if observed_enemy_defeat_effect_serial < 0 or serial < observed_enemy_defeat_effect_serial:
		observed_enemy_defeat_effect_serial = serial
		return
	if serial == observed_enemy_defeat_effect_serial:
		return
	observed_enemy_defeat_effect_serial = serial
	var effect_queue = host._ensure_array(host.state.pending_enemy_defeat_effects).duplicate(true)
	host.state.pending_enemy_defeat_effects.clear()
	if effect_queue.is_empty():
		effect_queue.append(host.state.last_enemy_defeat_effect)
	for effect_variant in effect_queue:
		_play_enemy_defeat_effect(host._ensure_dict(effect_variant))

func _play_enemy_defeat_effect(effect_data: Dictionary) -> void:
	if effect_data.is_empty():
		return
	host._play_se("se_enemy_defeat", -1.0, 0.035)
	if not host._motion_effects_enabled():
		return
	var effect_kind = str(effect_data.get("effect_kind", "common"))
	var effect_color = Color("a7efff")
	if effect_kind == "elite":
		effect_color = Color("b98cff")
	elif effect_kind == "boss":
		effect_color = Color("ffd66b")
	var slot_index = int(effect_data.get("slot_index", 1))
	var source_control: Control = null
	if (host._is_portrait_mock_view() or host._use_landscape_pixel_battle()) and slot_index >= 0 and slot_index < host.mobile_battle_enemy_buttons.size():
		source_control = host.mobile_battle_enemy_buttons[slot_index]
	else:
		for desktop_button in host.battle_enemy_slots:
			if int(desktop_button.get_meta("slot_index", -1)) == slot_index:
				source_control = desktop_button
				break
	var effect_rect = Rect2((host.get_viewport_rect().size - Vector2(220, 230)) * 0.5, Vector2(220, 230))
	if source_control != null:
		effect_rect = Rect2(source_control.get_screen_position(), source_control.size)
	var effect_root = Control.new()
	effect_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	effect_root.z_index = 1200
	effect_root.size = effect_rect.size
	effect_root.pivot_offset = effect_rect.size * 0.5
	host.add_child(effect_root)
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
	enemy_image.texture = host._load_image_texture(host._enemy_image_path(host._ensure_dict(effect_data.get("enemy", {}))))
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
	var speed = maxf(0.01, host._animation_speed())
	var flash_tween = host.create_tween()
	flash_tween.tween_property(white_flash, "modulate:a", 0.0, 0.12 / speed)
	var dissolve_tween = host.create_tween()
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
		host.add_child(fragment)
		var fragment_tween = host.create_tween()
		fragment_tween.set_parallel(true)
		fragment_tween.tween_property(fragment, "position", fragment.position + offset, 0.46 / maxf(0.01, host._animation_speed()))
		fragment_tween.tween_property(fragment, "modulate:a", 0.0, 0.38 / maxf(0.01, host._animation_speed())).set_delay(0.08 / maxf(0.01, host._animation_speed()))
		fragment_tween.chain().tween_callback(fragment.queue_free)

func _play_boss_defeat_shake() -> void:
	if host.game_root == null or not host._motion_effects_enabled():
		return
	var origin = host.game_root.position
	var duration = 0.035 / host._animation_speed()
	var shake_tween = host.create_tween()
	shake_tween.tween_property(host.game_root, "position", origin + Vector2(6, -3), duration)
	shake_tween.tween_property(host.game_root, "position", origin + Vector2(-6, 3), duration)
	shake_tween.tween_property(host.game_root, "position", origin + Vector2(4, 2), duration)
	shake_tween.tween_property(host.game_root, "position", origin + Vector2(-3, -2), duration)
	shake_tween.tween_property(host.game_root, "position", origin, duration)

func _pending_hp_damage_flash_matches(side: String, enemy_index: int) -> bool:
	if host.state == null or int(host.state.battle.get("hp_damage_serial", 0)) <= observed_hp_damage_serial:
		return false
	if str(host.state.battle.get("last_hp_damage_side", "")) != side:
		return false
	return side != "enemy" or int(host.state.battle.get("last_hp_damage_enemy_index", -1)) == enemy_index

func _enemy_flash_target(enemy_index: int) -> CanvasItem:
	var enemies = host._battle_enemies()
	if enemy_index < 0 or enemy_index >= enemies.size():
		return null
	var slot_index = int(host._ensure_dict(enemies[enemy_index]).get("slot_index", enemy_index))
	if slot_index >= 0 and slot_index < host.mobile_battle_enemy_buttons.size():
		var mobile_button = host.mobile_battle_enemy_buttons[slot_index]
		if mobile_button.visible:
			return mobile_button
	for desktop_button in host.battle_enemy_slots:
		if int(desktop_button.get_meta("slot_index", -1)) == slot_index and desktop_button.visible:
			return desktop_button
	return host.battle_stage_box if host.battle_stage_box != null and host.battle_stage_box.visible else null

func _player_flash_target() -> CanvasItem:
	if host.mobile_battle_player_hp_bar != null and host.mobile_battle_player_hp_bar.visible:
		return host.mobile_battle_player_hp_bar
	var hp_metric_ui = host._ensure_dict(host.header_resource_values.get("hp", {}))
	var hp_panel = hp_metric_ui.get("panel")
	if hp_panel != null and hp_panel.visible:
		return hp_panel
	return host.player_panel_node if host.player_panel_node != null and host.player_panel_node.visible else null

func _player_block_flash_target() -> CanvasItem:
	if host.mobile_battle_player_drop_zone != null and host.mobile_battle_player_drop_zone.visible:
		return host.mobile_battle_player_drop_zone
	if host.player_panel_node != null and host.player_panel_node.visible:
		return host.player_panel_node
	var block_metric_ui = host._ensure_dict(host.header_resource_values.get("block", {}))
	var block_panel = block_metric_ui.get("panel")
	if block_panel != null and block_panel.visible:
		return block_panel
	return _player_flash_target()

func _flash_combat_item(target: CanvasItem, flash_color: Color) -> void:
	if target == null or not target.visible:
		return
	var speed = host._animation_speed()
	if not host._flash_effects_enabled():
		target.modulate = Color.WHITE
		return
	var target_control = target as Control
	if target_control == null:
		target.modulate = flash_color
		var fallback_tween = host.create_tween()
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
	var flash_tween = host.create_tween()
	flash_tween.tween_interval(0.08 / speed)
	flash_tween.tween_property(glow, "modulate:a", 0.0, 0.52 / speed)
	flash_tween.tween_callback(glow.queue_free)

func _hide_backflow_alert(generation: int) -> void:
	if generation != backflow_alert_generation or host.backflow_alert_panel == null:
		return
	host.backflow_alert_panel.visible = false
	host.backflow_alert_panel.modulate = Color.WHITE

func flash_player_block() -> void:
	_flash_combat_item(_player_block_flash_target(), COMBAT_BLOCK_FLASH)
