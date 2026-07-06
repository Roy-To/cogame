extends SceneTree

const RunState = preload("res://scripts/core/run_state.gd")
const RunDirector = preload("res://scripts/core/run_director.gd")
const SaveManager = preload("res://scripts/core/save_manager.gd")

var failures = []

func _init() -> void:
	_test_fixed_day_and_night_events()
	_test_reading_progress()
	_test_memory_choice_effects()
	_test_final_route_thresholds()
	_test_save_migration_shape()
	_test_save_manager_repeated_writes()
	_test_tutorial_skip_start()
	_test_ending_profile_persistence()
	_test_relic_pools_do_not_include_legacy_boss()
	if not failures.is_empty():
		for failure in failures:
			push_error(str(failure))
		quit(1)
		return
	print("Spec regression checks: ok")
	quit()

func _test_fixed_day_and_night_events() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, 1, false)
	director.loop_index = 2
	director.begin_new_run()
	_expect(state.phase == "event", "new run opens first fixed event")
	_expect(str(state.current_event.get("id", "")) == "fixed_day1_day_white_ceiling", "day1 day fixed event opens")
	director.resolve_event_choice(0)
	_expect(state.phase == "day", "day starts after all fixed events resolve")
	state.day_actions_left = 0
	director._start_night()
	_expect(state.phase == "event", "night intro fixed event opens")
	_expect(str(state.current_event.get("id", "")) == "fixed_day1_night_alarm", "day1 night fixed event opens")
	director.resolve_event_choice(0)
	_expect(state.phase == "night_map", "night map starts after night fixed event")

func _test_reading_progress() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, 1, false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.phase = "event"
	state.current_event = {"id": "ev_book_select"}
	director.choose_book("book_sleep")
	_expect(int(state.book_progress.get("book_sleep", 0)) == 1, "reading can start with book_sleep")
	_expect(_log_contains(state.log, "眠るための手順"), "book_sleep first read uses book text")
	_expect(director.data.book_title("book_key") == "鍵と境界", "book_key title comes from book data")
	state.phase = "event"
	state.current_event = {"id": "ev_book_select"}
	director.choose_book("book_key")
	state.phase = "event"
	state.current_event = {"id": "ev_book_select"}
	director.choose_book("book_key")
	state.phase = "event"
	state.current_event = {"id": "ev_book_select"}
	director.choose_book("book_key")
	_expect(state.completed_books.has("book_key"), "book_key completes after three reads")
	_expect(bool(state.flags.get("run_book_key_complete", false)), "book_key completion flag is set")
	_expect(state.mp == 41, "book progress is per book and book_key gives three reads MP +6 plus completion MP +15")
	_expect(_log_contains(state.log, "自分自身へ戻るための鍵"), "book_key completion uses completion text")

func _test_memory_choice_effects() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, 1, false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.day = 2
	state.phase = "memory_choice"
	state.st = 30
	state.mp = 10
	state.touch_count = 0
	state.distortion = 0
	state.current_node_index = -1
	state.pending_memory_boss = {
		"name": "テストの記憶",
		"victory_memory_choice": {
			"touch": {
				"flag": "mf_test",
				"get_card": "mem_white_light"
			}
		}
	}
	director.resolve_memory_choice("touch")
	_expect(state.mp == 25, "touch adds MP +15")
	_expect(state.touch_count == 1, "touch increments Touch")
	_expect(state.distortion == 1, "touch adds Distortion +1")
	_expect(state.st == 75, "touch adds ST +45")
	_expect(bool(state.flags.get("mf_day2_touched_truth", false)), "touch applies day-specific memory flag")
	_expect(state.memory_choices.size() == 1 and str(state.memory_choices[0].get("choice", "")) == "touch", "memory choice history is saved")

func _test_final_route_thresholds() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, 1, false)
	state.reset(director.data.run_config, director.data.starting_deck(), 2, {})
	state.day = 7
	state.loop_index = 2
	state.distortion = 5
	state.mp = 90
	state.touch_count = 2
	state.flags["run_book_key_complete"] = true
	_expect(str(director._resolve_final_route_plan().get("route_id", "")) == "true", "TRUE route accepts MP 90, Touch 2, Distortion 5")
	state.flags["run_book_key_complete"] = false
	_expect(str(director._resolve_final_route_plan().get("route_id", "")) != "true", "TRUE route requires book_key completion")
	state.flags["run_book_key_complete"] = true
	state.distortion = 9
	state.mp = 45
	state.touch_count = 0
	_expect(str(director._resolve_final_route_plan().get("route_id", "")) == "normal", "NORMAL route accepts MP 45, Distortion 9")
	state.distortion = 10
	state.mp = 55
	_expect(str(director._resolve_final_route_plan().get("route_id", "")) == "fiction", "fiction route accepts MP 55, Distortion 10")
	_expect(director._final_prelude_text("true").contains("白い扉"), "TRUE final prelude points to white door")
	_expect(director._final_prelude_text("normal").contains("全部を思い出せなくても"), "NORMAL final prelude points to unresolved survival")
	_expect(director._final_prelude_text("fiction").contains("街は完成している"), "FICTION final prelude points to completed town")
	_expect(not director._final_prelude_text("fiction").contains("FICTION"), "final prelude does not display route id")

