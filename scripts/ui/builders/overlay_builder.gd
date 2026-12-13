extends RefCounted

const CardWidgets = preload("res://scripts/ui/builders/card_widgets.gd")
const UiStyles = preload("res://scripts/ui/builders/ui_styles.gd")
const TutorialLayout = preload("res://scripts/ui/layout/tutorial_layout.gd")

static func build_tutorial_overlay(host) -> void:
	host.tutorial_overlay = Control.new()
	host.tutorial_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.tutorial_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	host.tutorial_overlay.z_index = 300
	host.tutorial_overlay.visible = false
	host.add_child(host.tutorial_overlay)

	var scrim = ColorRect.new()
	scrim.color = Color(0.015, 0.025, 0.045, 0.56)
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.tutorial_overlay.add_child(scrim)

	host.tutorial_focus_ring = Panel.new()
	host.tutorial_focus_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var focus_style = StyleBoxFlat.new()
	focus_style.bg_color = Color(0.08, 0.12, 0.18, 0.08)
	focus_style.border_color = host.GOLD
	focus_style.set_border_width_all(4)
	focus_style.set_corner_radius_all(16)
	focus_style.shadow_color = Color(host.GOLD, 0.4)
	focus_style.shadow_size = 10
	host.tutorial_focus_ring.add_theme_stylebox_override("panel", focus_style)
	host.tutorial_overlay.add_child(host.tutorial_focus_ring)

	# Let the wrapped instructions determine the panel height. Keep the whole
	# guide on the side with more space, away from the highlighted controls.
	var guide_area = VBoxContainer.new()
	guide_area.anchor_left = 0.10
	guide_area.anchor_top = 0.06
	guide_area.anchor_right = 0.90
	guide_area.anchor_bottom = 0.94
	guide_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.tutorial_overlay.add_child(guide_area)
	var ring = host.tutorial_focus_ring
	var place_guide = TutorialLayout.place_guide.bind(host, guide_area)
	host.tutorial_overlay.visibility_changed.connect(place_guide)
	host.tutorial_overlay.resized.connect(place_guide)
	ring.visibility_changed.connect(place_guide)
	ring.item_rect_changed.connect(place_guide)

	host.tutorial_guide_panel = PanelContainer.new()
	UiStyles.apply_panel_style(host, host.tutorial_guide_panel, Color("101c2d"), host.GOLD, 22)
	guide_area.add_child(host.tutorial_guide_panel)

	var guide_box = BoxContainer.new()
	guide_box.vertical = true
	guide_box.add_theme_constant_override("separation", 12)
	host.tutorial_guide_panel.add_child(guide_box)

	var copy = VBoxContainer.new()
	copy.add_theme_constant_override("separation", 12)
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guide_box.add_child(copy)

	host.tutorial_guide_kicker = Label.new()
	host.tutorial_guide_kicker.text = "TUTORIAL"
	host.tutorial_guide_kicker.modulate = host.GOLD
	host.tutorial_guide_kicker.add_theme_font_size_override("font_size", 14)
	copy.add_child(host.tutorial_guide_kicker)

	host.tutorial_guide_label = Label.new()
	host.tutorial_guide_label.modulate = host.TEXT_MAIN
	host.tutorial_guide_label.add_theme_font_size_override("font_size", 19)
	host.tutorial_guide_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.tutorial_guide_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	copy.add_child(host.tutorial_guide_label)

	host.tutorial_guide_button = Button.new()
	host.tutorial_guide_button.text = "OK"
	host.tutorial_guide_button.custom_minimum_size = Vector2(180, 64)
	UiStyles.style_button(host, host.tutorial_guide_button, "memory")
	host.tutorial_guide_button.add_theme_font_size_override("font_size", 16)
	host.tutorial_guide_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.tutorial_guide_button.pressed.connect(host._on_tutorial_guide_confirmed)
	guide_box.add_child(host.tutorial_guide_button)

