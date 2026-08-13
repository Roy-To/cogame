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
			return [
				host._option_list_action("休憩コマンド", "最大HPの30%回復", "rest", "heal", "rest", "res://assets/icons/map/map_rest.png"),
				host._option_list_action("不要札の削除", "不要札を1枚消す", "rest", "delete", "danger", "res://assets/icons/shop/shop_remove_v2.png"),
				host._option_list_action("報酬コマンド", "カード3択を見る", "rest", "card", "shop", "res://assets/images/ui/ui_card_back.png")
			]
	return []
