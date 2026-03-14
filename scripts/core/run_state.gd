extends RefCounted
class_name RunState

const MAX_DAY = 7

var day = 1
var phase = "day"
var hp = 70
var max_hp = 70
var mp = 18
var ap = 0
var energy = 3
var bf = 0
var st = 0
var loop_index = 1
var retire_count = 0

var deck = []
var relics = []
var flags = {}
var seen_events = {}

var day_actions_left = 2
var day_actions_used = []

var night_nodes = []
var current_node_index = 0

var current_event = {}
var pending_return_phase = ""
var pending_advance_node = false

var pending_card_choices = []
var pending_delete_choices = []
var pending_memory_boss = {}

var pending_backflow = []
var pending_forced_event_id = ""
var pending_enemy_warp = {}

var night_start_heal_bonus = 0
var first_battle_block_bonus = 0
var reward_choice_bonus = 0
var elite_reward_boost = 0

var ending_id = ""
var ending_title = ""
var ending_text = ""

var log = []
var last_message = ""

func reset(config: Dictionary, starting_deck: Array, new_loop_index: int, persistent_flags: Dictionary) -> void:
	var player = config.get("player", {})
	day = 1
	phase = "day"
	max_hp = int(player.get("max_hp", 70))
	hp = int(player.get("start_hp", max_hp))
	mp = int(player.get("start_mp", 18))
	ap = 0
	energy = 3
	bf = 0
	st = 0
	loop_index = new_loop_index
	retire_count = 0
	deck = []
	for card in starting_deck:
		deck.append(card.duplicate(true))
	relics = []
	flags = persistent_flags.duplicate(true)
	seen_events = {}
	day_actions_left = 2
	day_actions_used = []
	night_nodes = []
	current_node_index = 0
	current_event = {}
	pending_return_phase = ""
	pending_advance_node = false
	pending_card_choices = []
	pending_delete_choices = []
	pending_memory_boss = {}
	pending_backflow = []
	pending_forced_event_id = ""
	pending_enemy_warp = {}
	night_start_heal_bonus = 0
	first_battle_block_bonus = 0
	reward_choice_bonus = 0
	elite_reward_boost = 0
	ending_id = ""
	ending_title = ""
	ending_text = ""
	log = []
	last_message = "Loop %d。昼の生活と、夜の夢がまた始まる。" % loop_index
	log_event(last_message)

func log_event(text: String) -> void:
	last_message = text
	log.append("Loop %d Day %d: %s" % [loop_index, day, text])
	if log.size() > 24:
		log.remove_at(0)
