extends SceneTree

func _init() -> void:
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	_run.call_deferred(scene)

func _run(scene) -> void:
	for _frame in range(3):
		await process_frame
	if scene.se_player != null:
		scene.se_player.queue_free()
	if scene.bgm_player != null:
		scene.bgm_player.queue_free()
	await process_frame
	scene.se_player = null
	scene.bgm_player = null
	scene._show_config_panel()
	scene._export_diagnostic_bundle()
	var lines = scene.config_status_label.text.split("\n", false)
	if lines.size() != 2 or not str(lines[0]).contains("保存しました"):
		_fail("settings diagnostic export did not report success")
		return
	var path = str(lines[1])
	if not FileAccess.file_exists(path):
		_fail("settings diagnostic export did not create the reported ZIP")
		return
	var reader = ZIPReader.new()
	if reader.open(path) != OK or not Array(reader.get_files()).has("manifest.json"):
		_fail("settings diagnostic ZIP is unreadable")
		return
	reader.close()
	reader = null
	DirAccess.remove_absolute(path)
	scene.queue_free()
	for _frame in range(4):
		await process_frame
	print("DIAGNOSTIC_UI_OK")
	quit(0)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
