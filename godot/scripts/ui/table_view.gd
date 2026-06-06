class_name TableView
extends Node

## Sièges, pli et scoreboard autour de la table (PR2).

const CARD_WIDGET_SCENE := preload("res://scenes/card_widget.tscn")

var _seat_host_by_position: Dictionary = {}
var _trick_status_label: Label
var _opponent_popup: OpponentDetailPopup
var _player_detail_by_name: Dictionary = {}

var _seat_by_position: Dictionary = {}
var _position_by_name: Dictionary = {}
var _free_opponent_seats: Array = []
var _trick_led_suit := ""
var _most_recent_player := ""
var _authoritative_winner_name := ""
var _turn_player_name := ""
var _seat_pulse_tweens: Dictionary = {}
var _trick_clear_token := 0
var _displayed_trick_number := 0
var _last_scoreboard_payload: Dictionary = {}


func setup(
	seat_hosts: Dictionary,
	trick_status_label: Label,
	opponent_popup: OpponentDetailPopup,
	player_detail_by_name: Dictionary
) -> void:
	_seat_host_by_position = seat_hosts
	_trick_status_label = trick_status_label
	_opponent_popup = opponent_popup
	_player_detail_by_name = player_detail_by_name
	_build_seats()


func get_last_scoreboard_payload() -> Dictionary:
	return _last_scoreboard_payload


func get_seat_for_player(player_name: String) -> Dictionary:
	return _resolve_seat_for(player_name)


func get_popup_detail_for(player_name: String) -> Dictionary:
	var seat := _resolve_seat_for(player_name)
	if seat.is_empty():
		seat = {}
	return _resolve_popup_detail(player_name, seat)


func reset_seats() -> void:
	_position_by_name.clear()
	_free_opponent_seats = UiConstants.OPPONENT_SEAT_ORDER.duplicate()
	_reset_trick_border_state()
	for position in _seat_by_position:
		var seat: Dictionary = _seat_by_position[position]
		seat["player_name"] = ""
		_clear_seat_card(seat)
		(seat["name_label"] as Label).text = "—"
		(seat["name_label"] as Label).add_theme_color_override(
			"font_color", UiConstants.color_trick_player()
		)
		(seat["score_label"] as Label).text = ""
		(seat["active_label"] as Label).visible = false
		(seat["trick_lead_label"] as Label).visible = false
		(seat["gaze_label"] as Label).visible = false
		(seat["root"] as Control).modulate.a = 1.0
		_apply_seat_portrait(seat, "")
		_apply_seat_border(seat, UiConstants.SEAT_BORDER_NEUTRAL)
	_update_seat_indicators()
	_resolve_seat_for(UiConstants.RUN_PLAYER_NAME)


func set_turn_player(name: String) -> void:
	_turn_player_name = name
	_update_seat_borders()


func clear_trick_display() -> void:
	_trick_clear_token += 1
	_displayed_trick_number = 0
	_clear_seat_cards()
	_reset_trick_border_state()
	_update_seat_borders()
	if _trick_status_label != null:
		_trick_status_label.text = "En attente du prochain pli…"


func on_trick_started(payload: Dictionary) -> void:
	_trick_clear_token += 1
	_displayed_trick_number = _parse_trick_number(payload.get("trick_number", 0))
	_clear_seat_cards()
	_reset_trick_border_state()
	_update_seat_borders()
	if _trick_status_label != null:
		_trick_status_label.text = "Pli %s — en cours" % _format_trick_number(_displayed_trick_number)


func on_card_played(payload: Dictionary) -> void:
	var player_name := str(payload.get("player_name", "?"))
	var card_data: Variant = payload.get("card", {})
	if typeof(card_data) != TYPE_DICTIONARY:
		return
	var card_label := str((card_data as Dictionary).get("label", "?"))
	_place_seat_card(player_name, card_label)
	_update_seat_borders()


