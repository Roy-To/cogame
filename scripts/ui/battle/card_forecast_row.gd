extends BoxContainer

const GOLD = Color("ffcf76")
const MINT = Color("a4ebd4")
const CORAL = Color("ff8c84")
const MUTED = Color("bbd1df")

var captions: Array[Label] = []
var values: Array[Label] = []
var title: Label
var target: Label
var damage: Label
var block: Label
var energy: Label
var pressure: Label
var without: Label
var with_card: Label
var without_caption: Label
var with_card_caption: Label
var aftermath: Label
var detail_hint := ""
var reason: Label
var metrics: HBoxContainer
var actions := HBoxContainer.new()
var outcomes := HBoxContainer.new()
var divider := VSeparator.new()

func _init() -> void:
	hide()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for row in [actions, outcomes]:
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 14)
	add_child(actions)
	add_child(divider)
	add_child(outcomes)
	var name_box = _column(actions)
	title = _label(name_box, GOLD, captions)
	target = _label(name_box, MUTED, captions)
	reason = _label(actions, GOLD, captions)
	metrics = HBoxContainer.new()
	metrics.mouse_filter = Control.MOUSE_FILTER_IGNORE
	metrics.add_theme_constant_override("separation", 14)
	actions.add_child(metrics)
	damage = _metric(metrics, "与ダメ", CORAL)
	block = _metric(metrics, "防御", Color("89d5fa"))
	energy = _metric(metrics, "残りEN", GOLD)
	pressure = _metric(metrics, "逆流値", Color.WHITE)
	without = _metric(outcomes, "そのまま終了", MUTED)
	without_caption = captions.back()
	with_card = _metric(outcomes, "使って終了", MINT)
	with_card_caption = captions.back()
	aftermath = _metric(outcomes, "戦闘後", GOLD)
	set_portrait(false, 1.0)

func _column(parent: Container) -> VBoxContainer:
	var column = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 0)
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(column)
	return column

func _label(parent: Container, color: Color, group: Array[Label]) -> Label:
	var label = Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	group.append(label)
	return label

func _metric(row: HBoxContainer, caption: String, color: Color) -> Label:
	var column = _column(row)
	_label(column, MUTED, captions).text = caption
	return _label(column, color, values)

func set_portrait(portrait: bool, scale_factor: float) -> void:
	vertical = portrait
	divider.visible = not portrait and outcomes.visible
	add_theme_constant_override("separation", 4 if portrait else 12)
	for label in captions + values:
		var base = (26 if portrait else 16) if label in captions else (34 if portrait else 20)
		label.set_meta(&"accessibility_base_font_size", base)
		label.add_theme_font_size_override("font_size", roundi(base * scale_factor))

func show_result(card: Dictionary, target_text: String, result: Dictionary, baseline: Dictionary) -> void:
	show()
	var card_name = str(card.get("name", ""))
	title.text = card_name if card_name.length() <= 9 else card_name.left(8) + "…"
	target.text = target_text
	reason.text = str(result.get("reason", ""))
	reason.visible = reason.text != ""
	metrics.visible = not reason.visible
	outcomes.visible = metrics.visible
	divider.visible = not vertical and metrics.visible
	if reason.visible:
		return
	damage.text = str(result.damage)
	block.text = "%+d" % result.block
	energy.text = str(result.energy)
	pressure.text = _pressure(result.st, result.rolls)
	detail_hint = show_aftermath(aftermath, result.get("after_combat", {}), result.victory and not result.immediate_uncertain)
	without.text = _end_text(baseline, without_caption)
	without.add_theme_color_override("font_color", GOLD if baseline.get("unknown_draw", false) else (CORAL if baseline.lethal else MUTED))
	if result.ending.is_empty():
		with_card_caption.text = "使って終了"
		with_card_caption.add_theme_color_override("font_color", MUTED)
		with_card.text = "勝利" if result.victory else "HP0 危険"
	else:
		with_card.text = _end_text(result.ending, with_card_caption)
	if result.immediate_uncertain:
		target.text += "・目安"
		if result.ending.is_empty():
			with_card.text = "目安 " + with_card.text
	var lethal = int(result.ending.get("hp_after", result.hp)) <= 0
	var draw = result.get("unknown_draw", false) or result.ending.get("unknown_draw", false)
	with_card.add_theme_color_override("font_color", GOLD if draw else (CORAL if lethal else MINT))
	if draw:
		detail_hint += "\n引く札によって結果が変わります。数値は引いた札の効果を除いた目安です。"

func summary(card: Dictionary) -> String:
	var first = "%s ／ %s" % [card.name, target.text]
	if reason.visible:
		return first + "\n" + reason.text
	return "%s\n敵のHP減少合計 %s ／ 防御 %s ／ 残りEN %s ／ 逆流値 %s\n%s　%s\n%s　%s" % [
		first, damage.text, block.text, energy.text, pressure.text, without_caption.text, without.text, with_card_caption.text, with_card.text
	] + detail_hint

static func show_aftermath(value: Label, cost: Dictionary, victory: bool = false) -> String:
	var column = value.get_parent()
	column.visible = not cost.is_empty()
	if cost.is_empty():
		return ""
	var mp = " MP%+d" % cost.mp_delta if cost.mp_delta != 0 else ""
	column.get_child(0).text = "戦闘後" + mp
	value.text = "逆流%+d" % cost.st_gain
	var hint = "\n戦闘後の合計　逆流値%+d%s" % [cost.st_gain, mp]
	if victory:
		value.text = "逆流%d" % cost.st_after
		hint += "（報酬前の逆流値%d）" % cost.st_after
		if cost.reserved > 0:
			value.text += " 予約%d回" % cost.reserved
			hint += "\n次の戦闘があれば、開始時に逆流を%d回抽選します。" % cost.reserved
		elif cost.rolls > 0:
			hint += "\n最終戦のため累計に%d回加算し、追加抽選はありません。" % cost.rolls
	return hint

static func _pressure(st: int, rolls: int) -> String:
	return str(st) + ("(%d回)" % rolls if rolls > 0 else "")

func _end_text(forecast: Dictionary, caption: Label) -> String:
	caption.text = "使って終了" if caption == with_card_caption else "そのまま終了"
	caption.add_theme_color_override("font_color", MUTED)
	if forecast.get("unknown_draw", false):
		return "引く札で変動"
	# Keep the warning above the values so two simultaneous danger estimates
	# and a queued memory cost still fit the desktop header at 130% text.
	if forecast.lethal:
		caption.text = "使用後・危険" if caption == with_card_caption else "そのまま・危険"
		caption.add_theme_color_override("font_color", CORAL)
	if forecast.uncertain:
		caption.text += "・目安"
	return "HP%d 逆流%s" % [forecast.hp_after, _pressure(forecast.st_after, forecast.rolls)]
