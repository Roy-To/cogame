extends RefCounted

var host
var replacing_run := false
var config_origin: Control
var config_scroll: ScrollContainer
var achievements_scroll: ScrollContainer

func _init(scene) -> void:
	host = scene

func bind() -> void:
	for panel in [host.title_overlay, host.run_mode_prompt_panel, host.delete_confirm_panel, host.tutorial_prompt_panel, host.achievements_overlay, host.config_overlay, host.tutorial_overlay]:
		panel.visibility_changed.connect(_visibility_changed.bind(panel))

func active_panel() -> Control:
	if host.config_overlay.is_visible_in_tree():
		return host.config_tutorial_skip_confirm_panel if host.config_tutorial_skip_confirm_panel.visible else host.config_panel
	if host.tutorial_overlay.is_visible_in_tree():
		return host.tutorial_overlay
	if host.title_overlay.is_visible_in_tree():
		for panel in [host.achievements_overlay, host.delete_confirm_panel, host.tutorial_prompt_panel, host.run_mode_prompt_panel]:
			if panel.visible:
				return panel
		return host.title_button_row
	return null

func _visibility_changed(panel: Control) -> void:
	if not host.is_inside_tree():
		return
	var current = active_panel()
	# The title prompts grow over the row at large text sizes. Remove its
	# buttons from both pointer hit testing and keyboard focus until closed.
	var prompt = current in [host.run_mode_prompt_panel, host.delete_confirm_panel, host.tutorial_prompt_panel]
	host.title_button_row.visible = not prompt
	if prompt:
		host.title_status_label.hide()
	if panel == host.config_overlay and panel.is_visible_in_tree():
		config_origin = host.get_viewport().gui_get_focus_owner()
		config_scroll.scroll_vertical = 0
	if panel == host.achievements_overlay and panel.is_visible_in_tree():
		achievements_scroll.scroll_vertical = 0
	if not host.input_mode_manager.uses_focus_navigation():
		return
	if not panel.is_visible_in_tree():
		var origin: Control
		if panel == host.config_overlay:
			origin = config_origin if host.session_active else host.title_quick_config_button
		elif panel == host.achievements_overlay:
			origin = host.title_achievements_button
		elif panel in [host.run_mode_prompt_panel, host.tutorial_prompt_panel]:
			origin = host.title_quick_new_button
		if is_instance_valid(origin) and origin.is_visible_in_tree() and (current == null or current.is_ancestor_of(origin)):
			origin.grab_focus()
	# Title actions can still be disabled until the saved slot is refreshed.
	host.call_deferred("_ensure_phase_focus")

func _controls(panel: Control) -> Array:
	var result = []
	for control in panel.find_children("*", "Control", true, false):
		if not control.is_visible_in_tree() or control.focus_mode == Control.FOCUS_NONE:
			continue
		if (control is BaseButton and not control.disabled) or control is HSlider:
			result.append(control)
	return result

func _default(panel: Control, controls: Array) -> Control:
	if panel == host.title_button_row and host.title_quick_continue_button in controls:
		return host.title_quick_continue_button
	if panel == host.achievements_overlay:
		return host.achievement_buttons.front()
	if panel == host.config_tutorial_skip_confirm_panel:
		return host.config_tutorial_cancel_button
	if panel == host.delete_confirm_panel or (panel == host.run_mode_prompt_panel and replacing_run):
		return controls.back()
	return controls.front()

func ensure_focus(panel: Control) -> void:
	var controls = _controls(panel)
	if not controls.is_empty() and host.get_viewport().gui_get_focus_owner() not in controls:
		_default(panel, controls).grab_focus()
		# On first open follow_focus sees the pre-layout size of the scroll area.
		if panel == host.config_panel:
			config_scroll.set_deferred("scroll_vertical", 0)
		elif panel == host.achievements_overlay:
			achievements_scroll.set_deferred("scroll_vertical", 0)

func route(panel: Control, event: InputEvent, side: int) -> bool:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("game_cancel"):
		_cancel(panel)
		return true
	var forward = event.is_action_pressed("ui_focus_next", true, true)
	var back = event.is_action_pressed("ui_focus_prev", true)
	var accept = event.is_action_pressed("ui_accept") or event.is_action_pressed("game_confirm")
	if side < 0 and not forward and not back and not accept:
		return false
	var controls = _controls(panel)
	if controls.is_empty():
		return true
	var focused = host.get_viewport().gui_get_focus_owner()
	if focused not in controls:
		_default(panel, controls).grab_focus()
		return not accept
	# Keep native button activation, popup selection and volume adjustments.
	if accept or (focused is HSlider and side in [SIDE_LEFT, SIDE_RIGHT]):
		return false
	var index = controls.find(focused)
	var step = -1 if back or side in [SIDE_LEFT, SIDE_TOP] else 1
	if forward or back:
		index = posmod(index + step, controls.size())
	elif panel == host.achievements_overlay:
		# The close button precedes the grid. Only Up from its top row
		# should take the player there.
		var columns = host.achievements_grid.columns
		if index == 0:
			index = 1 if side == SIDE_BOTTOM else 0
		elif side in [SIDE_TOP, SIDE_BOTTOM]:
			index += step * columns
		elif (index - 1) % columns + step in range(columns):
			index += step
	else:
		index += step
	controls[clampi(index, 0, controls.size() - 1)].grab_focus()
	return true

func cancel_config() -> void:
	host.config_panel.hide()
	host.config_overlay.hide()
	if host.title_overlay.is_visible_in_tree():
		host._refresh_title_overlay()

func _cancel(panel: Control) -> void:
	if panel == host.config_tutorial_skip_confirm_panel:
		host._cancel_skip_tutorial_new_game()
	elif panel == host.config_panel:
		cancel_config()
	elif panel == host.achievements_overlay:
		host._hide_achievements_panel()
	elif panel == host.run_mode_prompt_panel:
		host._cancel_run_mode_prompt()
	elif panel == host.delete_confirm_panel:
		host._cancel_delete_slot()
	elif panel == host.tutorial_prompt_panel:
		panel.hide()
		host._refresh_title_overlay()
