extends CanvasLayer
class_name OpponentDetailPopup

## Grande "carte de personnage" flottante affichée au survol d'un portrait de siège.
## Montre le grand portrait + le profil de l'adversaire (style, stats, jauges de
## comportement, observations, intention, citation). Construit entièrement en code
## (même approche que relic_tooltip.gd) pour éviter tout .tscn à maintenir.

const COLOR_BG := Color("#0A0A12")
const COLOR_BORDER := Color("#C4A574")
const COLOR_NAME := Color("#E8D4A8")
const COLOR_TEXT := Color("#D8C090")
const COLOR_SUBTITLE := Color("#B33A3A")
const COLOR_HEADING := Color("#C4A574")
const COLOR_GAUGE_FILL := Color("#C4A574")
const COLOR_GAUGE_EMPTY := Color("#2A2A33")
const COLOR_OBS_LOCKED := Color("#5A5A66")
const COLOR_OBS_HINT := Color("#4A4A55")

const CONTENT_WIDTH := 440.0
# Portrait dimensionné sur le ratio des sprites (~0.78) ; assez grand pour admirer l'art
# tout en gardant la fiche complète (toutes sections) dans la fenêtre (min ≈880 px de haut).
const PORTRAIT_WIDTH := 188.0
const PORTRAIT_HEIGHT := 242.0
const POPUP_MAX_HEIGHT_RATIO := 0.82
const CURSOR_OFFSET := Vector2(20.0, 8.0)
const SCREEN_MARGIN := 8.0
const GAUGE_SEGMENTS := 8
const GAUGE_SEGMENT_SIZE := Vector2(14, 10)

# Fiche locale du joueur humain : le bridge n'envoie pas de profil (style/comportement/
# observations/intention sont de la stratégie IA). On habille sa carte côté client.
const HUMAN_SUBTITLE := "Le Joueur"
const HUMAN_TAGLINE := "Le destin n'a pas encore tranché."

# Libellés FR des axes de comportement (clés bridge -> libellé affiché, ordre stable).
const BEHAVIOR_AXES := [
	{"key": "aggression", "label": "AGRESSION"},
	{"key": "patience", "label": "PATIENCE"},
	{"key": "prevision", "label": "PRÉVISION"},
	{"key": "ruse", "label": "RUSE"},
]

var _panel: PanelContainer
var _scroll: ScrollContainer
var _content_root: VBoxContainer
var _name_label: Label
var _subtitle_label: Label
var _portrait_frame: PanelContainer
var _portrait: TextureRect
var _description_label: Label
var _style_section: VBoxContainer
var _style_label: Label
var _style_description_label: Label
var _stats_grid: GridContainer
var _gauges_section: VBoxContainer
var _gauges_box: VBoxContainer
var _observations_section: VBoxContainer
var _observations_box: VBoxContainer
var _intention_section: VBoxContainer
var _intention_label: Label
var _intention_probability_label: Label
var _quote_divider: ColorRect
var _quote_label: Label

# Ancre d'affichage (position figée au survol) ; replacée chaque frame le temps que la
# taille du panneau soit connue, pour rester entièrement à l'écran.
var _anchor_pos := Vector2.ZERO


func _ready() -> void:
	layer = 127
	_build()
	hide_popup()


