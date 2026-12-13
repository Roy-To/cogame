extends PanelContainer

# Match potential power interactions by their actual effect fields, including
# the upgraded card's current cost. These are counts, not a strength rating.
const POWER_TARGETS = {
	"first_attack_damage_add": "ダメージを与えるアタック",
	"first_skill_block_add": "ブロックを得るスキル",
	"backline_damage_add": "後列に届くアタック",
	"repeat_first_one_cost": "1 ENのアタック・スキル",
	"skill_cadence": "スキル",
	"vulnerable_duration_add": "脆弱を与えるカード"
}

var copies: Label
var upgraded: Label
var kind: Label
var cost: Label
var hint: Label
var deck_size: Label
var kind_name: Label
var cost_name: Label
var label_sizes := {}

func _init(host) -> void:
	hide()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._apply_panel_style(self, Color("101f2e"), Color("426773"), 12)
	var body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	add_child(body)
	var heading = HBoxContainer.new()
	body.add_child(heading)
	_label(heading, "デッキとの比較", 23, host.GOLD)
	deck_size = _label(heading, "", 18, host.TEXT_MUTE)
	body.add_child(HSeparator.new())
	var grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("v_separation", 7)
	body.add_child(grid)
	_label(grid, "同名カード", 20, Color.WHITE)
	copies = _label(grid, "", 22, Color("a4ebd4"))
	upgraded = _label(grid, "", 17, host.TEXT_MUTE)
	_label(grid, "", 17, host.TEXT_MUTE)
	kind_name = _label(grid, "", 20, Color.WHITE)
	kind = _label(grid, "", 22, Color("a4ebd4"))
	cost_name = _label(grid, "", 20, Color.WHITE)
	cost = _label(grid, "", 22, Color("a4ebd4"))
	for number in [copies, kind, cost]:
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	body.add_child(HSeparator.new())
	_label(body, "組み合わせ", 18, host.GOLD)
	hint = _label(body, "", 20, Color.WHITE)
	hint.size.x = 404 # Wrap at the panel content width before the first layout pass.
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _label(parent: Container, caption: String, points: int, color: Color) -> Label:
	var label = Label.new()
	label.text = caption
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", points)
	label_sizes[label] = points
	label.add_theme_color_override("font_color", color)
	if caption.is_empty() and parent is HBoxContainer:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(label)
	return label

func compare(card: Dictionary, deck: Array, type_name: String, energy: int) -> void:
	var base_id = card.get("base_id", card.get("id", ""))
	var owned = 0
	var enhanced = 0
	var same_kind = 0
	var same_cost = 0
	for other in deck:
		if other.get("base_id", other.get("id", "")) == base_id:
			owned += 1
			enhanced += int(other.get("upgraded", false))
		same_kind += int(other.get("type") == card.get("type"))
		same_cost += int(other.get("cost") == card.get("cost"))
	deck_size.text = "現在 %d枚" % deck.size()
	copies.text = _change(owned)
	upgraded.text = "うち強化済み %d枚" % enhanced
	kind_name.text = type_name
	kind.text = _change(same_kind)
	cost_name.text = "コスト %d EN" % int(card.get("cost", 0))
	cost.text = _change(same_cost)
	hint.text = _combination(card, deck, owned, energy)
	show()

func _change(count: int) -> String:
	return "%d → %d 枚" % [count, count + 1]

func _combination(card: Dictionary, deck: Array, owned: int, energy: int) -> String:
	var power = card.get("power", {})
	if owned > 0 and power.get("unique", false):
		return "同じパワーを戦闘中に重ねて発動することはできません。"
	for key in POWER_TARGETS:
		if power.get(key, 0) > 0:
			var matches = 0
			for other in deck:
				matches += int(_matches(key, other))
			return "今のデッキには%sが%d枚あります。" % [POWER_TARGETS[key], matches]
	for other in deck:
		var existing = other.get("power", {})
		for key in POWER_TARGETS:
			if existing.get(key, 0) > 0 and _matches(key, card):
				return "「%s」と併用すると\n%s" % [other.name, str(other.text).trim_prefix("この戦闘中、")]
	# Compare printed costs only. Draw order and active buffs are unknown here.
	var budget = energy - int(card.get("cost", 0))
	if budget < 0:
		return "基礎EN %dでは、使用にあと%d EN必要です。" % [energy, -budget]
	var affordable = 0
	for other in deck:
		var price = int(other.get("cost", -1))
		affordable += int(price >= 0 and price <= budget)
	return "基礎EN %d − コスト %d ＝ %d EN\n%d EN以下のカードは現在%d枚。" % [energy, card.cost, budget, budget, affordable]

func _matches(key: String, card: Dictionary) -> bool:
	var type = card.get("type")
	if key == "repeat_first_one_cost":
		return type in ["attack", "skill"] and card.get("cost") == 1
	if key == "skill_cadence":
		return type == "skill"
	for effect in card.get("effects", []):
		var op = effect.get("op")
		if key == "first_attack_damage_add" and type == "attack" and op == "hp_damage":
			return true
		if key == "first_skill_block_add" and type == "skill" and op == "block_add":
			return true
		if key == "backline_damage_add" and type == "attack" and op == "hp_damage":
			if effect.get("target") == "back_enemy" or card.get("can_target_back_row", false):
				return true
		if key == "vulnerable_duration_add" and op == "status_add" and effect.get("status") == "vulnerable":
			return true
	return false
