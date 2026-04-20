extends RefCounted
class_name DataStore

var run_config = {}
var day_schedule = {}
var memory_choices = {}
var fixed_day_night_events = {}
var ending_rules = {}
var ending_texts = {}
var backflow_events = {}

var cards = []
var curses = []
var relics = []
var all_cards = []
var cards_by_id = {}
var rarity_pools = {}
var relics_by_id = {}
var relic_rarity_pools = {}

var day_events = []
var night_events = []
var events_by_id = {}

var enemies = []
var common_enemies = []
var elite_enemies = []

var bosses = []
var bosses_by_id = {}
var boss_days = {}
var boss_day_pools = {}
var final_boss_routes = {}

func _init() -> void:
	load_all()

func load_all() -> void:
	run_config = _load_json("res://data/run_config.json")
	day_schedule = _load_json("res://data/day_schedule.json")
	memory_choices = _load_json("res://data/memory_choices.json")
	fixed_day_night_events = _load_json("res://data/fixed_day_night_events.json")
	ending_rules = _load_json("res://data/ending_rules.json")
	ending_texts = _load_json("res://data/ending_texts.json")
	backflow_events = _load_json("res://data/backflow_events.json")
	cards = _ensure_array(_load_json("res://data/cards.json"))
	curses = _ensure_array(_load_json("res://data/curses.json"))
	relics = _ensure_array(_load_json("res://data/relics.json"))
	day_events = _ensure_array(_load_json("res://data/events_day.json"))
	night_events = _ensure_array(_load_json("res://data/events_night.json"))
	enemies = _ensure_array(_load_json("res://data/enemies.json"))
	bosses = _ensure_array(_load_json("res://data/bosses.json"))
	_build_indices()

func starting_deck() -> Array:
	var deck = []
	for card_id in _ensure_array(run_config.get("starting_deck", [])):
		var card = get_card(str(card_id))
		if not card.is_empty():
			deck.append(card)
	return deck

func get_card(card_id: String) -> Dictionary:
	if cards_by_id.has(card_id):
		return cards_by_id[card_id].duplicate(true)
	return {}

func get_event(event_id: String) -> Dictionary:
	if events_by_id.has(event_id):
		return events_by_id[event_id].duplicate(true)
	return {}

func get_relic(relic_id: String) -> Dictionary:
	if relics_by_id.has(relic_id):
		return relics_by_id[relic_id].duplicate(true)
	return {}

func relic_name(relic_id: String) -> String:
	var relic = get_relic(relic_id)
	return str(relic.get("name", relic_id))

func relic_summary(ids: Array) -> String:
	if ids.is_empty():
		return "なし"
	var lines = []
	for relic_id_variant in ids:
		var relic_id = str(relic_id_variant)
		var relic = get_relic(relic_id)
		var name = str(relic.get("name", relic_id))
		var desc = str(relic.get("desc", ""))
		lines.append("%s%s" % [name, ": %s" % desc if desc != "" else ""])
	return "\n".join(lines)

func fixed_events_for_day(day: int) -> Array:
	var days = _ensure_dict(day_schedule.get("days", {}))
	var day_data = _ensure_dict(days.get(str(day), {}))
	return _ensure_array(day_data.get("fixed_events", []))

func fixed_event_for_day_slot(day: int, slot: String, loop_index: int, seen_events: Dictionary) -> Dictionary:
	var catalog_events = _ensure_array(fixed_day_night_events.get("events", []))
	var trigger = "day_intro" if slot == "day" else "night_intro"
	var candidates = []
	for event_variant in catalog_events:
		var event = _ensure_dict(event_variant)
		var event_id = str(event.get("id", ""))
		if event_id == "" or seen_events.has(event_id):
			continue
		if int(event.get("day", 0)) != day:
			continue
		if str(event.get("slot", "")) != slot or str(event.get("trigger", "")) != trigger:
			continue
		if loop_index == 1 and not bool(event.get("allow_in_first_loop", true)):
			continue
		candidates.append(event.duplicate(true))
	if candidates.is_empty():
		return {}
	candidates.sort_custom(func(a, b): return _fixed_event_sort_before(_ensure_dict(a), _ensure_dict(b)))
	return _resolved_fixed_event(_ensure_dict(candidates[0]), loop_index)