func on_trick_resolved(payload: Dictionary) -> void:
	var winner_name := str(payload.get("winner_name", "?"))
	var penalty := str(payload.get("penalty_points", "?"))
	_ensure_seat_cards_from_plays(payload.get("plays", []))
	_authoritative_winner_name = winner_name
	_update_seat_borders()
	if _trick_status_label != null:
		_trick_status_label.text = "Gagnant: %s (%s pts)" % [winner_name, penalty]
	_schedule_trick_clear_after_highlight()


func update_scoreboard(payload: Dictionary) -> void:
	_last_scoreboard_payload = payload.duplicate(true)
	var penalties: Variant = payload.get("penalties", [])
	if typeof(penalties) != TYPE_ARRAY:
		return
	var lowest := -1
	var leader_name := ""
	for entry in penalties:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var player_name := str(entry.get("player_name", ""))
		if player_name.is_empty():
			continue
		var points := int(entry.get("penalty_points", 0))
		var seat := _resolve_seat_for(player_name)
		if seat.is_empty():
			continue
		(seat["score_label"] as Label).text = "Pénalités: %d" % points
		if lowest < 0 or points < lowest:
			lowest = points
			leader_name = player_name
	_mark_leader_seat(leader_name)
	_update_seat_borders()


func place_seat_card(player_name: String, card_label: String) -> void:
	_place_seat_card(player_name, card_label)
	_update_seat_borders()


func _build_seats() -> void:
	for position in [
		UiConstants.SEAT_TOP, UiConstants.SEAT_LEFT, UiConstants.SEAT_RIGHT, UiConstants.SEAT_BOTTOM
	]:
		var host: Control = _seat_host_by_position.get(position, null)
		if host == null:
			continue
		var seat := _make_seat(position)
		host.add_child(seat["root"])
		_seat_by_position[position] = seat
	reset_seats()


func _make_seat(position: String) -> Dictionary:
	var card_size := UiConstants.SEAT_CARD_SIZE_SIDE
	var cluster := VBoxContainer.new()
	cluster.name = "PortraitCluster"
	cluster.alignment = BoxContainer.ALIGNMENT_CENTER
	cluster.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cluster.add_theme_constant_override("separation", 2)

	var frame := PanelContainer.new()
	frame.name = "PortraitFrame"
	frame.custom_minimum_size = UiConstants.SEAT_PORTRAIT_SIZE
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	frame.mouse_filter = Control.MOUSE_FILTER_STOP
	frame.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	frame.mouse_entered.connect(func() -> void: _on_seat_portrait_hover(position))
	frame.mouse_exited.connect(func() -> void: _on_seat_portrait_unhover())
	var portrait := TextureRect.new()
	portrait.name = "Portrait"
	portrait.custom_minimum_size = UiConstants.SEAT_PORTRAIT_SIZE
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(portrait)
	cluster.add_child(frame)

	var name_label := Label.new()
	name_label.name = "NameLabel"
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.custom_minimum_size = Vector2(76, 0)
	name_label.add_theme_color_override("font_color", UiConstants.color_trick_player())
	name_label.add_theme_font_size_override("font_size", 13)
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	cluster.add_child(name_label)

	var score_label := Label.new()
	score_label.name = "ScoreLabel"
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_label.add_theme_color_override("font_color", UiConstants.color_text())
	score_label.add_theme_font_size_override("font_size", 12)
	cluster.add_child(score_label)

	var active_label := Label.new()
	active_label.name = "ActiveLabel"
	active_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	active_label.add_theme_color_override("font_color", UiConstants.color_border_recent())
	active_label.add_theme_font_size_override("font_size", 12)
	active_label.visible = false
	cluster.add_child(active_label)

	var trick_lead_label := Label.new()
	trick_lead_label.name = "TrickLeadLabel"
	trick_lead_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	trick_lead_label.add_theme_color_override("font_color", UiConstants.color_leader())
	trick_lead_label.add_theme_font_size_override("font_size", 11)
	trick_lead_label.visible = false
	cluster.add_child(trick_lead_label)

	var gaze_label := Label.new()
	gaze_label.name = "TableGazeLabel"
	gaze_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gaze_label.add_theme_color_override(
		"font_color", Color(UiConstants.color_text().r, UiConstants.color_text().g, UiConstants.color_text().b, 0.55)
	)
	gaze_label.add_theme_font_size_override("font_size", 10)
	gaze_label.visible = false
	cluster.add_child(gaze_label)

	var card_anchor := CenterContainer.new()
	card_anchor.name = "CardAnchor"
	card_anchor.custom_minimum_size = card_size
	card_anchor.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var not_played := _make_not_played_placeholder(card_size)
	card_anchor.add_child(not_played)

	var root := HBoxContainer.new()
	root.name = "Seat_%s" % position
	root.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_theme_constant_override("separation", 6)
	match position:
		UiConstants.SEAT_TOP:
			root.add_child(cluster)
			root.add_child(card_anchor)
		UiConstants.SEAT_BOTTOM:
			root.add_child(card_anchor)
			root.add_child(cluster)
		UiConstants.SEAT_RIGHT:
			root.add_child(card_anchor)
			root.add_child(cluster)
		_:
			root.add_child(cluster)
			root.add_child(card_anchor)

	return {
		"position": position,
		"root": root,
		"frame": frame,
		"portrait": portrait,
		"name_label": name_label,
		"score_label": score_label,
		"active_label": active_label,
		"trick_lead_label": trick_lead_label,
		"gaze_label": gaze_label,
		"card_anchor": card_anchor,
		"not_played": not_played,
		"card_size": card_size,
		"player_name": "",
		"card_label": "",
		"played": false,
	}


