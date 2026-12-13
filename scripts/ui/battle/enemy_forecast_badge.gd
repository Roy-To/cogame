extends Label

const HIT = Color("ffcf76")
const DEFEAT = Color("ff8c84")
const GUARD = Color("89d5fa")

var loss = ColorRect.new()
var panel = StyleBoxFlat.new()

func _init(hp_bar: ProgressBar) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_theme_font_size_override("font_size", 19)
	panel.bg_color = Color("061521", 0.97)
	panel.set_border_width_all(2)
	panel.set_corner_radius_all(5)
	panel.content_margin_left = 8
	panel.content_margin_right = 8
	panel.content_margin_top = 3
	panel.content_margin_bottom = 3
	add_theme_stylebox_override("normal", panel)
	# Keep the preview readable under the pointer while the card is dragged.
	z_index = 101
	loss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_bar.add_child(loss)
	loss.anchor_bottom = 1.0
	clear()

func clear() -> void:
	hide()
	loss.hide()

func show_change(enemy: Dictionary, after: Dictionary, summary: String, portrait: bool) -> void:
	text = summary
	var accent = DEFEAT if after.hp == 0 else HIT if after.hp < enemy.hp else GUARD
	add_theme_color_override("font_color", accent)
	panel.border_color = accent
	show()
	reset_size()
	var parent = get_parent()
	# Small formations scale the whole enemy button, including its children.
	var desired = 1.45 if portrait else 1.0 / parent.scale.x
	scale = Vector2.ONE * minf(desired, (parent.size.x - 12.0) / size.x)
	# Leave the expanded card's title unobscured in the center front slot.
	var y = 12.0
	if not portrait and enemy.get("slot_index") == 1:
		y = minf(y, 42.0 / parent.scale.y - size.y * scale.y)
	position = Vector2((parent.size.x - size.x * scale.x) / 2.0, y)
	if after.hp < enemy.hp:
		var maximum = float(maxi(1, int(enemy.get("max_hp", enemy.hp))))
		loss.color = accent
		loss.anchor_right = enemy.hp / maximum
		loss.anchor_left = after.hp / maximum
		loss.show()