func _fixed_event_sort_before(a: Dictionary, b: Dictionary) -> bool:
	var priority_a = int(a.get("priority", 0))
	var priority_b = int(b.get("priority", 0))
	if priority_a != priority_b:
		return priority_a > priority_b
	return str(a.get("id", "")) < str(b.get("id", ""))

func _resolved_fixed_event(event: Dictionary, loop_index: int) -> Dictionary:
	var variants = _ensure_dict(event.get("variants", {}))
	var variant = _ensure_dict(variants.get("first_loop" if loop_index == 1 else "loop_2_plus", {}))
	if variant.is_empty():
		variant = _ensure_dict(variants.get("loop_2_plus" if loop_index == 1 else "first_loop", {}))
	var text_lines = []
	for block_variant in _ensure_array(variant.get("text_blocks", [])):
		var block = _ensure_dict(block_variant)
		var speaker = str(block.get("speaker", ""))
		for line_variant in _ensure_array(block.get("lines", [])):
			var line = str(line_variant)
			if speaker != "":
				line = "%s「%s」" % [speaker, line]
			text_lines.append(line)
	return {
		"id": str(event.get("id", "")),
		"title": str(variant.get("title", event.get("id", "固定イベント"))),
		"text": "\n".join(text_lines),
		"once_per_run": bool(event.get("once_per_run", true)),
		"choices": [
			{
				"id": "continue",
				"label": "進む",
				"effects": _ensure_array(event.get("effects", [])).duplicate(true)
			}
		]
	}

func night_template_for_day(day: int) -> Array:
	var days = _ensure_dict(day_schedule.get("days", {}))
	var day_data = _ensure_dict(days.get(str(day), {}))
	var template_id = str(day_data.get("night_template", ""))
	var templates = _ensure_dict(day_schedule.get("night_templates", {}))
	return _ensure_array(templates.get(template_id, []))

func memory_choice_for_day(day: int) -> Dictionary:
	var defaults = _ensure_dict(memory_choices.get("defaults", {}))
	var default_choices = _ensure_dict(defaults.get("choices", {}))
	var days = _ensure_dict(memory_choices.get("days", {}))
	var day_data = _ensure_dict(days.get(str(day), {}))
	var result = day_data.duplicate(true)
	var merged_choices = {}
	var day_choices = _ensure_dict(day_data.get("choices", {}))
	for choice_id_variant in default_choices.keys():
		var choice_id = str(choice_id_variant)
		var choice = _ensure_dict(default_choices.get(choice_id, {})).duplicate(true)
		var override = _ensure_dict(day_choices.get(choice_id, {}))
		for key_variant in override.keys():
			choice[str(key_variant)] = override.get(key_variant)
		merged_choices[choice_id] = choice
	result["choices"] = merged_choices
	return result

func events_for_tag(tag: String) -> Array:
	var result = []
	for event in day_events:
		var tags = _ensure_array(event.get("tags", []))
		if tags.has(tag):
			result.append(event.duplicate(true))
	return result

func random_night_events() -> Array:
	var result = []
	for event in night_events:
		result.append(event.duplicate(true))
	return result

func boss_for_day(day: int) -> Dictionary:
	if boss_days.has(day):
		return boss_days[day].duplicate(true)
	return {}

func boss_pool_for_day(day: int) -> Array:
	var result = []
	for boss_variant in _ensure_array(boss_day_pools.get(day, [])):
		result.append(_ensure_dict(boss_variant).duplicate(true))
	return result

func final_boss(route_id: String) -> Dictionary:
	if final_boss_routes.has(route_id):
		return _ensure_dict(final_boss_routes[route_id]).duplicate(true)
	return {}

func random_reward_cards(rng: RandomNumberGenerator, count: int, mode: String = "weighted") -> Array:
	var choices = []
	var pool = _pool_for_mode(mode)
	if pool.is_empty():
		return choices
	var working = []
	for card in pool:
		working.append(card.duplicate(true))
	while choices.size() < count and not working.is_empty():
		var index = _pick_index_for_mode(rng, working, mode)
		choices.append(working[index].duplicate(true))
		working.remove_at(index)
	if choices.size() < count:
		while choices.size() < count:
			choices.append(pool[rng.randi_range(0, pool.size() - 1)].duplicate(true))
	return choices

