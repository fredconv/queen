extends Control
class_name RelicWidget

## Affiche une relique active : un seul sprite (card_relique_temporaire.png) réutilisé
## pour toutes les reliques, avec le NOM en surimpression dans la bande basse vide.

## Taille HUD : respecte le ratio ~0.37 du sprite portrait pour éviter la distorsion.
const RELIC_SIZE := Vector2(72, 195)
const COLOR_NAME := Color("#E8D4A8")
const COLOR_NAME_OUTLINE := Color(0.0, 0.0, 0.0, 0.85)
## Boutique : reliques trop chères restent visibles mais grisées (comme cartes illégales).
const ALPHA_PLAYABLE := 1.0
const ALPHA_NOT_PLAYABLE := 0.5
const COLOR_DISABLED_TINT := Color(0.5, 0.5, 0.55, 0.45)
## Bordure claire 1px affichée au survol (cohérent avec card_widget.gd).
const COLOR_HOVER_BORDER := Color(1.0, 1.0, 1.0, 0.85)

@onready var _frame: TextureRect = $Frame
@onready var _name_label: Label = $NameLabel

var _pending_name: String = ""
var _description: String = ""
var _playable := true
var _hover_border: Panel
var _disabled_tint: ColorRect


func _ready() -> void:
	custom_minimum_size = RELIC_SIZE
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_apply_theme_frame()
	if is_instance_valid(_frame):
		_frame.modulate = Color.WHITE
		_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(_name_label):
		_name_label.add_theme_color_override("font_color", COLOR_NAME)
		_name_label.add_theme_color_override("font_outline_color", COLOR_NAME_OUTLINE)
		_name_label.add_theme_constant_override("outline_size", 4)
		_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_hover_border()
	_build_disabled_tint()
	if not _pending_name.is_empty():
		_apply_name(_pending_name)
	_apply_playable()


func _apply_theme_frame() -> void:
	var frame := _frame if is_instance_valid(_frame) else get_node_or_null("Frame") as TextureRect
	if frame == null:
		return
	var assets := ThemeRegistry.get_active_game_assets()
	if assets == null:
		return
	var path := ThemeRegistry.resolve_game_asset_path(assets, "relic_frame")
	if path.is_empty():
		return
	var tex := ThemeRegistry.resolve_texture(path)
	if tex != null:
		frame.texture = tex


func _build_hover_border() -> void:
	_hover_border = Panel.new()
	_hover_border.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hover_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	style.border_color = COLOR_HOVER_BORDER
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	_hover_border.add_theme_stylebox_override("panel", style)
	_hover_border.visible = false
	add_child(_hover_border)


func configure_for_container_parent() -> void:
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN


func configure_for_anchor_parent() -> void:
	## Remplit son parent (ex. un bouton boutique cliquable).
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size_flags_horizontal = Control.SIZE_FILL
	size_flags_vertical = Control.SIZE_FILL


func set_display_size(size: Vector2) -> void:
	custom_minimum_size = size
	if is_node_ready() and is_instance_valid(_frame):
		_frame.custom_minimum_size = size


func set_relic_name(text: String) -> void:
	_pending_name = text
	if is_node_ready():
		_apply_name(text)


func set_description(text: String) -> void:
	_description = text


func get_description() -> String:
	return _description


func get_relic_name() -> String:
	return _pending_name


func set_playable(playable: bool) -> void:
	_playable = playable
	if is_node_ready():
		_apply_playable()


func _build_disabled_tint() -> void:
	_disabled_tint = ColorRect.new()
	_disabled_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_disabled_tint.color = COLOR_DISABLED_TINT
	_disabled_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_disabled_tint.visible = false
	add_child(_disabled_tint)


func _apply_playable() -> void:
	modulate.a = ALPHA_PLAYABLE if _playable else ALPHA_NOT_PLAYABLE
	if is_instance_valid(_disabled_tint):
		_disabled_tint.visible = not _playable
	mouse_default_cursor_shape = (
		Control.CURSOR_POINTING_HAND if _playable else Control.CURSOR_ARROW
	)


func set_hover_border(enabled: bool) -> void:
	if is_instance_valid(_hover_border):
		_hover_border.visible = enabled and _playable


func _apply_name(text: String) -> void:
	var label := _name_label if is_instance_valid(_name_label) else get_node_or_null("NameLabel") as Label
	if label != null:
		label.text = text
