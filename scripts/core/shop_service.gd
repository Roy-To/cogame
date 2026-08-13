extends RefCounted

var _host_ref: WeakRef
var host:
	get:
		return _host_ref.get_ref() if _host_ref != null else null

func bind(run_director) -> void:
	_host_ref = weakref(run_director)

func resolve(option: String) -> void:
	if host.state.phase != "shop":
		return
	var shop = host._ensure_dict(host.data.run_config.get("shop", {}))
	if option.begins_with("buy_card_"):
		_buy_card(int(option.trim_prefix("buy_card_")))
		return
	if option.begins_with("buy_relic_"):
		_buy_relic(int(option.trim_prefix("buy_relic_")))
		return
	match option:
		"remove":
			if not can_remove():
				host.state.log_event("この周回ではもうカード削除できない。")
				return
			host.state.pending_shop_remove_cost = remove_cost()
			host._open_card_delete("shop", false)
		"upgrade":
			if bool(host.state.flags.get("shop_upgrade_used_this_visit", false)):
				host.state.log_event("この来店ではもう強化した。")
				return
			var upgrade_cost = int(shop.get("upgrade_cost_mp", 2))
			if not host._spend_mp(upgrade_cost, "カード強化"):
				return
			host._open_card_upgrade("shop", false, 1)
			if host.state.phase != "card_upgrade":
				host.state.mp += upgrade_cost
				host.state.log_event("強化できるカードが無かったので MP を戻した。")
			else:
				host.state.flags["shop_upgrade_used_this_visit"] = true
		"leave":
			host.state.shop_card_offers = []
			host.state.shop_relic_offers = []
			host.state.phase = "day"
			host.state.log_event("夢日記を閉じた。")
			host._after_day_resolution()

func card_cost(card: Dictionary) -> int:
	var shop = host._ensure_dict(host.data.run_config.get("shop", {}))
	match str(card.get("rarity", "common")):
		"rare":
			return int(shop.get("buy_rare_cost_mp", 5))
		"uncommon":
			return int(shop.get("buy_uncommon_cost_mp", 3))
		"memory":
			return int(shop.get("buy_memory_cost_mp", 7))
	return int(shop.get("buy_common_cost_mp", 2))

func relic_cost(relic: Dictionary) -> int:
	var shop = host._ensure_dict(host.data.run_config.get("shop", {}))
	match str(relic.get("rarity", "common")):
		"rare":
			return int(shop.get("buy_relic_rare_cost_mp", 8))
		"uncommon":
			return int(shop.get("buy_relic_uncommon_cost_mp", 6))
	return int(shop.get("buy_relic_common_cost_mp", 4))

func remove_limit() -> int:
	return 2 + host._relic_bonus_total("shop_remove_extra")

func remove_cost() -> int:
	if _has_free_remove():
		return 0
	var shop = host._ensure_dict(host.data.run_config.get("shop", {}))
	var base_cost = int(shop.get("remove_cost_mp", 2))
	var multiplier = 1.0
	for relic_id_variant in host.state.relics:
		var passive = host._ensure_dict(host.data.get_relic(str(relic_id_variant)).get("passive", {}))
		if passive.has("shop_remove_cost_mul"):
			multiplier *= float(passive.get("shop_remove_cost_mul", 1.0))
	return maxi(1, int(ceil(float(base_cost) * multiplier)))

func remove_remaining() -> int:
	return maxi(0, remove_limit() - host.state.shop_remove_used)

func can_remove() -> bool:
	return host.state.shop_remove_used < remove_limit()

func enter(force_roll: bool = false) -> void:
	host.state.phase = "shop"
	host.state.flags["shop_upgrade_used_this_visit"] = false
	ensure_card_offers(force_roll)
	ensure_relic_offers(force_roll)

func ensure_card_offers(force_roll: bool = false) -> void:
	if not force_roll and host.state.shop_card_offers.size() >= 6:
		return
	var offers = []
	var used_ids = {}
	while offers.size() < 6:
		var offer = _roll_card_offer(used_ids)
		if offer.is_empty():
			break
		offers.append(offer)
		used_ids[str(offer.get("id", ""))] = true
	while offers.size() < 6:
		offers.append({})
	host.state.shop_card_offers = offers

