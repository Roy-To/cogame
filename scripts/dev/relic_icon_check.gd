extends SceneTree

const DataStore = preload("res://scripts/core/data_store.gd")

func _init() -> void:
	var data = DataStore.new()
	var failures = []
	for relic_variant in data.relics:
		var relic = relic_variant if typeof(relic_variant) == TYPE_DICTIONARY else {}
		var relic_id = str(relic.get("id", ""))
		var path = "res://assets/images/relics/%s.png" % relic_id
		if not FileAccess.file_exists(path):
			failures.append("missing %s" % path)
			continue
		var texture_resource = ResourceLoader.load(path)
		if not texture_resource is Texture2D:
			failures.append("not imported as Texture2D %s" % path)
			continue
		var image = texture_resource.get_image()
		if image == null or image.is_empty():
			failures.append("unreadable imported texture %s" % path)
			continue
		if image.get_width() != 32 or image.get_height() != 32:
			failures.append("wrong size %s: %dx%d" % [path, image.get_width(), image.get_height()])
		if texture_resource.get_width() != 32 or texture_resource.get_height() != 32:
			failures.append("texture size failed %s" % path)
	if not failures.is_empty():
		for failure in failures:
			push_error(str(failure))
		quit(1)
		return
	print("Relic icon checks: ok (%d icons, 32x32)" % data.relics.size())
	quit()