func random_relic_choices(rng: RandomNumberGenerator, count: int, rarity_ids: Array, source: String = "", exclude_ids: Array = []) -> Array:
	var pool = []
	var excluded = {}
	for relic_id_variant in exclude_ids:
		excluded[str(relic_id_variant)] = true
	for relic_variant in relics:
		var relic = _ensure_dict(relic_variant)
		var relic_id = str(relic.get("id", ""))
		if relic_id == "" or excluded.has(relic_id):
			continue
		if not rarity_ids.is_empty() and not rarity_ids.has(str(relic.get("rarity", "common"))):
			continue
		if not _relic_matches_source(relic, source):
			continue
		pool.append(relic.duplicate(true))
	if pool.is_empty():
		return []
	var working = []
	for relic in pool:
		working.append(relic.duplicate(true))
	var choices = []
	while choices.size() < count and not working.is_empty():
		var index = rng.randi_range(0, working.size() - 1)
		choices.append(working[index].duplicate(true))
		working.remove_at(index)
	if source == "elite":
		var byoshiki = get_relic("BYOSHIKI")
		if not byoshiki.is_empty() and not excluded.has("BYOSHIKI"):
			var has_byoshiki = false
			for choice_variant in choices:
				var choice = _ensure_dict(choice_variant)
				if str(choice.get("id", "")) == "BYOSHIKI":
					has_byoshiki = true
					break
			if not has_byoshiki:
				if choices.size() >= count and not choices.is_empty():
					choices[choices.size() - 1] = byoshiki
				else:
					choices.append(byoshiki)
	return choices

func _relic_matches_source(relic: Dictionary, source: String) -> bool:
	var pool = str(relic.get("pool", ""))
	match source:
		"elite":
			return pool == "elite"
		"question":
			return pool == "elite"
		"shop":
			return pool == "shop"
		"boss_day2":
			return pool == "boss_day2"
		"boss_day4":
			return pool == "boss_day4"
		"boss_day6":
			return pool == "boss_day6"
		_:
			return true

func removable_cards(deck: Array) -> Array:
	var result = []
	for i in range(deck.size()):
		result.append({"index": i, "card": deck[i]})
	return result

func upgrade_card(card: Dictionary) -> Dictionary:
	if bool(card.get("upgraded", false)):
		return card.duplicate(true)
	var upgraded = card.duplicate(true)
	var upgrade = upgraded.get("upgrade")
	if typeof(upgrade) != TYPE_DICTIONARY:
		return upgraded
	upgraded["upgraded"] = true
	upgraded["base_id"] = str(card.get("base_id", card.get("id", "")))
	upgraded["name"] = "%s%s" % [str(card.get("name", "")), str(upgrade.get("name", "+"))]
	if upgrade.has("cost"):
		upgraded["cost"] = int(upgrade.get("cost", card.get("cost", 0)))
	if upgrade.has("effects"):
		upgraded["effects"] = _ensure_array(upgrade.get("effects", [])).duplicate(true)
	if upgrade.has("text"):
		upgraded["text"] = str(upgrade.get("text", card.get("text", "")))
	else:
		upgraded["text"] = "%s [強化]" % str(card.get("text", ""))
	return upgraded

func deck_summary(deck: Array) -> String:
	var counts = {}
	for card in deck:
		var name = str(card.get("name", "Unknown"))
		counts[name] = int(counts.get(name, 0)) + 1
	var names = counts.keys()
	names.sort()
	var lines = []
	for name_variant in names:
		var name = str(name_variant)
		lines.append("%s x%d" % [name, int(counts[name])])
	return "\n".join(lines)

func load_res_text(res_path: String) -> String:
	if not FileAccess.file_exists(res_path):
		return ""
	return FileAccess.get_file_as_string(res_path)

func random_curse_id(rng: RandomNumberGenerator) -> String:
	var curse_ids = _ensure_array(backflow_events.get("curses", []))
	if curse_ids.is_empty():
		return ""
	return str(curse_ids[rng.randi_range(0, curse_ids.size() - 1)])

