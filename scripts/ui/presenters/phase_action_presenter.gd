extends RefCounted

const StoryPresenter = preload("res://scripts/ui/presenters/story_phase_action_presenter.gd")
const DayPresenter = preload("res://scripts/ui/presenters/day_phase_action_presenter.gd")
const RoutePresenter = preload("res://scripts/ui/presenters/route_phase_action_presenter.gd")
const BattlePresenter = preload("res://scripts/ui/presenters/battle_phase_action_presenter.gd")
const RewardPresenter = preload("res://scripts/ui/presenters/reward_phase_action_presenter.gd")

var presenters = {
	"story": StoryPresenter.new(),
	"day": DayPresenter.new(),
	"route": RoutePresenter.new(),
	"battle": BattlePresenter.new(),
	"reward": RewardPresenter.new()
}

func build(host) -> Array:
	if host == null or host.state == null:
		return []
	var owner = owner_for(str(host.state.phase))
	if owner == "":
		return []
	return presenters[owner].build(str(host.state.phase), host)

func owner_for(phase: String) -> String:
	if phase in ["event", "final_choice", "memory_choice", "ended"]:
		return "story"
	if phase in ["day", "shop"]:
		return "day"
	if phase in ["night_map", "rest"]:
		return "route"
	if phase == "battle":
		return "battle"
	if phase in ["card_reward", "relic_reward", "card_delete", "card_upgrade"]:
		return "reward"
	return ""
