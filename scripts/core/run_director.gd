extends RefCounted
class_name RunDirector

const CardLibrary = preload("res://scripts/data/card_library.gd")
const RunStateClass = preload("res://scripts/core/run_state.gd")

var state
var rng := RandomNumberGenerator.new()

func _init() -> void:
	rng.randomize()

func setup(run_state) -> void:
	state = run_state
	begin_new_run()

func begin_new_run() -> void:
	state.reset(CardLibrary.starter_deck())

func perform_day_action(action: String) -> void:
	if state.phase != "day":
		return
	if state.day_action_taken:
		state.log_event("昼の行動はもう済ませている。夜に進もう。")
		return
	state.day_action_taken = true
	match action:
		"walk":
			_perform_walk()
		"reading":
			_perform_reading()
		"nap":
			_perform_nap()
		"shop":
			state.phase = "shop"
			state.shop_open = true
			state.log_event("夢日記を開いた。カード、レリック、削除のどれを選ぶ？")
		_:
			state.day_action_taken = false

func resolve_shop(option: String) -> void:
	if state.phase != "shop":
		return
	match option:
		"card":
			_open_card_reward("day", false, 3, "commonPlus")
			state.log_event("夢日記から新しいカードを選ぶ。")
		"relic":
			_grant_random_relic("shop")
			state.phase = "day"
			state.shop_open = false
			state.log_event("夢日記からレリックを得た。夜に備える。")
		"delete":
			_open_card_delete("day", false)
			state.log_event("不要なカードを夢日記から消す。")
		"leave":
			state.phase = "day"
			state.shop_open = false
			state.log_event("夢日記を閉じた。")

func start_night() -> void:
	if state.phase != "day":
		return
	if not state.day_action_taken:
		state.log_event("先に昼の行動を1つ選ぶ必要がある。")
		return
	state.phase = "night_map"
	state.shop_open = false
	state.current_node_index = 0
	state.night_nodes = _build_night_nodes(state.day)
	_apply_night_buffs()
	state.log_event("夜が来た。夢のダンジョンへ潜る。")

func enter_night_node(index: int) -> void:
	if state.phase != "night_map":
		return
	if index != state.current_node_index:
		state.log_event("今はそのノードへ進めない。")
		return
	var node: Dictionary = state.night_nodes[index]
	match node.get("kind", "normal"):
		"question":
			_resolve_question(node)
		"rest":
			state.phase = "night_rest"
			state.log_event("休憩所に着いた。回復、削除、カード、睡眠から選ぶ。")
		"normal", "elite", "boss":
			_resolve_battle(node.get("kind", "normal"), node)

func resolve_rest(option: String) -> void:
	if state.phase != "night_rest":
		return
	match option:
		"heal":
			var amount := maxi(1, int(round(state.max_hp * 0.30)))
			if state.relics.has("FEATHER"):
				amount += 5
			state.hp = mini(state.max_hp, state.hp + amount)
			state.log_event("休息した。HPを%d回復。" % amount)
		"delete":
			_open_card_delete("night_map", true)
			state.log_event("焚き火の前でカードを手放す。")
		"card":
			_open_card_reward("night_map", true, 3, "commonPlus")
			state.log_event("焚き火の前でカードのひらめきを得る。")
		"sleep":
			if state.day < 4:
				state.log_event("睡眠は Day4 以降に解禁される。")
				return
			if state.sleep_relic_taken:
				state.log_event("睡眠の恩恵はこの周回で既に得ている。")
				return
			state.sleep_relic_taken = true
			_grant_relic("SLEEP", "眠りの護符", "夜開始時にMP+5。")
			state.log_event("深く眠り、護符を手に入れた。")
			_close_pending_phase("night_map", true)

func choose_card_reward(index: int) -> void:
	if state.phase != "card_reward":
		return
	if index < 0 or index >= state.pending_card_choices.size():
		state.log_event("そのカードは選べない。")
		return
	var card: Dictionary = state.pending_card_choices[index]
	state.deck.append(card.duplicate(true))
	state.log_event("カード『%s』をデッキに加えた。" % card.get("name", "Unknown"))
	_close_pending_phase(state.pending_return_phase, state.pending_advance_node)

func skip_card_reward() -> void:
	if state.phase != "card_reward":
		return
	state.log_event("カード報酬を見送った。")
	_close_pending_phase(state.pending_return_phase, state.pending_advance_node)

func choose_card_delete(index: int) -> void:
	if state.phase != "card_delete":
		return
	if index < 0 or index >= state.pending_delete_choices.size():
		state.log_event("そのカードは削除できない。")
		return
	var deck_index: int = state.pending_delete_choices[index]
	if deck_index < 0 or deck_index >= state.deck.size():
		state.log_event("削除対象が不正になった。")
		_close_pending_phase(state.pending_return_phase, state.pending_advance_node)
		return
	var removed: Dictionary = state.deck[deck_index]
	state.deck.remove_at(deck_index)
	state.log_event("カード『%s』をデッキから削除した。" % removed.get("name", "Unknown"))
	_close_pending_phase(state.pending_return_phase, state.pending_advance_node)

