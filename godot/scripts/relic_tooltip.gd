extends CanvasLayer
class_name RelicTooltip

## Tooltip flottant réutilisable : suit le curseur et décrit la relique survolée
## (nom + effet). Affiché au-dessus du HUD via un CanvasLayer à layer élevé.

const COLOR_BG := Color("#0A0A12")
const COLOR_BORDER := Color("#C4A574")
const COLOR_NAME := Color("#E8D4A8")
const COLOR_DESC := Color("#D8C090")
const MAX_WIDTH := 280.0
const CURSOR_OFFSET := Vector2(18.0, 18.0)
const NAME_FONT_SIZE := 15
const DESC_FONT_SIZE := 13

var _panel: PanelContainer
var _name_label: Label
var _desc_label: Label


func _ready() -> void:
	layer = 128
	_build()
	hide_tooltip()


func _build() -> void:
	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_BG
	style.border_color = COLOR_BORDER
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	_panel.add_theme_stylebox_override("panel", style)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(vbox)

	_name_label = Label.new()
	_name_label.add_theme_color_override("font_color", COLOR_NAME)
	_name_label.add_theme_font_size_override("font_size", NAME_FONT_SIZE)
	_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name_label.custom_minimum_size.x = MAX_WIDTH
	_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_name_label)

	_desc_label = Label.new()
	_desc_label.add_theme_color_override("font_color", COLOR_DESC)
	_desc_label.add_theme_font_size_override("font_size", DESC_FONT_SIZE)
	_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_label.custom_minimum_size.x = MAX_WIDTH
	_desc_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_desc_label)


func show_tooltip(relic_name: String, description: String) -> void:
	if not is_instance_valid(_panel):
		return
	_name_label.text = relic_name
	var trimmed_desc := description.strip_edges()
	_desc_label.text = trimmed_desc
	# Sans description (ex. bridge Python obsolète), on masque le label vide pour
	# éviter une grande zone vide sous le nom : le panneau se réduit au nom seul.
	_desc_label.visible = not trimmed_desc.is_empty()
	_panel.visible = true
	# Replace immédiatement pour éviter un flash à l'ancienne position.
	_place_near(get_viewport().get_mouse_position())


func hide_tooltip() -> void:
	if is_instance_valid(_panel):
		_panel.visible = false


func _process(_delta: float) -> void:
	if is_instance_valid(_panel) and _panel.visible:
		_place_near(get_viewport().get_mouse_position())


func _place_near(mouse_pos: Vector2) -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var panel_size := _panel.size
	var target := mouse_pos + CURSOR_OFFSET
	if target.x + panel_size.x > viewport_size.x:
		target.x = mouse_pos.x - panel_size.x - CURSOR_OFFSET.x
	if target.y + panel_size.y > viewport_size.y:
		target.y = viewport_size.y - panel_size.y
	target.x = maxf(target.x, 0.0)
	target.y = maxf(target.y, 0.0)
	_panel.position = target
