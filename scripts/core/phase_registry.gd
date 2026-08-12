extends RefCounted
class_name PhaseRegistry

const PHASES = {
	"event": {"title": "Event", "group": "story", "surface": "adv_choices"},
	"day": {"title": "Day Hub", "group": "progression", "surface": "day_hub"},
	"shop": {"title": "Dream Diary", "group": "reward", "surface": "shop_shelf"},
	"night_map": {"title": "Night Route", "group": "progression", "surface": "night_map"},
	"rest": {"title": "Rest Site", "group": "reward", "surface": "option_list"},
	"final_choice": {"title": "Final Gate", "group": "story", "surface": "adv_choices"},
	"battle": {"title": "Battle", "group": "battle", "surface": "battle_hand"},
	"card_reward": {"title": "Card Reward", "group": "reward", "surface": "reward_cards"},
	"relic_reward": {"title": "Relic Reward", "group": "reward", "surface": "option_list"},
	"card_delete": {"title": "Card Delete", "group": "reward", "surface": "shop_shelf"},
	"card_upgrade": {"title": "Card Upgrade", "group": "reward", "surface": "shop_shelf"},
	"memory_choice": {"title": "Memory Choice", "group": "story", "surface": "adv_choices"},
	"ended": {"title": "Result", "group": "story", "surface": "adv_choices"}
}

static func has_phase(phase_id: String) -> bool:
	return PHASES.has(phase_id)

static func title(phase_id: String) -> String:
	return str(_definition(phase_id).get("title", phase_id.capitalize()))

static func group(phase_id: String) -> String:
	return str(_definition(phase_id).get("group", "unknown"))

static func surface(phase_id: String) -> String:
	return str(_definition(phase_id).get("surface", "default"))

static func is_story(phase_id: String) -> bool:
	return group(phase_id) == "story"

static func all_ids() -> Array:
	return PHASES.keys().duplicate()

static func _definition(phase_id: String) -> Dictionary:
	return PHASES.get(phase_id, {})
