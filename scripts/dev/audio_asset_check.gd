extends SceneTree

const SePlayerClass = preload("res://scripts/core/se_player.gd")

func _initialize() -> void:
	var failures: Array[String] = []
	for sound_id_variant in SePlayerClass.CATEGORY_BY_ID.keys():
		var sound_id = str(sound_id_variant)
		var category = str(SePlayerClass.CATEGORY_BY_ID[sound_id])
		var extension = "wav" if SePlayerClass.TRIMMED_WAV_IDS.has(sound_id) else "mp3"
		var path = "res://assets/audio/se/%s/%s.%s" % [category, sound_id, extension]
		if not ResourceLoader.exists(path):
			failures.append("Missing SE: %s" % path)
	if failures.is_empty():
		print("Audio asset checks: ok (%d files)" % SePlayerClass.CATEGORY_BY_ID.size())
		quit(0)
		return
	for failure in failures:
		push_error(failure)
	quit(1)
