extends HBoxContainer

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
var reason: Label
var metrics: HBoxContainer

func _init() -> void:
	hide()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 16)
	var name_box = _column(self)
	title = _label(name_box, GOLD, captions)
	target = _label(name_box, MUTED, captions)
	reason = _label(self, GOLD, captions)
	metrics = HBoxContainer.new()
	metrics.mouse_filter = Control.MOUSE_FILTER_IGNORE
	metrics.add_theme_constant_override("separation", 14)
	add_child(metrics)
	damage = _metric("与ダメ", CORAL)
	block = _metric("防御", Color("89d5fa"))
	energy = _metric("残りEN", GOLD)
	pressure = _metric("逆流値", Color.WHITE)
	metrics.add_child(VSeparator.new())
	without = _metric("そのまま終了", MUTED)
	with_card = _metric("使って終了", MINT)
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

func _metric(caption: String, color: Color) -> Label:
	var column = _column(metrics)
	_label(column, MUTED, captions).text = caption
	return _label(column, color, values)

func set_portrait(portrait: bool, scale_factor: float) -> void:
	for label in captions + values:
		var base = (22 if portrait else 16) if label in captions else (26 if portrait else 20)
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
	if reason.visible:
		return
	damage.text = str(result.damage)
	block.text = "%+d" % result.block
	energy.text = str(result.energy)
	pressure.text = _pressure(result.st, result.rolls)
	without.text = _end_text(baseline)
	without.add_theme_color_override("font_color", CORAL if baseline.lethal else MUTED)
	if result.ending.is_empty():
		with_card.text = "勝利" if result.victory else "HP0 危険"
	else:
		with_card.text = _end_text(result.ending)
	if result.immediate_uncertain:
		target.text += "・目安"
		if result.ending.is_empty():
			with_card.text = "目安 " + with_card.text
	var lethal = int(result.ending.get("hp_after", result.hp)) <= 0
	with_card.add_theme_color_override("font_color", CORAL if lethal else MINT)

func summary(card: Dictionary) -> String:
	var first = "%s ／ %s" % [card.name, target.text]
	if reason.visible:
		return first + "\n" + reason.text
	return "%s\n敵のHP減少合計 %s ／ 防御 %s ／ 残りEN %s ／ 逆流値 %s\nそのまま終了　%s\n使って終了　%s" % [
		first, damage.text, block.text, energy.text, pressure.text, without.text, with_card.text
	]

func _pressure(st: int, rolls: int) -> String:
	return str(st) + ("(%d回)" % rolls if rolls > 0 else "")

func _end_text(forecast: Dictionary) -> String:
	var prefix = "目安 " if forecast.uncertain else ""
	var hp = "HP%d" % forecast.hp_after if not forecast.lethal else "HP0危険"
	return "%s%s 逆流%s" % [prefix, hp, _pressure(forecast.st_after, forecast.rolls)]
