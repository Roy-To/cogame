extends SceneTree

const BgmPlayer = preload("res://scripts/core/bgm_player.gd")

func _init() -> void:
	var player = BgmPlayer.new()
	root.add_child(player)
	_run_check.call_deferred(player)

func _run_check(player) -> void:
	await process_frame
	if player.catalog.is_empty():
		_fail("BGM catalog did not load")
		return
	var tracks = player.catalog.get("tracks", {})
	var contexts = player.catalog.get("contexts", {})
	for context in contexts:
		var track_id = str(contexts[context])
		if not tracks.has(track_id):
			_fail("BGM context points to an unknown track: %s" % context)
			return
	if not player.configured_asset_paths().is_empty():
		_fail("placeholder BGM catalog unexpectedly requires production audio files")
		return
	var expected = {
		"__title__": "title",
		"day": "day",
		"night_map": "night",
		"final_choice": "final",
		"ended": "ending"
	}
	for phase in expected:
		if BgmPlayer.context_for_phase(phase) != expected[phase]:
			_fail("unexpected BGM phase mapping: %s" % phase)
			return
	for kind in ["common", "elite", "boss", "final"]:
		var expected_context = "battle" if kind == "common" else "battle_%s" % kind
		if BgmPlayer.context_for_phase("battle", kind) != expected_context:
			_fail("unexpected battle BGM mapping: %s" % kind)
			return
	player.request_phase("battle", "boss")
	if player.current_context != "battle_boss" or player.current_track_id != "bgm_battle_boss":
		_fail("asset-free BGM request did not preserve logical playback state")
		return
	print("BGM_SYSTEM_OK")
	player.queue_free()
	await process_frame
	quit(0)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