func ensure_relic_offers(force_roll: bool = false) -> void:
	if not force_roll and not host.state.shop_relic_offers.is_empty():
		return
	host.state.shop_relic_offers = host.data.random_relic_choices(host.rng, 3, ["common", "uncommon", "rare"], "shop", host.state.relics)

func _card_rarity_weights() -> Dictionary:
	if host.state.day <= 2:
		return {"common": 70, "uncommon": 30, "rare": 0}
	if host.state.day <= 5:
		return {"common": 50, "uncommon": 40, "rare": 10}
	return {"common": 30, "uncommon": 50, "rare": 20}

func _roll_card_offer(exclude_ids: Dictionary) -> Dictionary:
	var weights = _card_rarity_weights()
	var rarity_order = ["common", "uncommon", "rare"]
	var weighted_rarities = []
	var total_weight = 0
	for rarity_variant in rarity_order:
		var rarity = str(rarity_variant)
		var weight = int(weights.get(rarity, 0))
		if weight <= 0 or _pick_card_from_rarity(rarity, exclude_ids).is_empty():
			continue
		total_weight += weight
		weighted_rarities.append({"rarity": rarity, "weight": weight})
	if total_weight > 0:
		var roll = host.rng.randi_range(1, total_weight)
		var running = 0
		for entry_variant in weighted_rarities:
			var entry = host._ensure_dict(entry_variant)
			running += int(entry.get("weight", 0))
			if roll <= running:
				return _pick_card_from_rarity(str(entry.get("rarity", "common")), exclude_ids)
	for rarity_variant in rarity_order:
		var fallback_card = _pick_card_from_rarity(str(rarity_variant), exclude_ids)
		if not fallback_card.is_empty():
			return fallback_card
	return {}

func _pick_card_from_rarity(rarity: String, exclude_ids: Dictionary) -> Dictionary:
	var pool = []
	for card_variant in host._ensure_array(host.data.rarity_pools.get(rarity, [])):
		var card = host._ensure_dict(card_variant)
		var card_id = str(card.get("id", ""))
		if card_id == "" or exclude_ids.has(card_id):
			continue
		if host.state.day < int(card.get("unlock_day", 1)):
			continue
		if host.state.day < 3 and str(card.get("type", "")) == "power" and rarity == "rare":
			continue
		if host._owned_unique_power_ids().has(card_id) and bool(host._ensure_dict(card.get("power", {})).get("unique", false)):
			continue
		pool.append(card.duplicate(true))
	if pool.is_empty():
		return {}
	return host._ensure_dict(pool[host.rng.randi_range(0, pool.size() - 1)]).duplicate(true)

func _buy_card(index: int) -> void:
	if index < 0 or index >= host.state.shop_card_offers.size():
		host.state.log_event("そのカードは並んでいない。")
		return
	var card = host._ensure_dict(host.state.shop_card_offers[index])
	if card.is_empty():
		host.state.log_event("その枠は売り切れだ。")
		return
	var cost = card_cost(card)
	if not host._spend_mp(cost, "カード購入"):
		return
	host.state.deck.append(card.duplicate(true))
	host.state.shop_card_offers[index] = {}
	host.state.log_event("店でカード『%s』を買った。" % str(card.get("name", "Unknown")))

func _buy_relic(index: int) -> void:
	if index < 0 or index >= host.state.shop_relic_offers.size():
		host.state.log_event("そのレリックは並んでいない。")
		return
	var relic = host._ensure_dict(host.state.shop_relic_offers[index])
	if relic.is_empty():
		host.state.log_event("その枠は売り切れだ。")
		return
	var cost = relic_cost(relic)
	if not host._spend_mp(cost, "レリック購入"):
		return
	if host._grant_relic(str(relic.get("id", ""))):
		host.state.shop_relic_offers[index] = {}

func _has_free_remove() -> bool:
	return host._relic_bonus_total("shop_remove_free") > 0 and not bool(host.state.flags.get("shop_free_remove_used", false))
