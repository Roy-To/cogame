extends SceneTree

const CardCopyPresenter = preload("res://scripts/ui/presenters/card_copy_presenter.gd")

class MockData:
	extends RefCounted
	var backflow_events = {"pressure_to_st_multiplier": 6}
	var cards = {"gift": {"id": "gift", "name": "贈り物"}}
	func get_card(card_id: String) -> Dictionary:
		return cards.get(card_id, {})
	func book_title(book_id: String) -> String:
		return {"book_sleep": "睡眠と夢"}.get(book_id, book_id)

class MockDirector:
	extends RefCounted
	var data = MockData.new()
	func shop_card_cost(card: Dictionary) -> int:
		return int(card.get("shop_cost", 3))

class MockState:
	extends RefCounted
	var mp = 2

class MockHost:
	extends RefCounted
	var director = MockDirector.new()
	var state = MockState.new()
	func _shop_card_unavailable_reason(card: Dictionary) -> String:
		if card.is_empty():
			return "売り切れ"
		var cost = director.shop_card_cost(card)
		return "MP不足 %d/%d" % [state.mp, cost] if state.mp < cost else ""

var failures = []

func _init() -> void:
	var presenter = CardCopyPresenter.new()
	var host = MockHost.new()
	_expect(presenter.cost_label({"cost": -1}) == "X", "negative card cost is X")
	_expect(presenter.cost_label({"cost": 2}) == "2E", "fixed card cost includes Energy suffix")
	_expect(presenter.target_badge({"target": "all_enemies"}) == "対象:全体", "standard target is localized")
	_expect(presenter.target_badge({"target_label": "任意の影"}) == "対象:任意の影", "authored target label wins")
	_expect(presenter.type_label("memory") == "記憶", "card type is localized")
	var merged = presenter.effects_summary([{"op": "pressure_add", "amount": 2}, {"op": "st_sub", "amount": 3}, {"op": "block_add", "amount": 7}], false, host)
	_expect(merged == "逆流値 +9 / 防御 +7", "Backflow effects merge through the data multiplier")
	_expect(presenter.effect_summary({"op": "card_add", "card_id": "gift"}, host) == "カード +贈り物", "card-add resolves catalog name")
	_expect(presenter.effect_summary({"op": "status_add", "status": "weak", "amount": 2}, host) == "弱体 +2", "status effect is localized")
	_expect(presenter.effect_summary({"op": "buff_add", "buff_id": "next_night_block_start", "meta": {"amount": 4}}, host) == "次戦開始時 Block＋4", "buff is summarized")
	_expect(presenter.effect_summary({"op": "flag_add", "flag_id": "book_sleep"}, host) == "読む: 睡眠と夢", "book resolves title")
	var card = {"name": "境界札", "rarity": "rare", "cost": 2, "type": "skill", "target": "actor", "role": "guard", "can_target_back_row": false, "text": "境界を守る。", "effects": [{"op": "block_add", "amount": 7}], "on_draw_effects": [{"op": "draw", "amount": 1}], "shop_cost": 5}
	var tooltip = presenter.card_tooltip(card, host)
	_expect(tooltip.contains("Rarity: rare / Cost: 2E / Type: skill"), "tooltip includes identity")
	_expect(tooltip.contains("対象:自分 / Role: guard / BackRow: false"), "tooltip includes target")
	_expect(tooltip.contains("使用時: 防御 +7") and tooltip.contains("ドロー時: ドロー +1"), "tooltip includes timing")
	_expect(presenter.battle_label(card, "> ", " !").begins_with("> 境界札\n対象:自分"), "battle label preserves prefix")
	_expect(presenter.reward_label(card).contains("[rare / 2E / 対象:自分]"), "reward label includes metadata")
	_expect(presenter.shop_label(card, host).contains("[rare / 2E / MP 5]") and presenter.shop_label(card, host).ends_with("MP不足 2/5"), "shop label includes price and reason")
	_expect(presenter.shop_tooltip({}, host) == "この枠は売り切れ。", "sold-out tooltip is stable")
	_expect(presenter.shop_tooltip(card, host).begins_with("MP不足 2/5\n\n境界札"), "shop tooltip leads with reason")
	_check_memory_copy(presenter, host)
	if failures.is_empty():
		print("Card copy presenter checks: ok")
		quit(0)
		return
	for failure in failures:
		push_error(str(failure))
	quit(1)

func _check_memory_copy(presenter, host) -> void:
	var data = preload("res://scripts/core/data_store.gd").new()
	var director = preload("res://scripts/core/run_director.gd").new(data, false)
	director.state = preload("res://scripts/core/run_state.gd").new()
	director.state.phase = "battle"
	host.director = director
	var checked = 0
	for original in data.cards:
		if not original.has("after_combat_effects"):
			continue
		checked += 1
		var restored = JSON.parse_string(JSON.stringify(data.upgrade_card(original)))
		for card in [original, restored]:
			var before = card.duplicate(true)
			director.state.st = 0
			director.state.mp = 10
			director.state.battle = {"hand": [card]}
			director.battle_specials.apply_after_combat_effects(card)
			var outcome = "逆流値+%d" % director.state.st
			var face = presenter.card_face(card, host)
			var texts = [
				face.effect + "\n" + face.aftermath, presenter.card_tooltip(card, host), presenter.battle_label(card, "", "", host),
				presenter.reward_label(card, host), presenter.shop_label(card, host), director.battle_summary_text()
			]
			for text in texts:
				_expect(text.count("戦闘後") == 1 and text.contains(outcome) and not text.contains("逆流+1"), "Wrong combat aftermath on %s" % card.name)
				_expect(text.count("MP-1") == int(director.state.mp == 9), "Wrong memory MP on %s" % card.name)
			_expect(card == before, "Rendering altered %s" % card.name)
	_expect(checked == 12, "Missing memory card fixtures")
	data.backflow_events["pressure_to_st_multiplier"] = 4
	var pressing = data.upgrade_card(data.get_card("mem_pressing_hand"))
	var tooltip = presenter.card_tooltip(pressing, host)
	_expect(tooltip.contains("逆流値+22") and tooltip.contains("32ダメージ") and tooltip.count("弱体") == 1 and tooltip.contains("弱体2"), "Upgraded effect, stacks or current multiplier missing")
	pressing.after_combat_effects = [{"op": "pressure_add", "amount": 2}, {"op": "st_sub", "amount": 1}, {"op": "mp_add", "amount": -2}]
	_expect(presenter.card_face(pressing, host).aftermath == "戦闘後 逆流値+7 MP-2", "Must read the saved effects, not a catalog lookup")
	for id in ["mem_presence_behind", "mem_mirror_shard"]:
		var original = data.get_card(id)
		var upgraded = data.upgrade_card(original)
		_expect(presenter.card_face(upgraded, host).effect.begins_with("単体に") and not presenter.target_badge(upgraded).contains("列妨害"), "Use the upgraded damage target on %s" % id)
	var regular = data.get_card("def_defend")
	_expect(presenter.card_face(regular, host) == {"effect": regular.text, "aftermath": ""}, "Ordinary card face changed")

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
