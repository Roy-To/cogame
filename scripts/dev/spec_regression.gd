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
	_test_tutorial_skip_start()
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
	_expect(str(migrated.get("meta", {}).get("phase", "")) == "night_map", "legacy state summary migrates to meta")

func _test_tutorial_skip_start() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, 1, false)
	director.begin_new_run(false)
	_expect(state.loop_index == 2, "tutorial skip starts from loop 2 rules")
	_expect(state.phase == "event", "tutorial skip still opens fixed day event")

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
