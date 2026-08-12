extends RefCounted
class_name StoryPaginator

const DEFAULT_MAX_CHARACTERS = 180
const DEFAULT_MAX_LINES = 3

var identity = ""
var source_text = ""
var pages = [""]
var page_index = 0

func configure(new_identity: String, text: String, max_characters: int = DEFAULT_MAX_CHARACTERS, max_lines: int = DEFAULT_MAX_LINES) -> bool:
	var normalized = text.replace("\r\n", "\n").replace("\r", "\n")
	if identity == new_identity and source_text == normalized:
		page_index = clampi(page_index, 0, pages.size() - 1)
		return false
	identity = new_identity
	source_text = normalized
	pages = paginate(normalized, max_characters, max_lines)
	page_index = 0
	return true

func clear(new_identity: String = "") -> void:
	identity = new_identity
	source_text = ""
	pages = [""]
	page_index = 0

func current_text(with_progress: bool = true) -> String:
	var text = str(pages[clampi(page_index, 0, pages.size() - 1)])
	if with_progress and pages.size() > 1:
		text += "\n\n―― %d / %d ――" % [page_index + 1, pages.size()]
	return text

func has_previous() -> bool:
	return page_index > 0

func has_next() -> bool:
	return page_index + 1 < pages.size()

func is_last_page() -> bool:
	return not has_next()

func previous() -> bool:
	if not has_previous():
		return false
	page_index -= 1
	return true

func next() -> bool:
	if not has_next():
		return false
	page_index += 1
	return true

static func paginate(text: String, max_characters: int = DEFAULT_MAX_CHARACTERS, max_lines: int = DEFAULT_MAX_LINES) -> Array:
	if text == "":
		return [""]
	var segments = _line_segments(text)
	var result = []
	var current = ""
	var current_lines = 0
	for segment_variant in segments:
		var segment = str(segment_variant)
		var non_empty_line = segment.trim_suffix("\n") != ""
		var would_exceed_characters = current != "" and current.length() + segment.length() > maxi(1, max_characters)
		var would_exceed_lines = current != "" and non_empty_line and current_lines >= maxi(1, max_lines)
		if would_exceed_characters or would_exceed_lines:
			result.append(current)
			current = ""
			current_lines = 0
		current += segment
		if non_empty_line:
			current_lines += 1
	if current != "" or result.is_empty():
		result.append(current)
	return result

static func _line_segments(text: String) -> Array:
	var lines = text.split("\n", true)
	var result = []
	for index in range(lines.size()):
		var segment = str(lines[index])
		if index + 1 < lines.size():
			segment += "\n"
		result.append(segment)
	return result
