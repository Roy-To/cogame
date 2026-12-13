extends RefCounted

const CardText = preload("res://scripts/core/card_text.gd")

var _host_ref: WeakRef
var host:
	get:
		return _host_ref.get_ref()

func _init(run_director) -> void:
	_host_ref = weakref(run_director)

func status_text() -> String:
	var used = "-" if host.state.day_actions_used.is_empty() else ", ".join(host.state.day_actions_used)
	var relic_names = []
	for relic_id_variant in host.state.relics:
		relic_names.append(host.data.relic_name(str(relic_id_variant)))
	var relic_text = "なし" if relic_names.is_empty() else ", ".join(relic_names)
	var memory_flags = []
	for key in host.state.flags.keys():
		var name = str(key)
		if name.begins_with("mf"):
			memory_flags.append(name)
	memory_flags.sort()
	var memory_text = "なし" if memory_flags.is_empty() else ", ".join(memory_flags)
	var reading_text = "なし"
	var reading_items = []
	for book_id in ["book_sleep", "book_key", "book_mirror"]:
		var progress = int(host.state.book_progress.get(book_id, 0))
		if progress > 0 or host.state.completed_books.has(book_id):
			var reads_required = host.book_reads_required(book_id)
			reading_items.append("%s %d/%d" % [host._book_title(book_id), mini(reads_required, progress), reads_required])
	if not reading_items.is_empty():
		reading_text = ", ".join(reading_items)
	var text = "Loop %d\nDay %d/7\nHP %d/%d\nMP %d\nTouch %d\nBase Energy %d\n逆流値 %d/100（累計%d回）\n読書 %s\n残り昼行動 %d\n今日の行動 %s\nレリック %s\n記憶フラグ %s" % [
		host.display_loop_number(),
		host.state.day,
		host.state.hp,
		host.state.max_hp,
		host.state.mp,
		host.state.touch_count,
		host.state.energy,
		host.state.st,
		host.state.backflow_total_count,
		reading_text,
		host.state.day_actions_left,
		used,
		relic_text,
		memory_text
	]
	if host.state.phase == "battle":
		var battle = host._battle()
		text += "\n\nBattle Turn %d\nEnergy %d\nPlayer Block %d\nEnemies %s" % [
			int(battle.get("turn", 1)),
			int(battle.get("energy", 0)),
			int(battle.get("player_block", 0)),
			_enemy_group_status_line()
		]
	return text

func deck_text() -> String:
	if host.state.phase == "battle":
		return battle_summary_text()
	var relic_block = host.data.relic_summary(host.state.relics)
	return "枚数 %d\n%s\n\nRelics\n%s\n\nTouch %d" % [host.state.deck.size(), host.data.deck_summary(host.state.deck), relic_block, host.state.touch_count]

func battle_summary_text(projected_intent: String = "") -> String:
	if host.state.phase != "battle":
		return deck_text()
	var battle = host._battle()
	var hand = host._ensure_array(battle.get("hand", []))
	var hand_lines = []
	for i in range(hand.size()):
		hand_lines.append(_battle_hand_summary_line(i, host._ensure_dict(hand[i])))
	var hand_text = "手札なし" if hand_lines.is_empty() else "\n".join(hand_lines)
	return "敵\n%s\n選択中状態: %s\n次行動: %s\n\nプレイヤー\nEnergy %d/%d  Block %d\n状態: %s\n発動中パワー: %s\n\nカード束\n手札 %d  山札 %d  捨て札 %d  廃棄 %d\n\n手札\n%s" % [
		_enemy_group_status_text(),
		status_summary_for_ui("enemy"),
		projected_intent if not projected_intent.is_empty() else "基本値　%s" % str(battle.get("next_intent", "待機")),
		int(battle.get("energy", 0)),
		int(battle.get("max_energy", host.state.energy)),
		int(battle.get("player_block", 0)),
		status_summary_for_ui("player"),
		host.battle_traits.active_power_summary(),
		hand.size(),
		host._ensure_array(battle.get("draw_pile", [])).size(),
		host._ensure_array(battle.get("discard_pile", [])).size(),
		host._ensure_array(battle.get("exhaust_pile", [])).size(),
		hand_text
	]

