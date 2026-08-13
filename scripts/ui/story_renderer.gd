extends RefCounted
class_name StoryRenderer

const StoryPaginatorClass = preload("res://scripts/ui/story_paginator.gd")
const DEFAULT_CHARACTERS_PER_SECOND = 72.0

var paginator = StoryPaginatorClass.new()
var _presentation_key := ""
var _visible_characters := -1
var _reveal_progress := 0.0

func configure(identity: String, text: String, animate: bool, max_characters: int = StoryPaginatorClass.DEFAULT_MAX_CHARACTERS, max_lines: int = StoryPaginatorClass.DEFAULT_MAX_LINES) -> bool:
	var changed = paginator.configure(identity, text, max_characters, max_lines)
	var key = _page_key()
	if changed or key != _presentation_key:
		_start_page(animate)
	return changed

func clear(identity: String = "") -> void:
	paginator.clear(identity)
	_presentation_key = _page_key()
	_visible_characters = -1
	_reveal_progress = 0.0

func current_text() -> String:
	return paginator.current_text()

func is_revealing() -> bool:
	return _visible_characters >= 0 and _visible_characters < current_text().length()

func visible_character_count() -> int:
	return _visible_characters if is_revealing() else -1

func advance(delta: float, characters_per_second: float = DEFAULT_CHARACTERS_PER_SECOND) -> bool:
	if not is_revealing():
		return false
	_reveal_progress += maxf(0.0, delta) * maxf(1.0, characters_per_second)
	var next_count = mini(current_text().length(), int(floor(_reveal_progress)))
	if next_count == _visible_characters:
		return false
	_visible_characters = next_count
	if _visible_characters >= current_text().length():
		_visible_characters = -1
	return true

func reveal_all() -> bool:
	if not is_revealing():
		return false
	_visible_characters = -1
	_reveal_progress = 0.0
	return true

func previous(animate: bool) -> bool:
	if not paginator.previous():
		return false
	_start_page(animate)
	return true

func next(animate: bool) -> bool:
	if not paginator.next():
		return false
	_start_page(animate)
	return true

func actions(phase_actions: Array, navigation_actions: Array) -> Array:
	if is_revealing():
		return [{
			"label": "全文表示",
			"cmd": "story_reveal",
			"arg": "",
			"disabled": false,
			"tone": "memory",
			"tooltip": "現在のページをすべて表示します。",
			"icon": "▶",
			"image_path": "",
			"icon_max_width": 0
		}]
	if not paginator.is_last_page():
		return navigation_actions
	return phase_actions + navigation_actions

func _start_page(animate: bool) -> void:
	_presentation_key = _page_key()
	_reveal_progress = 0.0
	var text_length = current_text().length()
	_visible_characters = 0 if animate and text_length > 0 else -1

func _page_key() -> String:
	return "%s:%d" % [paginator.identity, paginator.page_index]
