extends RefCounted
class_name NightRoutePlanner

func build_nodes(tokens: Array, day: int, tutorial_day_one: bool = false) -> Array:
	var nodes = []
	var columns = []
	var route_total = tokens.size() - 1 if not tokens.is_empty() and str(tokens.back()) == "CHEST" else tokens.size()
	for depth in range(tokens.size()):
		var token = str(tokens[depth])
		var column = []
		var blueprints = column_blueprints(token, depth, route_total)
		if tutorial_day_one and depth < 2:
			blueprints = [{
				"kind": "combat",
				"label": "戦闘・基本" if depth == 0 else "戦闘・隊列",
				"short": "C",
				"encounter_template_id": "tutorial_day1_basic" if depth == 0 else "tutorial_day1_formation",
				"tutorial_step": depth + 1
			}]
		for blueprint_variant in blueprints:
			var blueprint = _ensure_dict(blueprint_variant)
			var node = {
				"id": "d%d_n%d" % [depth, column.size()],
				"token": str(blueprint.get("short", token)),
				"kind": str(blueprint.get("kind", "event")),
				"label": str(blueprint.get("label", token)),
				"depth": depth,
				"lane": column.size(),
				"base_token": token,
				"next": [],
				"prev": [],
				"available": false,
				"visited": false,
				"cleared": false
			}
			if blueprint.has("encounter_template_id"):
				node["encounter_template_id"] = str(blueprint.get("encounter_template_id", ""))
				node["tutorial_step"] = int(blueprint.get("tutorial_step", 0))
			nodes.append(node)
			column.append(nodes.size() - 1)
		columns.append(column)
	connect_columns(nodes, columns, day)
	return nodes

func column_blueprints(token: String, depth: int, total: int) -> Array:
	match token:
		"C":
			var combat_column = [_blueprint("combat", "戦闘", "C")]
			if depth == 0:
				combat_column.append(_blueprint("event", "夜イベント", "?"))
			elif depth >= total - 2:
				combat_column.append(_blueprint("rest", "小休止", "R"))
			elif depth % 2 == 0:
				combat_column.append(_blueprint("combat", "戦闘", "C"))
				combat_column.append(_blueprint("event", "夜イベント", "?"))
			else:
				combat_column.append(_blueprint("combat", "戦闘", "C"))
			return combat_column
		"?":
			var question_column = [
				_blueprint("event", "夜イベント", "?"),
				_blueprint("rest", "小休止", "R")
			]
			if depth > 0 and depth < total - 2:
				question_column.append(_blueprint("combat", "戦闘", "C"))
			return question_column
		"E?":
			var elite_column = [
				_blueprint("elite", "エリート", "E"),
				_blueprint("combat", "戦闘", "C")
			]
			if depth >= total - 2:
				elite_column.append(_blueprint("rest", "小休止", "R"))
			else:
				elite_column.append(_blueprint("event", "夜イベント", "?"))
			return elite_column
		"REST", "R":
			return [_blueprint("rest", "小休止", "R"), _blueprint("event", "夜イベント", "?")]
		"BOSS":
			return [_blueprint("boss", "ボス", "BOSS")]
		"FINAL":
			return [_blueprint("final", "最終扉", "FINAL")]
		"CHEST":
			return [_blueprint("treasure", "宝箱", "CHEST")]
		_:
			return [_blueprint("event", "夜イベント", token)]

func extended_tokens(tokens: Array) -> Array:
	var result = _ensure_array(tokens).duplicate()
	if result.size() < 2:
		return result
	var insert_index = result.size() - 1
	for i in range(result.size()):
		if str(result[i]) in ["REST", "R"]:
			insert_index = i
			break
	result.insert(insert_index, "?")
	return result

func repeat_run_tokens(tokens: Array) -> Array:
	var result = _ensure_array(tokens).duplicate()
	for index in range(result.size() - 2, 0, -1):
		if str(result[index]) == "C":
			result.remove_at(index)
			break
	return result

func connect_columns(nodes: Array, columns: Array, day: int) -> void:
	for depth in range(columns.size() - 1):
		var current_column = _ensure_array(columns[depth])
		var next_column = _ensure_array(columns[depth + 1])
		if current_column.is_empty() or next_column.is_empty():
			continue
		for lane in range(current_column.size()):
			var node_index = int(current_column[lane])
			var node = _ensure_dict(nodes[node_index]).duplicate(true)
			var next_indices = []
			for target_lane_variant in lane_targets(lane, current_column.size(), next_column.size(), day, depth):
				var target_lane = int(target_lane_variant)
				if target_lane < 0 or target_lane >= next_column.size():
					continue
				var target_index = int(next_column[target_lane])
				if next_indices.has(target_index):
					continue
				next_indices.append(target_index)
				var target_node = _ensure_dict(nodes[target_index]).duplicate(true)
				var prev_list = _ensure_array(target_node.get("prev", []))
				if not prev_list.has(node_index):
					prev_list.append(node_index)
				target_node["prev"] = prev_list
				nodes[target_index] = target_node
			node["next"] = next_indices
			nodes[node_index] = node

func lane_targets(lane: int, from_count: int, to_count: int, day: int, depth: int = 0) -> Array:
	if to_count <= 0:
		return []
	if from_count <= 1:
		var all_targets = []
		for next_lane in range(to_count):
			all_targets.append(next_lane)
		return all_targets
	if to_count == 1:
		return [0]
	var route_seed = day * 31 + depth * 17 + from_count * 7 + to_count * 11
	var targets_by_lane = []
	for _source_lane in range(from_count):
		targets_by_lane.append([])
	if from_count <= to_count:
		var source_offset = posmod(route_seed, from_count)
		for target_lane in range(to_count):
			var source_lane = posmod(target_lane + source_offset, from_count)
			targets_by_lane[source_lane].append(target_lane)
	else:
		var target_offset = posmod(route_seed, to_count)
		for source_lane in range(from_count):
			targets_by_lane[source_lane].append(posmod(source_lane + target_offset, to_count))
	if from_count * to_count > maxi(from_count, to_count):
		var smallest_target_count = to_count + 1
		for source_lane in range(from_count):
			smallest_target_count = mini(smallest_target_count, _ensure_array(targets_by_lane[source_lane]).size())
		for source_step in range(from_count):
			var source_lane = posmod(route_seed + source_step, from_count)
			var source_targets = _ensure_array(targets_by_lane[source_lane])
			if source_targets.size() != smallest_target_count or source_targets.size() >= to_count:
				continue
			for target_step in range(to_count):
				var target_lane = posmod(route_seed + source_lane + target_step, to_count)
				if not source_targets.has(target_lane):
					source_targets.append(target_lane)
					targets_by_lane[source_lane] = source_targets
					break
			break
	var targets = _ensure_array(targets_by_lane[lane]).duplicate()
	targets.sort()
	return targets

func _blueprint(kind: String, label: String, short_label: String) -> Dictionary:
	return {"kind": kind, "label": label, "short": short_label}

func _ensure_array(value) -> Array:
	return value if typeof(value) == TYPE_ARRAY else []

func _ensure_dict(value) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}