func _enemy_group_status_line() -> String:
	var parts = []
	for enemy_state_variant in host._ensure_array(host._battle().get("enemies", [])):
		var enemy_state = host._ensure_dict(enemy_state_variant)
		if not bool(enemy_state.get("alive", true)) or int(enemy_state.get("hp", 0)) <= 0:
			continue
		var enemy = host._ensure_dict(enemy_state.get("data", {}))
		parts.append("%s:%s %d/%d" % [
			host.encounter_builder.enemy_row_label(str(enemy_state.get("row", ""))),
			str(enemy.get("name", "敵")),
			int(enemy_state.get("hp", 0)),
			int(enemy_state.get("max_hp", 0))
		])
	return ", ".join(parts) if not parts.is_empty() else "なし"

func _enemy_group_status_text() -> String:
	var lines = []
	var selected = int(host._battle().get("selected_enemy_index", 0))
	var enemies = host._ensure_array(host._battle().get("enemies", []))
	if enemies.is_empty():
		return "HP %d/%d  Block %d" % [int(host._battle().get("enemy_hp", 0)), int(host._battle().get("enemy_max_hp", 0)), int(host._battle().get("enemy_block", 0))]
	for i in range(enemies.size()):
		var enemy_state = host._ensure_dict(enemies[i])
		var enemy = host._ensure_dict(enemy_state.get("data", {}))
		var marker = ">" if i == selected else " "
		var alive_text = "" if bool(enemy_state.get("alive", true)) and int(enemy_state.get("hp", 0)) > 0 else " DOWN"
		lines.append("%s [%s] %s HP %d/%d Block %d%s" % [
			marker,
			host.encounter_builder.enemy_row_label(str(enemy_state.get("row", host.encounter_builder.enemy_row_for_slot(i, enemies.size())))),
			str(enemy.get("name", "敵")),
			int(enemy_state.get("hp", 0)),
			int(enemy_state.get("max_hp", 0)),
			int(enemy_state.get("block", 0)),
			alive_text
		])
	return "\n".join(lines)

func _battle_hand_summary_line(index: int, card: Dictionary) -> String:
	var cost = int(card.get("cost", -1))
	var cost_text = "X" if cost < 0 else "%dE" % cost
	var lock_text = " [LOCK]" if bool(card.get("locked", false)) else ""
	var text = CardText.description(card, host.data.backflow_events)
	if text != "":
		text = " - %s" % text
	return "%d. [%s]%s %s%s" % [
		index + 1,
		cost_text,
		lock_text,
		str(card.get("name", "Card")),
		text
	]

func log_text() -> String:
	var lines = []
	for item in host.state.log:
		lines.append(_log_line_for_ui(str(item)))
	return "\n".join(lines)

func _log_line_for_ui(raw_line: String) -> String:
	var prefix = ""
	var body = raw_line
	var split_at = raw_line.find(": ")
	if split_at >= 0:
		prefix = raw_line.substr(0, split_at).replace("Loop ", "L").replace(" Day ", " D")
		body = raw_line.substr(split_at + 2)
	var tag = _log_tag_for_ui(body)
	if prefix == "":
		return "[%s] %s" % [tag, body]
	return "%s | [%s] %s" % [prefix, tag, body]

func _log_tag_for_ui(text: String) -> String:
	if _log_text_has_any(text, ["Ending", "終幕", "クリア /", "敗北 /", "白い天井", "沈む前に"]):
		return "結末"
	if _log_text_has_any(text, ["戦開始", "敵の行動", "を使用", "HP -", "Block", "勝利", "敗北", "逃走", "反射", "封鎖", "位相"]):
		return "戦闘"
	if _log_text_has_any(text, ["カード『", "レリック", "報酬", "買った", "削除", "強化", "デッキに加えた", "得た"]):
		return "獲得"
	if _log_text_has_any(text, ["MP ", "逆流値 ", "Touch", "逆流", "歪み", "Base Energy", "最大 HP", "Escape"]):
		return "状態"
	if _log_text_has_any(text, ["イベント:", ":", "選択", "記憶", "読んだ", "読了"]):
		return "選択"
	if _log_text_has_any(text, ["朝になった", "夜が来た", "Day", "Loop", "小休止", "昼寝", "夢日記を閉じた"]):
		return "進行"
	return "ログ"

