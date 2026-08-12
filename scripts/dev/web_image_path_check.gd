extends SceneTree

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

	if not failures.is_empty():
		for failure in failures:
			push_error(str(failure))
		scene.free()
		quit(1)
		return
	print("Web image path checks: ok")
	scene.free()
	quit()

func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	failures.append(message)
