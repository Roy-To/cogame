extends RefCounted
class_name ConfigScreenView

var frame: VBoxContainer
var content: VBoxContainer
var actions: GridContainer
var discard: Button
var buttons: Array[Button] = []
var labels: Array[Label] = []
var options: Array[OptionButton] = []
var icons = {}
var portrait = false

func bind(host, outer: VBoxContainer, inner: VBoxContainer, footer: GridContainer, back: Button) -> void:
	frame = outer
	content = inner
	actions = footer
	discard = back
	for node in host.config_overlay.find_children("*", "Label", true, false):
		node.set_meta("config_base_size", node.get_theme_font_size("font_size"))
		labels.append(node)
	for button in host.config_overlay.find_children("*", "Button", true, false):
		button.set_meta("config_minimum", button.custom_minimum_size)
		host.card_touch.watch(button)
		if button is OptionButton:
			button.set_meta("config_action", button.action_mode)
			button.get_popup().about_to_popup.connect(_prepare_popup.bind(button))
			options.append(button)
		else:
			buttons.append(button)
	apply_layout(host)

func apply_layout(host) -> void:
	if actions == null:
		return
	var size = host.get_viewport_rect().size
	var vertical = size.y >= size.x
	if not vertical and not portrait:
		return
	var pixels = maxf(320.0, host.get_window().size.x) / size.x
	var height = ceilf(46.0 / pixels)
	if vertical != portrait:
		portrait = vertical
		# Keep the original buttons and focus order. Only the form scrolls on a phone.
		var focus = host.get_viewport().gui_get_focus_owner()
		actions.reparent(frame if portrait else content, false)
		actions.columns = 2 if portrait else 3
		actions.size_flags_horizontal = Control.SIZE_FILL if portrait else Control.SIZE_SHRINK_CENTER
		discard.visible = portrait
		if focus != null and actions.is_ancestor_of(focus) and focus.is_visible_in_tree():
			focus.grab_focus()
	for label in labels:
		var base = int(label.get_meta("config_base_size"))
		var points = 22 if base >= 28 else 16 if base >= 19 else 13
		_font(host, label, points / pixels if portrait else base)
	for slider in [host.config_master_slider, host.config_bgm_slider, host.config_se_slider]:
		slider.custom_minimum_size = Vector2(240, height if portrait else 36)
		for key in ["grabber", "grabber_highlight"]:
			_icon(slider, key, 18.0 / pixels)
	for option in options:
		var row = option.get_parent()
		row.vertical = portrait and host.get_window().size.x < 540
		# A menu near the bottom can overlap the press that opened it.
		option.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE if portrait else option.get_meta("config_action")
		option.custom_minimum_size = Vector2(260, height) if portrait else option.get_meta("config_minimum")
		_font(host, option, 14.0 / pixels if portrait else 16)
		_icon(option, "arrow", 13.0 / pixels)
		var popup = option.get_popup()
		if portrait:
			option.add_theme_constant_override("arrow_margin", ceili(8.0 / pixels))
			popup.add_theme_font_size_override("font_size", option.get_theme_font_size("font_size"))
			popup.add_theme_constant_override("v_separation", ceili(32.0 / pixels))
		else:
			option.remove_theme_constant_override("arrow_margin")
			popup.min_size = Vector2i.ZERO
			popup.remove_theme_font_size_override("font_size")
			popup.remove_theme_constant_override("v_separation")
	for button in buttons:
		button.custom_minimum_size = Vector2(0, height) if portrait else button.get_meta("config_minimum")
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL if portrait else Control.SIZE_FILL
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER if portrait else HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if portrait else TextServer.AUTOWRAP_OFF
		_font(host, button, 13.0 / pixels if portrait else 12)
	# Anchor confirmation actions in the footer's area, away from the button
	# that opened the dialog. Two taps in the same place cannot replace a run.
	var prompt = host.config_tutorial_skip_confirm_panel
	prompt.anchor_left = 0.05 if portrait else 0.1
	prompt.anchor_right = 1.0 - prompt.anchor_left
	prompt.anchor_top = 0.95 if portrait else 0.34
	prompt.anchor_bottom = 0.95 if portrait else 0.66
	prompt.grow_vertical = Control.GROW_DIRECTION_BEGIN if portrait else Control.GROW_DIRECTION_END
	prompt.offset_top = 0
	prompt.offset_bottom = 0

func _prepare_popup(option: OptionButton) -> void:
	# PopupMenu is a Window, outside the Control text-scale pass.
	if portrait:
		var popup = option.get_popup()
		popup.min_size = Vector2i(floori(option.size.x), 0)
		var size = option.get_theme_font_size("font_size")
		if popup.get_theme_font_size("font_size") != size:
			popup.add_theme_font_size_override("font_size", size)

func _icon(control: Control, key: String, width: float) -> void:
	if not portrait:
		control.remove_theme_icon_override(key)
		return
	# Share a scaled copy of the built-in theme icon without mutating the theme.
	if not icons.has(key):
		var image = control.get_theme_icon(key).get_image()
		if image == null or image.is_empty():
			return
		icons[key] = ImageTexture.create_from_image(image)
	var icon: ImageTexture = icons[key]
	icon.set_size_override(Vector2i.ONE * roundi(width))
	control.add_theme_icon_override(key, icon)

func _font(host, control: Control, points: float) -> void:
	control.set_meta(host.ACCESSIBILITY_FONT_SIZE_KEYS.font_size, roundi(points))
	host._apply_accessibility_to_node(control, float(host.settings.get("text_scale", 1.0)))

func refresh_labels(host) -> void:
	if host.config_master_value == null:
		return
	host.config_master_value.text = "%d" % int(host.config_master_slider.value)
	host.config_bgm_value.text = "%d" % int(host.config_bgm_slider.value)
	host.config_se_value.text = "%d" % int(host.config_se_slider.value)
	host.config_window_size_option.disabled = bool(host.config_fullscreen_option.get_selected_metadata())
	if host.config_status_label != null:
		host.config_status_label.text = "周回短縮は Loop 3 以降のみ。未読イベントと重要な初回演出は省略しません。"

func refresh_run_history(host) -> void:
	if host.config_run_history_label == null:
		return
	host.config_run_history_label.text = host.run_history_presenter.config_text(host._run_history_entries(), host._achievement_definitions())
