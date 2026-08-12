extends SceneTree

const DiagnosticRecorder = preload("res://scripts/core/diagnostic_recorder.gd")
const DiagnosticBundle = preload("res://scripts/core/diagnostic_bundle.gd")
const RuntimeDiagnostics = preload("res://scripts/core/runtime_diagnostics.gd")
const RunState = preload("res://scripts/core/run_state.gd")

const OUTPUT_PATH = "user://diagnostics/check-diagnostic.zip"
const SECRET_PROSE = "PRIVATE_FIXTURE_STORY_TEXT"

func _init() -> void:
	var recorder = DiagnosticRecorder.new()
	for index in range(70):
		recorder.record_command("day", "day_action", "walk" if index < 69 else SECRET_PROSE, "event", index)
	if recorder.actions().size() != 64:
		_fail("diagnostic action trace is not bounded")
		return
	if JSON.stringify(recorder.actions()).contains(SECRET_PROSE):
		_fail("unexpected command arguments were not redacted")
		return
	var state = RunState.new()
	state.phase = "event"
	state.day = 3
	state.last_message = SECRET_PROSE
	state.log = [SECRET_PROSE]
	state.current_event = {"id": "fixture", "text": SECRET_PROSE}
	state.deck = [{"id": "secret_card", "text": SECRET_PROSE}]
	state.relics = [{"id": "fixture_relic"}]
	var runtime = RuntimeDiagnostics.new()
	root.add_child(runtime)
	await process_frame
	var result = DiagnosticBundle.export_zip(OUTPUT_PATH, state, null, {"animation_speed": 1.0}, recorder, runtime.snapshot())
	if not bool(result.get("ok", false)):
		_fail("diagnostic ZIP export failed: %s" % result.get("error", "unknown"))
		return
	var reader = ZIPReader.new()
	if reader.open(OUTPUT_PATH) != OK:
		_fail("diagnostic ZIP could not be reopened")
		return
	var expected_files = ["manifest.json", "runtime_metrics.json", "run_summary.json", "action_trace.json", "warnings.json"]
	var files = Array(reader.get_files())
	for expected_file in expected_files:
		if not files.has(expected_file):
			reader.close()
			_fail("diagnostic ZIP is missing %s" % expected_file)
			return
	var combined = ""
	for file_name in files:
		combined += reader.read_file(file_name).get_string_from_utf8()
	reader.close()
	for forbidden in [SECRET_PROSE, "last_message", "current_event", "user://", "/Users/", "secret_card"]:
		if combined.contains(forbidden):
			_fail("diagnostic ZIP leaked forbidden content: %s" % forbidden)
			return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(OUTPUT_PATH))
	runtime.queue_free()
	print("DIAGNOSTIC_BUNDLE_OK")
	quit(0)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