func _make_panel_style(bg: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(6)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	return style


func _make_heading(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", COLOR_HEADING)
	label.add_theme_font_size_override("font_size", 12)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _make_divider() -> ColorRect:
	# Fin liseré crimson pleine largeur : sépare les blocs comme sur une fiche imprimée.
	var divider := ColorRect.new()
	divider.color = COLOR_SUBTITLE
	divider.custom_minimum_size = Vector2(CONTENT_WIDTH, 1)
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return divider


func _make_wrapped_label(color: Color, font_size: int) -> Label:
	var label := Label.new()
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", font_size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = CONTENT_WIDTH
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", _make_panel_style(COLOR_BG, COLOR_BORDER, 2))
	# IGNORE : le popup n'apparaît qu'au survol et ne doit jamais voler les clics du jeu.
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_scroll)

	_content_root = VBoxContainer.new()
	_content_root.add_theme_constant_override("separation", 6)
	_content_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll.add_child(_content_root)

	var root := _content_root

	_name_label = Label.new()
	_name_label.add_theme_color_override("font_color", COLOR_NAME)
	_name_label.add_theme_font_size_override("font_size", 22)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_name_label)

	_subtitle_label = Label.new()
	_subtitle_label.add_theme_color_override("font_color", COLOR_SUBTITLE)
	_subtitle_label.add_theme_font_size_override("font_size", 14)
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_subtitle_label)

	root.add_child(_make_divider())

	# Grand portrait, pièce maîtresse. Cadre placeholder sombre + or quand pas de sprite.
	var portrait_center := CenterContainer.new()
	portrait_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(portrait_center)
	_portrait_frame = PanelContainer.new()
	_portrait_frame.custom_minimum_size = Vector2(PORTRAIT_WIDTH, PORTRAIT_HEIGHT)
	_portrait_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_center.add_child(_portrait_frame)
	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(PORTRAIT_WIDTH, PORTRAIT_HEIGHT)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_frame.add_child(_portrait)

	_description_label = _make_wrapped_label(COLOR_TEXT, 13)
	root.add_child(_description_label)

	_style_section = VBoxContainer.new()
	_style_section.add_theme_constant_override("separation", 2)
	_style_section.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_style_section)
	_style_section.add_child(_make_heading("STYLE DE JEU"))
	_style_label = Label.new()
	_style_label.add_theme_color_override("font_color", COLOR_NAME)
	_style_label.add_theme_font_size_override("font_size", 14)
	_style_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_section.add_child(_style_label)
	_style_description_label = _make_wrapped_label(COLOR_TEXT, 13)
	_style_section.add_child(_style_description_label)

	_stats_grid = GridContainer.new()
	_stats_grid.columns = 2
	_stats_grid.add_theme_constant_override("h_separation", 18)
	_stats_grid.add_theme_constant_override("v_separation", 4)
	_stats_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_stats_grid)

	_gauges_section = VBoxContainer.new()
	_gauges_section.add_theme_constant_override("separation", 4)
	_gauges_section.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_gauges_section)
	_gauges_section.add_child(_make_heading("COMPORTEMENT"))
	_gauges_box = VBoxContainer.new()
	_gauges_box.add_theme_constant_override("separation", 3)
	_gauges_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gauges_section.add_child(_gauges_box)

	_observations_section = VBoxContainer.new()
	_observations_section.add_theme_constant_override("separation", 2)
	_observations_section.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_observations_section)
	_observations_section.add_child(_make_heading("OBSERVATIONS"))
	_observations_box = VBoxContainer.new()
	_observations_box.add_theme_constant_override("separation", 2)
	_observations_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_observations_section.add_child(_observations_box)

	_intention_section = VBoxContainer.new()
	_intention_section.add_theme_constant_override("separation", 2)
	_intention_section.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_intention_section)
	_intention_section.add_child(_make_heading("INTENTION ACTUELLE"))
	_intention_label = _make_wrapped_label(COLOR_TEXT, 13)
	_intention_section.add_child(_intention_label)
	_intention_probability_label = Label.new()
	_intention_probability_label.add_theme_color_override("font_color", COLOR_SUBTITLE)
	_intention_probability_label.add_theme_font_size_override("font_size", 13)
	_intention_probability_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intention_section.add_child(_intention_probability_label)

	_quote_divider = _make_divider()
	root.add_child(_quote_divider)
	_quote_label = _make_wrapped_label(COLOR_TEXT, 13)
	_quote_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_quote_label)


