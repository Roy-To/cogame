extends RefCounted

# Read a book through its real completion rules, stopping before the next
# phase can generate a night route, grant loop credit or start an encounter.
class Simulation extends "res://scripts/core/run_director.gd":
	func _after_day_resolution(_result_message: String = "") -> void:
		pass

const State = preload("res://scripts/core/run_state.gd")
const IMMEDIATE = [
	"hp_damage", "hp_heal", "mp_add", "pressure_add", "st_add", "st_sub",
	"queue_backflow_roll", "card_add", "distortion_add", "distortion_sub",
]

static func predict(host, choice: Dictionary) -> Dictionary:
	var result = {"summary": "", "card": {}}
	if choice.get("goto") == "__open_shop__":
		result.summary = "ショップへ"
		return result
	var effects = host._ensure_array(choice.get("effects", []))
	if effects.is_empty() or host.state == null or host.director == null:
		return result
	var before = host.state
	var sim = Simulation.new(host.director.data, false)
	sim.state = State.new()
	sim.state.from_dict(before.to_dict())
	var after = sim.state
	var parts = []
	var book = sim._book_id_from_choice(choice) if sim._event_is_book_selection(before.current_event) else ""
	if book != "":
		if before.completed_books.has(book):
			result.summary = "読了済み"
			return result
		sim.choose_book(book)
		var progress = "%d→%d/%d" % [before.book_progress.get(book, 0), after.book_progress[book], sim.book_reads_required(book)]
		parts.append(("読了 " if after.completed_books.has(book) else "読書 ") + progress)
		parts.append("MP %d→%d（%+d）" % [before.mp, after.mp, after.mp - before.mp])
		if after.relics.size() > before.relics.size():
			parts.append("レリック +%s" % sim.data.relic_name(after.relics.back()))
	else:
		parts = _effects(host, sim, effects)
	if after.distortion != before.distortion:
		parts.append(host._distortion_effect_label(after.distortion - before.distortion))
	if after.deck.size() > before.deck.size():
		result.card = after.deck[before.deck.size()]
		parts.append("カード +%s" % result.card.name)
	result.summary = "　".join(parts)
	return result

static func _effects(host, sim, effects: Array) -> Array:
	var before = host.state
	var after = sim.state
	var ops = {}
	var details = []
	for item in effects:
		var effect = host._ensure_dict(item)
		var op = effect.get("op", "")
		ops[op] = true
		if op in IMMEDIATE:
			sim._apply_effects([effect])
		elif op == "event_ambush":
			if sim._relic_bonus_total("question_ambush_avoid") > 0:
				details.append("不意打ちを回避")
			else:
				var chance = clampf(float(effect.get("chance", 1.0)), 0.0, 1.0)
				details.append("不意打ち %d%%" % roundi(chance * 100))
		elif op == "card_upgrade":
			sim._refresh_card_upgrade_choices()
			var count = mini(int(effect.get("count", 1)), after.pending_upgrade_choices.size())
			details.append("カード強化 %d枚" % count if count > 0 else "強化対象なし")
		else:
			var text = host._effect_summary(effect)
			if text != "":
				details.append(text)
	var changes = []
	if ops.has("hp_heal") or ops.has("hp_damage"):
		changes.append("HP %d→%d%s" % [before.hp, after.hp, "（敗北）" if after.hp <= 0 else ""])
	if ops.has("mp_add"):
		changes.append("MP %d→%d" % [before.mp, after.mp])
	if ops.has("pressure_add") or ops.has("st_add") or ops.has("st_sub") or ops.has("queue_backflow_roll"):
		changes.append("逆流値 %d→%d" % [before.st, after.st])
		var added = after.pending_backflow_count - before.pending_backflow_count
		if added > 0:
			changes.append("逆流予約 +%d回" % added)
		var risk = host._backflow_risk_state().label
		if risk != "":
			var next = host._backflow_risk_state(after.backflow_total_count).label
			changes.append("危険度 " + (risk if risk == next else "%s→%s" % [risk, next]))
	return changes + details
