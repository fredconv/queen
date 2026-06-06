extends CanvasLayer
class_name RelicFeedback

const COLOR_GOLD := Color("#E8C97A")
const COLOR_ACQUIRE := Color("#7FD4A0")
const FLOAT_SEC := 2.4
const RISE_PX := 52.0

var _label: Label
var _tween: Tween


func _ready() -> void:
	layer = 55
	_build()


func _build() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_label.anchor_left = 0.5
	_label.anchor_right = 0.5
	_label.offset_left = -280.0
	_label.offset_right = 280.0
	_label.offset_top = 140.0
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_font_size_override("font_size", 22)
	_label.add_theme_color_override("font_color", COLOR_GOLD)
	_label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08, 1.0))
	_label.add_theme_constant_override("outline_size", 3)
	_label.visible = false
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_label)


func show_message(text: String, color: Color = COLOR_GOLD) -> void:
	if text.is_empty():
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_label.text = text
	_label.add_theme_color_override("font_color", color)
	_label.modulate = Color(1.0, 1.0, 1.0, 1.0)
	_label.position.y = 0.0
	_label.visible = true
	_tween = _label.create_tween()
	_tween.set_parallel(true)
	_tween.tween_property(_label, "position:y", -RISE_PX, FLOAT_SEC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_label, "modulate:a", 0.0, FLOAT_SEC).set_delay(FLOAT_SEC * 0.45)
	_tween.chain().tween_callback(func() -> void:
		if is_instance_valid(_label):
			_label.visible = false
			_label.modulate.a = 1.0
			_label.position.y = 0.0
	)


func show_relic_effect(relic_name: String, message: String, gold_gained: int = 0) -> void:
	var line := message
	if line.is_empty() and gold_gained > 0:
		line = "+%d Or" % gold_gained
	if relic_name.is_empty():
		show_message(line)
		return
	show_message("%s · %s" % [relic_name, line])


func show_acquired(relic_name: String) -> void:
	show_message("Relique acquise · %s" % relic_name, COLOR_ACQUIRE)
