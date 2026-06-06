class_name RunEndOverlay
extends Control

## Overlay fin de run sur le feutre (PR Run End).

signal menu_pressed
signal new_run_pressed

var _dimmer: ColorRect
var _stats_container: VBoxContainer
var _end_reason_label: Label
var _menu_button: Button
var _new_run_button: Button
var _active := false


func _ready() -> void:
	name = "RunEndOverlay"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 45
	_build_ui()


func _build_ui() -> void:
	_dimmer = ColorRect.new()
	_dimmer.name = "RunEndDimmer"
	_dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dimmer.color = Color(0.0, 0.0, 0.0, UiConstants.ROUND_END_DIMMER_ALPHA)
	_dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dimmer)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var content := VBoxContainer.new()
	content.name = "RunEndContent"
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 14)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(content)

	var title := Label.new()
	title.name = "RunEndTitle"
	title.text = I18n.tr_key("ui.run_end.title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", UiConstants.color_round_end_title())
	title.add_theme_font_size_override("font_size", 26)
	content.add_child(title)

	_stats_container = VBoxContainer.new()
	_stats_container.name = "RunEndStats"
	_stats_container.alignment = BoxContainer.ALIGNMENT_CENTER
	_stats_container.add_theme_constant_override("separation", 6)
	content.add_child(_stats_container)

	_end_reason_label = Label.new()
	_end_reason_label.name = "RunEndReason"
	_end_reason_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_reason_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_end_reason_label.custom_minimum_size = Vector2(480, 0)
	_end_reason_label.add_theme_color_override("font_color", UiConstants.color_round_end_quote())
	_end_reason_label.add_theme_font_size_override("font_size", 18)
	content.add_child(_end_reason_label)

	var buttons := HBoxContainer.new()
	buttons.name = "RunEndButtons"
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	content.add_child(buttons)

	_menu_button = Button.new()
	_menu_button.name = "RunEndMenu"
	_menu_button.text = I18n.tr_key("ui.run_end.menu")
	_menu_button.custom_minimum_size = Vector2(200, 0)
	SpriteUI.apply_button_styles(_menu_button)
	_menu_button.pressed.connect(func() -> void: menu_pressed.emit())
	buttons.add_child(_menu_button)

	_new_run_button = Button.new()
	_new_run_button.name = "RunEndNewRun"
	_new_run_button.text = I18n.tr_key("ui.run_end.new_run")
	_new_run_button.custom_minimum_size = Vector2(200, 0)
	SpriteUI.apply_button_styles(_new_run_button)
	_new_run_button.pressed.connect(func() -> void: new_run_pressed.emit())
	buttons.add_child(_new_run_button)


func is_active() -> bool:
	return _active


func show_overlay(payload: Dictionary, bridge_ready: bool) -> void:
	if not is_instance_valid(_stats_container):
		return
	hide_overlay()
	_populate_stats(payload)
	_end_reason_label.text = _format_end_reason(str(payload.get("end_reason", "")))
	_new_run_button.visible = bridge_ready
	_new_run_button.disabled = not bridge_ready
	_active = true
	visible = true


func hide_overlay() -> void:
	_active = false
	visible = false
	if is_instance_valid(_stats_container):
		for child in _stats_container.get_children():
			_stats_container.remove_child(child)
			child.queue_free()


func _populate_stats(payload: Dictionary) -> void:
	_add_stat_line(
		I18n.tr_key("ui.run_end.rounds_survived"),
		str(payload.get("rounds_survived", "?"))
	)
	_add_stat_line(
		I18n.tr_key("ui.run_end.final_resilience"),
		str(payload.get("final_resilience", "?"))
	)
	_add_stat_line(
		I18n.tr_key("ui.run_end.total_gold"),
		str(payload.get("total_gold", "?"))
	)
	_add_stat_line(
		I18n.tr_key("ui.run_end.relic_count"),
		str(payload.get("relic_count", "?"))
	)


func _add_stat_line(label_text: String, value_text: String) -> void:
	var row := Label.new()
	row.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_theme_color_override("font_color", UiConstants.color_text())
	row.add_theme_font_size_override("font_size", 16)
	row.text = "%s : %s" % [label_text, value_text]
	_stats_container.add_child(row)


func _format_end_reason(end_reason: String) -> String:
	var key := "ui.run_end.end_reason.%s" % end_reason
	if I18n.has_key(key):
		return I18n.tr_key(key)
	return I18n.tr_key("ui.run_end.end_reason.unknown")
