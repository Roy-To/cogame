extends SceneTree

const TitleSlotPresenter = preload("res://scripts/ui/presenters/title_slot_presenter.gd")

var failures = []


func _init() -> void:
	var presenter = TitleSlotPresenter.new()
	var phase_title = func(phase: String): return "PHASE:%s" % phase

	var empty = presenter.slot_view({}, phase_title)
	_expect(not bool(empty.get("can_continue", true)), "empty slot cannot continue")
	_expect(str(empty.get("summary_text", "")) == "空きスロット", "empty slot summary is stable")
	_expect(str(empty.get("meta_text", "")) == "このスロットは未使用。", "empty slot metadata is stable")
	_expect(str(empty.get("new_text", "")) == "新しく始める", "empty slot action is stable")
	_expect(not bool(empty.get("delete_visible", true)), "empty slot hides delete")

	var corrupt = presenter.slot_view({"has_files": true, "is_corrupt": true}, phase_title)
	_expect(not bool(corrupt.get("can_continue", true)), "corrupt slot cannot continue")
	_expect(str(corrupt.get("summary_text", "")) == "保存データが破損しています", "corrupt summary is explicit")
	_expect(str(corrupt.get("new_text", "")) == "破損データを置き換える", "corrupt action is explicit")
	_expect(bool(corrupt.get("delete_visible", false)), "corrupt files can be deleted")

	var active = presenter.slot_view({
		"has_save": true,
		"phase": "battle",
		"display_loop": 2,
		"day": 4,
		"run_mode": "normal",
		"hp": 37,
		"max_hp": 80,
		"mp": 12,
		"touch_count": 2,
		"st": 9,
		"backflow_total_count": 3,
		"pending_backflow_count": 2,
		"updated_at_unix": 0,
		"last_message": "廊下を進んだ。"
	}, phase_title)
	_expect(bool(active.get("can_continue", false)), "active slot can continue")
	_expect(str(active.get("summary_text", "")) == "Loop 2 / Day 4 / Normal\nPHASE:battle", "active slot delegates phase title")
	_expect(str(active.get("meta_text", "")).contains("HP 37/80  MP 12  記憶接触 2  逆流値 9  累計 3回  逆流予約 ×2"), "active metadata preserves run resources")
	_expect(str(active.get("meta_text", "")).ends_with("更新: -"), "missing timestamp keeps fallback")
	_expect(str(active.get("body_text", "")) == "廊下を進んだ。", "active slot keeps last message")
	_expect(str(active.get("new_text", "")) == "最初から始める", "active replacement copy is stable")

	var ended = presenter.slot_view({
		"has_save": true,
		"has_files": true,
		"phase": "ended",
		"display_loop": 3,
		"day": 7,
		"ending_title": "TRUE END"
	}, phase_title)
	_expect(not bool(ended.get("can_continue", true)), "ended slot cannot continue")
	_expect(str(ended.get("summary_text", "")) == "Loop 3 / Day 7 / Hard\nEnding: TRUE END", "ended slot uses stored ending title and legacy Hard fallback")
	_expect(str(ended.get("new_text", "")) == "ニューゲームを始める", "ended slot offers the next run")

	var quick_empty = presenter.quick_actions({})
	_expect(bool(quick_empty.get("continue_visible", false)), "fresh quick Continue remains visible")
	_expect(str(quick_empty.get("continue_tooltip", "")) == "ロード可能な保存がない。", "fresh quick Continue explains missing save")
	var quick_ended = presenter.quick_actions({"has_save": true, "phase": "ended"})
	_expect(not bool(quick_ended.get("continue_visible", true)), "ended quick Continue is hidden")
	_expect(str(quick_ended.get("new_tooltip", "")) == "エンディングの記録を保持して、次のランを始める。", "ended quick New Game explains profile retention")

	if failures.is_empty():
		print("Title slot presenter checks: ok")
		quit(0)
		return
	for failure in failures:
		push_error(str(failure))
	quit(1)


func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
