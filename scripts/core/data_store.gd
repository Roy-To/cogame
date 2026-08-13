extends RefCounted
class_name DataStore

const DataContractsClass = preload("res://scripts/generated/data_contracts.gd")

var load_diagnostics: Array = []

var run_config = {}
var day_schedule = {}
var memory_choices = {}
var fixed_day_night_events = {}
var ending_rules = {}
var ending_texts = {}
var backflow_events = {}
var books = {}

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
var encounter_templates = []
var encounter_templates_by_id = {}
var encounter_templates_by_kind = {}
var encounter_template_gates = {}

var bosses = []
var bosses_by_id = {}
var boss_days = {}
var boss_day_pools = {}
var final_boss_routes = {}

func _init() -> void:
	load_all()

func load_all() -> void:
	load_diagnostics.clear()
	run_config = _load_json("res://data/run_config.json", TYPE_DICTIONARY)
	day_schedule = _load_json("res://data/day_schedule.json", TYPE_DICTIONARY)
	memory_choices = _load_json("res://data/memory_choices.json", TYPE_DICTIONARY)
	fixed_day_night_events = _load_json("res://data/fixed_day_night_events.json", TYPE_DICTIONARY)
	ending_rules = _load_json("res://data/ending_rules.json", TYPE_DICTIONARY)
	ending_texts = _load_json("res://data/ending_texts.json", TYPE_DICTIONARY)
	backflow_events = _load_json("res://data/backflow_events.json", TYPE_DICTIONARY)
	books = _load_json("res://data/books.json", TYPE_DICTIONARY)
	cards = _load_json("res://data/cards.json", TYPE_ARRAY)
	for card in _load_json("res://data/cards_expansion.json", TYPE_ARRAY):
		cards.append(card)
	curses = _load_json("res://data/curses.json", TYPE_ARRAY)
	relics = _load_json("res://data/relics.json", TYPE_ARRAY)
	day_events = _load_json("res://data/events_day.json", TYPE_ARRAY)
	night_events = _load_json("res://data/events_night.json", TYPE_ARRAY)
	enemies = _load_json("res://data/enemies.json", TYPE_ARRAY)
	for enemy in _load_json("res://data/enemies_expansion.json", TYPE_ARRAY):
		enemies.append(enemy)
	encounter_templates = _load_json("res://data/encounter_templates.json", TYPE_ARRAY)
	for template in _load_json("res://data/encounter_templates_expansion.json", TYPE_ARRAY):
		encounter_templates.append(template)
	for template in _load_json("res://data/boss_encounter_templates.json", TYPE_ARRAY):
		encounter_templates.append(template)
	encounter_template_gates = _load_json("res://data/encounter_template_gates.json", TYPE_DICTIONARY)
	bosses = _load_json("res://data/bosses.json", TYPE_ARRAY)
	_build_indices()
	for diagnostic in load_diagnostics:
		push_warning("Data contract: %s expected %s, got %s" % [diagnostic.get("path", ""), diagnostic.get("expected", "value"), diagnostic.get("actual", "unknown")])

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

func get_enemy(enemy_id: String) -> Dictionary:
	for enemy_variant in enemies:
		var enemy = _ensure_dict(enemy_variant)
		if str(enemy.get("id", "")) == enemy_id:
			return enemy.duplicate(true)
	return {}

func get_combatant(combatant_id: String) -> Dictionary:
	var enemy = get_enemy(combatant_id)
	if not enemy.is_empty():
		return enemy
	if bosses_by_id.has(combatant_id):
		return _ensure_dict(bosses_by_id[combatant_id]).duplicate(true)
	return {}

func get_encounter_template(template_id: String) -> Dictionary:
	if encounter_templates_by_id.has(template_id):
		return _ensure_dict(encounter_templates_by_id[template_id]).duplicate(true)
	return {}

func get_event(event_id: String) -> Dictionary:
	if events_by_id.has(event_id):
		return events_by_id[event_id].duplicate(true)
	return {}

func get_relic(relic_id: String) -> Dictionary:
	if relics_by_id.has(relic_id):
		return relics_by_id[relic_id].duplicate(true)
	return {}

func get_book(book_id: String) -> Dictionary:
	return _ensure_dict(books.get(book_id, {})).duplicate(true)

