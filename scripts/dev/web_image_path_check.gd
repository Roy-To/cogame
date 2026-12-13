extends SceneTree

class CollectionScene extends "res://scripts/main.gd":
	var web = false
	var pixel = false

	func _pixel_art_prototype_enabled() -> bool:
		return pixel

	func _runtime_image_path(path: String) -> String:
		return _runtime_image_path_for_platform(path, web)

var failures = []

func _init() -> void:
	var scene = load("res://scenes/main.tscn").instantiate()
	var optimized_paths = [
		scene.HOME_DAY_MAP_PATH,
		scene.HOSPITAL_DAY_MAP_PATH,
		scene.NIGHT_ROUTE_MAP_PATH,
		scene.TITLE_LOGO_PATH,
		scene.TITLE_BACKGROUND_NIGHT_PATH,
		scene.TITLE_BACKGROUND_HOSPITAL_PATH,
		scene.TITLE_BACKGROUND_COURTYARD_PATH
	]
	for source_path in optimized_paths:
		var runtime_path = scene._runtime_image_path_for_platform(source_path, true)
		_expect(runtime_path.begins_with("res://assets_web/generated/"), "generated image did not use Web asset: %s" % source_path)
		_expect(FileAccess.file_exists(runtime_path), "resolved Web image is missing: %s" % runtime_path)

	var fallback_path = scene.PIXEL_PROTOTYPE_BACKGROUND
	_expect(scene._runtime_image_path_for_platform(fallback_path, true) == fallback_path, "missing optimized image did not fall back to its original path")
	_expect(scene._runtime_image_path_for_platform(scene.TITLE_LOGO_PATH, false) == scene.TITLE_LOGO_PATH, "desktop generated-image path changed")
	var web_scene = CollectionScene.new()
	web_scene.web = true
	var count = _check_images(web_scene, "res://assets_web")
	_expect(count > 0, "No Web images to decode")
	print("Checked %d WebP textures" % count)
	web_scene.free()
	_check_collection_icons()

	if not failures.is_empty():
		for failure in failures:
			push_error(str(failure))
		scene.free()
		quit(1)
		return
	print("Web image path checks: ok")
	scene.free()
	quit()

func _check_images(scene, directory: String) -> int:
	var count = 0
	for filename in DirAccess.get_files_at(directory):
		if not filename.ends_with(".webp"):
			continue
		var path = directory.path_join(filename)
		var metadata = ConfigFile.new()
		if metadata.load(path + ".import") != OK or metadata.get_value("remap", "importer", "") != "keep":
			_expect(false, "WebP must be kept as a file: %s" % path)
			continue
		var texture = scene._load_image_texture(path)
		_expect(texture != null and texture.get_width() > 0 and texture.get_height() > 0, "Cannot decode: " + path)
		_expect(scene._load_image_texture(path) == texture, "Not cached: " + path)
		scene.background_texture_cache.clear()
		count += 1
	for folder in DirAccess.get_directories_at(directory):
		count += _check_images(scene, directory.path_join(folder))
	return count

func _check_collection_icons() -> void:
	var scene = CollectionScene.new()
	scene.state = scene.RunState.new()
	scene.director = scene.RunDirector.new(null, false)
	scene.relics_text = RichTextLabel.new()
	scene.relics_text.bbcode_enabled = true
	scene.flags_text = Label.new()
	scene.pending_text = Label.new()
	for label in [scene.relics_text, scene.flags_text, scene.pending_text]:
		scene.add_child(label)
	for relic in scene.director.data.relics:
		scene.state.relics.append(relic.id)
	_expect(not scene.state.relics.is_empty(), "No relics to test")
	for mode in ["web", "desktop", "pixel"]:
		scene.web = mode == "web"
		scene.pixel = mode == "pixel"
		scene.background_texture_cache.clear()
		scene._refresh_collection_panel()
		# Each inline image occupies one space in the parsed text.
		var summary = scene.director.data.relic_summary(scene.state.relics)
		var expected = "Relics\n%s\n%s" % [" ".repeat(2 * scene.state.relics.size() - 1), summary]
		_expect(scene.relics_text.get_parsed_text() == expected, "Missing or repeated icons or summary: %s" % mode)
		for relic in scene.director.data.relics:
			var path = scene._runtime_image_path(scene._relic_image_path(relic))
			_expect(scene.background_texture_cache.get(path) is Texture2D, "%s collection did not use %s" % [mode, path])
			if scene.web:
				_expect(path.begins_with("res://assets_web/") and path.ends_with(".webp"), "Missing Web relic texture: %s" % path)
			elif scene.pixel:
				_expect(path.begins_with(scene.PIXEL_RUNTIME_ASSET_ROOT), "Missing pixel relic texture: %s" % path)
			else:
				_expect(path == scene._relic_image_path(relic), "Desktop relic path changed: %s" % path)
	scene.state.relics = ["missing_relic"]
	scene.background_texture_cache.clear()
	scene._refresh_collection_panel()
	_expect(scene.background_texture_cache.is_empty() and scene.relics_text.get_parsed_text().begins_with("Relics\n\n"), "Unknown relic produced an invalid texture reference")
	scene.state.relics = []
	scene._refresh_collection_panel()
	_expect(scene.relics_text.get_parsed_text() == "Relics\nなし", "Empty collection was not cleared")
	print("Checked %d collection icons on Web, desktop and pixel" % scene.director.data.relics.size())
	scene.free()

func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	failures.append(message)
