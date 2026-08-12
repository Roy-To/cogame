extends Node
class_name SePlayer

const POOL_SIZE = 12
const DEFAULT_COOLDOWN_MS = 45
const BATTLE_VOLUME_OFFSET_DB = -3.0
const TRIMMED_WAV_IDS = {
	"se_backflow_trigger": true,
	"se_map_node_select": true,
	"se_card_upgrade": true,
	"se_card_memory": true,
	"se_memory_write": true,
	"se_battle_start": true,
}
const CATEGORY_BY_ID = {
	"se_ui_hover": "ui", "se_ui_confirm": "ui", "se_ui_cancel": "ui",
	"se_ui_locked": "ui", "se_ui_panel_open": "ui", "se_save_complete": "ui",
	"se_map_node_select": "progression", "se_day_action": "progression",
	"se_event_choice": "progression", "se_rest_heal": "progression",
	"se_shop_purchase": "progression", "se_card_remove": "progression",
	"se_card_upgrade": "progression",
	"se_reward_open": "reward", "se_reward_card": "reward",
	"se_reward_relic": "reward", "se_mp_gain": "reward",
	"se_battle_start": "battle", "se_card_draw": "battle",
	"se_card_shuffle": "battle", "se_card_attack": "battle",
	"se_card_skill": "battle", "se_card_power": "battle",
	"se_card_memory": "battle", "se_card_exhaust": "battle",
	"se_turn_end": "battle", "se_block_gain": "battle", "se_block_break": "battle",
	"se_hp_damage_player": "battle", "se_hp_damage_enemy": "battle",
	"se_heal": "battle", "se_status_buff": "battle", "se_status_debuff": "battle",
	"se_enemy_intent": "battle", "se_enemy_attack": "battle",
	"se_enemy_defend": "battle", "se_enemy_defeat": "battle",
	"se_battle_victory": "battle", "se_battle_defeat": "battle",
	"se_backflow_trigger": "memory", "se_memory_seal": "memory",
	"se_memory_touch": "memory", "se_memory_write": "memory",
	"se_final_gate_open": "memory", "se_ending_reveal": "memory",
}

var _players: Array[AudioStreamPlayer] = []
var _stream_cache: Dictionary = {}
var _last_played_ms: Dictionary = {}
var _next_player := 0

func _ready() -> void:
	for _index in range(POOL_SIZE):
		var player = AudioStreamPlayer.new()
		player.bus = "SE"
		add_child(player)
		_players.append(player)

func _exit_tree() -> void:
	for player in _players:
		if is_instance_valid(player):
			player.stop()
			player.stream = null
	_stream_cache.clear()
	_last_played_ms.clear()

func play(sound_id: String, volume_db: float = 0.0, pitch_jitter: float = 0.0) -> void:
	if not CATEGORY_BY_ID.has(sound_id):
		return
	var now = Time.get_ticks_msec()
	if now - int(_last_played_ms.get(sound_id, -DEFAULT_COOLDOWN_MS)) < DEFAULT_COOLDOWN_MS:
		return
	var stream = _load_stream(sound_id)
	if stream == null or _players.is_empty():
		return
	_last_played_ms[sound_id] = now
	var player = _available_player()
	player.stop()
	player.stream = stream
	var category = str(CATEGORY_BY_ID.get(sound_id, ""))
	player.volume_db = volume_db + (BATTLE_VOLUME_OFFSET_DB if category == "battle" else 0.0)
	player.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter) if pitch_jitter > 0.0 else 1.0
	player.play()

func _load_stream(sound_id: String) -> AudioStream:
	if _stream_cache.has(sound_id):
		return _stream_cache[sound_id]
	var extension = "wav" if TRIMMED_WAV_IDS.has(sound_id) else "mp3"
	var path = "res://assets/audio/se/%s/%s.%s" % [CATEGORY_BY_ID[sound_id], sound_id, extension]
	if not ResourceLoader.exists(path):
		push_warning("SE asset is missing: %s" % path)
		return null
	var stream = load(path) as AudioStream
	_stream_cache[sound_id] = stream
	return stream

func _available_player() -> AudioStreamPlayer:
	for player in _players:
		if not player.playing:
			return player
	var player = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	return player