func _make_not_played_placeholder(card_size: Vector2) -> Control:
	var phantom := card_size * UiConstants.SEAT_PLACEHOLDER_SCALE
	var panel := PanelContainer.new()
	panel.name = "NotPlayed"
	panel.custom_minimum_size = phantom
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel", UiConstants.make_placeholder_style())
	panel.modulate.a = 0.22
	var label := Label.new()
	label.text = "·"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", UiConstants.color_text())
	panel.add_child(label)
	return panel


func _resolve_seat_for(player_name: String) -> Dictionary:
	if player_name.is_empty():
		return {}
	if _position_by_name.has(player_name):
		return _seat_by_position.get(_position_by_name[player_name], {})
	var position := _assign_position_for(player_name)
	if position.is_empty():
		return {}
	_position_by_name[player_name] = position
	var seat: Dictionary = _seat_by_position[position]
	seat["player_name"] = player_name
	_bind_seat_identity(seat, player_name)
	return seat


func _assign_position_for(player_name: String) -> String:
	if player_name == UiConstants.RUN_PLAYER_NAME:
		return UiConstants.SEAT_BOTTOM
	if UiConstants.SEAT_POSITION_BY_NAME.has(player_name):
		var pos := str(UiConstants.SEAT_POSITION_BY_NAME[player_name])
		_free_opponent_seats.erase(pos)
		return pos
	if not _free_opponent_seats.is_empty():
		return str(_free_opponent_seats.pop_front())
	return ""


func _bind_seat_identity(seat: Dictionary, player_name: String) -> void:
	(seat["name_label"] as Label).text = UiConstants.seat_display_name(player_name)
	_apply_seat_portrait(seat, player_name)
	var gaze: Label = seat["gaze_label"]
	if player_name == UiConstants.RUN_PLAYER_NAME or not ContentRegistry.has_opponent(player_name):
		gaze.visible = false
	else:
		var gaze_text := ContentRegistry.get_table_gaze(player_name)
		gaze.text = gaze_text
		gaze.visible = not gaze_text.is_empty()


func _apply_seat_portrait(seat: Dictionary, player_name: String) -> void:
	var portrait: TextureRect = seat["portrait"]
	var frame: PanelContainer = seat["frame"]
	var path := UiConstants.portrait_path_for(player_name)
	var texture := UiConstants.portrait_texture_for(player_name)
	if texture == null and not path.is_empty() and ResourceLoader.exists(path):
		texture = load(path) as Texture2D

	if texture != null:
		portrait.texture = texture
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		frame.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	else:
		portrait.texture = null
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		frame.add_theme_stylebox_override("panel", UiConstants.make_placeholder_style())


