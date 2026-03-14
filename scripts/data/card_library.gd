extends RefCounted
class_name CardLibrary

static func starter_deck() -> Array:
	return [
		_make_card("strike", "平凡な一撃", "attack", 1, "6ダメージ。", "common"),
		_make_card("strike", "平凡な一撃", "attack", 1, "6ダメージ。", "common"),
		_make_card("strike", "平凡な一撃", "attack", 1, "6ダメージ。", "common"),
		_make_card("guard", "深呼吸", "skill", 1, "5ブロック。", "common"),
		_make_card("guard", "深呼吸", "skill", 1, "5ブロック。", "common"),
		_make_card("guard", "深呼吸", "skill", 1, "5ブロック。", "common"),
		_make_card("needle", "夢針", "attack", 1, "弱い敵に追加ダメージ。", "uncommon"),
		_make_card("diary", "夢日記", "skill", 1, "カード報酬の質を少し上げる。", "uncommon"),
		_make_card("lantern", "夜更かしの灯", "skill", 0, "次の戦闘開始時にMP+5。", "common")
	]

static func random_choice_pack(rng: RandomNumberGenerator, count: int, rarity_bias: String = "commonPlus") -> Array:
	var choices: Array = []
	for _i in range(count):
		choices.append(_roll_card(rng, rarity_bias))
	return choices

static func removable_cards(deck: Array) -> Array:
	var result: Array = []
	for i in range(deck.size()):
		result.append({
			"index": i,
			"card": deck[i]
		})
	return result

static func deck_summary(deck: Array) -> String:
	var counts: Dictionary = {}
	for card in deck:
		var key: String = str(card.get("name", "Unknown"))
		counts[key] = counts.get(key, 0) + 1
	var lines: Array[String] = []
	for name_variant in counts.keys():
		var name: String = str(name_variant)
		lines.append("%s x%d" % [name, int(counts[name])])
	lines.sort()
	return "\n".join(lines)

static func _roll_card(rng: RandomNumberGenerator, rarity_bias: String) -> Dictionary:
	var pool: Array = _reward_pool()
	var weights: Array = []
	for card in pool:
		var weight: float = 1.0
		match card["rarity"]:
			"common":
				weight = 5.0 if rarity_bias == "commonPlus" else 4.0
			"uncommon":
				weight = 2.5 if rarity_bias == "commonPlus" else 3.0
			"rare":
				weight = 0.75 if rarity_bias == "commonPlus" else 1.0
		weights.append(weight)
	return _weighted_pick(rng, pool, weights).duplicate(true)

static func _reward_pool() -> Array:
	return [
		_make_card("slash", "月光斬り", "attack", 1, "8ダメージ。", "common"),
		_make_card("focus", "集中", "skill", 1, "次のイベントで有利。", "common"),
		_make_card("barrier", "まどろみの壁", "skill", 1, "8ブロック。", "common"),
		_make_card("echo", "残響", "skill", 1, "次に得るカード報酬を1枚増やす。", "uncommon"),
		_make_card("petal", "夢花びら", "attack", 1, "敵が弱体なら10ダメージ。", "uncommon"),
		_make_card("ritual", "夜の儀式", "skill", 2, "MP+10。", "uncommon"),
		_make_card("lunatic", "ルナティックノート", "attack", 2, "14ダメージ。", "rare"),
		_make_card("lucid", "明晰夢", "skill", 2, "次のボス戦の被ダメージ-3。", "rare")
	]

static func _weighted_pick(rng: RandomNumberGenerator, items: Array, weights: Array) -> Variant:
	var total: float = 0.0
	for weight in weights:
		total += float(weight)
	var roll: float = rng.randf_range(0.0, total)
	for i in range(items.size()):
		roll -= float(weights[i])
		if roll <= 0.0:
			return items[i]
	return items.back()

static func _make_card(id: String, name: String, type: String, cost: int, text: String, rarity: String) -> Dictionary:
	return {
		"id": id,
		"name": name,
		"type": type,
		"cost": cost,
		"text": text,
		"rarity": rarity
	}
