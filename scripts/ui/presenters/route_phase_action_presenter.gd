extends RefCounted

func build(phase: String, host) -> Array:
	match phase:
		"night_map":
			var actions = []
			for index_variant in host._available_route_indices():
				var route_index = int(index_variant)
				var node = host.state.night_nodes[route_index]
				var depth = int(node.get("depth", route_index)) + 1
				var prefix = "列%d  " % depth
				actions.append(host._action(prefix + str(node.get("label", node.get("token", "node"))), "night_node", str(route_index), false, host._tone_for_node(str(node.get("kind", "event"))), "", host._route_node_icon(node), host._route_node_image_path(node)))
			return actions
		"rest":
			var heal = host.director.rest_heal_amount()
			var hp = host.state.hp
			var recovery = "HP %d → %d（+%d）" % [hp, hp + heal, heal]
			if heal == 0:
				recovery += "　すでに全快"
			var removable = host.director.data.removable_cards(host.state.deck).size()
			var removal = "対象の%d枚から1枚を選んで削除" % removable if removable > 0 else "削除できるカードはありません"
			var reward = "候補の%d枚から1枚を選べる" % host.director.preview_reward_choice_count()
			return [
				host._option_list_action("HPを回復", recovery, "rest", "heal", "rest", "res://assets/icons/map/map_rest.png"),
				host._option_list_action("不要札の削除", removal, "rest", "delete", "danger", "res://assets/icons/shop/shop_remove_v2.png"),
				host._option_list_action("カードを補充", reward, "rest", "card", "shop", "res://assets/images/ui/ui_card_back.png")
			]
	return []
