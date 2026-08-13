extends SceneTree

const DesktopBattleRenderer = preload("res://scripts/ui/battle/desktop_battle_renderer.gd")
const MobileBattleRenderer = preload("res://scripts/ui/battle/mobile_battle_renderer.gd")

var failures = []

func _init() -> void:
	var desktop = DesktopBattleRenderer.new()
	var mobile = MobileBattleRenderer.new()
	_expect(desktop.surface_id() == "desktop", "desktop renderer identifies its surface")
	_expect(mobile.surface_id() == "mobile", "mobile renderer identifies its surface")
	var main_source = FileAccess.get_file_as_string("res://scripts/main.gd")
	_expect(main_source.contains("desktop_battle_renderer.render_panel(self)"), "desktop panel delegates to renderer")
	_expect(main_source.contains("desktop_battle_renderer.render_stage(self)"), "desktop stage delegates to renderer")
	_expect(main_source.contains("desktop_battle_renderer.render_enemies(self)"), "desktop enemies delegate to renderer")
	_expect(main_source.contains("mobile_battle_renderer.render(self)"), "mobile battle delegates to renderer")
	_expect(main_source.contains("mobile_battle_renderer.render_enemies(self)"), "mobile enemies delegate to renderer")
	_expect(main_source.contains("mobile_battle_renderer.render_cards(self)"), "mobile cards delegate to renderer")
	if failures.is_empty():
		print("Battle renderer boundary checks: ok")
		quit(0)
		return
	for failure in failures:
		push_error(str(failure))
	quit(1)

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)

