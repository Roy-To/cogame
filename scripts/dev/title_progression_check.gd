extends SceneTree

const MainClass = preload("res://scripts/main.gd")

class MockSaveManager:
	extends RefCounted
	var exists = false
	var profile = {}

	func has_save(_slot_id: int = -1) -> bool:
		return exists

	func load_game(_slot_id: int = -1) -> Dictionary:
		return {"profile": profile.duplicate(true)} if exists else {}

func _init() -> void:
	var main = MainClass.new()
	var mock = MockSaveManager.new()
	main.save_manager = mock

	_expect(main._title_progress_stage() == "night", "a fresh profile uses the night neighborhood")
	mock.exists = true
	mock.profile = {"tutorial_unlocked": true, "tutorial_cleared": false, "seen_endings": []}
	_expect(main._title_progress_stage() == "night", "skipping the tutorial does not reveal the hospital")
	mock.profile = {"tutorial_cleared": true, "seen_endings": []}
	_expect(main._title_progress_stage() == "hospital", "tutorial completion reveals the hospital")
	mock.profile = {"tutorial_cleared": true, "seen_endings": ["ed_secret_margin"]}
	_expect(main._title_progress_stage() == "courtyard", "the secret ending reveals the courtyard")

	for path in [
		MainClass.TITLE_LOGO_PATH,
		MainClass.TITLE_BACKGROUND_NIGHT_PATH,
		MainClass.TITLE_BACKGROUND_HOSPITAL_PATH,
		MainClass.TITLE_BACKGROUND_COURTYARD_PATH
	]:
		_expect(ResourceLoader.exists(path), "title asset exists: %s" % path)

	main.free()
	print("TITLE_PROGRESSION_CHECK_OK")
	quit()

func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	push_error("TITLE_PROGRESSION_CHECK_FAILED: %s" % message)
	quit(1)
