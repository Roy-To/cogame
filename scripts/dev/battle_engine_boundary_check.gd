extends SceneTree

func _init() -> void:
	var failures = []
	var director_source = FileAccess.get_file_as_string("res://scripts/core/run_director.gd")
	var engine_source = FileAccess.get_file_as_string("res://scripts/core/battle_engine.gd")
	for contract in [
		"battle_engine.play_card(self, index)",
		"battle_engine.end_turn(self)",
		"battle_engine.execute_enemy_turn(self)"
	]:
		if director_source.find(contract) < 0:
			failures.append("director wrapper missing: %s" % contract)
	for implementation_marker in [
		"hand.remove_at(index)",
		"execute_enemy_turn(host)",
		"for index_variant in host._living_enemy_indices()"
	]:
		if engine_source.find(implementation_marker) < 0:
			failures.append("battle engine implementation missing: %s" % implementation_marker)
	if director_source.find("hand.remove_at(index)") >= 0:
		failures.append("card execution leaked back into director")
	if failures.is_empty():
		print("Battle engine boundary checks: ok")
		quit(0)
		return
	for failure in failures:
		push_error(failure)
	quit(1)