func _build_indices() -> void:
	all_cards = []
	cards_by_id = {}
	rarity_pools = {
		"common": [],
		"uncommon": [],
		"rare": [],
		"memory": [],
		"curse": []
	}
	relics_by_id = {}
	relic_rarity_pools = {
		"common": [],
		"uncommon": [],
		"boss": [],
		"special": []
	}
	for card in cards:
		all_cards.append(card)
	for curse in curses:
		all_cards.append(curse)
	for card in all_cards:
		var card_id = str(card.get("id", ""))
		if card_id == "":
			continue
		cards_by_id[card_id] = card.duplicate(true)
		var rarity = str(card.get("rarity", "common"))
		if not rarity_pools.has(rarity):
			rarity_pools[rarity] = []
		rarity_pools[rarity].append(card.duplicate(true))
	for relic in relics:
		var relic_id = str(relic.get("id", ""))
		if relic_id == "":
			continue
		relics_by_id[relic_id] = relic.duplicate(true)
		var relic_rarity = str(relic.get("rarity", "common"))
		if not relic_rarity_pools.has(relic_rarity):
			relic_rarity_pools[relic_rarity] = []
		relic_rarity_pools[relic_rarity].append(relic.duplicate(true))
	events_by_id = {}
	for event in day_events:
		events_by_id[str(event.get("id", ""))] = event.duplicate(true)
	for event in night_events:
		events_by_id[str(event.get("id", ""))] = event.duplicate(true)
	common_enemies = []
	elite_enemies = []
	for enemy in enemies:
		match str(enemy.get("tier", "common")):
			"elite":
				elite_enemies.append(enemy.duplicate(true))
			_:
				common_enemies.append(enemy.duplicate(true))
	bosses_by_id = {}
	boss_days = {}
	boss_day_pools = {}
	final_boss_routes = {}
	for boss in bosses:
		var boss_id = str(boss.get("id", ""))
		var boss_copy = boss.duplicate(true)
		bosses_by_id[boss_id] = boss_copy
		var final_route = str(boss_copy.get("final_route", ""))
		if final_route != "":
			final_boss_routes[final_route] = boss_copy.duplicate(true)
		var day_pool = int(boss_copy.get("boss_day_pool", 0))
		if day_pool > 0:
			if not boss_day_pools.has(day_pool):
				boss_day_pools[day_pool] = []
			boss_day_pools[day_pool].append(boss_copy.duplicate(true))
	for day_pool_variant in boss_day_pools.keys():
		var day_pool = int(day_pool_variant)
		var pool = _ensure_array(boss_day_pools[day_pool])
		if not pool.is_empty():
			boss_days[day_pool] = _ensure_dict(pool[0]).duplicate(true)

func _pool_for_mode(mode: String) -> Array:
	match mode:
		"common", "uncommon", "rare", "memory":
			return _ensure_array(rarity_pools.get(mode, []))
		_:
			var result = []
			for rarity in ["common", "uncommon", "rare"]:
				for card in _ensure_array(rarity_pools.get(rarity, [])):
					result.append(card.duplicate(true))
			return result

func _pick_index_for_mode(rng: RandomNumberGenerator, pool: Array, mode: String) -> int:
	if mode != "weighted" and mode != "commonPlus":
		return rng.randi_range(0, pool.size() - 1)
	var total = 0.0
	var weights = []
	for card in pool:
		var rarity = str(card.get("rarity", "common"))
		var weight = 1.0
		match rarity:
			"common":
				weight = 6.0 if mode == "commonPlus" else 5.0
			"uncommon":
				weight = 3.0
			"rare":
				weight = 1.0
		weights.append(weight)
		total += weight
	var roll = rng.randf_range(0.0, total)
	for i in range(pool.size()):
		roll -= float(weights[i])
		if roll <= 0.0:
			return i
	return pool.size() - 1

func _load_json(path: String):
	if not FileAccess.file_exists(path):
		return {}
	var text = FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(text)
	if parsed == null:
		push_warning("Failed to parse JSON: %s" % path)
		return {}
	return parsed

func _ensure_array(value) -> Array:
	return value if typeof(value) == TYPE_ARRAY else []

func _ensure_dict(value) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}