func _test_save_migration_shape() -> void:
	var manager = SaveManager.new()
	var migrated = manager.normalize_payload({
		"version": 5,
		"loop_index": 2,
		"persistent_memory_flags": {"mf_test": true},
		"state": {
			"day": 3,
			"phase": "night_map",
			"loop_index": 2,
			"hp": 44,
			"max_hp": 70,
			"mp": 21,
			"ap": 99,
			"st": 12
		}
	}, 1)
	_expect(migrated.has("profile") and migrated.has("run") and migrated.has("meta"), "legacy save migrates to profile/run/meta")
	_expect(not migrated.get("run", {}).has("ap"), "legacy AP is ignored during migration")
	_expect(int(migrated.get("profile", {}).get("loop_index", 0)) == 2, "legacy loop index migrates to profile")
	_expect(bool(migrated.get("profile", {}).get("persistent_memory_flags", {}).get("mf_test", false)), "legacy persistent flags migrate to profile")
	_expect(migrated.get("profile", {}).has("tutorial_cleared"), "legacy profile gets tutorial_cleared")
	_expect(migrated.get("profile", {}).has("seen_endings"), "legacy profile gets seen_endings")
	_expect(migrated.get("profile", {}).has("statistics"), "legacy profile gets statistics")
	_expect(str(migrated.get("meta", {}).get("phase", "")) == "night_map", "legacy state summary migrates to meta")

func _test_save_manager_repeated_writes() -> void:
	var manager = SaveManager.new()
	manager.delete_save(2)
	for i in range(8):
		var ok = manager.save_game({
			"profile": {
				"loop_index": 1,
				"persistent_memory_flags": {},
				"tutorial_cleared": false,
				"seen_endings": [],
				"statistics": {}
			},
			"run": {
				"day": i + 1,
				"phase": "day",
				"loop_index": 1,
				"hp": 70 - i,
				"max_hp": 70,
				"mp": 10 + i,
				"st": i
			},
			"meta": {}
		}, 2)
		_expect(ok, "save manager repeated write succeeds")
	var payload = manager.load_game(2)
	_expect(int(payload.get("run", {}).get("day", 0)) == 8, "save manager keeps latest repeated write")
	_expect(not _slot_has_temp_files(2), "save manager cleans temp files")
	manager.delete_save(2)

func _test_tutorial_skip_start() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, 1, false)
	director.begin_new_run(false)
	_expect(state.loop_index == 2, "tutorial skip starts from loop 2 rules")
	_expect(state.phase == "event", "tutorial skip still opens fixed day event")

func _test_ending_profile_persistence() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, 3, false)
	director.delete_saved_run(3)
	director.begin_new_run(true)
	director._finish_instant_ending("ed_hospital", "test hospital")
	var payload = director.save_manager.load_game(3)
	var profile = payload.get("profile", {})
	_expect(bool(profile.get("tutorial_cleared", false)), "hospital ending marks tutorial cleared")
	_expect(_array_count(profile.get("seen_endings", []), "ed_hospital") == 1, "hospital ending is saved once in seen_endings")
	var stats = profile.get("statistics", {})
	_expect(int(stats.get("total_runs", 0)) == 1, "ending increments total runs")
	_expect(int(stats.get("hospital_clear_count", 0)) == 1, "hospital ending increments hospital stat")
	director._finish_instant_ending("ed_hospital", "test hospital repeat")
	payload = director.save_manager.load_game(3)
	profile = payload.get("profile", {})
	stats = profile.get("statistics", {})
	_expect(_array_count(profile.get("seen_endings", []), "ed_hospital") == 1, "seen_endings does not duplicate repeated endings")
	_expect(int(stats.get("total_runs", 0)) == 2, "repeated ending still increments total runs")
	director._finish_instant_ending("ed_bad1", "test bad")
	payload = director.save_manager.load_game(3)
	profile = payload.get("profile", {})
	stats = profile.get("statistics", {})
	_expect(profile.get("seen_endings", []).has("ed_bad1"), "bad ending is added to seen_endings")
	_expect(int(stats.get("bad_count", 0)) == 1, "bad ending increments bad stat")
	director.delete_saved_run(3)

func _test_relic_pools_do_not_include_legacy_boss() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, 1, false)
	for relic_variant in director.data.relics:
		var relic = relic_variant if typeof(relic_variant) == TYPE_DICTIONARY else {}
		_expect(str(relic.get("pool", "")) != "legacy_boss", "legacy_boss relic pool is removed")

func _array_count(items, value: String) -> int:
	if typeof(items) != TYPE_ARRAY:
		return 0
	var count = 0
	for item in items:
		if str(item) == value:
			count += 1
	return count

func _log_contains(items, text: String) -> bool:
	if typeof(items) != TYPE_ARRAY:
		return false
	for item in items:
		if str(item).contains(text):
			return true
	return false

func _slot_has_temp_files(slot_id: int) -> bool:
	var dir = DirAccess.open("user://saves")
	if dir == null:
		return false
	var prefix = "slot_%d.json." % slot_id
	var legacy_temp_name = "slot_%d.json.tmp" % slot_id
	dir.list_dir_begin()
	var file_name = dir.get_next()
	while file_name != "":
		if file_name == legacy_temp_name or (file_name.begins_with(prefix) and file_name.ends_with(".tmp")):
			dir.list_dir_end()
			return true
		file_name = dir.get_next()
	dir.list_dir_end()
	return false

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