func _on_seat_portrait_hover(position: String) -> void:
	var seat: Dictionary = _seat_by_position.get(position, {})
	if seat.is_empty():
		return
	var player_name := str(seat["player_name"])
	if player_name.is_empty():
		return
	var detail := _resolve_popup_detail(player_name, seat)
	var texture := (seat["portrait"] as TextureRect).texture
	if _opponent_popup != null:
		_opponent_popup.show_for(
			UiConstants.seat_display_name(player_name),
			detail,
			texture,
			player_name == UiConstants.RUN_PLAYER_NAME
		)


func _on_seat_portrait_unhover() -> void:
	if _opponent_popup != null:
		_opponent_popup.hide_popup()


func _resolve_popup_detail(player_name: String, seat: Dictionary) -> Dictionary:
	var detail: Dictionary = {}
	if _player_detail_by_name.has(player_name):
		detail = (_player_detail_by_name[player_name] as Dictionary).duplicate(true)
	var registry_profile := ContentRegistry.get_popup_profile(player_name)
	if not registry_profile.is_empty():
		_merge_popup_profile(detail, registry_profile)
	var opponent := ContentRegistry.get_opponent_by_player_name(player_name)
	if opponent != null:
		detail["observations"] = KnowledgeStore.get_visible_observations(opponent)
	_merge_popup_stats_from_seat(detail, seat)
	detail["name"] = player_name
	if player_name == UiConstants.RUN_PLAYER_NAME:
		if not detail.has("subtitle") or str(detail.get("subtitle", "")).strip_edges().is_empty():
			detail["subtitle"] = "Le Joueur"
	return detail


func _merge_popup_profile(target: Dictionary, source: Dictionary) -> void:
	for key in source:
		if not target.has(key):
			target[key] = source[key]
			continue
		var existing: Variant = target[key]
		if existing is String and str(existing).strip_edges().is_empty():
			target[key] = source[key]
		elif existing is Dictionary and (existing as Dictionary).is_empty():
			target[key] = source[key]
		elif existing is Array and (existing as Array).is_empty():
			target[key] = source[key]


func _merge_popup_stats_from_seat(detail: Dictionary, seat: Dictionary) -> void:
	var score_label := seat.get("score_label") as Label
	if score_label == null:
		return
	var score_text := score_label.text.strip_edges()
	if score_text.begins_with("Pénalités:"):
		var tail := score_text.substr(score_text.find(":") + 1).strip_edges()
		if tail.is_valid_int() and not detail.has("penalties"):
			detail["penalties"] = int(tail)


func _mark_leader_seat(leader_name: String) -> void:
	for position in _seat_by_position:
		var seat: Dictionary = _seat_by_position[position]
		var pname := str(seat["player_name"])
		if pname.is_empty():
			continue
		var is_leader := pname == leader_name
		var base := UiConstants.seat_display_name(pname)
		(seat["name_label"] as Label).text = "★ %s" % base if is_leader else base
		(seat["name_label"] as Label).add_theme_color_override(
			"font_color", UiConstants.color_leader() if is_leader else UiConstants.color_trick_player()
		)


func _reset_trick_border_state() -> void:
	_trick_led_suit = ""
	_most_recent_player = ""
	_authoritative_winner_name = ""
	_turn_player_name = ""


