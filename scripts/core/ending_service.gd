extends RefCounted

var _host_ref: WeakRef
var host:
	get:
		return _host_ref.get_ref()

func _init(run_director) -> void:
	_host_ref = weakref(run_director)

func resolve_day6_ending_or_unlock_day7() -> bool:
	if host._is_tutorial_loop():
		finish_instant_ending(str(host.data.ending_rules.get("loop1_fixed", "ed_hospital")), "六日目の夜がほどけ、白い天井が現実へつながった。")
		return false
	var plan = resolve_final_route_plan()
	var route_id = str(plan.get("route_id", ""))
	if ["true", "fiction"].has(route_id):
		host.state.final_route_id = route_id
		host.state.final_route_locked = route_id
		host.state.log_event("%sへの道が開いた。Day7へ進む。" % str(plan.get("label", route_id)))
		return true
	if route_id == "secret":
		host.state.final_route_id = route_id
		host.state.final_route_locked = route_id
		finish_instant_ending(str(plan.get("ending_id", "ed_secret_margin")), "三枚の栞が逆向きにページをめくり、夜の余白が開いた。")
		return false
	if route_id == "normal":
		host.state.final_route_id = route_id
		host.state.final_route_locked = route_id
		finish_instant_ending(str(plan.get("ending_id", "ed_normal_clear")), "六日目の夜を越え、朝を選んだ。")
		return false
	finish_instant_ending(str(plan.get("ending_id", "ed_bad2")), "六日目の夜の先で、記憶をつなぎ止められなかった。")
	return false

func finish_run(cleared: bool) -> void:
	host.state.phase = "ended"
	host.state.battle = {}
	var ending_id = _resolve_final_ending_id(cleared)
	_apply_ending(ending_id, "クリア" if cleared else "敗北")

func finish_instant_ending(ending_id: String, message: String) -> void:
	host.state.phase = "ended"
	host.state.battle = {}
	if message != "":
		host.state.log_event(message)
	_apply_ending(ending_id, "終幕")

func _apply_ending(ending_id: String, result_label: String) -> void:
	# Day 6 decisions have already used the cumulative count. A completed
	# run cannot resolve any remaining reservations.
	host.state.pending_backflow_count = 0
	var ending_info = host._ensure_dict(host.data.ending_texts.get(ending_id, {}))
	host.state.ending_id = ending_id
	host.state.ending_title = str(ending_info.get("title", "Ending"))
	host.state.ending_text = host.data.load_res_text(str(ending_info.get("text_file", ""))).replace("{PLAYER}", "彼女")
	if host.state.ending_text == "":
		host.state.ending_text = "エンディング本文が見つからなかった。"
	host.state.log_event("%s / %s" % [result_label, host.state.ending_title])
	_record_ending_profile(ending_id)
	host.save_run()

func _record_ending_profile(ending_id: String) -> void:
	if ending_id == "":
		return
	if ending_id == str(host.data.ending_rules.get("loop1_fixed", "ed_hospital")):
		host.tutorial_cleared = true
	if not host.seen_endings.has(ending_id):
		host.seen_endings.append(ending_id)
	record_run_history(ending_id)
	host.statistics = host._ensure_statistics(host.statistics)
	host.statistics["total_runs"] = int(host.statistics.get("total_runs", 0)) + 1
	match ending_id:
		"ed_hospital":
			host.statistics["hospital_clear_count"] = int(host.statistics.get("hospital_clear_count", 0)) + 1
		"ed_true_clear":
			host.statistics["true_clear_count"] = int(host.statistics.get("true_clear_count", 0)) + 1
		"ed_normal_clear":
			host.statistics["normal_clear_count"] = int(host.statistics.get("normal_clear_count", 0)) + 1
		"ed_fiction_clear":
			host.statistics["fiction_clear_count"] = int(host.statistics.get("fiction_clear_count", 0)) + 1
		"ed_secret_margin":
			host.statistics["secret_clear_count"] = int(host.statistics.get("secret_clear_count", 0)) + 1
		_:
			if ending_id.begins_with("ed_bad") or ending_id.ends_with("_fail") or ending_id == "ed_midrun_break":
				host.statistics["bad_count"] = int(host.statistics.get("bad_count", 0)) + 1

