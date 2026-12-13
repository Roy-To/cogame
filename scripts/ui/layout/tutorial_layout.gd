extends RefCounted

const ResponsiveLayout = preload("res://scripts/ui/layout/responsive_layout.gd")

const MIN_TOUCH_HEIGHT = 44.0
const PHONE_GUIDES = {
	"day_intro": "昼は別々の場所を2つ選びます。HPは体力、MPは買い物に使えます。\n\n昼の選択で逆流値が100に達すると、次の戦闘開始時にMP減少などのペナルティが1つ発生します。避けるなら「逆流予約」が出ない選択肢を。",
	"night_map": "金色の枠を押すと、先の道が光ります。そのまま離すと移動、指をずらすと取り消せます。\n\nまずは「戦闘・基本」をタップしましょう。",
	"battle_basic": "攻撃は敵へ、防御は自分へドラッグ。攻撃8にブロック5ならダメージは3。\n左上の数だけENを使います。ターン終了時に失うEN×日数だけ逆流値が増え、100でMP減少などが起きます。",
	"battle_formation": "前列に敵がいる間、普通の単体攻撃は後列に届きません。\n\n「列を切る」を後列の敵に重ねてみましょう。選んだ敵と同じ列の全員に当たります。"
}

const SHORT_GUIDES = {
	"day_intro": "昼は別々の場所を2つ選びます。逆流値が100に達すると次の戦闘でMP減少などが発生。「逆流予約」が出ない選択で避けられます。",
	"night_map": "金色の枠を押すと分岐が光ります。離すと移動、指をずらすと取り消し。まず「戦闘・基本」を選びましょう。",
	"battle_basic": "敵を選んで攻撃カードを押します。防御はカードを押すだけ。攻撃8にブロック5ならダメージは3。ターン終了時に失うEN×日数だけ逆流値が増えます。",
	"battle_formation": "普通の単体攻撃は前列まで。後列の敵を選んで「列を切る」を押すと後列全員に当たります。"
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
	var short = ResponsiveLayout.small_landscape(host)
	var phone = portrait or short
	var margin = 0.025 if short else 0.05 if portrait else 0.10
	area.set_anchor(SIDE_LEFT, margin, true)
	area.set_anchor(SIDE_RIGHT, 1.0 - margin, true)
	area.set_anchor(SIDE_TOP, 0.025 if phone else 0.06, true)
	area.set_anchor(SIDE_BOTTOM, 0.975 if phone else 0.94, true)
	var body = host.tutorial_guide_label
	var hint = host._current_tutorial_hint()
	var id = host.tutorial_active_hint_id
	var drag_cards = id in ["battle_basic", "battle_formation"] and host.mobile_battle_panel.is_visible_in_tree()
	if short and drag_cards:
		body.text = PHONE_GUIDES[id].replace("\n\n", " ")
	elif portrait or drag_cards:
		body.text = PHONE_GUIDES.get(id, hint.get("text", ""))
	elif short:
		body.text = SHORT_GUIDES.get(id, hint.get("text", ""))
	else:
		body.text = hint.get("text", "")
	# On short screens keep OK next to the text to leave room for the target.
	host.tutorial_guide_button.get_parent().vertical = not short
	host.tutorial_guide_button.custom_minimum_size.x = ceilf(64 * units) if short else 180
	var compact = host.get_window().size.y < 700
	host._set_ui_font(host.tutorial_guide_kicker, 12 * units if phone else 14)
	host._set_ui_font(body, (13 if compact else 15) * units if phone else 19)
	host._set_ui_font(host.tutorial_guide_button, 15 * units if phone else 16)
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
