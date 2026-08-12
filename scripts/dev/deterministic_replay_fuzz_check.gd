extends SceneTree

const RunState = preload("res://scripts/core/run_state.gd")
const RunDirector = preload("res://scripts/core/run_director.gd")
const PhaseCommandBus = preload("res://scripts/core/phase_command_bus.gd")
const ReplayTrace = preload("res://scripts/core/replay_trace.gd")
const RunInvariantChecker = preload("res://scripts/core/run_invariant_checker.gd")

const REPLAY_SEED = 424242
const REPLAY_STEP_LIMIT = 800
const FUZZ_SEEDS = [7101, 7102, 7103, 7104, 7105, 7106, 7107, 7108]
const FUZZ_STEP_LIMIT = 320

var command_bus = PhaseCommandBus.new()
var invariant_checker = RunInvariantChecker.new()
var failures = []

func _init() -> void:
	var trace = _record_trace()
	if not trace.is_empty():
		_replay_trace(trace)
	_run_fuzz()
	if failures.is_empty():
		print("Deterministic replay/fuzz checks: ok replay_steps=%d fuzz_seeds=%d" % [trace.get("entries", []).size(), FUZZ_SEEDS.size()])
		quit(0)
		return
	_write_failure_artifact(trace)
	for failure in failures:
		push_error(str(failure))
	quit(1)

func _record_trace() -> Dictionary:
	var runtime = _boot(REPLAY_SEED, 71)
	var state = runtime["state"]
	var director = runtime["director"]
	var trace = ReplayTrace.new()
	trace.begin(REPLAY_SEED, {"tutorial": true})
	var steps = 0
	while state.phase != "ended" and steps < REPLAY_STEP_LIMIT:
		var errors = invariant_checker.validate(state)
		if not errors.is_empty():
			_fail("record invariant at step %d: %s" % [steps, "; ".join(errors)])
			break
		var commands = command_bus.legal_commands(director, state)
		if commands.is_empty():
			_fail("record has no legal command at step %d phase %s" % [steps, state.phase])
			break
		var command = _deterministic_command(commands, state.phase)
		var before_payload = state.to_dict().duplicate(true)
		var before_rng_state = director.rng.state
		if not command_bus.execute(director, state, command):
			_fail("record rejected command at step %d: %s" % [steps, JSON.stringify(command)])
			break
		trace.record(command, before_payload, before_rng_state, state, director.rng.state)
		steps += 1
	if state.phase != "ended":
		_fail("record did not reach an ending within %d steps" % REPLAY_STEP_LIMIT)
	return trace.to_dict()

func _replay_trace(payload: Dictionary) -> void:
	var trace = ReplayTrace.new()
	if not trace.from_dict(payload):
		_fail("recorded replay payload was rejected")
		return
	var runtime = _boot(trace.seed, 72)
	var state = runtime["state"]
	var director = runtime["director"]
	for index in range(trace.entries.size()):
		var before_error = trace.verify_checkpoint(index, state, director.rng.state, false)
		if before_error != "":
			_fail(before_error)
			return
		var command = _dict(trace.entries[index]).get("command", {})
		if not command_bus.execute(director, state, _dict(command)):
			_fail("replay rejected command %d" % index)
			return
		var after_error = trace.verify_checkpoint(index, state, director.rng.state, true)
		if after_error != "":
			_fail(after_error)
			return
		var errors = invariant_checker.validate(state)
		if not errors.is_empty():
			_fail("replay invariant at step %d: %s" % [index, "; ".join(errors)])
			return
	if state.phase != "ended":
		_fail("replay consumed all commands without reaching an ending")

func _run_fuzz() -> void:
	for seed_variant in FUZZ_SEEDS:
		var seed = int(seed_variant)
		var runtime = _boot(seed, 73)
		var state = runtime["state"]
		var director = runtime["director"]
		var choice_rng = RandomNumberGenerator.new()
		choice_rng.seed = seed ^ 0x5f3759df
		for step in range(FUZZ_STEP_LIMIT):
			var errors = invariant_checker.validate(state)
			if not errors.is_empty():
				_fail("fuzz seed %d step %d: %s" % [seed, step, "; ".join(errors)])
				break
			if state.phase == "ended":
				break
			var commands = command_bus.legal_commands(director, state)
			if commands.is_empty():
				_fail("fuzz seed %d step %d has no legal command in %s" % [seed, step, state.phase])
				break
			var command = _dict(commands[choice_rng.randi_range(0, commands.size() - 1)])
			if not command_bus.execute(director, state, command):
				_fail("fuzz seed %d step %d rejected %s" % [seed, step, JSON.stringify(command)])
				break

func _boot(seed: int, slot: int) -> Dictionary:
	var state = RunState.new()
	var director = RunDirector.new()
	director.setup(state, slot, false)
	director.rng.seed = seed
	director.begin_new_run(true)
	return {"state": state, "director": director}

func _deterministic_command(commands: Array, phase: String) -> Dictionary:
	if phase == "battle":
		for command_variant in commands:
			var command = _dict(command_variant)
			if str(command.get("cmd", "")) == "battle_end_turn":
				return command
	return _dict(commands[0])

func _write_failure_artifact(trace: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute("res://outputs")
	var file = FileAccess.open("res://outputs/fuzz_failure.json", FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({"failures": failures, "trace": trace}, "  "))
	file.flush()

func _fail(message: String) -> void:
	failures.append(message)

func _dict(value) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}
