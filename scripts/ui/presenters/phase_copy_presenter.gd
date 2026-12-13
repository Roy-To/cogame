extends RefCounted

const PhaseRegistry = preload("res://scripts/core/phase_registry.gd")

func supports_phase(phase: String) -> bool:
	return PhaseRegistry.has_phase(phase)

func title(phase: String, host) -> String:
	if phase == "shop" and host != null and host._is_loop2_plus():
		return "Record Notes"
	return PhaseRegistry.title(phase)

func scene_detail(host) -> String:
	if host == null or host.state == null:
		return ""
	match str(host.state.phase):
		"day":
			if host._is_tutorial_loop():
				return "1周目は導線を少し絞っている。本棚は Day2、記録ノートは Day3 で解放。"
			if host._is_loop2_plus():
				return "病室と病棟で昼を過ごす。昼の行動は 2 回までで、同じ行動はその日は選べない。"
			return "昼の行動は 2 回まで。同じ行動はその日は選べない。"
		"night_map":
			if host._is_tutorial_loop():
				return "1周目の夜は短めの分岐ルート。2周目以降は同系統の構成で少し長くなる。"
			return "開いているノードから次の進路を選ぶ。金枠が現在の候補で、ルート図から直接押せる。"
		"rest":
			return "小休止。回復、削除、カード補充のいずれかを行う。"
		"battle":
			return host.director.status_text() if host.director != null else ""
		"shop":
			if host._is_loop2_plus():
				return "記録ノートを開いてデッキを整理する。MP を使ってカード、削除、強化、レリックを扱える。"
			return "MP を使ってカード購入、削除、強化、レリック購入ができる。"
		"relic_reward":
			return "レリックは取得するまで選び直せる。"
		"memory_choice":
			return host._memory_choice_detail_text()
		"ended":
			return host._ending_result_detail()
	return str(host.state.last_message)

func action_hint(host) -> String:
	if host == null or host.state == null:
		return ""
	match str(host.state.phase):
		"event":
			if host.input_mode_manager.uses_focus_navigation():
				return ""
			if host.story_renderer.is_revealing():
				return "「全文表示」でこのページを最後まで読めます。"
			if host.story_paginator.has_next():
				return "「次のページへ」で続きを読めます。"
			if host.state.current_event.get("choices", []).size() > 1:
				return "選択肢にカーソルを合わせると、結果を確認できます。"
			return "下のボタンで物語を進めます。"
		"day":
			if host._is_portrait_mock_view():
				return "残り行動 %d回　｜　地図か一覧から選択" % host.state.day_actions_left
			if host._is_tutorial_loop():
				return "残り昼行動 %d。1周目は導線を絞っている。本棚は Day2、記録ノートは Day3 で解放。" % host.state.day_actions_left
			if host._is_loop2_plus():
				return "残り昼行動 %d。病棟散策、休息、病棟の手伝い、記録ノート、談話室の本棚から 2 つ選ぶ。" % host.state.day_actions_left
			return "残り昼行動 %d。重複した行動はその日は選べない。" % host.state.day_actions_left
		"night_map":
			if host._is_tutorial_loop():
				return "1周目も分岐あり。2周目以降は同じ系統のマスで 1 列ぶん長くなる。"
			return "金枠のノードが現在の分岐候補。左のルート図を直接押すか、下の候補ボタンから進める。"
		"rest":
			return "選べるのは1つ。削除をやめたり、カードを見送ったりしても小休止は終了します。"
		"battle":
			if not host.card_forecast.enemy_hint.is_empty():
				return host.card_forecast.enemy_hint
			if not host._is_portrait_mock_view() and not host._use_landscape_pixel_battle():
				if host.input_mode_manager.uses_focus_navigation():
					return ""
				return "敵を選び、手札をクリックして使用。カードにカーソルを合わせると結果を予測します。"
			if host._debug_tools_available():
				return "カードをドラッグ。敵対象は敵へ、自分対象は下のメッセージ欄へ。上部の『敵を一撃で倒す』で選択中の敵を倒せる。"
			return "カードをドラッグ。攻撃・弱体は敵へ、ガード・回復・パワーは下のメッセージ欄へドロップする。"
		"shop":
			return "カードやレリックを選ぶと、効果と残りMPを確認してから購入できる。"
		"card_reward":
			if host._is_portrait_mock_view():
				return "候補を拡大して、取得か見送りを選ぶ。"
			return "候補を押すと拡大表示。内容を確認してから取得するか、見送る。"
		"relic_reward":
			return host.director.narrative_text()
		"memory_choice":
			return "ボス勝利後の分岐。封じると安定、触れると伸びるが逆流しやすい。"
	return "画面下のボタンから現在フェーズの処理を進める。"
