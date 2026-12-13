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

func show_change(enemy: Dictionary, after: Dictionary, summary: String) -> void:
	text = summary
	var accent = DEFEAT if after.hp == 0 else HIT if after.hp < enemy.hp else GUARD
	add_theme_color_override("font_color", accent)
	panel.border_color = accent
	show()
	reset_size()
	if after.hp < enemy.hp:
		var maximum = float(maxi(1, int(enemy.get("max_hp", enemy.hp))))
		loss.color = accent
		loss.anchor_right = enemy.hp / maximum
		loss.anchor_left = after.hp / maximum
		loss.show()

func place(portrait: bool, bounds: Vector2, text_scale: float) -> void:
	var parent = get_parent()
	# Rasterize at the displayed size instead of magnifying the enemy's text.
	var base = roundi(19 * maxf(1.0, 1.45 * parent.scale.x)) if portrait else 19
	set_meta(&"accessibility_base_font_size", base)
	add_theme_font_size_override("font_size", roundi(base * text_scale))
	reset_size()
	var desired = 1.0 / parent.scale.x
	var fit_width = (parent.size.x - 12.0) / size.x
	var fit_height = maxf(1.0, bounds.y - bounds.x) / (parent.scale.y * size.y)
	scale = Vector2.ONE * minf(desired, minf(fit_width, fit_height))
	var top = (bounds.x - parent.position.y) / parent.scale.y
	var bottom = (bounds.y - parent.position.y) / parent.scale.y - size.y * scale.y
	position = Vector2((parent.size.x - size.x * scale.x) / 2.0, clampf(12.0, top, maxf(top, bottom)))
