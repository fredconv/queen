class_name RoundEndOverlay
extends Control

## Overlay fin de manche sur le feutre (PR2).

signal continue_pressed

var _dimmer: ColorRect
var _strip: HBoxContainer
var _quote: Label
var _continue_button: Button
var _active := false


func _ready() -> void:
	name = "RoundEndOverlay"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 40
	_build_ui()


func _build_ui() -> void:
	_dimmer = ColorRect.new()
	_dimmer.name = "RoundEndDimmer"
	_dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dimmer.color = Color(0.0, 0.0, 0.0, UiConstants.ROUND_END_DIMMER_ALPHA)
	_dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dimmer)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var content := VBoxContainer.new()
	content.name = "RoundEndContent"
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 16)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(content)

	var title := Label.new()
	title.name = "RoundEndTitle"
	title.text = "Fin de manche"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", UiConstants.color_round_end_title())
	title.add_theme_font_size_override("font_size", 24)
	content.add_child(title)

	_strip = HBoxContainer.new()
	_strip.name = "RoundEndStrip"
	_strip.alignment = BoxContainer.ALIGNMENT_CENTER
	_strip.add_theme_constant_override("separation", 18)
	content.add_child(_strip)

	_quote = Label.new()
	_quote.name = "RoundEndQuote"
	_quote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quote.custom_minimum_size = Vector2(520, 0)
	_quote.add_theme_color_override("font_color", UiConstants.color_round_end_quote())
	_quote.add_theme_font_size_override("font_size", 18)
	content.add_child(_quote)

	_continue_button = Button.new()
	_continue_button.name = "RoundEndContinue"
	_continue_button.text = I18n.tr_key("ui.round_end.continue")
	_continue_button.custom_minimum_size = Vector2(220, 0)
	SpriteUI.apply_button_styles(_continue_button)
	_continue_button.pressed.connect(func() -> void: continue_pressed.emit())
	content.add_child(_continue_button)


func is_active() -> bool:
	return _active


func show_overlay(payload: Dictionary, pending_shop: bool) -> void:
	if not is_instance_valid(_strip):
		return
	hide_overlay()
	var penalties := _parse_penalties_map(payload)
	var winner_name := str(payload.get("winner_name", ""))
	if winner_name.is_empty():
		winner_name = _lowest_penalty_player(penalties)
	var winner_quote := str(payload.get("winner_quote", ""))
	if winner_quote.is_empty():
		winner_quote = ContentRegistry.get_victory_quote(winner_name)
	if winner_quote.is_empty():
		winner_quote = str(
			UiConstants.VICTORY_QUOTE_BY_NAME.get(
				winner_name, UiConstants.VICTORY_QUOTE_BY_NAME["RunPlayer"]
			)
		)

	for player_name in UiConstants.ROUND_END_PLAYER_ORDER:
		var points := int(penalties.get(player_name, 0))
		var is_winner: bool = player_name == winner_name
		_strip.add_child(_make_slot(player_name, points, is_winner))

	_quote.text = "« %s »" % winner_quote
	if is_instance_valid(_continue_button):
		_continue_button.disabled = not pending_shop
	_active = true
	visible = true


func hide_overlay() -> void:
	_active = false
	visible = false
	if is_instance_valid(_strip):
		for child in _strip.get_children():
			_strip.remove_child(child)
			child.queue_free()


func set_continue_enabled(enabled: bool) -> void:
	if is_instance_valid(_continue_button):
		_continue_button.disabled = not enabled


func _parse_penalties_map(payload: Dictionary) -> Dictionary:
	var result := {}
	var penalties: Variant = payload.get("penalties", {})
	if typeof(penalties) == TYPE_DICTIONARY:
		for name in penalties:
			result[str(name)] = int(penalties[name])
	elif typeof(penalties) == TYPE_ARRAY:
		for entry in penalties:
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			var player_name := str(entry.get("player_name", ""))
			if player_name.is_empty():
				continue
			result[player_name] = int(entry.get("penalty_points", 0))
	var entries: Variant = payload.get("penalty_entries", [])
	if typeof(entries) == TYPE_ARRAY:
		for entry in entries:
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			var player_name := str(entry.get("player_name", ""))
			if player_name.is_empty():
				continue
			result[player_name] = int(entry.get("penalty_points", 0))
	return result


func _lowest_penalty_player(penalties: Dictionary) -> String:
	var lowest := -1
	var leader := ""
	for player_name in penalties:
		var points := int(penalties[player_name])
		if lowest < 0 or points < lowest:
			lowest = points
			leader = player_name
	return leader


func _make_slot(player_name: String, penalty_points: int, is_winner: bool) -> Control:
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 4)
	column.modulate.a = 1.0 if is_winner else UiConstants.ROUND_END_LOSER_MODULATE
	if is_winner:
		column.scale = Vector2.ONE * UiConstants.ROUND_END_WINNER_SCALE

	var crown := Label.new()
	crown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crown.add_theme_color_override("font_color", UiConstants.color_round_end_winner())
	crown.add_theme_font_size_override("font_size", 13)
	crown.text = "★ VICTOIRE" if is_winner else " "
	crown.visible = is_winner
	column.add_child(crown)

	var frame := PanelContainer.new()
	frame.custom_minimum_size = UiConstants.ROUND_END_PORTRAIT_SIZE
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var border_width := 4 if is_winner else 1
	var border_color := UiConstants.color_round_end_winner() if is_winner else UiConstants.color_panel_border()
	frame.add_theme_stylebox_override(
		"panel", UiConstants.make_seat_border_style(border_color, border_width)
	)

	var portrait := TextureRect.new()
	portrait.custom_minimum_size = UiConstants.ROUND_END_PORTRAIT_SIZE
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var path := UiConstants.portrait_path_for(player_name)
	var texture := UiConstants.portrait_texture_for(player_name)
	if texture == null and not path.is_empty() and ResourceLoader.exists(path):
		texture = load(path) as Texture2D
	if texture != null:
		portrait.texture = texture
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		frame.add_theme_stylebox_override(
			"panel", UiConstants.make_seat_border_style(border_color, border_width)
		)
	else:
		portrait.texture = null
		var placeholder := UiConstants.make_placeholder_style()
		placeholder.border_color = border_color
		placeholder.set_border_width_all(border_width)
		frame.add_theme_stylebox_override("panel", placeholder)
	frame.add_child(portrait)
	column.add_child(frame)

	var name_label := Label.new()
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.custom_minimum_size = Vector2(96, 0)
	name_label.add_theme_color_override(
		"font_color",
		UiConstants.color_round_end_winner() if is_winner else UiConstants.color_trick_player()
	)
	name_label.add_theme_font_size_override("font_size", 13)
	name_label.text = UiConstants.seat_display_name(player_name)
	column.add_child(name_label)

	var score_label := Label.new()
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_label.add_theme_color_override("font_color", UiConstants.color_text())
	score_label.add_theme_font_size_override("font_size", 12)
	score_label.text = "Pénalités: %d" % penalty_points
	column.add_child(score_label)

	return column