func book_title(book_id: String) -> String:
	var book = get_book(book_id)
	return str(book.get("title", book_id))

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
		var speaker_value = block.get("speaker", "")
		var speaker = "" if speaker_value == null else str(speaker_value)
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

func memory_choice_for_day(day: int, loop_index: int = 2) -> Dictionary:
	var defaults = _ensure_dict(memory_choices.get("defaults", {}))
	var default_choices = _ensure_dict(defaults.get("choices", {}))
	var days = _ensure_dict(memory_choices.get("days", {}))
	var raw_day_data = _ensure_dict(days.get(str(day), {}))
	var result = raw_day_data.duplicate(true)
	var variants = _ensure_dict(raw_day_data.get("variants", {}))
	if not variants.is_empty():
		var variant_key = "first_loop" if loop_index == 1 else "loop_2_plus"
		var selected_variant = _ensure_dict(variants.get(variant_key, {}))
		if selected_variant.is_empty():
			selected_variant = _ensure_dict(variants.get("loop_2_plus" if loop_index == 1 else "first_loop", {}))
		result.erase("variants")
		for key_variant in selected_variant.keys():
			result[str(key_variant)] = selected_variant.get(key_variant)
	var merged_choices = {}
	var day_choices = _ensure_dict(result.get("choices", {}))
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

func random_reward_cards(rng: RandomNumberGenerator, count: int, mode: String = "weighted", context: Dictionary = {}) -> Array:
	var choices = []
	var pool = _pool_for_mode(mode)
	if pool.is_empty():
		return choices
	var working = []
	var day = int(context.get("day", 1))
	var owned_unique = _ensure_array(context.get("owned_unique_power_ids", []))
	for card_variant in pool:
		var card = _ensure_dict(card_variant)
		var card_id = str(card.get("base_id", card.get("id", "")))
		if str(card.get("type", "")) == "power" and bool(_ensure_dict(card.get("power", {})).get("unique", false)) and owned_unique.has(card_id):
			continue
		if day < int(card.get("unlock_day", 1)):
			continue
		if day < 3 and str(card.get("type", "")) == "power" and str(card.get("rarity", "")) == "rare":
			continue
		working.append(card.duplicate(true))
	var picked_roles = {}
	var picked_types = {}
	while choices.size() < count and not working.is_empty():
		var index = _pick_reward_card_index(rng, working, mode, picked_roles, picked_types, day)
		choices.append(working[index].duplicate(true))
		var role = str(_ensure_dict(working[index]).get("role", ""))
		if role != "":
			picked_roles[role] = int(picked_roles.get(role, 0)) + 1
		var card_type = str(_ensure_dict(working[index]).get("type", ""))
		picked_types[card_type] = int(picked_types.get(card_type, 0)) + 1
		working.remove_at(index)
	if choices.size() < count:
		while choices.size() < count:
			choices.append(pool[rng.randi_range(0, pool.size() - 1)].duplicate(true))
	if choices.size() >= 3:
		var first_type = str(_ensure_dict(choices[0]).get("type", ""))
		var all_same_type = true
		for choice_variant in choices:
			if str(_ensure_dict(choice_variant).get("type", "")) != first_type:
				all_same_type = false
				break
		if all_same_type:
			for candidate_variant in working:
				var candidate = _ensure_dict(candidate_variant)
				if str(candidate.get("type", "")) != first_type:
					choices[choices.size() - 1] = candidate.duplicate(true)
					break
	return choices

func _pick_reward_card_index(rng: RandomNumberGenerator, pool: Array, mode: String, picked_roles: Dictionary, picked_types: Dictionary = {}, day: int = 1) -> int:
	if pool.size() <= 1:
		return 0
	var weights = []
	var total = 0.0
	for card_variant in pool:
		var card = _ensure_dict(card_variant)
		var weight = 1.0
		match str(card.get("role", "")):
			"front_attack", "row_attack", "backline_pierce", "aoe_low_damage", "aoe_debuff", "random_multi_hit", "block_attack":
				weight += 0.45
			"single_high_damage", "single_debuff":
				weight += 0.15
		var target = str(card.get("target", ""))
		if ["front_enemy", "same_row", "back_enemy", "all_enemies", "random_enemy"].has(target):
			weight += 0.25
		var role = str(card.get("role", ""))
		if role != "" and picked_roles.has(role):
			weight *= 0.35
		var card_type = str(card.get("type", ""))
		if picked_types.has(card_type):
			weight *= 0.45
		if card_type == "power" and day <= 1:
			weight *= 0.5
		elif card_type == "power" and day == 2:
			weight *= 0.75
		if mode == "weighted":
			weight *= _rarity_reward_weight(str(card.get("rarity", "common")))
		weights.append(weight)
		total += weight
	if total <= 0.0:
		return _pick_index_for_mode(rng, pool, mode)
	var roll = rng.randf_range(0.0, total)
	for i in range(weights.size()):
		roll -= float(weights[i])
		if roll <= 0.0:
			return i
	return 0

