extends SceneTree

const PhaseRegistry = preload("res://scripts/core/phase_registry.gd")
const NightRoutePlanner = preload("res://scripts/core/night_route_planner.gd")
const PhaseActionPresenter = preload("res://scripts/ui/presenters/phase_action_presenter.gd")
const PhaseCopyPresenter = preload("res://scripts/ui/presenters/phase_copy_presenter.gd")
const TitleSlotPresenter = preload("res://scripts/ui/presenters/title_slot_presenter.gd")
const CardCopyPresenter = preload("res://scripts/ui/presenters/card_copy_presenter.gd")
const RunDirector = preload("res://scripts/core/run_director.gd")

var failures = []

func _init() -> void:
	_check_phase_registry()
	_check_phase_presenters()
	_check_run_services()
	_check_night_route_planner()
	if failures.is_empty():
		print("Phase boundary checks: ok")
		quit(0)
		return
	for failure in failures:
		push_error(str(failure))
	quit(1)

func _check_phase_registry() -> void:
	var expected = [
		"event", "day", "shop", "night_map", "rest", "final_choice", "battle",
		"card_reward", "relic_reward", "card_delete", "card_upgrade", "memory_choice", "ended"
	]
	for phase_id in expected:
		_expect(PhaseRegistry.has_phase(phase_id), "registered phase: %s" % phase_id)
		_expect(PhaseRegistry.title(phase_id) != "", "phase title: %s" % phase_id)
		_expect(PhaseRegistry.surface(phase_id) != "default", "phase surface: %s" % phase_id)
	_expect(PhaseRegistry.is_story("event"), "event belongs to story group")
	_expect(PhaseRegistry.group("battle") == "battle", "battle group is stable")
	_expect(PhaseRegistry.surface("card_reward") == "reward_cards", "card reward surface is stable")
	_expect(PhaseRegistry.surface("unknown") == "default", "unknown phase uses safe surface")

func _check_phase_presenters() -> void:
	var action_presenter = PhaseActionPresenter.new()
	var copy_presenter = PhaseCopyPresenter.new()
	var title_slot_presenter = TitleSlotPresenter.new()
	_expect(not title_slot_presenter.can_continue({"has_save": true, "phase": "ended"}), "title presenter owns ended-save Continue policy")
	var card_copy_presenter = CardCopyPresenter.new()
	_expect(card_copy_presenter.target_badge({"target": "actor"}) == "対象:自分", "card presenter owns target copy")
	var expected_owners = {
		"event": "story",
		"day": "day",
		"shop": "day",
		"night_map": "route",
		"rest": "route",
		"final_choice": "story",
		"battle": "battle",
		"card_reward": "reward",
		"relic_reward": "reward",
		"card_delete": "reward",
		"card_upgrade": "reward",
		"memory_choice": "story",
		"ended": "story"
	}
	for phase_id in PhaseRegistry.all_ids():
		_expect(action_presenter.owner_for(str(phase_id)) == str(expected_owners.get(phase_id, "")), "action presenter owner: %s" % phase_id)
		_expect(copy_presenter.supports_phase(str(phase_id)), "copy presenter supports: %s" % phase_id)
	_expect(action_presenter.owner_for("unknown") == "", "unknown phase has no action presenter")
	_expect(not copy_presenter.supports_phase("unknown"), "unknown phase has no copy presenter")

func _check_run_services() -> void:
	var director = RunDirector.new()
	_expect(director.shop_service != null, "shop phase has a dedicated service")
	_expect(director.shop_service.host == director, "shop service is bound to the director")
	_expect(director.reward_service != null, "reward phases have a dedicated service")
	_expect(director.reward_service.host == director, "reward service is bound to the director")
	_expect(director.run_history_service != null, "completed-run history has a dedicated service")
	var contracts = {
		"run_text": "narrative_text",
		"encounter_builder": "start_encounter_for_kind",
		"battle_effects": "apply_battle_effect",
		"battle_traits": "activate_power",
		"battle_specials": "handle_player_card_specials",
		"ending_service": "resolve_final_route_plan",
		"backflow_service": "enqueue_backflow_roll"
	}
	for field in contracts:
		var service = director.get(field)
		_expect(service != null and service.has_method(contracts[field]), "%s owns %s" % [field, contracts[field]])
		_expect(service != null and service.host == director, "%s uses the current director" % field)
	var reference = weakref(director)
	director = null
	_expect(reference.get_ref() == null, "services must not retain the director")

func _check_night_route_planner() -> void:
	var planner = NightRoutePlanner.new()
	var tokens = ["C", "?", "E?", "REST", "BOSS", "CHEST"]
	var first = planner.build_nodes(tokens, 3, false)
	var second = planner.build_nodes(tokens, 3, false)
	_expect(first == second, "route construction is deterministic")
	_expect(not first.is_empty(), "route construction returns nodes")
	_check_graph_reachability(first)
	var tutorial = planner.build_nodes(["C", "?", "BOSS"], 1, true)
	_expect(str(_dict(tutorial[0]).get("encounter_template_id", "")) == "tutorial_day1_basic", "tutorial opening encounter is preserved")
	var second_depth = _nodes_at_depth(tutorial, 1)
	_expect(second_depth.size() == 1 and str(_dict(second_depth[0]).get("encounter_template_id", "")) == "tutorial_day1_formation", "tutorial formation encounter is preserved")
	_expect(planner.extended_tokens(["C", "REST", "BOSS"]) == ["C", "?", "REST", "BOSS"], "Loop2 route extension is stable")
	_expect(planner.repeat_run_tokens(["C", "?", "C", "REST", "BOSS"]) == ["C", "?", "REST", "BOSS"], "Loop3 route compression is stable")

func _check_graph_reachability(nodes: Array) -> void:
	var max_depth = 0
	for node_variant in nodes:
		max_depth = maxi(max_depth, int(_dict(node_variant).get("depth", 0)))
	for index in range(nodes.size()):
		var node = _dict(nodes[index])
		var depth = int(node.get("depth", 0))
		if depth > 0:
			_expect(not _array(node.get("prev", [])).is_empty(), "route node %d has an entrance" % index)
		if depth < max_depth:
			_expect(not _array(node.get("next", [])).is_empty(), "route node %d has an exit" % index)

func _nodes_at_depth(nodes: Array, depth: int) -> Array:
	var result = []
	for node_variant in nodes:
		var node = _dict(node_variant)
		if int(node.get("depth", -1)) == depth:
			result.append(node)
	return result

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)

func _dict(value) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}

func _array(value) -> Array:
	return value if typeof(value) == TYPE_ARRAY else []
