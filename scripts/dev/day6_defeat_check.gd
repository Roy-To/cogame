extends SceneTree

const Director = preload("res://scripts/core/run_director.gd")
const State = preload("res://scripts/core/run_state.gd")
const SLOT = 87

var failures = []

func _init() -> void:
	for fixture in [
		{"ending": "ed_hospital", "tutorial": true},
		{"ending": "ed_normal_clear"},
		{"route": "true", "touch": 2},
		{"route": "fiction", "distortion": 10, "retire": 2},
		{"ending": "ed_bad1", "retire": 2, "mp": 0},
		{"ending": "ed_midrun_break", "mp": 0},
		{"ending": "ed_bad2", "backflow": 25},
		{"ending": "ed_secret_margin", "distortion": 12, "backflow": 25, "books": true}
	]:
		_check_defeat(fixture)
	for failure in failures:
		push_error(failure)
	if failures.is_empty():
		print("DAY6_DEFEAT_OK")
	quit(0 if failures.is_empty() else 1)

func _check_defeat(fixture: Dictionary) -> void:
	var director = Director.new()
	var state = State.new()
	director.setup(state, SLOT, false)
	director.delete_saved_run(SLOT)
	var tutorial = fixture.get("tutorial", false)
	state.reset(director.data.run_config, director.data.starting_deck(), 1 if tutorial else 2, {}, tutorial)
	state.day = 6
	state.phase = "battle"
	state.battle = {"kind": "common"}
	state.mp = fixture.get("mp", 100)
	state.distortion = fixture.get("distortion", 5)
	state.backflow_total_count = fixture.get("backflow", 7)
	state.retire_count = fixture.get("retire", 0)
	state.touch_count = fixture.get("touch", 0)
	state.flags["run_book_key_complete"] = true
	if fixture.get("books", false):
		state.completed_books = ["book_sleep", "book_key", "book_mirror"]
	director._handle_defeat("test")
	if state.retire_count != fixture.get("retire", 0) + 1 or state.mp >= fixture.get("mp", 100):
		failures.append("Missing defeat penalty %s" % fixture)
	if fixture.has("ending"):
		if state.day != 6 or state.phase != "ended" or state.ending_id != fixture.ending or director.run_history.size() != 1:
			failures.append("Wrong ending %s, saw Day%d %s" % [fixture, state.day, state.ending_id])
	else:
		if state.day != 7 or state.final_route_locked != fixture.route or not director.save_run():
			failures.append("Missing Day7 route %s" % fixture)
		else:
			var restored = State.new()
			Director.new().setup(restored, SLOT, true)
			if restored.day != 7 or restored.final_route_locked != fixture.route:
				failures.append("Lost route after reload %s" % fixture)
	director.delete_saved_run(SLOT)
