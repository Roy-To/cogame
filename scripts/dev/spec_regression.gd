extends SceneTree

const RunState = preload("res://scripts/core/run_state.gd")
const RunDirector = preload("res://scripts/core/run_director.gd")

var failures = []

func _init() -> void:
	_test_fixed_day_events_chain()
	_test_memory_choice_effects()
	_test_final_route_thresholds()
	if not failures.is_empty():
		for failure in failures:
			push_error(str(failure))
		quit(1)
		return
	print("Spec regression checks: ok")
	quit()

func _test_fixed_day_events_chain() -> void:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, 1, false)
	director.loop_index = 2
	director.begin_new_run()
	_expect(state.phase == "event", "new run opens first fixed event")
	_expect(str(state.current_event.get("id", "")) == "ev_loop2_day1_room", "day1 first fixed event opens")
	director.resolve_event_choice(0)
	_expect(state.phase == "event", "fixed event chain opens second event")
	_expect(str(state.current_event.get("id", "")) == "ev_day1_alarm", "day1 second fixed event opens")
	director.resolve_event_choice(0)
	_expect(state.phase == "day", "day starts after all fixed events resolve")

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
	_expect(bool(state.flags.get("mf_test", false)), "touch still applies boss memory flag")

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
	_expect(str(director._resolve_final_route_plan().get("route_id", "")) == "true", "TRUE route accepts MP 90, Touch 2, Distortion 5")
	state.distortion = 9
	state.mp = 45
	state.touch_count = 0
	_expect(str(director._resolve_final_route_plan().get("route_id", "")) == "normal", "NORMAL route accepts MP 45, Distortion 9")
	state.distortion = 10
	state.mp = 55
	_expect(str(director._resolve_final_route_plan().get("route_id", "")) == "delusion", "delusion route accepts MP 55, Distortion 10")

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