func _log_text_has_any(text: String, needles: Array) -> bool:
	for needle_variant in needles:
		if text.contains(str(needle_variant)):
			return true
	return false

func narrative_text() -> String:
	match host.state.phase:
		"event":
			return "%s\n\n%s" % [str(host.state.current_event.get("title", "イベント")), str(host.state.current_event.get("text", ""))]
		"day":
			if host._is_tutorial_loop():
				return "昼パート。1周目は導線を少し絞っている。Day2 で本棚、Day3 で記録ノートが解禁される。"
			if not host._is_tutorial_loop() and host.state.loop_index >= 2:
				return "昼パート。病室と病棟で 2 回まで行動できる。行動の重複は不可。"
			return "昼パート。固定イベントの後、2回まで行動できる。行動の重複は不可。"
		"shop":
			if not host._is_tutorial_loop() and host.state.loop_index >= 2:
				return "記録ノート。MP を消費してカード6枠、レリック3枠、削除、強化を扱える。"
			return "夢日記の店。MP を消費してカード6枠、レリック3枠、削除、強化を扱える。"
		"night_map":
			return "夜パート。分岐したルートから次のノードを選ぶ。"
		"rest":
			return "小休止。HP回復、カード削除、カード補充から1つを選ぶ。"
		"final_choice":
			return "FINAL ノード。『見る』を選べば条件次第で夜明け側の最終ボスへ進む。"
		"battle":
			return _battle_narrative_text()
		"card_reward":
			return "カード報酬。cards.json から提示している。"
		"relic_reward":
			var source = "レリック報酬"
			if host.state.pending_return_phase == "__boss_memory__":
				source = "ボス報酬"
			elif host.state.pending_return_phase == host.RETURN_AFTER_ELITE_RELIC_CARD:
				source = "エリート報酬"
			elif host.state.pending_return_phase == "night_map" and host.state.pending_advance_node:
				source = "宝箱"
			return "%s。候補を選び、効果を確認してからレリックを1つ取得する。" % source
		"card_delete":
			return "不要なカードを1枚削除する。"
		"card_upgrade":
			return "デッキ内の未強化カードから、強化するカードを選ぶ。"
		"memory_choice":
			var boss_name = str(host.state.pending_memory_boss.get("name", "記憶"))
			var memory_data = host.current_memory_choice_data()
			var prompt_lines = host._ensure_array(memory_data.get("prompt_lines", []))
			var prompt_text = "\n".join(prompt_lines)
			if prompt_text == "":
				return "%s を倒した後の記憶処理。seal / touch / write を選ぶ。" % boss_name
			return "%s を倒した後の記憶処理。\n\n%s" % [boss_name, prompt_text]
		"ended":
			return "%s\n\n%s" % [host.state.ending_title, host.state.ending_text]
		_:
			return host.state.last_message

func _battle_narrative_text() -> String:
	var battle = host._battle()
	var enemy = host._ensure_dict(battle.get("enemy", {}))
	var player_status = status_summary_for_ui("player")
	var enemy_status = status_summary_for_ui("enemy")
	var special_text = host.battle_specials.battle_special_summary()
	return "%s\n種別: %s\n次の敵行動: %s\n\nプレイヤー状態: %s\n敵状態: %s\n特殊: %s\n\n%s" % [
		_enemy_group_status_line(),
		_battle_kind_label(str(battle.get("kind", "battle"))),
		"基本値　%s" % str(battle.get("next_intent", "不明")),
		player_status,
		enemy_status,
		special_text,
		host.state.last_message
	]