func _rarity_reward_weight(rarity: String) -> float:
	match rarity:
		"common":
			return 1.0
		"uncommon":
			return 0.75
		"rare":
			return 0.38
		"memory":
			return 0.2
		_:
			return 1.0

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
		var index = _relic_choice_index(rng, working, source)
		choices.append(working[index].duplicate(true))
		working.remove_at(index)
	return choices

func _relic_choice_index(rng: RandomNumberGenerator, pool: Array, source: String) -> int:
	if source == "elite":
		return _weighted_relic_index(rng, pool, {"common": 1.0, "uncommon": 0.75, "rare": 0.38})
	if source == "shop":
		return _rarity_first_relic_index(rng, pool, {"common": 0.84, "uncommon": 0.15, "rare": 0.01})
	if source == "treasure_day1":
		return _rarity_first_relic_index(rng, pool, {"common": 0.50, "uncommon": 0.35, "rare": 0.15})
	if source == "treasure_day3":
		return _rarity_first_relic_index(rng, pool, {"common": 0.40, "uncommon": 0.35, "rare": 0.25})
	if source == "treasure_day5":
		return _rarity_first_relic_index(rng, pool, {"common": 0.33, "uncommon": 0.33, "rare": 0.34})
	return rng.randi_range(0, pool.size() - 1)

func _weighted_relic_index(rng: RandomNumberGenerator, pool: Array, rarity_weights: Dictionary) -> int:
	var weights = []
	var total = 0.0
	for relic_variant in pool:
		var rarity = str(_ensure_dict(relic_variant).get("rarity", "common"))
		var weight = maxf(0.0, float(rarity_weights.get(rarity, 1.0)))
		weights.append(weight)
		total += weight
	if total <= 0.0:
		return rng.randi_range(0, pool.size() - 1)
	var roll = rng.randf() * total
	for i in range(weights.size()):
		roll -= float(weights[i])
		if roll <= 0.0:
			return i
	return pool.size() - 1

func _rarity_first_relic_index(rng: RandomNumberGenerator, pool: Array, rarity_weights: Dictionary) -> int:
	var available_by_rarity = {}
	for i in range(pool.size()):
		var rarity = str(_ensure_dict(pool[i]).get("rarity", "common"))
		if not available_by_rarity.has(rarity):
			available_by_rarity[rarity] = []
		available_by_rarity[rarity].append(i)
	var available_rarities = []
	var available_weights = []
	var total = 0.0
	for rarity_variant in rarity_weights.keys():
		var rarity = str(rarity_variant)
		if not available_by_rarity.has(rarity) or _ensure_array(available_by_rarity[rarity]).is_empty():
			continue
		var weight = maxf(0.0, float(rarity_weights.get(rarity, 0.0)))
		if weight <= 0.0:
			continue
		available_rarities.append(rarity)
		available_weights.append(weight)
		total += weight
	if available_rarities.is_empty() or total <= 0.0:
		return rng.randi_range(0, pool.size() - 1)
	var roll = rng.randf() * total
	var selected_rarity = str(available_rarities.back())
	for i in range(available_rarities.size()):
		roll -= float(available_weights[i])
		if roll <= 0.0:
			selected_rarity = str(available_rarities[i])
			break
	var candidates = _ensure_array(available_by_rarity[selected_rarity])
	return int(candidates[rng.randi_range(0, candidates.size() - 1)])

