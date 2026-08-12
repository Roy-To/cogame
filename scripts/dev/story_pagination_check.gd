extends SceneTree

const StoryPaginator = preload("res://scripts/ui/story_paginator.gd")

var failures = []

func _init() -> void:
	var source = "一行目。\n二行目。\n三行目。\n四行目。\n\n最後の段落。"
	var pages = StoryPaginator.paginate(source, 200, 3)
	_expect(pages.size() == 2, "line limit creates two pages")
	_expect("".join(pages) == source, "pagination preserves every authored character")
	var oversized = "長".repeat(240)
	var oversized_pages = StoryPaginator.paginate(oversized, 40, 3)
	_expect(oversized_pages == [oversized], "oversized authored line is not split mid-sentence")
	var paginator = StoryPaginator.new()
	_expect(paginator.configure("event:a", source, 200, 3), "new identity configures pages")
	_expect(paginator.page_index == 0 and paginator.has_next(), "new story starts at page one")
	_expect(paginator.next() and paginator.page_index == 1 and paginator.is_last_page(), "next reaches final page")
	_expect(not paginator.next(), "next is bounded at final page")
	_expect(not paginator.configure("event:a", source, 200, 3) and paginator.page_index == 1, "same identity preserves page")
	_expect(paginator.configure("event:b", source, 200, 3) and paginator.page_index == 0, "new identity resets page")
	_expect(paginator.current_text().contains("1 / 2"), "page progress is visible")
	if failures.is_empty():
		print("Story pagination checks: ok")
		quit(0)
		return
	for failure in failures:
		push_error(str(failure))
	quit(1)

func _expect(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
