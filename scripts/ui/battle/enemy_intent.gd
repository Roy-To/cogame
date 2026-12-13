extends RefCounted

# Indices are stable for a battle. Slots and the selected enemy can change.
static func describe(forecast: Dictionary, index: int, enemy: Dictionary) -> Dictionary:
	var action = forecast.get("enemy_actions", {}).get(index, {})
	var base = str(action.get("base", enemy.get("next_intent", "待機")))
	var kind = str(action.get("type", enemy.get("next_intent_type", "special")))
	if not forecast.has("enemy_actions"):
		return {"text": "基本値　" + base, "tooltip": "基本値　" + base, "type": kind}
	var text = str(action.get("text", "行動前に終了"))
	if forecast.get("uncertain", false):
		text = "目安　" + text
	var details = ["このまま終了　" + text]
	if action.get("attacked", false):
		details.append("防御で吸収 %d" % action.blocked)
	details.append("基本値　" + base)
	return {"text": text, "tooltip": "\n".join(details), "type": kind if not action.is_empty() else ""}

static func compare(forecast: Dictionary, result: Dictionary, enemies: Array) -> Dictionary:
	# Never identify which enemy a hidden roll happened to hit in the simulation.
	if not result.has("enemies") or result.get("immediate_uncertain", false):
		return {}
	var ending = result.get("ending", {})
	var changes = {}
	for i in range(mini(enemies.size(), result.enemies.size())):
		if enemies[i].get("hp", 0) <= 0:
			continue
		var before = forecast.get("enemy_actions", {}).get(i, {})
		var after = ending.get("enemy_actions", {}).get(i, {})
		var killed = result.enemies[i].hp <= 0
		if not killed and before == after:
			continue
		var previous = describe(forecast, i, enemies[i])
		var next = describe(ending, i, enemies[i]) if not ending.is_empty() else {}
		var old_damage = int(before.get("attack", 0)) - int(before.get("blocked", 0))
		var damage = int(after.get("attack", 0)) - int(after.get("blocked", 0))
		var text = _change_text(before, after, killed, old_damage, damage)
		if text.is_empty():
			continue
		var detail = "撃破で行動なし" if killed else next.get("text", "戦闘終了")
		if after.get("attacked", false):
			detail += "　防御で吸収 %d" % after.blocked
		if forecast.get("uncertain", false) or ending.get("uncertain", false):
			text = "目安　" + text
		changes[i] = {
			"text": text, "type": next.get("type", ""),
			"tooltip": "使用後　%s\n%s" % [detail, previous.tooltip],
			"safer": killed or (not after.is_empty() and damage < old_damage)
		}
	return changes

static func _change_text(before: Dictionary, after: Dictionary, killed: bool, old_damage: int, damage: int) -> String:
	if killed:
		return "撃破　被ダメ %d→0" % old_damage if old_damage > 0 else "撃破で行動なし"
	if after.is_empty():
		return "行動前に終了"
	if before.is_empty():
		return "使用後　" + after.text
	if before.attacked and after.has("attack_index"):
		var parts = after.parts.duplicate()
		if damage != old_damage:
			parts[after.attack_index] = "被ダメ %d→%d" % [old_damage, damage]
			return ", ".join(parts)
		elif before.attack != after.attack:
			parts[after.attack_index] = "攻撃 %d→%d" % [before.attack, after.attack]
			return ", ".join(parts)
	return "使用後　" + after.text if before.text != after.text else ""

static func summary(host) -> String:
	var lines = []
	var enemies = host._battle_enemies()
	for index in range(enemies.size()):
		var enemy = enemies[index]
		if not enemy.get("alive", true) or int(enemy.get("hp", 0)) <= 0:
			continue
		var name = str(host._ensure_dict(enemy.get("data", {})).get("name", "敵"))
		lines.append("%s　%s" % [name, host.card_forecast.intent_for(index, enemy).text])
	return " / ".join(lines) if not lines.is_empty() else "待機"