func record_run_history(ending_id: String) -> void:
	if host.state == null:
		return
	var story_seconds = 0.0
	for phase_id in ["event", "memory_choice", "final_choice", "card_reward", "relic_reward"]:
		story_seconds += float(host.state.phase_play_seconds.get(phase_id, 0.0))
	var group = "tutorial" if host.state.loop_index <= 1 else "loop2" if host.state.loop_index == 2 else "loop3_plus"
	host.run_history.append({
		"loop_index": host.state.loop_index,
		"run_mode": host.state.run_mode,
		"group": group,
		"ending_id": ending_id,
		"ending_title": host.state.ending_title,
		"active_play_seconds": host.state.active_play_seconds,
		"battle_seconds": float(host.state.phase_play_seconds.get("battle", 0.0)),
		"story_seconds": story_seconds,
		"battle_count": host.state.run_battle_count,
		"retire_count": host.state.retire_count,
		"battle_kinds": host.state.run_battle_kinds.duplicate(true),
		"completed_at_unix": int(Time.get_unix_time_from_system())
	})
	while host.run_history.size() > 100:
		host.run_history.remove_at(0)

func _resolve_final_ending_id(cleared: bool) -> String:
	if host._is_tutorial_loop():
		return str(host.data.ending_rules.get("loop1_fixed", "ed_hospital"))
	var routes = host._ensure_dict(host.data.ending_rules.get("routes", {}))
	var route_key = host.state.final_route_locked if host.state.final_route_locked != "" else host.state.final_route_id
	var route = host._ensure_dict(routes.get(route_key, {}))
	if route.is_empty():
		return str(host.data.ending_rules.get("fallback_ending", "ed_normal_clear"))
	return str(route.get("win_ending" if cleared else "loss_ending", host.data.ending_rules.get("fallback_ending", "ed_normal_clear")))

func resolve_final_route_plan() -> Dictionary:
	if host._is_tutorial_loop():
		return {
			"ending_id": str(host.data.ending_rules.get("loop1_fixed", "ed_hospital")),
			"label": "白い天井"
		}
	var rules = host.data.ending_rules
	var distortion_rules = host._ensure_dict(rules.get("distortion", {}))
	var backflow_rules = host._ensure_dict(rules.get("backflow", {}))
	var routes = host._ensure_dict(rules.get("routes", {}))
	var instant_endings = host._ensure_dict(rules.get("instant_endings", {}))
	var distortion = host.state.distortion
	var backflow_count = host.state.backflow_total_count
	var reality_max = int(distortion_rules.get("reality_max", 5))
	var gray_max = int(distortion_rules.get("gray_max", 9))
	var fiction_min = int(distortion_rules.get("fiction_min", 10))
	if host.state.retire_count >= 3 and distortion < fiction_min:
		var bad1 = host._ensure_dict(instant_endings.get("bad1", {}))
		return {
			"ending_id": str(bad1.get("ending", "ed_bad1")),
			"label": str(bad1.get("label", "沈む前に"))
		}
	var secret = host._ensure_dict(rules.get("secret_ending", {}))
	var secret_books = host._ensure_array(secret.get("required_books", []))
	var has_secret_books = not secret_books.is_empty()
	for book_id_variant in secret_books:
		if not host.state.completed_books.has(str(book_id_variant)):
			has_secret_books = false
			break
	if has_secret_books and distortion >= int(secret.get("distortion_min", 12)) and backflow_count >= int(secret.get("backflow_min", 25)):
		return {
			"route_id": "secret",
			"ending_id": str(secret.get("ending", "ed_secret_margin")),
			"label": str(secret.get("label", "余白の外"))
		}
	if backflow_count >= int(backflow_rules.get("bad_min", 25)):
		var overflow_bad = host._ensure_dict(instant_endings.get("bad2", {}))
		return {
			"ending_id": str(overflow_bad.get("ending", "ed_bad2")),
			"label": str(overflow_bad.get("label", "届かなかった結末"))
		}
	if distortion <= reality_max:
		var true_route = host._ensure_dict(routes.get("true", {}))
		if host.state.retire_count <= int(true_route.get("retire_max", 0)) and backflow_count <= int(true_route.get("backflow_max", 7)) and host.state.touch_count >= int(true_route.get("touch_min", 2)) and bool(host.state.flags.get("run_book_key_complete", false)):
			return {
				"route_id": "true",
				"label": str(true_route.get("label", "記憶の本体")),
				"boss_id": str(true_route.get("boss_id", ""))
			}
	var fiction = host._ensure_dict(routes.get("fiction", {}))
	if host.state.retire_count >= 0 and host.state.retire_count <= int(fiction.get("retire_max", 3)) and distortion >= fiction_min:
		if backflow_count <= int(fiction.get("backflow_max", 24)):
			return {
				"route_id": "fiction",
				"label": str(fiction.get("label", "理想の世界")),
				"boss_id": str(fiction.get("boss_id", ""))
			}
	var normal = host._ensure_dict(routes.get("normal", {}))
	if host.state.retire_count >= 0 and host.state.retire_count <= int(normal.get("retire_max", 2)) and distortion <= gray_max:
		if backflow_count <= int(normal.get("backflow_max", 14)):
			return {
				"route_id": "normal",
				"label": str(normal.get("label", "曖昧な自分")),
				"ending_id": str(normal.get("ending", "ed_normal_clear"))
			}
	var bad2 = host._ensure_dict(instant_endings.get("bad2", {}))
	return {
		"ending_id": str(bad2.get("ending", "ed_bad2")),
		"label": str(bad2.get("label", "届かなかった結末"))
	}