func _update_seat_borders() -> void:
	var auth := _authoritative_winner_name
	var provisional := "" if not auth.is_empty() else _provisional_trick_winner()
	for position in _seat_by_position:
		var seat: Dictionary = _seat_by_position[position]
		var pname := str(seat["player_name"])
		var has_name := not pname.is_empty()
		var played := bool(seat["played"])
		var state := UiConstants.SEAT_BORDER_NEUTRAL
		if not auth.is_empty():
			if has_name and pname == auth:
				state = UiConstants.SEAT_BORDER_WINNER
			elif played:
				state = UiConstants.SEAT_BORDER_PLAYED
		elif has_name and pname == provisional:
			state = UiConstants.SEAT_BORDER_WINNER
		elif has_name and pname == _most_recent_player:
			state = UiConstants.SEAT_BORDER_RECENT
		elif played:
			state = UiConstants.SEAT_BORDER_PLAYED
		_apply_seat_border(seat, state)
		var card := _seat_card_widget(seat)
		if card != null:
			card.set_highlight(not auth.is_empty() and has_name and pname == auth)
	_update_seat_indicators()


func _update_seat_indicators() -> void:
	var auth := _authoritative_winner_name
	var provisional := "" if not auth.is_empty() else _provisional_trick_winner()
	var trick_active := not _trick_led_suit.is_empty() or not _most_recent_player.is_empty()
	for position in _seat_by_position:
		var seat: Dictionary = _seat_by_position[position]
		var pname := str(seat["player_name"])
		var active_lbl: Label = seat["active_label"]
		var lead_lbl: Label = seat["trick_lead_label"]
		if pname.is_empty():
			active_lbl.visible = false
			lead_lbl.visible = false
			continue
		var is_turn := not _turn_player_name.is_empty() and pname == _turn_player_name
		var is_recent := trick_active and auth.is_empty() and pname == _most_recent_player
		if is_turn:
			active_lbl.text = "▶ Joue"
			active_lbl.visible = true
		elif is_recent:
			active_lbl.text = "▶"
			active_lbl.visible = true
		else:
			active_lbl.visible = false
		var show_lead := not provisional.is_empty() and pname == provisional
		lead_lbl.text = "♦ Mène le pli" if show_lead else ""
		lead_lbl.visible = show_lead


func _apply_seat_border(seat: Dictionary, state: int) -> void:
	var frame: PanelContainer = seat["frame"]
	_stop_seat_pulse(frame)
	match state:
		UiConstants.SEAT_BORDER_WINNER:
			frame.add_theme_stylebox_override(
				"panel", UiConstants.make_seat_border_style(UiConstants.color_panel_border(), 4)
			)
		UiConstants.SEAT_BORDER_RECENT:
			frame.add_theme_stylebox_override(
				"panel", UiConstants.make_seat_border_style(UiConstants.color_border_recent())
			)
			_start_seat_pulse(frame)
		UiConstants.SEAT_BORDER_PLAYED:
			frame.add_theme_stylebox_override(
				"panel", UiConstants.make_seat_border_style(UiConstants.color_border_played())
			)
		_:
			var portrait: TextureRect = seat["portrait"]
			var has_texture := portrait != null and portrait.texture != null
			frame.add_theme_stylebox_override(
				"panel",
				StyleBoxEmpty.new() if has_texture else UiConstants.make_placeholder_style()
			)


func _start_seat_pulse(frame: PanelContainer) -> void:
	if not is_instance_valid(frame):
		return
	_stop_seat_pulse(frame)
	frame.modulate = Color.WHITE
	var tween := frame.create_tween()
	tween.set_loops()
	tween.tween_property(frame, "modulate", Color(1.35, 0.72, 0.72), UiConstants.SEAT_PULSE_SEC)
	tween.tween_property(frame, "modulate", Color.WHITE, UiConstants.SEAT_PULSE_SEC)
	_seat_pulse_tweens[frame] = tween


func _stop_seat_pulse(frame: PanelContainer) -> void:
	if _seat_pulse_tweens.has(frame):
		var existing: Variant = _seat_pulse_tweens[frame]
		if existing is Tween and (existing as Tween).is_valid():
			(existing as Tween).kill()
		_seat_pulse_tweens.erase(frame)
	if is_instance_valid(frame):
		frame.modulate = Color.WHITE


