extends SceneTree

const StoryRenderer = preload("res://scripts/ui/story_renderer.gd")

var failures = []

func _init() -> void:
	var renderer = StoryRenderer.new()
	var changed = renderer.configure("event:a", "一頁目。\n二頁目。\n三頁目。\n四頁目。", true, 12, 2)
	_expect(changed, "new identity resets presentation")
	_expect(renderer.paginator.pages.size() == 2, "renderer retains deterministic pagination")
	_expect(renderer.is_revealing(), "animated page starts revealing")
	var actions = renderer.actions([{"cmd": "event_choice"}], [{"cmd": "story_next"}])
	_expect(actions.size() == 1 and str(actions[0].get("cmd", "")) == "story_reveal", "reveal gates navigation and choices")
	renderer.advance(1.0, 1000.0)
	_expect(not renderer.is_revealing(), "reveal reaches completion")
	actions = renderer.actions([{"cmd": "event_choice"}], [{"cmd": "story_next"}])
	_expect(actions.size() == 1 and str(actions[0].get("cmd", "")) == "story_next", "non-final page exposes navigation")
	renderer.next(true)
	_expect(renderer.is_revealing(), "next page starts a new reveal")
	renderer.reveal_all()
	actions = renderer.actions([{"cmd": "event_choice"}], [{"cmd": "story_previous"}])
	_expect(actions.size() == 2 and str(actions[0].get("cmd", "")) == "event_choice", "final revealed page exposes gameplay choice")
	renderer.previous(false)
	_expect(not renderer.is_revealing(), "immediate page navigation skips reveal")
	renderer.configure("event:b", "短文", false)
	_expect(renderer.visible_character_count() == -1, "immediate presentation shows all characters")
	renderer.configure("event:empty", "", true)
	_expect(not renderer.is_revealing(), "empty text never blocks actions")
	if failures.is_empty():
		print("Story renderer checks: ok")
		quit(0)
		return
	for failure in failures:
		push_error(str(failure))
	quit(1)

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