func show_for(fallback_name: String, detail: Dictionary, texture: Texture2D, is_human: bool = false) -> void:
	if not is_instance_valid(_panel):
		return
	_name_label.text = str(detail.get("name", fallback_name))
	_apply_portrait(texture)

	# Le joueur humain n'a pas de profil IA : on n'affiche que portrait + nom + sous-titre
	# + tagline + stats. Les blocs stratégie (style/comportement/observations/intention)
	# sont masqués ; le sous-titre et la citation sont fournis localement.
	if is_human:
		_set_optional_label(_subtitle_label, str(detail.get("subtitle", HUMAN_SUBTITLE)))
		_description_label.visible = false
		_style_section.visible = false
		_gauges_section.visible = false
		_observations_section.visible = false
		_intention_section.visible = false
		_populate_stats(detail)
		var human_quote := str(detail.get("quote", HUMAN_TAGLINE))
		_set_quote(human_quote)
		_finish_show()
		return

	_set_optional_label(_subtitle_label, str(detail.get("subtitle", "")))
	_set_optional_label(_description_label, str(detail.get("description", "")))

	var style_label_text := str(detail.get("style_label", ""))
	var style_desc_text := str(detail.get("style_description", ""))
	_style_label.text = style_label_text
	_style_description_label.text = style_desc_text
	_style_description_label.visible = not style_desc_text.strip_edges().is_empty()
	_style_section.visible = not style_label_text.strip_edges().is_empty() or _style_description_label.visible

	_populate_stats(detail)
	_populate_gauges(detail.get("behavior", {}))
	_populate_observations(detail.get("observations", []))

	var intention_text := str(detail.get("intention", ""))
	_intention_label.text = intention_text
	if detail.has("intention_probability"):
		_intention_probability_label.text = "Probabilité : %d%%" % int(detail.get("intention_probability", 0))
		_intention_probability_label.visible = true
	else:
		_intention_probability_label.visible = false
	_intention_section.visible = not intention_text.strip_edges().is_empty()

	_set_quote(str(detail.get("quote", "")))
	_finish_show()


func _set_quote(quote_text: String) -> void:
	var has_quote := not quote_text.strip_edges().is_empty()
	_quote_label.text = "« %s »" % quote_text if has_quote else ""
	_quote_label.visible = has_quote
	_quote_divider.visible = has_quote


func _finish_show() -> void:
	_panel.visible = true
	_anchor_pos = get_viewport().get_mouse_position()
	_apply_scroll_height()
	_place_at(_anchor_pos)


func _apply_scroll_height() -> void:
	# Mesure le contenu après layout puis borne la hauteur pour tenir dans la fenêtre.
	if not is_instance_valid(_scroll) or not is_instance_valid(_content_root):
		return
	_content_root.queue_sort()
	var content_h := _content_root.get_combined_minimum_size().y
	var max_h := get_viewport().get_visible_rect().size.y * POPUP_MAX_HEIGHT_RATIO
	_scroll.custom_minimum_size = Vector2(CONTENT_WIDTH + 32, minf(content_h, max_h))


func hide_popup() -> void:
	if is_instance_valid(_panel):
		_panel.visible = false


func _set_optional_label(label: Label, text: String) -> void:
	label.text = text
	label.visible = not text.strip_edges().is_empty()


func _apply_portrait(texture: Texture2D) -> void:
	if texture != null:
		_portrait.texture = texture
		_portrait_frame.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	else:
		# Pas de sprite (joueur humain / nom non mappé) : cadre placeholder sombre + or.
		_portrait.texture = null
		_portrait_frame.add_theme_stylebox_override(
			"panel", _make_panel_style(COLOR_BG, COLOR_BORDER, 1)
		)


func _populate_stats(detail: Dictionary) -> void:
	for child in _stats_grid.get_children():
		child.queue_free()
	# Toujours afficher la ligne de stats pour une fiche (valeurs "—" si bridge absent).
	if not _has_profile_or_stats(detail):
		_stats_grid.visible = false
		return
	_stats_grid.visible = true
	_add_stat("Pénalités", _stat_value(detail, ["penalties", "score"]))
	_add_stat("Plis gagnés", _stat_value(detail, ["tricks_won"]))
	_add_stat("Cartes restantes", _stat_value(detail, ["cards_remaining"]))
	_add_stat("Heat subi", _stat_value(detail, ["heat_suffered"]))


func _has_profile_or_stats(detail: Dictionary) -> bool:
	if not str(detail.get("style_label", "")).strip_edges().is_empty():
		return true
	if not str(detail.get("subtitle", "")).strip_edges().is_empty():
		return true
	for key in ["penalties", "score", "tricks_won", "cards_remaining", "heat_suffered"]:
		if detail.has(key):
			return true
	return false