func _provisional_trick_winner() -> String:
	if _trick_led_suit.is_empty():
		return ""
	var best_player := ""
	var best_value := -1
	for position in _seat_by_position:
		var seat: Dictionary = _seat_by_position[position]
		if not bool(seat["played"]):
			continue
		var parsed := CardWidget.parse_card_label(str(seat["card_label"]))
		if str(parsed.get("suit", "")) != _trick_led_suit:
			continue
		var value := UiConstants.RANK_ORDER.find(str(parsed.get("rank", "")))
		if value > best_value:
			best_value = value
			best_player = str(seat["player_name"])
	return best_player


func _seat_card_widget(seat: Dictionary) -> CardWidget:
	for child in (seat["card_anchor"] as Control).get_children():
		if child is CardWidget:
			return child as CardWidget
	return null


func _place_seat_card(player_name: String, card_label: String) -> void:
	var seat := _resolve_seat_for(player_name)
	if seat.is_empty():
		return
	if bool(seat["played"]) and str(seat["card_label"]) == card_label:
		return
	_clear_seat_card(seat)
	var anchor: Control = seat["card_anchor"]
	var card := CARD_WIDGET_SCENE.instantiate() as CardWidget
	anchor.add_child(card)
	card.configure_for_anchor_parent()
	card.set_display_size(seat.get("card_size", CardWidget.CARD_SIZE_TABLE))
	card.setup(card_label)
	var land_size: Vector2 = seat.get("card_size", CardWidget.CARD_SIZE_TABLE)
	card.pivot_offset = land_size * 0.5
	card.scale = Vector2(0.92, 0.92)
	var land := card.create_tween()
	land.set_ease(Tween.EASE_OUT)
	land.tween_property(card, "scale", Vector2.ONE, UiConstants.SEAT_CARD_LAND_SEC)
	seat["card_label"] = card_label
	seat["played"] = true
	(seat["not_played"] as Control).visible = false
	if player_name == UiConstants.RUN_PLAYER_NAME:
		_turn_player_name = ""
		_update_seat_indicators()
	if _trick_led_suit.is_empty():
		_trick_led_suit = str(CardWidget.parse_card_label(card_label).get("suit", ""))
	_most_recent_player = player_name


func _clear_seat_card(seat: Dictionary) -> void:
	var anchor: Control = seat["card_anchor"]
	for child in anchor.get_children():
		if child is CardWidget:
			anchor.remove_child(child)
			child.queue_free()
	seat["card_label"] = ""
	seat["played"] = false
	(seat["not_played"] as Control).visible = true


func _clear_seat_cards() -> void:
	for position in _seat_by_position:
		_clear_seat_card(_seat_by_position[position])


func _ensure_seat_cards_from_plays(plays: Array) -> void:
	for play_data in plays:
		if typeof(play_data) != TYPE_DICTIONARY:
			continue
		var player_name := str(play_data.get("player_name", "?"))
		var card_data: Variant = play_data.get("card", {})
		if typeof(card_data) != TYPE_DICTIONARY:
			continue
		_place_seat_card(player_name, str((card_data as Dictionary).get("label", "?")))


func _schedule_trick_clear_after_highlight() -> void:
	_trick_clear_token += 1
	var token := _trick_clear_token
	var trick_when_scheduled := _displayed_trick_number
	await get_tree().create_timer(UiConstants.TRICK_WINNER_HIGHLIGHT_SEC).timeout
	if token != _trick_clear_token:
		return
	if trick_when_scheduled != _displayed_trick_number:
		return
	_clear_seat_cards()
	_reset_trick_border_state()
	_update_seat_borders()
	if _trick_status_label != null:
		_trick_status_label.text = "En attente du prochain pli…"


func _parse_trick_number(value: Variant) -> int:
	var as_text := str(value)
	if as_text.is_valid_int():
		return int(as_text)
	if as_text.is_valid_float():
		return int(float(as_text))
	return 0


func _format_trick_number(value: Variant) -> String:
	var trick_number := _parse_trick_number(value)
	if trick_number > 0:
		return str(trick_number)
	return str(value)
