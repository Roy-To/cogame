extends PanelContainer

const CardForecastRow = preload("res://scripts/ui/battle/card_forecast_row.gd")
const SAFE = Color("a4ebd4")
const WARNING = Color("ffcf76")
const DANGER = Color("ff8c84")

var card_row = CardForecastRow.new()
var turn_row = BoxContainer.new()
var turn_tooltip := ""
var captions: Array[Label] = []
var heading: Label
var attack: Label
var blocked: Label
var hp: Label
var enemy_block: Label
var backflow: Label
var aftermath: Label

func _init() -> void:
	visible = false
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_PASS
	mouse_default_cursor_shape = Control.CURSOR_HELP
	var panel = StyleBoxFlat.new()
	panel.bg_color = Color("101f2e")
	panel.border_color = Color("355966")
	panel.set_border_width_all(1)
	panel.content_margin_left = 10
	panel.content_margin_right = 10
	panel.content_margin_top = 2
	panel.content_margin_bottom = 2
	add_theme_stylebox_override("panel", panel)
	add_child(card_row)
	turn_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	turn_row.add_theme_constant_override("separation", 16)
	add_child(turn_row)
	var incoming = _group()
	var effects = _group()
	heading = _label(incoming, 16, Color.WHITE)
	attack = _metric(incoming, "敵の攻撃", DANGER)
	blocked = _metric(incoming, "防ぐ量", Color("89d5fa"))
	hp = _metric(incoming, "残りHP", Color.WHITE)
	enemy_block = _metric(effects, "敵の防御", Color("cfc2ff"))
	backflow = _metric(effects, "逆流値", Color.WHITE)
	aftermath = _metric(effects, "戦闘後", WARNING)

func _group() -> HBoxContainer:
	var group = HBoxContainer.new()
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	group.alignment = BoxContainer.ALIGNMENT_CENTER
	group.add_theme_constant_override("separation", 16)
	turn_row.add_child(group)
	return group

func _label(parent: Container, font_size: int, color: Color) -> Label:
	var label = Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func _metric(parent: HBoxContainer, caption: String, color: Color) -> Label:
	var column = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 0)
	parent.add_child(column)
	var title = _label(column, 16, Color("bbd1df"))
	title.text = caption
	captions.append(title)
	return _label(column, 21, color)

func set_portrait(portrait: bool, text_scale: float) -> void:
	# Portrait uses a tall virtual canvas scaled to the device width.
	var size_px = 26 if portrait else 16
	if heading.get_meta(&"accessibility_base_font_size", 0) == size_px:
		return
	turn_row.vertical = portrait
	turn_row.add_theme_constant_override("separation", 4 if portrait else 16)
	card_row.set_portrait(portrait, text_scale)
	for title in captions + [heading]:
		_set_base_size(title, size_px, text_scale)
	for value in [attack, blocked, hp, enemy_block, backflow, aftermath]:
		_set_base_size(value, 34 if portrait else 21, text_scale)

func _set_base_size(label: Label, size_px: int, text_scale: float) -> void:
	# The next accessibility pass scales this base instead of the original orientation.
	label.set_meta(&"accessibility_base_font_size", size_px)
	label.add_theme_font_size_override("font_size", roundi(size_px * text_scale))

func clear_card() -> void:
	card_row.hide()
	turn_row.show()
	tooltip_text = turn_tooltip

func show_card(card: Dictionary, target: String, result: Dictionary, forecast: Dictionary) -> void:
	turn_row.hide()
	card_row.show_result(card, target, result, forecast)
	tooltip_text = card_row.summary(card)

func refresh(forecast: Dictionary) -> void:
	clear_card()
	visible = not forecast.is_empty()
	if not visible:
		turn_tooltip = ""
		tooltip_text = ""
		return
	heading.text = "終了時\n目安" if forecast.uncertain else "終了時\n予測"
	heading.modulate = WARNING if forecast.uncertain else SAFE
	attack.text = str(forecast.attack)
	blocked.text = str(forecast.blocked)
	enemy_block.text = "+%d" % forecast.enemy_block
	hp.text = "%d→%d" % [forecast.hp_before, forecast.hp_after]
	hp.modulate = DANGER if forecast.hp_after < forecast.hp_before else SAFE
	if forecast.get("unknown_draw", false):
		hp.text = "引く札で変動"
		hp.modulate = WARNING
	elif forecast.lethal:
		hp.text += " 危険"
	backflow.text = "%d→%d" % [forecast.st_before, forecast.st_after]
	backflow.modulate = WARNING if forecast.rolls > 0 else Color.WHITE
	if forecast.rolls > 0:
		backflow.text += " %d回" % forecast.rolls
	tooltip_text = "今ターンを終了した場合の予測\n敵の攻撃合計 %s ／ ブロックで防ぐ量 %s ／ 敵の防御 %s\nHP %s\n未使用ENによる逆流値 +%d（EN持ち越し %d）\n逆流値 %s" % [
		attack.text, blocked.text, enemy_block.text, hp.text, forecast.st_gain, forecast.carried, backflow.text
	]
	if forecast.lethal and not forecast.get("unknown_draw", false):
		tooltip_text += "\nHPが尽きる時点までの予測です。"
	tooltip_text += CardForecastRow.show_aftermath(aftermath, forecast.get("after_combat", {}))
	if forecast.get("unknown_draw", false):
		tooltip_text += "\n途中で引く札の効果で結果が変わります。"
	elif forecast.uncertain:
		tooltip_text += "\n逆流などのランダムな効果で結果が変わるため、数値は目安です。"
	turn_tooltip = tooltip_text