func cancel_card_delete() -> void:
	if state.phase != "card_delete":
		return
	state.log_event("カード削除をやめた。")
	_close_pending_phase(state.pending_return_phase, state.pending_advance_node)

func status_text() -> String:
	var buffs: Array[String] = []
	if state.pending_night_buffs["hp_start_plus_5"]:
		buffs.append("夜開始HP+5")
	if state.pending_night_buffs["enemy_weak_on_start"]:
		buffs.append("戦闘開始時に敵弱体")
	var relic_text := "なし" if state.relics.is_empty() else ", ".join(state.relics)
	var buff_text := "なし" if buffs.is_empty() else ", ".join(buffs)
	return "Day %d/7\nHP %d/%d\nMP %d\nAP %d\nEnergy %d\n読書進捗 %d/3\n読了冊数 %d\nレリック %s\n夜バフ %s" % [
		state.day,
		state.hp,
		state.max_hp,
		state.mp,
		state.ap,
		state.energy,
		state.reading_progress,
		state.completed_books,
		relic_text,
		buff_text
	]

func deck_text() -> String:
	return "枚数 %d\n%s" % [state.deck.size(), CardLibrary.deck_summary(state.deck)]

func log_text() -> String:
	return "\n".join(state.log)

func narrative_text() -> String:
	match state.phase:
		"day":
			return "17歳くらいの少女は昼に日常を送り、夜に夢のダンジョンへ潜る。昼は1行動だけ選べる。"
		"shop":
			return "夢日記をめくる昼パート。カード、レリック、削除のいずれかを選ぶ。"
		"night_map":
			return "夜パート。次のノードを選んで進む。? はイベント、rest は休憩、戦闘は自動解決。"
		"night_rest":
			return "休憩所。回復30%、カード削除、カード報酬3択、睡眠を選べる。"
		"card_reward":
			return "カード報酬。1枚選ぶか、見送る。"
		"card_delete":
			return "デッキから1枚削除する。"
		"ended":
			return state.ending_text
		_:
			return state.last_message

func _perform_walk() -> void:
	var options := [
		{"kind": "buff_hp_start_plus_5", "w": 3.0},
		{"kind": "buff_enemy_weak_on_start", "w": 3.0},
		{"kind": "card_reward", "w": 2.0},
		{"kind": "card_remove", "w": 1.0}
	]
	var effect: Dictionary = _weighted_pick(options)
	match effect.get("kind", "buff_hp_start_plus_5"):
		"buff_hp_start_plus_5":
			state.pending_night_buffs["hp_start_plus_5"] = true
			state.log_event("散歩した。今夜の開始時に HP+5。")
		"buff_enemy_weak_on_start":
			state.pending_night_buffs["enemy_weak_on_start"] = true
			state.log_event("散歩した。今夜の各戦闘で敵に弱体が入る。")
		"card_reward":
			_open_card_reward("day", false, 3, "commonPlus")
			state.log_event("散歩の帰りにカードの着想を得た。")
		"card_remove":
			_open_card_delete("day", false)
			state.log_event("散歩の勢いでデッキを整理する。")

func _perform_reading() -> void:
	state.reading_progress += 1
	if state.reading_progress >= 3:
		state.reading_progress = 0
		state.completed_books += 1
		state.log_event("1冊読み切った。静かな理解が深まる。")
		if state.completed_books >= 3 and not state.peace_rescue_armed and not state.relics.has("PEACE"):
			state.peace_rescue_armed = true
			_grant_relic("PEACE", "平穏", "イベントで受けるダメージ-2。")
			state.log_event("3冊読了。レリック『平穏』を得た。")
	else:
		state.log_event("本を読んだ。あと%d回で1冊読了。" % (3 - state.reading_progress))

func _perform_nap() -> void:
	var min_gain: int = 20 + (state.day - 1) * 4
	var max_gain: int = 40 + (state.day - 1) * 6
	var gain: int = rng.randi_range(min_gain, max_gain)
	state.mp += gain
	state.log_event("少し昼寝した。MP +%d。" % gain)

func _build_night_nodes(day: int) -> Array:
	var patterns := {
		1: ["normal", "question", "rest"],
		2: ["normal", "rest", "elite"],
		3: ["question", "elite", "boss"],
		4: ["rest", "question", "normal"],
		5: ["question", "normal", "elite"],
		6: ["rest", "elite", "boss"],
		7: ["question", "rest", "boss"]
	}
	var raw: Array = patterns.get(day, ["normal", "question", "boss"])
	var nodes: Array = []
	for i in range(raw.size()):
		nodes.append({
			"id": "d%d_n%d" % [day, i + 1],
			"kind": raw[i]
		})
	return nodes

