extends Node
class_name BgmPlayer

const DEFAULT_CATALOG_PATH = "res://data/bgm_tracks.json"
const DEFAULT_CROSSFADE_SECONDS = 0.75
const SILENT_DB = -60.0

var catalog: Dictionary = {"version": 1, "tracks": {}, "contexts": {}}
var current_context := ""
var current_track_id := ""
var crossfade_seconds := DEFAULT_CROSSFADE_SECONDS

var _players: Array[AudioStreamPlayer] = []
var _active_index := -1
var _positions: Dictionary = {}
var _transition: Tween = null

func _ready() -> void:
	for index in range(2):
		var player = AudioStreamPlayer.new()
		player.bus = "BGM"
		player.finished.connect(_on_player_finished.bind(index))
		add_child(player)
		_players.append(player)
	load_catalog()

func _exit_tree() -> void:
	_stop_transition()
	for player in _players:
		player.stop()
		player.stream = null

func load_catalog(path: String = DEFAULT_CATALOG_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var file = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	catalog = parsed
	return true

func request_context(context: String) -> void:
	if context == current_context:
		return
	current_context = context
	var track_id = resolve_track_id(context)
	if track_id == "":
		_fade_to_silence()
		return
	_play_track(track_id)

func request_phase(phase: String, battle_kind: String = "") -> void:
	request_context(context_for_phase(phase, battle_kind))

func resolve_track_id(context: String) -> String:
	return str(_contexts().get(context, ""))

func configured_asset_paths() -> Array:
	var paths = []
	for track_variant in _tracks().values():
		var path = str(_as_dictionary(track_variant).get("path", ""))
		if path != "":
			paths.append(path)
	return paths

static func context_for_phase(phase: String, battle_kind: String = "") -> String:
	if phase == "__title__":
		return "title"
	if phase == "battle":
		match battle_kind:
			"elite": return "battle_elite"
			"boss": return "battle_boss"
			"final": return "battle_final"
		return "battle"
	if phase == "night_map":
		return "night"
	if phase in ["final_choice", "memory_choice"]:
		return "final"
	if phase == "ended":
		return "ending"
	return "day"

func _play_track(track_id: String) -> void:
	var track = _as_dictionary(_tracks().get(track_id, {}))
	var path = str(track.get("path", ""))
	if path == "" or not ResourceLoader.exists(path):
		_fade_to_silence()
		current_track_id = track_id
		return
	var stream = load(path) as AudioStream
	if stream == null:
		_fade_to_silence()
		return
	_remember_active_position()
	_stop_transition()
	var next_index = 0 if _active_index != 0 else 1
	var next_player = _players[next_index]
	next_player.stop()
	next_player.stream = stream
	next_player.volume_db = SILENT_DB
	var start_position = float(_positions.get(track_id, 0.0)) if bool(track.get("resume", false)) else 0.0
	next_player.play(start_position)
	var target_db = float(track.get("volume_db", 0.0))
	_transition = create_tween().set_parallel(true)
	_transition.tween_property(next_player, "volume_db", target_db, crossfade_seconds)
	if _active_index >= 0:
		var old_player = _players[_active_index]
		_transition.tween_property(old_player, "volume_db", SILENT_DB, crossfade_seconds)
		_transition.chain().tween_callback(_stop_player.bind(old_player))
	_active_index = next_index
	current_track_id = track_id

func _fade_to_silence() -> void:
	if _active_index < 0:
		return
	_remember_active_position()
	_stop_transition()
	var player = _players[_active_index]
	_transition = create_tween()
	_transition.tween_property(player, "volume_db", SILENT_DB, crossfade_seconds)
	_transition.tween_callback(_stop_player.bind(player))
	_active_index = -1

func _remember_active_position() -> void:
	if _active_index < 0 or current_track_id == "":
		return
	var track = _as_dictionary(_tracks().get(current_track_id, {}))
	if bool(track.get("resume", false)):
		_positions[current_track_id] = _players[_active_index].get_playback_position()

func _on_player_finished(index: int) -> void:
	if index != _active_index:
		return
	var track = _as_dictionary(_tracks().get(current_track_id, {}))
	if bool(track.get("loop", true)):
		_players[index].play()

func _stop_transition() -> void:
	if _transition != null and _transition.is_valid():
		_transition.kill()
	_transition = null

func _stop_player(player: AudioStreamPlayer) -> void:
	player.stop()
	player.stream = null

func _tracks() -> Dictionary:
	return _as_dictionary(catalog.get("tracks", {}))

func _contexts() -> Dictionary:
	return _as_dictionary(catalog.get("contexts", {}))

func _as_dictionary(value) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}
