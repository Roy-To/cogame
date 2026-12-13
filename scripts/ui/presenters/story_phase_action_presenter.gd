extends RefCounted

const EventForecast = preload("res://scripts/ui/event_forecast.gd")

func build(phase: String, host) -> Array:
	match phase:
		"event":
			var event_actions = []
			for i in range(host.state.current_event.get("choices", []).size()):
				var choice = host.state.current_event.get("choices", [])[i]
				var completed_book = host._event_choice_is_completed_book(choice)
				var forecast = EventForecast.predict(host, choice)
				var label = host._event_choice_label(choice, forecast.summary)
				var icon = host._event_choice_icon(choice) if forecast.summary.is_empty() else ""
				var action = host._action(label, "event_choice", str(i), completed_book, "neutral" if completed_book else "event", host._event_choice_tooltip(choice, forecast), icon)
				action["event_card"] = forecast.card
				event_actions.append(action)
			if host.director != null and host.director.can_cancel_day_action():
				event_actions.append(host._action("昼行動選択に戻る", "cancel_day_action", "", false, "neutral", "この昼行動を取り消し、行動回数を戻します。", "戻"))
			return event_actions
		"final_choice":
			return [
				host._action("見る\n扉の先を受け入れる", "final", "see", false, "memory", "", "扉"),
				host._action("閉じる\n夜明けを見ないで進む", "final", "close", false, "danger", "", "閉")
			]
		"memory_choice":
			return [
				host._action(host._memory_action_label("seal"), "memory", "seal", false, "rest", "", "封", "res://assets/icons/memory/memory_seal.png", 48),
				host._action(host._memory_action_label("touch"), "memory", "touch", false, "memory", "", "触", "res://assets/icons/memory/memory_touch.png", 48),
				host._action(host._memory_action_label("write"), "memory", "write", false, "shop", "", "書", "res://assets/icons/memory/memory_write.png", 48)
			]
		"ended":
			if host.director != null and host.director.is_tutorial_run():
				return [host._action("タイトルへ戻る", "back_to_title", "", false, "memory", "", "家")]
			return [
				host._action("次のループを始める", "new_run", "", false, "memory", "", "↻"),
				host._action("タイトルへ戻る", "back_to_title", "", false, "neutral", "", "家")
			]
	return []
