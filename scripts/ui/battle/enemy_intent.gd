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

static func summary(host) -> String:
	var lines = []
	var enemies = host._battle_enemies()
	for index in range(enemies.size()):
		var enemy = enemies[index]
		if not enemy.get("alive", true) or int(enemy.get("hp", 0)) <= 0:
			continue
		var name = str(host._ensure_dict(enemy.get("data", {})).get("name", "敵"))
		lines.append("%s　%s" % [name, describe(host.turn_forecast, index, enemy).text])
	return " / ".join(lines) if not lines.is_empty() else "待機"
