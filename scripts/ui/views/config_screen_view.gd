extends RefCounted
class_name ConfigScreenView

func refresh_labels(host) -> void:
	if host.config_master_value == null:
		return
	host.config_master_value.text = "%d" % int(host.config_master_slider.value)
	host.config_bgm_value.text = "%d" % int(host.config_bgm_slider.value)
	host.config_se_value.text = "%d" % int(host.config_se_slider.value)
	host.config_window_size_option.disabled = bool(host.config_fullscreen_option.get_selected_metadata())
	if host.config_status_label != null:
		host.config_status_label.text = "周回短縮は Loop 3 以降のみ。未読イベントと重要な初回演出は省略しません。"

func refresh_run_history(host) -> void:
	if host.config_run_history_label == null:
		return
	host.config_run_history_label.text = host.run_history_presenter.config_text(host._run_history_entries(), host._achievement_definitions())
