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
		_expect(ResourceLoader.exists(runtime_path) or FileAccess.file_exists(runtime_path), "resolved Web image is missing: %s" % runtime_path)

	var fallback_path = scene.PIXEL_PROTOTYPE_BACKGROUND
	_expect(scene._runtime_image_path_for_platform(fallback_path, true) == fallback_path, "missing optimized image did not fall back to its original path")
	_expect(scene._runtime_image_path_for_platform(scene.TITLE_LOGO_PATH, false) == scene.TITLE_LOGO_PATH, "desktop generated-image path changed")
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
		scene._refresh_collection_panel()
		var markup = scene.relics_text.text
		_expect(markup.count("[img=32x32]") == scene.state.relics.size(), "Missing %s relic icon" % mode)
		for relic in scene.director.data.relics:
			var path = scene._runtime_image_path(scene._relic_image_path(relic))
			_expect(markup.contains("[img=32x32]%s[/img]" % path), "%s collection did not use %s" % [mode, path])
			if scene.web:
				_expect(path.begins_with("res://assets_web/") and path.ends_with(".webp"), "Missing Web relic texture: %s" % path)
			elif scene.pixel:
				_expect(path.begins_with(scene.PIXEL_RUNTIME_ASSET_ROOT), "Missing pixel relic texture: %s" % path)
			else:
				_expect(path == scene._relic_image_path(relic), "Desktop relic path changed: %s" % path)
	scene.state.relics = ["missing_relic"]
	scene._refresh_collection_panel()
	_expect(not scene.relics_text.text.contains("[img="), "Unknown relic produced an invalid texture reference")
	print("Checked %d collection icons on Web, desktop and pixel" % scene.director.data.relics.size())
	scene.free()

func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	failures.append(message)
