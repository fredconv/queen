class_name RunModifierOverlay
extends CanvasLayer

## Overlay choix modificateur de run (1/3) — miroir shop_overlay.

signal input_action(action: Dictionary)
signal relic_tooltip_show(relic_name: String, description: String)
signal relic_tooltip_hide()

const RELIC_WIDGET_SCENE := preload("res://scenes/relic_widget.tscn")

var _dimmer: ColorRect
var _center: CenterContainer
var _bg_panel: Control
var _bg_texture: TextureRect
var _slot: Control
var _strip: HBoxContainer
var _title: Label


func _ready() -> void:
	layer = 61
	visible = false
	_build_overlay()
	if not get_viewport().size_changed.is_connected(_on_viewport_resized):
		get_viewport().size_changed.connect(_on_viewport_resized)


func _build_overlay() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_dimmer = ColorRect.new()
	_dimmer.name = "RunModifierDimmer"
	_dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dimmer.color = Color(0.0, 0.0, 0.0, UiConstants.SHOP_DIMMER_ALPHA)
	_dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_dimmer)

	_center = CenterContainer.new()
	_center.name = "RunModifierCenter"
	_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_center)

	_bg_panel = Control.new()
	_bg_panel.name = "RunModifierBgPanel"
	_bg_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center.add_child(_bg_panel)

	_bg_texture = TextureRect.new()
	_bg_texture.name = "RunModifierBackground"
	_bg_texture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_texture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_texture.stretch_mode = TextureRect.STRETCH_SCALE
	_bg_texture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if ResourceLoader.exists(UiConstants.shop_background_path()):
		_bg_texture.texture = load(UiConstants.shop_background_path())
	_bg_panel.add_child(_bg_texture)

	_slot = Control.new()
	_slot.name = "RunModifierSlot"
	_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_panel.add_child(_slot)

	var slot_vbox := VBoxContainer.new()
	slot_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	slot_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	slot_vbox.add_theme_constant_override("separation", 10)
	slot_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slot.add_child(slot_vbox)

	_title = Label.new()
	_title.name = "RunModifierTitle"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_color_override("font_color", UiConstants.color_shop_feedback())
	_title.add_theme_font_size_override("font_size", 22)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot_vbox.add_child(_title)

	_strip = HBoxContainer.new()
	_strip.name = "RunModifierStrip"
	_strip.alignment = BoxContainer.ALIGNMENT_CENTER
	_strip.add_theme_constant_override("separation", 22)
	_strip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	slot_vbox.add_child(_strip)

	_apply_slot_anchors()


func _on_viewport_resized() -> void:
	if visible:
		_layout_panel()


func _apply_slot_anchors() -> void:
	if not is_instance_valid(_slot):
		return
	_slot.anchor_left = UiConstants.SHOP_SLOT_RECT.position.x
	_slot.anchor_top = UiConstants.SHOP_SLOT_RECT.position.y
	_slot.anchor_right = UiConstants.SHOP_SLOT_RECT.position.x + UiConstants.SHOP_SLOT_RECT.size.x
	_slot.anchor_bottom = UiConstants.SHOP_SLOT_RECT.position.y + UiConstants.SHOP_SLOT_RECT.size.y
	_slot.offset_left = 0
	_slot.offset_top = 0
	_slot.offset_right = 0
	_slot.offset_bottom = 0


func _layout_panel() -> void:
	if not is_instance_valid(_bg_panel):
		return
	var viewport_size := get_viewport().get_visible_rect().size
	var scale := minf(
		viewport_size.x * UiConstants.SHOP_BG_VIEWPORT_FILL / UiConstants.shop_bg_texture_size().x,
		viewport_size.y * UiConstants.SHOP_BG_VIEWPORT_FILL / UiConstants.shop_bg_texture_size().y
	)
	var display_size := UiConstants.shop_bg_texture_size() * scale
	_bg_panel.custom_minimum_size = display_size
	_bg_panel.size = display_size


