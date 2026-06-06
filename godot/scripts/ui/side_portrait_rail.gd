extends Control
class_name SidePortraitRail

## Portraits sous la carte événement (colonne droite) : 3 adversaires + joueur.

const PORTRAIT_SIZE := Vector2(100, 124)

var _opponent_popup: OpponentDetailPopup
var _detail_provider: Callable
var _opponent_slots: Array[Dictionary] = []
var _player_slot: Dictionary = {}
var _root_vbox: VBoxContainer


func setup(popup: OpponentDetailPopup, detail_provider: Callable) -> void:
	_opponent_popup = popup
	_detail_provider = detail_provider
	refresh_portraits()


func refresh_portraits() -> void:
	for slot in _opponent_slots:
		_apply_portrait(slot, str(slot.get("player_name", "")))
	if not _player_slot.is_empty():
		_apply_portrait(_player_slot, UiConstants.RUN_PLAYER_NAME)


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if get_child_count() == 0:
		_build()


func _build() -> void:
	_root_vbox = VBoxContainer.new()
	_root_vbox.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_root_vbox.add_theme_constant_override("separation", 8)
	_root_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root_vbox)

	for player_name in UiConstants.SIDE_RAIL_OPPONENT_ORDER:
		var slot := _make_portrait_slot(player_name, _root_vbox)
		_opponent_slots.append(slot)

	var separator := ColorRect.new()
	separator.custom_minimum_size = Vector2(PORTRAIT_SIZE.x, 2)
	separator.color = UiConstants.color_panel_border()
	separator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root_vbox.add_child(separator)

	_player_slot = _make_portrait_slot(UiConstants.RUN_PLAYER_NAME, _root_vbox)


func _make_portrait_slot(player_name: String, parent: Control) -> Dictionary:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(column)

	var frame := PanelContainer.new()
	frame.custom_minimum_size = PORTRAIT_SIZE
	frame.mouse_filter = Control.MOUSE_FILTER_STOP
	frame.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	frame.mouse_entered.connect(func() -> void: _on_slot_hover(player_name, frame))
	frame.mouse_exited.connect(_on_slot_unhover)

	var portrait := TextureRect.new()
	portrait.custom_minimum_size = PORTRAIT_SIZE
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(portrait)
	column.add_child(frame)

	var name_label := Label.new()
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.custom_minimum_size.x = PORTRAIT_SIZE.x
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.add_theme_font_size_override("font_size", 11)
	name_label.add_theme_color_override("font_color", UiConstants.color_text_on_background())
	name_label.text = UiConstants.seat_display_name(player_name)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(name_label)

	var slot := {
		"player_name": player_name,
		"frame": frame,
		"portrait": portrait,
		"name_label": name_label,
	}
	_apply_portrait(slot, player_name)
	return slot


func _apply_portrait(slot: Dictionary, player_name: String) -> void:
	var portrait: TextureRect = slot["portrait"]
	var frame: PanelContainer = slot["frame"]
	var name_label: Label = slot["name_label"]
	if name_label != null and not player_name.is_empty():
		name_label.text = UiConstants.seat_display_name(player_name)
		name_label.add_theme_color_override("font_color", UiConstants.color_text_on_background())

	var texture := UiConstants.portrait_texture_for(player_name)
	if texture == null:
		var path := UiConstants.portrait_path_for(player_name)
		if not path.is_empty() and ResourceLoader.exists(path):
			texture = load(path) as Texture2D

	if texture != null and portrait != null:
		portrait.texture = texture
		frame.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	elif portrait != null and frame != null:
		portrait.texture = null
		frame.add_theme_stylebox_override("panel", UiConstants.make_placeholder_style())


func _on_slot_hover(player_name: String, frame: PanelContainer) -> void:
	if _opponent_popup == null or player_name.is_empty():
		return
	var detail: Dictionary = {}
	if _detail_provider.is_valid():
		detail = _detail_provider.call(player_name)
	var portrait := frame.get_child(0) as TextureRect
	var texture := portrait.texture if portrait != null else null
	_opponent_popup.show_for(
		UiConstants.seat_display_name(player_name),
		detail,
		texture,
		player_name == UiConstants.RUN_PLAYER_NAME
	)


func _on_slot_unhover() -> void:
	if _opponent_popup != null:
		_opponent_popup.hide_popup()