func _relic_matches_source(relic: Dictionary, source: String) -> bool:
	var pool = str(relic.get("pool", ""))
	match source:
		"elite":
			return ["elite", "shop", "shared"].has(pool)
		"question":
			return ["elite", "shop", "shared"].has(pool)
		"shop":
			return ["elite", "shop", "shared"].has(pool)
		"treasure_day1", "treasure_day3", "treasure_day5":
			return ["elite", "shop", "shared"].has(pool)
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
	if upgrade.has("power"):
		upgraded["power"] = _ensure_dict(upgrade.get("power", {})).duplicate(true)
	if upgrade.has("text"):
		upgraded["text"] = str(upgrade.get("text", card.get("text", "")))
	else:
		upgraded["text"] = _derive_upgraded_effect_text(card, upgraded)
	return upgraded

func _derive_upgraded_effect_text(card: Dictionary, upgraded: Dictionary) -> String:
	var text = str(card.get("text", ""))
	var before_effects = _ensure_array(card.get("effects", []))
	var after_effects = _ensure_array(upgraded.get("effects", []))
	var changed = false
	for index in range(mini(before_effects.size(), after_effects.size())):
		var before_effect = _ensure_dict(before_effects[index])
		var after_effect = _ensure_dict(after_effects[index])
		for value_key in ["amount", "stacks", "turns", "count", "times"]:
			if not before_effect.has(value_key) or not after_effect.has(value_key):
				continue
			var before_value = int(before_effect.get(value_key, 0))
			var after_value = int(after_effect.get(value_key, before_value))
			if before_value == after_value or before_value < 0:
				continue
			var replaced_text = _replace_first_standalone_number(text, before_value, after_value)
			if replaced_text != text:
				text = replaced_text
				changed = true
	return text if changed else "%s [強化]" % text

func _replace_first_standalone_number(text: String, before_value: int, after_value: int) -> String:
	var needle = str(before_value)
	var search_from = 0
	while search_from < text.length():
		var position = text.find(needle, search_from)
		if position < 0:
			return text
		var has_digit_before = position > 0 and "0123456789".contains(text.substr(position - 1, 1))
		var after_position = position + needle.length()
		var has_digit_after = after_position < text.length() and "0123456789".contains(text.substr(after_position, 1))
		if not has_digit_before and not has_digit_after:
			return "%s%d%s" % [text.substr(0, position), after_value, text.substr(after_position)]
		search_from = position + needle.length()
	return text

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
	encounter_templates_by_id = {}
	encounter_templates_by_kind = {}
	for template_variant in encounter_templates:
		var template = _ensure_dict(template_variant)
		var template_id = str(template.get("id", ""))
		if template_id != "":
			encounter_templates_by_id[template_id] = template.duplicate(true)
		var kind = str(template.get("kind", "common"))
		if not encounter_templates_by_kind.has(kind):
			encounter_templates_by_kind[kind] = []
		encounter_templates_by_kind[kind].append(template.duplicate(true))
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
	var source = []
	match mode:
		"common", "uncommon", "rare", "memory":
			source = _ensure_array(rarity_pools.get(mode, []))
		_:
			for rarity in ["common", "uncommon", "rare"]:
				for card in _ensure_array(rarity_pools.get(rarity, [])):
					source.append(card)
	var result = []
	for card_variant in source:
		var card = _ensure_dict(card_variant)
		if bool(card.get("reward_excluded", false)):
			continue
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

func _load_json(path: String, expected_type: int = TYPE_NIL):
	if not FileAccess.file_exists(path):
		load_diagnostics.append({"path": path, "expected": "existing file", "actual": "missing"})
		return [] if expected_type == TYPE_ARRAY else {}
	var text = FileAccess.get_file_as_string(path)
	var parser = JSON.new()
	var error = parser.parse(text)
	if error != OK:
		load_diagnostics.append({"path": "%s:%d" % [path, parser.get_error_line()], "expected": "valid JSON", "actual": parser.get_error_message()})
		return [] if expected_type == TYPE_ARRAY else {}
	var parsed = parser.data
	if expected_type == TYPE_ARRAY:
		return DataContractsClass.as_array(parsed, path, load_diagnostics)
	if expected_type == TYPE_DICTIONARY:
		return DataContractsClass.as_dictionary(parsed, path, load_diagnostics)
	return parsed

func typed_string(value: Dictionary, field: String, json_path: String, fallback: String = "") -> String:
	return DataContractsClass.string_field(value, field, json_path, load_diagnostics, fallback)

func _ensure_array(value) -> Array:
	return value if typeof(value) == TYPE_ARRAY else []

func _ensure_dict(value) -> Dictionary:
	return value if typeof(value) == TYPE_DICTIONARY else {}
