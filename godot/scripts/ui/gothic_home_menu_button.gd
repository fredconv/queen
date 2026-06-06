@tool
extends Button
class_name GothicHomeMenuButton

## Bouton menu accueil : cadre sprite + icône PNG + label i18n.
## @tool : prévisualisation dans l'éditeur (Inspector → icon_id).

var _label_key: String = ""
var _icon_id: String = MenuIconAtlas.ID_NEW_RUN
var _coming_soon: bool = false
var _icon_display_size: Vector2 = Vector2(52, 52)
var _icon_offset: Vector2 = Vector2.ZERO
var _content_separation: int = 4

@export var label_key: String:
	get:
		return _label_key
	set(value):
		_label_key = value
		_queue_refresh()

## Fichier sans extension, ex. 01_icon_new_run_crown (dossier queen_gothic_icons_contour_cropped).
@export var icon_id: String:
	get:
		return _icon_id
	set(value):
		_icon_id = value
		_queue_refresh()

@export var coming_soon: bool:
	get:
		return _coming_soon
	set(value):
		_coming_soon = value
		_queue_refresh()

@export var icon_display_size: Vector2:
	get:
		return _icon_display_size
	set(value):
		_icon_display_size = value.max(Vector2(1, 1))
		_queue_refresh()

@export var icon_offset: Vector2:
	get:
		return _icon_offset
	set(value):
		_icon_offset = value
		_queue_refresh()

@export var content_separation: int:
	get:
		return _content_separation
	set(value):
		_content_separation = maxi(value, 0)
		_queue_refresh()

@onready var _background: TextureRect = $Background
@onready var _content: VBoxContainer = $Content
@onready var _icon: TextureRect = $Content/Icon
@onready var _label: Label = $Content/Label

const _LABEL_FONT_SIZE := 15

var _refresh_queued := false
var _style_wired := false


func _ready() -> void:
	text = ""
	flat = true
	focus_mode = FOCUS_NONE
	# Release hors du bouton ne déclenche pas `pressed` en mode par défaut ; le feedback
	# visuel via button_up masquait ce cas — on valide l’action au clic (mousedown).
	action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	_apply_background()
	_refresh_visuals()
	if not Engine.is_editor_hint():
		_apply_style()
		_apply_coming_soon()


func configure(key: String, icon_id_value: String, disabled_stub: bool = false) -> void:
	label_key = key
	icon_id = icon_id_value
	coming_soon = disabled_stub
	if is_node_ready():
		_refresh_visuals()


func set_icon_id(id: String) -> void:
	icon_id = id


func _queue_refresh() -> void:
	if _refresh_queued:
		return
	_refresh_queued = true
	call_deferred("_refresh_visuals")


func _refresh_visuals() -> void:
	_refresh_queued = false
	if not is_node_ready() and not Engine.is_editor_hint():
		return
	if _background == null:
		_background = get_node_or_null("Background") as TextureRect
	if _content == null:
		_content = get_node_or_null("Content") as VBoxContainer
	if _icon == null:
		_icon = get_node_or_null("Content/Icon") as TextureRect
	if _label == null:
		_label = get_node_or_null("Content/Label") as Label
	_apply_background()
	_apply_icon()
	_apply_label()
	if not Engine.is_editor_hint():
		_apply_coming_soon()


func _apply_background() -> void:
	if _background == null:
		return
	var path := MenuThemeStub.HOME_BUTTON_BACKGROUND
	if not Engine.is_editor_hint():
		path = MenuThemeStub.home_button_background_path()
	if path.is_empty():
		_background.visible = false
		_background.texture = null
		return
	var tex := ThemeRegistry.resolve_texture(path) if not Engine.is_editor_hint() else load(path) as Texture2D
	if tex == null:
		_background.visible = false
		return
	_background.visible = true
	_background.texture = tex
	_background.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _apply_icon() -> void:
	if _icon == null:
		return
	if _content != null:
		_content.add_theme_constant_override("separation", _content_separation)
	_icon.texture = MenuIconAtlas.load_icon(_icon_id)
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_icon.custom_minimum_size = _icon_display_size
	_icon.offset_left = _icon_offset.x
	_icon.offset_top = _icon_offset.y
	_icon.offset_right = _icon_offset.x
	_icon.offset_bottom = _icon_offset.y


func _apply_label() -> void:
	if _label == null:
		return
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _label_key.is_empty():
		_label.text = "LABEL"
		return
	_label.text = I18n.tr_key(_label_key)
	_label.add_theme_color_override("font_color", MenuThemeStub.title_color())
	_label.add_theme_font_size_override("font_size", _LABEL_FONT_SIZE)


func _apply_style() -> void:
	if _style_wired:
		return
	_style_wired = true
	var empty := StyleBoxEmpty.new()
	add_theme_stylebox_override("normal", empty)
	add_theme_stylebox_override("hover", empty.duplicate())
	add_theme_stylebox_override("pressed", empty.duplicate())
	add_theme_stylebox_override("disabled", empty.duplicate())
	add_theme_stylebox_override("focus", empty.duplicate())
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	mouse_entered.connect(_on_hover_enter)
	mouse_exited.connect(_on_hover_exit)
	button_down.connect(_on_pressed_down)
	button_up.connect(_on_pressed_up)


func _apply_coming_soon() -> void:
	if _coming_soon:
		disabled = true
		tooltip_text = I18n.tr_key("ui.common.coming_soon")
		modulate = Color(0.72, 0.7, 0.66, 0.92)
	else:
		disabled = false
		tooltip_text = ""
		modulate = Color.WHITE


func _on_hover_enter() -> void:
	if not disabled:
		modulate = Color(1.12, 1.08, 1.02)


func _on_hover_exit() -> void:
	if disabled:
		modulate = Color(0.72, 0.7, 0.66, 0.92)
	else:
		modulate = Color.WHITE


func _on_pressed_down() -> void:
	if not disabled:
		modulate = Color(0.9, 0.88, 0.84)


func _on_pressed_up() -> void:
	if disabled:
		modulate = Color(0.72, 0.7, 0.66, 0.92)
	elif is_hovered():
		modulate = Color(1.12, 1.08, 1.02)
	else:
		modulate = Color.WHITE