func status_summary(side: String) -> String:
	var statuses = host._status_map(side)
	var buffs = host.battle_effects.buff_map(side)
	var parts = []
	for key in statuses.keys():
		parts.append("%s:%d" % [str(key), int(statuses[key])])
	for key in buffs.keys():
		var buff = host._ensure_dict(buffs[key])
		if buff.has("mul"):
			parts.append("%s:%.2fx" % [str(key), float(buff.get("mul", 1.0))])
		else:
			parts.append("%s:%d" % [str(key), int(buff.get("amount", 0))])
	parts.sort()
	return "なし" if parts.is_empty() else ", ".join(parts)

func status_summary_for_ui(side: String) -> String:
	var statuses = host._status_map(side)
	var buffs = host.battle_effects.buff_map(side)
	var parts = []
	for key in statuses.keys():
		parts.append("%s:%d" % [status_label_for_ui(str(key)), int(statuses[key])])
	for key in buffs.keys():
		var buff = host._ensure_dict(buffs[key])
		var label = status_label_for_ui(str(key))
		if buff.has("mul"):
			parts.append("%s:%.2fx" % [label, float(buff.get("mul", 1.0))])
		else:
			parts.append("%s:%d" % [label, int(buff.get("amount", 0))])
	parts.sort()
	return "なし" if parts.is_empty() else ", ".join(parts)

func status_label_for_ui(status_id: String) -> String:
	match status_id:
		"weak":
			return "弱体"
		"vulnerable":
			return "脆弱"
		"sedate":
			return "鎮静"
		"reflect":
			return "反射"
		"fury":
			return "怒気"
		"pursuit":
			return "追撃"
		"offense":
			return "攻勢"
		"defense":
			return "守勢"
		"next_turn_energy_add":
			return "次ターンEN"
		"damage_taken_mul":
			return "被ダメージ"
		"next_turn_draw_add":
			return "次ターンドロー"
		"hand_limit_add":
			return "手札上限"
		"enemy_damage_mul":
			return "敵ダメージ倍率"
	return status_id

func intent_detail(effect: Dictionary) -> String:
	if effect.get("op") == "card_add":
		var added = host.data.get_card(str(effect.get("card_id", "")))
		return "「%s」を追加" % added.name if not added.is_empty() else "カード追加"
	return "%s %d" % [status_label_for_ui(str(effect.get("status", "status"))), int(effect.get("stacks", 1))]

func describe_projected_action(action: Dictionary) -> void:
	var parts = []
	var seen = {}
	var attack_index = -1
	for effect in action.effects:
		var op = str(effect.get("op", ""))
		if op in ["hp_damage", "block_add", "hp_heal"] and seen.has(op):
			continue
		seen[op] = true
		match op:
			"hp_damage":
				attack_index = parts.size()
				parts.append("攻撃 %d" % action.attack)
			"block_add":
				parts.append("防御 +%d" % action.block)
			"hp_heal":
				parts.append("回復 +%d" % action.heal)
			"status_add", "card_add":
				parts.append(intent_detail(effect))
	# A mirror release can be the only hit, or add to a normal attack.
	if action.attacked and not seen.has("hp_damage"):
		attack_index = parts.size()
		parts.append("攻撃 %d" % action.attack)
	if action.has("next_lock"):
		parts.append("次の手札 最大%d枚封鎖" % action.next_lock)
	action.text = ", ".join(parts) if not parts.is_empty() else "待機"
	# Card comparisons replace just the attack, preserving the effect order.
	if attack_index >= 0:
		action.attack_index = attack_index
		action.parts = parts

func intent_label_for_ui(intent_id: String) -> String:
	match intent_id:
		"attack":
			return "攻撃"
		"defend":
			return "防御"
		"buff":
			return "強化"
		"debuff":
			return "妨害"
		"special":
			return "特殊"
		"heal":
			return "回復"
		"mixed":
			return "複合"
	return intent_id

func _battle_kind_label(kind: String) -> String:
	match kind:
		"common":
			return "通常戦"
		"elite":
			return "エリート"
		"boss":
			return "ボス"
		"final":
			return "Final"
	return kind
