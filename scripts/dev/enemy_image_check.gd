extends SceneTree

const DataStore = preload("res://scripts/core/data_store.gd")

var data = DataStore.new()
var failures = []

func _init() -> void:
	var enemies = data.enemies + data.bosses
	for enemy_variant in enemies:
		_check_enemy(_ensure_dict(enemy_variant))
	if not failures.is_empty():
		for failure in failures:
			push_error(str(failure))
		print("Enemy image checks: failed (%d)" % failures.size())
		quit(1)
		return
	print("Enemy image checks: ok (%d images)" % enemies.size())
	quit()

func _check_enemy(enemy: Dictionary) -> void:
	var enemy_id = str(enemy.get("id", ""))
	var image_path = str(enemy.get("image_path", ""))
	if image_path == "":
		failures.append("%s has no image_path" % enemy_id)
		return
	if not image_path.ends_with("/%s.png" % enemy_id):
		failures.append("%s path does not use its id: %s" % [enemy_id, image_path])
		return
	if not FileAccess.file_exists(image_path):
		failures.append("%s source image missing: %s" % [enemy_id, image_path])
		return
	if not ResourceLoader.exists(image_path):
		failures.append("%s is not imported: %s" % [enemy_id, image_path])
		return
	var texture = load(image_path)
	if not texture is Texture2D:
		failures.append("%s did not load as Texture2D" % enemy_id)

func _ensure_dict(value) -> Dictionary:
	if typeof(value) == TYPE_DICTIONARY:
		return value
	return {}