static func build_relic_detail_popup(host) -> void:
	host.relic_detail_overlay = ColorRect.new()
	host.relic_detail_overlay.color = Color(0.005, 0.01, 0.02, 0.86)
	host.relic_detail_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.relic_detail_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	host.relic_detail_overlay.z_index = 1050
	host.relic_detail_overlay.visible = false
	host.add_child(host.relic_detail_overlay)

	var dismiss_button = Button.new()
	dismiss_button.flat = true
	dismiss_button.set_anchors_preset(Control.PRESET_FULL_RECT)
	dismiss_button.focus_mode = Control.FOCUS_NONE
	dismiss_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	dismiss_button.pressed.connect(host._hide_relic_detail_popup)
	host.relic_detail_overlay.add_child(dismiss_button)

	var panel = PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_top = 0.5
	panel.anchor_right = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -240
	panel.offset_top = -230
	panel.offset_right = 240
	panel.offset_bottom = 230
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	UiStyles.apply_panel_style(host, panel, Color("0b1726", 0.99), host.GOLD, 22)
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	host.relic_detail_overlay.add_child(panel)

	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 30)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_right", 30)
	margin.add_theme_constant_override("margin_bottom", 24)
	panel.add_child(margin)

	var box = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)

	host.relic_detail_icon = TextureRect.new()
	host.relic_detail_icon.custom_minimum_size = Vector2(208, 208)
	host.relic_detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	host.relic_detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	host.relic_detail_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	host.relic_detail_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(host.relic_detail_icon)

	host.relic_detail_name_label = Label.new()
	host.relic_detail_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.relic_detail_name_label.add_theme_font_size_override("font_size", 25)
	host.relic_detail_name_label.add_theme_color_override("font_color", host.TEXT_MAIN)
	box.add_child(host.relic_detail_name_label)

	host.relic_detail_rarity_label = Label.new()
	host.relic_detail_rarity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.relic_detail_rarity_label.add_theme_font_size_override("font_size", 14)
	host.relic_detail_rarity_label.add_theme_color_override("font_color", host.GOLD)
	box.add_child(host.relic_detail_rarity_label)

	host.relic_detail_description_label = Label.new()
	host.relic_detail_description_label.custom_minimum_size = Vector2(400, 58)
	host.relic_detail_description_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.relic_detail_description_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.relic_detail_description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.relic_detail_description_label.add_theme_font_size_override("font_size", 17)
	host.relic_detail_description_label.add_theme_color_override("font_color", host.TEXT_SOFT)
	box.add_child(host.relic_detail_description_label)

	host.relic_detail_forecast_label = Label.new()
	host.relic_detail_forecast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.relic_detail_forecast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.relic_detail_forecast_label.add_theme_font_size_override("font_size", 18)
	host.relic_detail_forecast_label.add_theme_color_override("font_color", host.TEAL)
	host.relic_detail_forecast_label.hide()
	box.add_child(host.relic_detail_forecast_label)

	host.relic_purchase_button = Button.new()
	host.relic_purchase_button.custom_minimum_size = Vector2(280, 52)
	host.relic_purchase_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	host.relic_purchase_button.pressed.connect(host.shop_preview.confirm.bind(host))
	UiStyles.style_button(host, host.relic_purchase_button, "shop")
	host.relic_purchase_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.relic_purchase_button.add_theme_font_size_override("font_size", 16)
	host.relic_purchase_button.hide()
	box.add_child(host.relic_purchase_button)

	host.relic_reward_button = Button.new()
	host.relic_reward_button.text = "このレリックを取得"
	host.relic_reward_button.custom_minimum_size = Vector2(280, 52)
	host.relic_reward_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	host.relic_reward_button.pressed.connect(host.relic_preview.confirm.bind(host))
	UiStyles.style_button(host, host.relic_reward_button, "memory")
	host.relic_reward_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.relic_reward_button.add_theme_font_size_override("font_size", 16)
	host.relic_reward_button.hide()
	box.add_child(host.relic_reward_button)

	var close_button = Button.new()
	host.relic_detail_close_button = close_button
	close_button.text = "閉じる"
	close_button.custom_minimum_size = Vector2(180, 46)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close_button.pressed.connect(host._hide_relic_detail_popup)
	UiStyles.style_button(host, close_button, "neutral")
	close_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	close_button.add_theme_font_size_override("font_size", 16)
	box.add_child(close_button)

	panel.minimum_size_changed.connect(panel.reset_size)
	panel.resized.connect(func(): panel.position = (host.relic_detail_overlay.size - panel.size) * 0.5)
	var fit_panel = _fit_relic_panel.bind(host, panel, margin, box)
	host.relic_detail_overlay.resized.connect(fit_panel)
	host.relic_detail_overlay.visibility_changed.connect(fit_panel)
	fit_panel.call()

