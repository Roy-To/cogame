extends SceneTree

const VIEW_PATHS = [
	"res://scripts/ui/views/title_screen_view.gd",
	"res://scripts/ui/views/config_screen_view.gd",
	"res://scripts/ui/views/day_screen_view.gd",
	"res://scripts/ui/views/story_screen_view.gd"
]

func _init() -> void:
	var failures = []
	var main_source = FileAccess.get_file_as_string("res://scripts/main.gd")
	for path in VIEW_PATHS:
		if not ResourceLoader.exists(path):
			failures.append("missing view: %s" % path)
	for contract in [
		"title_screen_view.apply_responsive_layout(self)",
		"title_screen_view.refresh(self)",
		"config_screen_view.refresh_labels(self)",
		"config_screen_view.refresh_run_history(self)",
		"day_screen_view.render(self)",
		"story_screen_view.render(self)",
		"story_screen_view.body_text(self)"
	]:
		if main_source.find(contract) < 0:
			failures.append("main compatibility wrapper missing: %s" % contract)
	if main_source.find("var landscape = get_viewport_rect().size.x > get_viewport_rect().size.y") >= 0:
		failures.append("title responsive implementation leaked back into main")
	if main_source.find("var environment_hotspot = true") >= 0:
		failures.append("day screen rendering implementation leaked back into main")
	if main_source.find("var phase_title = {\"event\": \"EVENT\"") >= 0:
		failures.append("story screen rendering implementation leaked back into main")
	if failures.is_empty():
		print("Screen view boundary checks: ok")
		quit(0)
		return
	for failure in failures:
		push_error(failure)
	quit(1)