func enter_finale() -> void:
	if host._is_tutorial_loop():
		host.state.final_route_id = ""
		finish_instant_ending(str(host.data.ending_rules.get("loop1_fixed", "ed_hospital")), "最後の扉の前で、白い光景が現実へつながった。")
		return
	var plan = resolve_final_route_plan()
	if host.state.final_route_locked in ["true", "fiction"]:
		var locked_rule = host._ensure_dict(host._ensure_dict(host.data.ending_rules.get("routes", {})).get(host.state.final_route_locked, {}))
		plan = {
			"route_id": host.state.final_route_locked,
			"label": str(locked_rule.get("label", host.state.final_route_locked)),
			"boss_id": str(locked_rule.get("boss_id", ""))
		}
	var route_id = str(plan.get("route_id", ""))
	host.state.final_route_id = route_id
	host.state.final_route_locked = route_id
	if route_id == "":
		finish_instant_ending(str(plan.get("ending_id", host.data.ending_rules.get("fallback_ending", "ed_normal_clear"))), "Day7の底で、形になる前に夜が崩れた。")
		return
	host.state.log_event(final_prelude_text(route_id))
	host.state.log_event("Day7の底で、最後の相手が形を取る。")
	var enemy = host.data.final_boss(route_id)
	if route_id == "normal":
		enemy = host.encounter_builder.configure_normal_final_boss(enemy)
	elif route_id == "true":
		enemy = host.encounter_builder.configure_true_final_boss(enemy)
	var template_id = "final_%s_formation" % route_id
	var enemies = host.encounter_builder.build_battle_enemies_from_template("final", template_id, {str(enemy.get("id", "")): enemy})
	if enemies.is_empty():
		host.encounter_builder.start_battle("final", enemy)
		return
	host.encounter_builder.start_battle_with_enemies("final", enemies, template_id)

func rule_matches(rule: Dictionary) -> bool:
	if rule.has("when_all"):
		return host._conditions_all_true(host._ensure_array(rule.get("when_all", [])))
	if rule.has("when_any"):
		return host._conditions_any_true(host._ensure_array(rule.get("when_any", [])))
	return bool(rule.get("default", false))

func is_true_ready() -> bool:
	return resolve_final_route_plan().get("route_id", "") == "true"

func final_prelude_text(route_id: String) -> String:
	match route_id:
		"true":
			return "\n".join([
				"白い扉の前に立っている。",
				"向こう側から、名前を呼ぶ声がする。",
				"",
				"逃げなかった記憶だけが、手の中で鍵の形をしている。",
				"開ければ、もう戻れない。",
				"それでも、ここまで来たのは、そのためだった。"
			])
		"normal":
			return "\n".join([
				"朝の光が、薄く差している。",
				"扉はまだ閉じている。",
				"名前も、教室も、白い部屋も、すべてが曖昧なままだ。",
				"",
				"けれど、足は動く。",
				"全部を思い出せなくても、今日を越えることはできる。"
			])
		"fiction":
			return "\n".join([
				"街は完成している。",
				"窓の灯りは温かく、道は迷わず、誰も責めない。",
				"",
				"遠くで白い部屋の気配がした。",
				"けれど、その輪郭はすぐにほどけて、街の光へ溶けていく。",
				"",
				"ここが本当なら、もう苦しまなくていい。"
			])
	return "最後の扉の前に立っている。"