static func _fit_relic_panel(host, panel: PanelContainer, margin: MarginContainer, box: VBoxContainer) -> void:
	if not host.relic_detail_overlay.is_visible_in_tree():
		return
	var portrait = host._is_portrait_mock_view()
	var width = maxf(1, host.get_window().size.x)
	# Size the labels themselves. Scaling the complete panel also enlarges
	# the low-resolution glyphs produced for the 1280-wide canvas.
	var units = host.get_viewport_rect().size.x / width
	var compact = portrait and width < 500
	var short = portrait and host.get_window().size.y < 500
	var inset_px = 5 if short else 12
	var gap_px = 4 if short else 8
	var body_size = (13 if short else 15) * units
	panel.custom_minimum_size = Vector2(minf(480, width - 24) * units, 0) if portrait else Vector2(480, 460)
	for side in ["left", "right", "top", "bottom"]:
		var inset = 30 if side in ["left", "right"] else 24
		margin.add_theme_constant_override("margin_" + side, roundi(inset_px * units) if portrait else inset)
	box.add_theme_constant_override("separation", roundi(gap_px * units) if portrait else 12)
	host.relic_detail_icon.visible = not short
	host.relic_detail_icon.custom_minimum_size = Vector2.ONE * (roundf((96 if compact else 160) * units) if portrait else 208)
	host.relic_detail_description_label.custom_minimum_size = Vector2.ZERO if portrait else Vector2(400, 58)
	_relic_font(host, host.relic_detail_name_label, (17 if short else 20) * units if portrait else 25)
	_relic_font(host, host.relic_detail_rarity_label, 12 * units if portrait else 14)
	_relic_font(host, host.relic_detail_description_label, body_size if portrait else 17)
	_relic_font(host, host.relic_detail_forecast_label, body_size if portrait else 18)
	for button in [host.relic_reward_button, host.relic_purchase_button, host.relic_detail_close_button]:
		var close = button == host.relic_detail_close_button
		var original = Vector2(180, 46) if close else Vector2(280, 52)
		button.custom_minimum_size = Vector2(0, ceilf(48 * units)) if portrait else original
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL if portrait else Control.SIZE_SHRINK_CENTER
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if portrait else TextServer.AUTOWRAP_OFF
		_relic_font(host, button, body_size if portrait else 16)
	panel.reset_size()
	panel.position = (host.relic_detail_overlay.size - panel.size) * 0.5

static func _relic_font(host, control: Control, size: float) -> void:
	control.set_meta(host.ACCESSIBILITY_FONT_SIZE_KEYS.font_size, roundi(size))
	host._apply_accessibility_to_node(control, float(host.settings.get("text_scale", 1.0)))

static func build_backflow_alert(host) -> void:
	host.backflow_alert_panel = PanelContainer.new()
	host.backflow_alert_panel.anchor_left = 0.08
	host.backflow_alert_panel.anchor_top = 0.18
	host.backflow_alert_panel.anchor_right = 0.92
	host.backflow_alert_panel.anchor_bottom = 0.18
	host.backflow_alert_panel.offset_bottom = 118
	host.backflow_alert_panel.z_index = 900
	host.backflow_alert_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.backflow_alert_panel.visible = false
	UiStyles.apply_panel_style(host, host.backflow_alert_panel, Color("2b1237", 0.98), Color("ef8cff"), 18)
	host.add_child(host.backflow_alert_panel)

	host.backflow_alert_label = Label.new()
	host.backflow_alert_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.backflow_alert_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.backflow_alert_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.backflow_alert_label.add_theme_font_size_override("font_size", 24)
	host.backflow_alert_label.add_theme_color_override("font_color", Color("fff2ff"))
	host.backflow_alert_panel.add_child(host.backflow_alert_label)