func _apply_night_buffs() -> void:
	if state.pending_night_buffs["hp_start_plus_5"]:
		state.hp = mini(state.max_hp, state.hp + 5)
	if state.relics.has("SLEEP") or state.relics.has("BELL"):
		state.mp += 5
	state.pending_night_buffs = {
		"hp_start_plus_5": false,
		"enemy_weak_on_start": state.pending_night_buffs["enemy_weak_on_start"]
	}

func _resolve_question(_node: Dictionary) -> void:
	var table := [
		{"type": "mp_gain", "w": 2.0, "amount": 10},
		{"type": "hp_heal", "w": 1.0, "amount": 6},
		{"type": "hp_damage", "w": 1.0, "amount": 5},
		{"type": "relic_random", "w": 1.0},
		{"type": "card_reward", "w": 2.0},
		{"type": "card_delete", "w": 2.0},
		{"type": "ambush_normal", "w": 1.0},
		{"type": "offer_warp_preboss", "w": 1.0}
	]
	var outcome: Dictionary = _weighted_pick(table)
	match outcome.get("type", "mp_gain"):
		"mp_gain":
			var amount: int = outcome.get("amount", 10)
			state.mp += amount
			state.log_event("不思議な夢を見て MP +%d。" % amount)
			_advance_after_node()
		"hp_heal":
			var heal: int = outcome.get("amount", 6)
			state.hp = mini(state.max_hp, state.hp + heal)
			state.log_event("穏やかな夢で HP を %d 回復。" % heal)
			_advance_after_node()
		"hp_damage":
			var damage: int = outcome.get("amount", 5)
			if state.relics.has("PEACE"):
				damage = maxi(0, damage - 2)
			state.hp -= damage
			state.log_event("悪夢に触れて HP -%d。" % damage)
			if state.hp <= 0:
				_handle_defeat("悪夢")
			else:
				_advance_after_node()
		"relic_random":
			_grant_random_relic("question")
			state.log_event("イベントでレリックを見つけた。")
			_advance_after_node()
		"card_reward":
			_open_card_reward("night_map", true, 3, "commonPlus")
			state.log_event("イベントでカード報酬が出現した。")
		"card_delete":
			_open_card_delete("night_map", true)
			state.log_event("イベントでカード削除の機会を得た。")
		"ambush_normal":
			state.log_event("イベントから通常戦に巻き込まれた。")
			_resolve_battle("normal", {"kind": "normal", "source": "question"})
		"offer_warp_preboss":
			if state.night_nodes.size() >= 2:
				state.current_node_index = maxi(state.current_node_index, state.night_nodes.size() - 2)
				state.log_event("近道を見つけ、ボス前までワープする。")
			_advance_after_node()

func _resolve_battle(kind: String, _node: Dictionary) -> void:
	var difficulty: int = int({
		"normal": 8,
		"elite": 12,
		"boss": 16
	}.get(kind, 8))
	var attack_cards: int = 0
	var defense_cards: int = 0
	for card in state.deck:
		match card.get("type", "attack"):
			"attack":
				attack_cards += 1
			"skill":
				defense_cards += 1
	var power: int = attack_cards * 2 + state.energy + int(state.relics.size() * 0.5) + int(state.mp / 20)
	var mitigation: int = defense_cards + (2 if state.relics.has("PEACE") else 0)
	if state.pending_night_buffs["enemy_weak_on_start"]:
		mitigation += 2
	var damage_taken: int = maxi(1, difficulty + rng.randi_range(0, 3) - mitigation - int(power / 3))
	state.hp -= damage_taken
	if state.hp <= 0:
		_handle_defeat(kind)
		return
	state.ap += {"normal": 12, "elite": 22, "boss": 35}.get(kind, 12)
	if kind == "normal" and state.relics.has("THREAD"):
		state.ap += 3
	state.mp += {"normal": 4, "elite": 6, "boss": 8}.get(kind, 4)
	state.log_event("%s戦に勝利。HP -%d / AP +%d / MP +%d。" % [
		_kind_label(kind),
		damage_taken,
		{"normal": 12, "elite": 22, "boss": 35}.get(kind, 12),
		{"normal": 4, "elite": 6, "boss": 8}.get(kind, 4)
	])
	match kind:
		"normal":
			_open_card_reward("night_map", true, 3, "commonPlus")
		"elite":
			_grant_random_relic("elite")
			_open_card_reward("night_map", true, 3, "commonPlus")
		"boss":
			if state.day == 3 or state.day == 6:
				state.energy += 1
				state.relics.append("ENERGY_CORE")
				state.log_event("ボス報酬で Energy +1 を獲得。")
			if state.day == RunStateClass.MAX_DAY:
				_finish_run(true)
			else:
				_advance_after_node()