func show_run_modifier(payload: Dictionary) -> void:
	if not is_instance_valid(_strip):
		return
	hide_run_modifier()
	_title.text = I18n.tr_key("ui.run_modifier.title")
	var options: Array = payload.get("options", [])
	for option_data in options:
		if typeof(option_data) != TYPE_DICTIONARY:
			continue
		var option_index := int(option_data.get("index", 0))
		var option_name := str(option_data.get("name", "?"))
		var option_desc := str(option_data.get("description", ""))
		_strip.add_child(_make_modifier_option(
			option_name,
			option_desc,
			func() -> void:
				_on_option_pressed(option_index)
		))
	var skip_btn := _make_choice_button(I18n.tr_key("ui.run_modifier.skip"), func() -> void:
		input_action.emit({"type": "skip_run_modifier"})
	)
	skip_btn.custom_minimum_size = Vector2(200, 52)
	_strip.add_child(skip_btn)
	_layout_panel()
	visible = true


func hide_run_modifier() -> void:
	visible = false
	if not is_instance_valid(_strip):
		return
	for child in _strip.get_children():
		_strip.remove_child(child)
		child.queue_free()


func set_strip_locked(locked: bool) -> void:
	if is_instance_valid(_strip):
		_set_buttons_disabled_recursive(_strip, locked)


func _on_option_pressed(option_index: int) -> void:
	input_action.emit({"type": "choose_run_modifier_option", "option": option_index})


func _make_modifier_option(
	modifier_name: String,
	description: String,
	callback: Callable
) -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	column.size_flags_vertical = Control.SIZE_SHRINK_BEGIN

	var card_button := Button.new()
	card_button.flat = true
	card_button.focus_mode = Control.FOCUS_NONE
	card_button.custom_minimum_size = UiConstants.SHOP_RELIC_SIZE
	card_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty_style := SpriteUI.make_transparent_button_style()
	card_button.add_theme_stylebox_override("normal", empty_style)
	card_button.add_theme_stylebox_override("hover", empty_style.duplicate())
	card_button.add_theme_stylebox_override("pressed", empty_style.duplicate())
	card_button.add_theme_stylebox_override("disabled", empty_style.duplicate())
	card_button.add_theme_stylebox_override("focus", empty_style.duplicate())

	var card := RELIC_WIDGET_SCENE.instantiate() as RelicWidget
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_button.add_child(card)
	card.configure_for_anchor_parent()
	card.set_display_size(UiConstants.SHOP_RELIC_SIZE)
	card.set_relic_name(modifier_name)
	card.set_description(description)
	card.set_playable(true)

	card_button.pressed.connect(callback)
	card_button.mouse_entered.connect(func() -> void:
		_set_card_lift(card, true)
		card.set_hover_border(true)
		relic_tooltip_show.emit(modifier_name, description)
	)
	card_button.mouse_exited.connect(func() -> void:
		_set_card_lift(card, false)
		card.set_hover_border(false)
		relic_tooltip_hide.emit()
	)
	column.add_child(card_button)
	return column


func _make_choice_button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(160, 44)
	button.clip_text = true
	button.pressed.connect(callback)
	SpriteUI.apply_button_styles(button)
	return button


func _set_card_lift(card: Control, lifted: bool) -> void:
	if not is_instance_valid(card):
		return
	if card.has_meta("lift_tween"):
		var previous: Variant = card.get_meta("lift_tween")
		if previous is Tween and (previous as Tween).is_valid():
			(previous as Tween).kill()
	var target_y := -UiConstants.CARD_HOVER_LIFT_PX if lifted else 0.0
	var tween := card.create_tween()
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(card, "position:y", target_y, UiConstants.CARD_HOVER_TWEEN_SEC)
	card.set_meta("lift_tween", tween)


func _set_buttons_disabled_recursive(node: Node, locked: bool) -> void:
	for child in node.get_children():
		if child is Button:
			(child as Button).disabled = locked
		elif child is Container:
			_set_buttons_disabled_recursive(child, locked)