static func build_book_completion_alert(host) -> void:
	host.book_completion_alert_panel = PanelContainer.new()
	host.book_completion_alert_panel.anchor_left = 0.06
	host.book_completion_alert_panel.anchor_top = 0.16
	host.book_completion_alert_panel.anchor_right = 0.94
	host.book_completion_alert_panel.anchor_bottom = 0.16
	host.book_completion_alert_panel.offset_bottom = 154
	host.book_completion_alert_panel.z_index = 910
	host.book_completion_alert_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.book_completion_alert_panel.visible = false
	UiStyles.apply_panel_style(host, host.book_completion_alert_panel, Color("102c2b", 0.98), host.GOLD, 18)
	host.add_child(host.book_completion_alert_panel)

	host.book_completion_alert_label = Label.new()
	host.book_completion_alert_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.book_completion_alert_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.book_completion_alert_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.book_completion_alert_label.add_theme_font_size_override("font_size", 21)
	host.book_completion_alert_label.add_theme_color_override("font_color", Color("fff7dc"))
	host.book_completion_alert_panel.add_child(host.book_completion_alert_label)

static func build_deck_overlay(host) -> void:
	host.deck_overlay = ColorRect.new()
	host.deck_overlay.color = Color(0.015, 0.025, 0.05, 0.96)
	host.deck_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.deck_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	host.deck_overlay.z_index = 800
	host.deck_overlay.visible = false
	host.add_child(host.deck_overlay)

	var margin = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	host.deck_overlay.add_child(margin)

	var panel = PanelContainer.new()
	UiStyles.apply_panel_style(host, panel, Color("0c1929"), host.TEAL, 18)
	margin.add_child(panel)

	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)

	var header = HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	box.add_child(header)

	host.deck_summary_label = Label.new()
	host.deck_summary_label.text = "保有デッキ"
	host.deck_summary_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.deck_summary_label.add_theme_font_size_override("font_size", 24)
	host.deck_summary_label.add_theme_color_override("font_color", host.TEXT_MAIN)
	header.add_child(host.deck_summary_label)

	host.deck_close_button = Button.new()
	host.deck_close_button.text = "閉じる"
	host.deck_close_button.custom_minimum_size = Vector2(132, 56)
	host.deck_close_button.focus_mode = Control.FOCUS_ALL
	UiStyles.style_button(host, host.deck_close_button, "neutral")
	host.deck_close_button.pressed.connect(host._on_deck_overlay_close_pressed)
	header.add_child(host.deck_close_button)

	host.deck_hint_label = Label.new()
	host.deck_hint_label.text = "コスト順。各コスト内は アタック → スキル → パワー。カードを押すと拡大します。"
	host.deck_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.deck_hint_label.add_theme_font_size_override("font_size", 16)
	host.deck_hint_label.add_theme_color_override("font_color", host.TEXT_MUTE)
	box.add_child(host.deck_hint_label)
	host.deck_controller.build_filters(box)

	var scroll = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.follow_focus = true
	box.add_child(scroll)

	host.deck_canvas = Control.new()
	host.deck_canvas.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(host.deck_canvas)
	host.deck_overlay.resized.connect(host.deck_controller.place_cards)

	host.deck_preview_overlay = ColorRect.new()
	host.deck_preview_overlay.color = Color(0.01, 0.015, 0.03, 0.90)
	host.deck_preview_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.deck_preview_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	host.deck_preview_overlay.z_index = 1000
	host.deck_preview_overlay.visible = false
	host.deck_overlay.add_child(host.deck_preview_overlay)
	host.get_viewport().size_changed.connect(host.deck_controller.place_preview)

	host.deck_preview_card = Button.new()
	host.deck_preview_card.anchor_left = 0.5
	host.deck_preview_card.anchor_top = 0.5
	host.deck_preview_card.anchor_right = 0.5
	host.deck_preview_card.anchor_bottom = 0.5
	host.deck_preview_card.offset_left = -140
	host.deck_preview_card.offset_top = -187
	host.deck_preview_card.offset_right = 140
	host.deck_preview_card.offset_bottom = 187
	host.deck_preview_card.focus_mode = Control.FOCUS_NONE
	host.deck_preview_card.z_index = 1
	UiStyles.style_button(host, host.deck_preview_card, "memory")
	host.deck_preview_overlay.add_child(host.deck_preview_card)
	host.deck_preview_visual = CardWidgets.attach_preview_visual(host.deck_preview_card)

	host.deck_preview_upgrade_card = Button.new()
	host.deck_preview_upgrade_card.anchor_left = 0.5
	host.deck_preview_upgrade_card.anchor_top = 0.5
	host.deck_preview_upgrade_card.anchor_right = 0.5
	host.deck_preview_upgrade_card.anchor_bottom = 0.5
	host.deck_preview_upgrade_card.offset_left = 24
	host.deck_preview_upgrade_card.offset_top = -187
	host.deck_preview_upgrade_card.offset_right = 304
	host.deck_preview_upgrade_card.offset_bottom = 187
	host.deck_preview_upgrade_card.focus_mode = Control.FOCUS_NONE
	host.deck_preview_upgrade_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.deck_preview_upgrade_card.z_index = 1
	host.deck_preview_upgrade_card.visible = false
	UiStyles.style_button(host, host.deck_preview_upgrade_card, "memory")
	host.deck_preview_overlay.add_child(host.deck_preview_upgrade_card)
	host.deck_preview_upgrade_visual = CardWidgets.attach_preview_visual(host.deck_preview_upgrade_card)

	host.deck_preview_before_label = Label.new()
	host.deck_preview_before_label.text = "強化前"
	host.deck_preview_before_label.anchor_left = 0.5
	host.deck_preview_before_label.anchor_top = 0.5
	host.deck_preview_before_label.anchor_right = 0.5
	host.deck_preview_before_label.anchor_bottom = 0.5
	host.deck_preview_before_label.offset_left = -304
	host.deck_preview_before_label.offset_top = -232
	host.deck_preview_before_label.offset_right = -24
	host.deck_preview_before_label.offset_bottom = -196
	host.deck_preview_before_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.deck_preview_before_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.deck_preview_before_label.add_theme_font_size_override("font_size", 20)
	host.deck_preview_before_label.add_theme_color_override("font_color", host.TEXT_MUTE)
	host.deck_preview_before_label.visible = false
	host.deck_preview_before_label.z_index = 2
	host.deck_preview_overlay.add_child(host.deck_preview_before_label)

	host.deck_preview_after_label = Label.new()
	host.deck_preview_after_label.text = "強化後"
	host.deck_preview_after_label.anchor_left = 0.5
	host.deck_preview_after_label.anchor_top = 0.5
	host.deck_preview_after_label.anchor_right = 0.5
	host.deck_preview_after_label.anchor_bottom = 0.5
	host.deck_preview_after_label.offset_left = 24
	host.deck_preview_after_label.offset_top = -232
	host.deck_preview_after_label.offset_right = 304
	host.deck_preview_after_label.offset_bottom = -196
	host.deck_preview_after_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.deck_preview_after_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.deck_preview_after_label.add_theme_font_size_override("font_size", 20)
	host.deck_preview_after_label.add_theme_color_override("font_color", host.GOLD)
	host.deck_preview_after_label.visible = false
	host.deck_preview_after_label.z_index = 2
	host.deck_preview_overlay.add_child(host.deck_preview_after_label)

	host.deck_preview_upgrade_arrow = Label.new()
	host.deck_preview_upgrade_arrow.text = "▶"
	host.deck_preview_upgrade_arrow.anchor_left = 0.5
	host.deck_preview_upgrade_arrow.anchor_top = 0.5
	host.deck_preview_upgrade_arrow.anchor_right = 0.5
	host.deck_preview_upgrade_arrow.anchor_bottom = 0.5
	host.deck_preview_upgrade_arrow.offset_left = -22
	host.deck_preview_upgrade_arrow.offset_top = -24
	host.deck_preview_upgrade_arrow.offset_right = 22
	host.deck_preview_upgrade_arrow.offset_bottom = 24
	host.deck_preview_upgrade_arrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.deck_preview_upgrade_arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.deck_preview_upgrade_arrow.add_theme_font_size_override("font_size", 24)
	host.deck_preview_upgrade_arrow.add_theme_color_override("font_color", host.GOLD)
	host.deck_preview_upgrade_arrow.visible = false
	host.deck_preview_upgrade_arrow.z_index = 2
	host.deck_preview_overlay.add_child(host.deck_preview_upgrade_arrow)

	var preview_effect = host.deck_preview_visual.get("effect")
	if preview_effect != null:
		preview_effect.mouse_filter = Control.MOUSE_FILTER_STOP
		preview_effect.scroll_active = true
		preview_effect.gui_input.connect(host._on_deck_preview_effect_gui_input)

	host.deck_preview_close_button = Button.new()
	host.deck_preview_close_button.text = "拡大表示を閉じる"
	host.deck_preview_close_button.anchor_left = 0.5
	host.deck_preview_close_button.anchor_top = 0.5
	host.deck_preview_close_button.anchor_right = 0.5
	host.deck_preview_close_button.anchor_bottom = 0.5
	host.deck_preview_close_button.offset_left = -140
	host.deck_preview_close_button.offset_top = -245
	host.deck_preview_close_button.offset_right = 140
	host.deck_preview_close_button.offset_bottom = -197
	host.deck_preview_close_button.z_index = 2
	UiStyles.style_button(host, host.deck_preview_close_button, "neutral")
	host.deck_preview_close_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.deck_preview_close_button.add_theme_font_size_override("font_size", 16)
	host.deck_preview_close_button.pressed.connect(host._hide_deck_card_preview)
	host.deck_preview_overlay.add_child(host.deck_preview_close_button)

	host.deck_preview_delete_button = Button.new()
	host.deck_preview_delete_button.text = "このカードを削除"
	host.deck_preview_delete_button.anchor_left = 0.5
	host.deck_preview_delete_button.anchor_top = 0.5
	host.deck_preview_delete_button.anchor_right = 0.5
	host.deck_preview_delete_button.anchor_bottom = 0.5
	host.deck_preview_delete_button.offset_left = -140
	host.deck_preview_delete_button.offset_top = 200
	host.deck_preview_delete_button.offset_right = 140
	host.deck_preview_delete_button.offset_bottom = 252
	host.deck_preview_delete_button.z_index = 2
	host.deck_preview_delete_button.visible = false
	UiStyles.style_button(host, host.deck_preview_delete_button, "danger")
	host.deck_preview_delete_button.pressed.connect(host._confirm_deck_delete_selection)
	host.deck_preview_overlay.add_child(host.deck_preview_delete_button)

	host.deck_preview_reward_button = Button.new()
	host.deck_preview_reward_button.text = "このカードを取得"
	host.deck_preview_reward_button.anchor_left = 0.5
	host.deck_preview_reward_button.anchor_top = 0.5
	host.deck_preview_reward_button.anchor_right = 0.5
	host.deck_preview_reward_button.anchor_bottom = 0.5
	host.deck_preview_reward_button.offset_left = -140
	host.deck_preview_reward_button.offset_top = 200
	host.deck_preview_reward_button.offset_right = 140
	host.deck_preview_reward_button.offset_bottom = 252
	host.deck_preview_reward_button.z_index = 2
	host.deck_preview_reward_button.visible = false
	UiStyles.style_button(host, host.deck_preview_reward_button, "shop")
	host.deck_preview_reward_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.deck_preview_reward_button.add_theme_font_size_override("font_size", 16)
	host.deck_preview_reward_button.pressed.connect(host._confirm_card_reward_selection)
	host.deck_preview_overlay.add_child(host.deck_preview_reward_button)
