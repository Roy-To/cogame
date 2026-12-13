extends RefCounted

const MIN_TOUCH_HEIGHT = 44.0
const PHONE_GUIDES = {
	"day_intro": "HPは体力、MPは昼の選択や買い物、ENはカードに使います。逆流値が100に達すると夢が乱れます。右のアイコンは現実の歪みを示します。\n\n昼は地図か一覧から、別々の場所を2回選びましょう。",
	"night_map": "金色の枠が進める場所です。押している間はこの先の道が光ります。\n\n最初は「戦闘・基本」をタップしましょう。",
	"battle_basic": "攻撃は敵へ、防御は下の自分へドラッグ。左上の数だけENを使います。ブロックでこのターンのダメージを防ぎ、予測を見てターンを終了しましょう。",
	"battle_formation": "前列がいると通常の単体攻撃は後列に届きません。「列を切る」は後列も狙えます。同じ列の敵全員に当たるので、予測を見てみましょう。"
}

static func place_guide(host, area: VBoxContainer) -> void:
	var bounds = host.tutorial_overlay.size
	if not host.tutorial_overlay.is_visible_in_tree() or bounds.x <= 0 or bounds.y <= 0:
		return
	var ring = host.tutorial_focus_ring
	var above = host.tutorial_active_hint_id in ["night_map", "battle_basic"]
	if ring.is_visible_in_tree():
		above = ring.get_rect().get_center().y > bounds.y * 0.5
	# Draw at the target font size. Scaling a tiny rasterized guide blurs
	# the instructions on phones, especially at larger text settings.
	var portrait = host._is_portrait_mock_view()
	var units = bounds.x / maxf(320, host.get_window().size.x)
	var margin = 0.05 if portrait else 0.10
	area.set_anchor(SIDE_LEFT, margin, true)
	area.set_anchor(SIDE_RIGHT, 1.0 - margin, true)
	area.set_anchor(SIDE_TOP, 0.025 if portrait else 0.06, true)
	area.set_anchor(SIDE_BOTTOM, 0.975 if portrait else 0.94, true)
	var body = host.tutorial_guide_label
	var hint = host._current_tutorial_hint()
	body.text = PHONE_GUIDES.get(host.tutorial_active_hint_id, hint.get("text", "")) if portrait else hint.get("text", "")
	var compact = host.get_window().size.y < 700
	host._set_ui_font(host.tutorial_guide_kicker, 12 * units if portrait else 14)
	host._set_ui_font(body, (13 if compact else 15) * units if portrait else 19)
	host._set_ui_font(host.tutorial_guide_button, 15 * units if portrait else 16)
	host.tutorial_guide_button.custom_minimum_size.y = ceilf(MIN_TOUCH_HEIGHT * units) if portrait else maxf(64, ceilf(MIN_TOUCH_HEIGHT * units))
	area.alignment = BoxContainer.ALIGNMENT_BEGIN if above else BoxContainer.ALIGNMENT_END

static func targets(host, hint: String) -> Array:
	match hint:
		"day_intro":
			if host._use_landscape_pixel_day():
				return [host.landscape_day_hud.get("panel")]
			return [host.header_resource_flow, host.distortion_badge.get("panel")]
		"night_map":
			var buttons = host.mobile_night_buttons if host.mobile_night_panel.is_visible_in_tree() else host.action_buttons
			for button in buttons:
				if button.is_visible_in_tree() and not button.disabled:
					return [button]
		"battle_basic":
			if host.mobile_battle_panel.is_visible_in_tree():
				return [host.mobile_battle_energy_label] + host.mobile_battle_card_buttons
			return [host.battle_hand_dock]
		"battle_formation":
			if host.mobile_battle_panel.is_visible_in_tree():
				return host.mobile_battle_enemy_buttons
			return [host.battle_stage_enemy_row]
	return []

static func highlight(host, controls: Array) -> void:
	var bounds = Rect2()
	for target in controls:
		if target == null or not target.is_visible_in_tree():
			continue
		var rect = target.get_global_rect()
		if rect.has_area():
			bounds = bounds.merge(rect) if bounds.has_area() else rect
	var ring = host.tutorial_focus_ring
	var overlay = host.tutorial_overlay
	if not bounds.has_area():
		ring.hide()
		return
	bounds = bounds.grow(10.0).intersection(overlay.get_global_rect().grow(-2.0))
	ring.position = bounds.position - overlay.global_position
	ring.size = bounds.size
	ring.visible = bounds.has_area()
