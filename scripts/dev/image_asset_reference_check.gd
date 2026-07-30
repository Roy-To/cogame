extends SceneTree

const DataStore = preload("res://scripts/core/data_store.gd")

var data = DataStore.new()
var missing = []
var checked = {}

func _init() -> void:
	_check_all()
	if missing.size() > 0:
		for line in missing:
			push_error(line)
		print("Image asset reference checks: failed (%d missing)" % missing.size())
		quit(1)
		return
	print("Image asset reference checks: ok (%d paths)" % checked.size())
	quit()

func _check_all() -> void:
	_check_static_assets()
	for card_variant in data.cards:
		var card = _ensure_dict(card_variant)
		var default_path = "res://assets/images/cards/%s.png" % str(card.get("id", ""))
		_expect("card:%s" % str(card.get("id", "")), str(card.get("image_path", default_path)))
	for relic_variant in data.relics:
		var relic = _ensure_dict(relic_variant)
		_expect("relic:%s" % str(relic.get("id", "")), "res://assets/images/relics/%s.png" % str(relic.get("id", "")))
	for enemy_variant in data.enemies:
		var enemy = _ensure_dict(enemy_variant)
		_expect("enemy:%s" % str(enemy.get("id", "")), str(enemy.get("image_path", "")))
	for boss_variant in data.bosses:
		var boss = _ensure_dict(boss_variant)
		_expect("boss:%s" % str(boss.get("id", "")), str(boss.get("image_path", "")))
	for event_variant in data.day_events:
		var event = _ensure_dict(event_variant)
		_expect_optional("day_event:%s" % str(event.get("id", "")), "res://assets/images/events/day/%s.png" % str(event.get("id", "")))
	for event_variant in data.night_events:
		var event = _ensure_dict(event_variant)
		_expect_optional("night_event:%s" % str(event.get("id", "")), "res://assets/images/events/night/%s.png" % str(event.get("id", "")))
	for ending_id in data.ending_texts.keys():
		_expect("ending:%s" % str(ending_id), "res://assets/images/endings/%s.png" % str(ending_id))

func _check_static_assets() -> void:
	for path in [
		"res://assets/images/key/key_title.png",
		"res://assets/images/key/key_opening.png",
		"res://assets/images/ui/ui_card_back.png",
		"res://assets/images/ui/ui_map_texture.png",
		"res://assets/images/ui/ui_noise_overlay.png",
		"res://assets/images/ui/ui_reward_backdrop.png",
		"res://assets/images/ui/ui_shop_backdrop.png",
		"res://assets/images/card_frames/frame_attack.png",
		"res://assets/images/card_frames/frame_skill.png",
		"res://assets/images/card_frames/frame_power.png",
		"res://assets/images/card_frames/frame_memory.png",
		"res://assets/images/card_frames/frame_curse.png",
		"res://assets/images/card_frames/card_back.png",
		"res://assets/images/backgrounds/day_room.png",
		"res://assets/images/backgrounds/day_window.png",
		"res://assets/images/backgrounds/day_dayroom.png",
		"res://assets/images/backgrounds/day_corridor.png",
		"res://assets/images/backgrounds/day_record_desk.png",
		"res://assets/images/backgrounds/night_corridor.png",
		"res://assets/images/backgrounds/night_stairwell.png",
		"res://assets/images/backgrounds/night_final_gate.png",
		"res://assets/images/backgrounds/night_key_room.png",
		"res://assets/images/backgrounds/battle_common.png",
		"res://assets/images/backgrounds/battle_elite.png",
		"res://assets/images/backgrounds/battle_boss.png",
		"res://assets/images/backgrounds/battle_final_normal.png",
		"res://assets/images/backgrounds/battle_final_true.png",
		"res://assets/images/backgrounds/battle_final_fiction.png"
	]:
		_expect("static", path)
	for icon_path in [
		"res://assets/icons/day/loop1/day_walk.png",
		"res://assets/icons/day/loop1/day_rest.png",
		"res://assets/icons/day/loop1/day_chores.png",
		"res://assets/icons/day/loop1/day_notes.png",
		"res://assets/icons/day/loop1/day_book.png",
		"res://assets/icons/day/loop2/day_walk.png",
		"res://assets/icons/day/loop2/day_rest.png",
		"res://assets/icons/day/loop2/day_chores.png",
		"res://assets/icons/day/loop2/day_notes.png",
		"res://assets/icons/day/loop2/day_book.png",
		"res://assets/icons/map/map_combat.png",
		"res://assets/icons/map/map_event.png",
		"res://assets/icons/map/map_elite.png",
		"res://assets/icons/map/map_rest.png",
		"res://assets/icons/map/map_treasure.png",
		"res://assets/icons/map/map_boss.png",
		"res://assets/icons/map/map_final.png",
		"res://assets/icons/status/status_offense.png",
		"res://assets/icons/status/status_defense.png",
		"res://assets/icons/shop/shop_remove.png",
		"res://assets/icons/shop/shop_upgrade.png",
		"res://assets/icons/shop/action_close.png",
		"res://assets/icons/shop/action_skip.png"
	]:
		_expect("icon", icon_path)

func _expect(label: String, path: String) -> void:
	if path == "" or path.ends_with("/.png"):
		return
	checked[path] = true
	if not FileAccess.file_exists(path):
		missing.append("%s missing %s" % [label, path])

func _expect_optional(_label: String, path: String) -> void:
	if path == "" or path.ends_with("/.png"):
		return
	if FileAccess.file_exists(path):
		checked[path] = true

func _ensure_dict(value) -> Dictionary:
	if typeof(value) == TYPE_DICTIONARY:
		return value
	return {}
