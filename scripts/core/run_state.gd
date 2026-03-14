extends RefCounted
class_name RunState

const MAX_DAY := 7

var day: int = 1
var phase: String = "day"
var hp: int = 40
var max_hp: int = 40
var mp: int = 0
var ap: int = 0
var energy: int = 3
var deck: Array = []
var relics: Array[String] = []
var day_action_taken := false
var completed_books := 0
var reading_progress := 0
var peace_rescue_armed := false
var sleep_relic_taken := false
var pending_night_buffs := {
	"hp_start_plus_5": false,
	"enemy_weak_on_start": false
}
var night_nodes: Array = []
var current_node_index := 0
var pending_card_choices: Array = []
var pending_delete_choices: Array = []
var pending_return_phase := ""
var pending_advance_node := false
var shop_open := false
var log: Array[String] = []
var last_message := ""
var ending_text := ""

func reset(deck_template: Array) -> void:
	day = 1
	phase = "day"
	hp = 40
	max_hp = 40
	mp = 0
	ap = 0
	energy = 3
	deck = []
	for card in deck_template:
		deck.append(card.duplicate(true))
	relics = []
	day_action_taken = false
	completed_books = 0
	reading_progress = 0
	peace_rescue_armed = false
	sleep_relic_taken = false
	pending_night_buffs = {
		"hp_start_plus_5": false,
		"enemy_weak_on_start": false
	}
	night_nodes = []
	current_node_index = 0
	pending_card_choices = []
	pending_delete_choices = []
	pending_return_phase = ""
	pending_advance_node = false
	shop_open = false
	log = []
	last_message = "昼は生活、夜は夢のダンジョン。少女の7日間が始まる。"
	ending_text = ""
	log_event(last_message)

func log_event(text: String) -> void:
	last_message = text
	log.append("Day %d: %s" % [day, text])
	if log.size() > 18:
		log.remove_at(0)