func _stat_value(detail: Dictionary, keys: Array) -> String:
	for key in keys:
		if detail.has(key):
			return str(detail[key])
	return "—"


func _add_stat(label_text: String, value: Variant) -> void:
	var label := Label.new()
	label.text = "%s : %s" % [label_text, str(value)]
	label.add_theme_color_override("font_color", COLOR_TEXT)
	label.add_theme_font_size_override("font_size", 13)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stats_grid.add_child(label)


func _populate_gauges(behavior: Variant) -> void:
	for child in _gauges_box.get_children():
		child.queue_free()
	if typeof(behavior) != TYPE_DICTIONARY or (behavior as Dictionary).is_empty():
		_gauges_section.visible = false
		return
	_gauges_section.visible = true
	for axis in BEHAVIOR_AXES:
		var value := int((behavior as Dictionary).get(axis["key"], 0))
		_gauges_box.add_child(_make_gauge_row(str(axis["label"]), value))


func _make_gauge_row(axis_label: String, value: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var label := Label.new()
	label.text = axis_label
	label.custom_minimum_size.x = 100
	label.add_theme_color_override("font_color", COLOR_TEXT)
	label.add_theme_font_size_override("font_size", 12)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(label)

	var segments := HBoxContainer.new()
	segments.add_theme_constant_override("separation", 3)
	segments.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	segments.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var clamped := clampi(value, 0, GAUGE_SEGMENTS)
	for i in GAUGE_SEGMENTS:
		var seg := ColorRect.new()
		seg.custom_minimum_size = GAUGE_SEGMENT_SIZE
		seg.color = COLOR_GAUGE_FILL if i < clamped else COLOR_GAUGE_EMPTY
		seg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		segments.add_child(seg)
	row.add_child(segments)
	return row


func _populate_observations(observations: Variant) -> void:
	for child in _observations_box.get_children():
		child.queue_free()
	if typeof(observations) != TYPE_ARRAY or (observations as Array).is_empty():
		_observations_section.visible = false
		return
	_observations_section.visible = true
	for entry in observations:
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 0)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var text := ""
		var locked := false
		var unlock_at := 0
		if entry is Dictionary:
			var obs := entry as Dictionary
			text = str(obs.get("text", ""))
			locked = bool(obs.get("locked", false))
			unlock_at = int(obs.get("unlock_at", 0))
		else:
			text = str(entry)

		var line := Label.new()
		line.text = "• %s" % text
		line.add_theme_color_override("font_color", COLOR_OBS_LOCKED if locked else COLOR_TEXT)
		line.add_theme_font_size_override("font_size", 13)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size.x = CONTENT_WIDTH
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(line)

		if locked and unlock_at > 0:
			var hint_key := "ui.knowledge.unlock_hint"
			var hint_template := I18n.tr_key(hint_key)
			if hint_template == hint_key:
				hint_template = "Rencontrez cet adversaire %d fois"
			var hint := Label.new()
			hint.text = hint_template % unlock_at
			hint.add_theme_color_override("font_color", COLOR_OBS_HINT)
			hint.add_theme_font_size_override("font_size", 11)
			hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			hint.custom_minimum_size.x = CONTENT_WIDTH
			hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(hint)

		_observations_box.add_child(row)


func _process(_delta: float) -> void:
	if is_instance_valid(_panel) and _panel.visible:
		_apply_scroll_height()
		_place_at(_anchor_pos)


func _place_at(anchor: Vector2) -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var panel_size := _panel.size
	var target := anchor + CURSOR_OFFSET
	# Débordement à droite : on bascule le panneau à gauche du curseur.
	if target.x + panel_size.x > viewport_size.x - SCREEN_MARGIN:
		target.x = anchor.x - panel_size.x - CURSOR_OFFSET.x
	# Débordement en bas : on remonte pour que le bas reste visible.
	if target.y + panel_size.y > viewport_size.y - SCREEN_MARGIN:
		target.y = viewport_size.y - panel_size.y - SCREEN_MARGIN
	target.x = maxf(target.x, SCREEN_MARGIN)
	target.y = maxf(target.y, SCREEN_MARGIN)
	_panel.position = target