func _handle_defeat(source: String) -> void:
	state.ap += 50
	state.hp = state.max_hp
	state.mp = maxi(0, state.mp - 10)
	state.pending_night_buffs = {
		"hp_start_plus_5": false,
		"enemy_weak_on_start": false
	}
	if state.day >= RunStateClass.MAX_DAY:
		_finish_run(false)
		return
	state.day += 1
	state.phase = "day"
	state.day_action_taken = false
	state.night_nodes = []
	state.current_node_index = 0
	state.log_event("%sで敗北。夢から覚めて AP+50。翌日に持ち越す。" % _kind_label(source))

func _advance_after_node() -> void:
	state.phase = "night_map"
	state.current_node_index += 1
	if state.current_node_index >= state.night_nodes.size():
		_finish_night()

func _finish_night() -> void:
	if state.day >= RunStateClass.MAX_DAY:
		_finish_run(true)
		return
	state.day += 1
	state.phase = "day"
	state.day_action_taken = false
	state.night_nodes = []
	state.current_node_index = 0
	state.pending_night_buffs = {
		"hp_start_plus_5": false,
		"enemy_weak_on_start": false
	}
	state.hp = mini(state.max_hp, state.hp + 6)
	state.log_event("朝になった。Day %d に進む。" % state.day)

func _finish_run(cleared: bool) -> void:
	state.phase = "ended"
	var title := "七日間を生き抜いた。" if cleared else "七日目の夢で力尽きた。"
	state.ending_text = "%s\n所持レリック %d / デッキ %d 枚 / AP %d / MP %d" % [
		title,
		state.relics.size(),
		state.deck.size(),
		state.ap,
		state.mp
	]
	state.log_event(title)

func _open_card_reward(return_phase: String, advance_node: bool, count: int, rarity_bias: String) -> void:
	state.phase = "card_reward"
	state.pending_card_choices = CardLibrary.random_choice_pack(rng, count, rarity_bias)
	state.pending_delete_choices = []
	state.pending_return_phase = return_phase
	state.pending_advance_node = advance_node
	state.shop_open = false

func _open_card_delete(return_phase: String, advance_node: bool) -> void:
	state.phase = "card_delete"
	state.pending_card_choices = []
	state.pending_return_phase = return_phase
	state.pending_advance_node = advance_node
	state.shop_open = false
	state.pending_delete_choices = []
	for entry in CardLibrary.removable_cards(state.deck).slice(0, 6):
		state.pending_delete_choices.append(entry.get("index", 0))
	if state.pending_delete_choices.is_empty():
		state.log_event("削除できるカードがない。")
		_close_pending_phase(return_phase, advance_node)

func _close_pending_phase(return_phase: String, advance_node: bool) -> void:
	state.pending_card_choices = []
	state.pending_delete_choices = []
	state.pending_return_phase = ""
	state.pending_advance_node = false
	state.phase = return_phase
	if return_phase == "day":
		state.shop_open = false
	if advance_node:
		_advance_after_node()

func _grant_random_relic(source: String) -> void:
	var pool := [
		{"id": "THREAD", "name": "赤い糸", "text": "通常戦勝利時の AP +3。"},
		{"id": "BELL", "name": "目覚まし鈴", "text": "夜開始時に MP +5。"},
		{"id": "FEATHER", "name": "羽根枕", "text": "休憩の回復量が少し増える。"}
	]
	var relic: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
	_grant_relic(relic.get("id", ""), relic.get("name", "Unknown"), relic.get("text", ""))
	if source == "elite":
		state.ap += 5

func _grant_relic(id: String, name: String, _text: String) -> void:
	if state.relics.has(id):
		state.log_event("既に所持しているレリック『%s』だった。" % name)
		return
	state.relics.append(id)
	match id:
		"BELL":
			state.mp += 5
		"FEATHER":
			state.max_hp += 4
			state.hp += 4
		"THREAD":
			state.ap += 3
	state.log_event("レリック『%s』を獲得。" % name)

func _weighted_pick(items: Array) -> Dictionary:
	var total := 0.0
	for item in items:
		total += float(item.get("w", 1.0))
	var roll := rng.randf_range(0.0, total)
	for item in items:
		roll -= float(item.get("w", 1.0))
		if roll <= 0.0:
			return item
	return items.back()

func _kind_label(kind: String) -> String:
	match kind:
		"normal":
			return "通常"
		"elite":
			return "エリート"
		"boss":
			return "ボス"
		"悪夢":
			return "悪夢"
		_:
			return kind
