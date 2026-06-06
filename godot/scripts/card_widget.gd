@tool
extends Control
class_name CardWidget

## Affiche une carte (cadre + rang + couleur) à partir du label bridge ("7D", "10H").

@export_group("Editor Preview")
@export_enum("theme.gothic", "theme.snes") var editor_preview_theme_id: String = "theme.gothic"

const CARD_SIZE_TABLE := Vector2(96, 144)
const CARD_SIZE_HAND := Vector2(80, 120)
## Alias for table / default scene size.
const CARD_SIZE := CARD_SIZE_TABLE
const COLOR_SUIT_BRIGHTEN := Color(1.28, 1.22, 1.12, 1.0)
## Illegal (non-playable) hand cards stay visible but clearly dimmed + grayed out.
const ALPHA_PLAYABLE := 1.0
const ALPHA_NOT_PLAYABLE := 0.5
## Grayish translucent overlay drawn on top of the card art for illegal cards.
const COLOR_DISABLED_TINT := Color(0.5, 0.5, 0.55, 0.45)
## Carte cachée (hidden.py) : lueur violette « Voilée » — distincte du simple dos.
const COLOR_VEIL_HALO := Color("#A884E8")
const COLOR_VEIL_HALO_GLOW := Color(0.62, 0.42, 0.92, 0.38)
const COLOR_VEIL_BACK_TINT := Color(0.82, 0.72, 1.05, 1.0)
## Subtle 1px light border shown while a legal card is hovered.
const COLOR_HOVER_BORDER := Color(1.0, 1.0, 1.0, 0.85)

const SUIT_FIELD_BY_KEY := {
	"H": "suit_heart",
	"D": "suit_diamond",
	"S": "suit_spade",
	"C": "suit_club",
}
## Regions inside large gothic suit atlas sheets (1024×1536) only — not SNES icons.
const SUIT_REGIONS := {
	"H": Rect2(296, 533, 432, 378),
	"D": Rect2(320, 494, 384, 452),
	"S": Rect2(256, 456, 512, 513),
	"C": Rect2(300, 509, 424, 415),
}

const _LAYOUT_REF := Vector2(96, 144)
## Rank sits inside the inner black area, clear of the gold border + corner ornament.
const _RANK_ANCHOR_LEFT := 0.14
const _RANK_ANCHOR_TOP := 0.1
const _RANK_ANCHOR_RIGHT := 0.58
const _RANK_ANCHOR_BOTTOM := 0.3
const _RANK_FONT_REF := 22
const _SUIT_ANCHOR_TOP := 0.48
const _SUIT_ANCHOR_BOTTOM := 0.92
const _SUIT_HALF_WIDTH := 20.0 / 96.0

@onready var _content: Control = $Content
@onready var _card_bg: ColorRect = $Content/CardBg
@onready var _frame: TextureRect = $Content/Frame
@onready var _rank_label: Label = $Content/RankLabel
@onready var _suit_icon: TextureRect = $Content/SuitIcon
@onready var _card_back: TextureRect = $Content/CardBack
@onready var _disabled_tint: ColorRect = $Content/DisabledTint
@onready var _highlight: Panel = $Content/HighlightBorder
@onready var _hover_border: Panel = $Content/HoverBorder
@onready var _hidden_veil_halo: Panel = $Content/HiddenVeilHalo
@onready var _hidden_veil_overlay: ColorRect = $Content/HiddenVeilOverlay
@onready var _hidden_veil_label: Label = $Content/HiddenVeilLabel

var _pending_card_label: String = ""
var _display_size: Vector2 = CARD_SIZE_TABLE
var _suit_textures: Dictionary = {}
var _hidden: bool = false
var _playable: bool = true
var _editor_last_preview_theme: String = ""


static func parse_card_label(label: String) -> Dictionary:
	var trimmed := label.strip_edges()
	if trimmed.length() < 2:
		return {"rank": trimmed, "suit": ""}
	var suit_char := trimmed.substr(trimmed.length() - 1, 1).to_upper()
	var rank := trimmed.substr(0, trimmed.length() - 1)
	return {"rank": rank, "suit": suit_char}


func set_display_size(size: Vector2) -> void:
	_display_size = size
	custom_minimum_size = size
	if is_node_ready():
		_apply_display_layout()
	elif is_inside_tree():
		call_deferred("_apply_display_layout")


func configure_for_container_parent() -> void:
	## layout_mode est editor-only en Godot 4.x — ne pas le toucher en script.
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN


func configure_for_anchor_parent() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size_flags_horizontal = Control.SIZE_FILL
	size_flags_vertical = Control.SIZE_FILL


func _validate_property(property: Dictionary) -> void:
	ThemedEditorPreview.enrich_theme_property(property)


func _enter_tree() -> void:
	if Engine.is_editor_hint():
		set_process(true)
		notify_property_list_changed()
		_editor_last_preview_theme = editor_preview_theme_id


func _exit_tree() -> void:
	if Engine.is_editor_hint():
		set_process(false)


func _process(_delta: float) -> void:
	if not Engine.is_editor_hint():
		return
	if editor_preview_theme_id == _editor_last_preview_theme:
		return
	_editor_last_preview_theme = editor_preview_theme_id
	call_deferred("_apply_editor_theme_preview")


func _ready() -> void:
	custom_minimum_size = _display_size
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var preview_theme := _editor_theme_id()
	_apply_theme_textures(preview_theme)
	_build_suit_textures(preview_theme)
	if is_instance_valid(_card_bg):
		_card_bg.color = _card_bg_color(preview_theme)
		_card_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(_frame):
		_frame.modulate = Color.WHITE
	if is_instance_valid(_suit_icon):
		_suit_icon.modulate = COLOR_SUIT_BRIGHTEN
	var highlight_style := StyleBoxFlat.new()
	highlight_style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	highlight_style.border_color = UiConstants.color_panel_border()
	highlight_style.set_border_width_all(3)
	highlight_style.set_corner_radius_all(4)
	_highlight.add_theme_stylebox_override("panel", highlight_style)
	_highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(_disabled_tint):
		_disabled_tint.color = COLOR_DISABLED_TINT
		_disabled_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_disabled_tint.visible = false
	var hover_style := StyleBoxFlat.new()
	hover_style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	hover_style.border_color = COLOR_HOVER_BORDER
	hover_style.set_border_width_all(1)
	hover_style.set_corner_radius_all(4)
	_hover_border.add_theme_stylebox_override("panel", hover_style)
	_hover_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hover_border.visible = false
	if is_instance_valid(_card_back):
		_card_back.modulate = Color.WHITE
		_card_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_setup_hidden_veil_nodes()
	_apply_highlight(false)
	_apply_display_layout()
	if not _pending_card_label.is_empty():
		_apply_card_label(_pending_card_label)
	_apply_hidden_display()
	_apply_playable()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and is_node_ready():
		_apply_display_layout()


func _layout_dimensions() -> Vector2:
	if size.x > 1.0 and size.y > 1.0:
		return size
	return _display_size


func _apply_display_layout() -> void:
	var dims := _layout_dimensions()
	var w := dims.x
	var h := dims.y

	if is_instance_valid(_content):
		_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	if is_instance_valid(_card_bg):
		_card_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	if is_instance_valid(_frame):
		_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_frame.modulate = Color.WHITE

	var rank_label := _rank_label if is_instance_valid(_rank_label) else get_node_or_null("Content/RankLabel") as Label
	if rank_label != null:
		rank_label.anchor_left = _RANK_ANCHOR_LEFT
		rank_label.anchor_top = _RANK_ANCHOR_TOP
		rank_label.anchor_right = _RANK_ANCHOR_RIGHT
		rank_label.anchor_bottom = _RANK_ANCHOR_BOTTOM
		rank_label.offset_left = 0.0
		rank_label.offset_top = 0.0
		rank_label.offset_right = 0.0
		rank_label.offset_bottom = 0.0
		var font_size := maxi(11, int(round(float(_RANK_FONT_REF) * w / _LAYOUT_REF.x)))
		rank_label.add_theme_font_size_override("font_size", font_size)
		rank_label.clip_contents = true

	var suit_icon := _suit_icon if is_instance_valid(_suit_icon) else get_node_or_null("Content/SuitIcon") as TextureRect
	if suit_icon != null:
		suit_icon.anchor_left = 0.5
		suit_icon.anchor_top = _SUIT_ANCHOR_TOP
		suit_icon.anchor_right = 0.5
		suit_icon.anchor_bottom = _SUIT_ANCHOR_BOTTOM
		var half_w := w * _SUIT_HALF_WIDTH
		suit_icon.offset_left = -half_w
		suit_icon.offset_right = half_w
		suit_icon.offset_top = 0.0
		suit_icon.offset_bottom = 0.0
		suit_icon.modulate = COLOR_SUIT_BRIGHTEN


func _editor_theme_id() -> String:
	if Engine.is_editor_hint():
		return ThemedEditorPreview.resolve_theme_id(editor_preview_theme_id)
	return ""


func _apply_editor_theme_preview() -> void:
	if not Engine.is_editor_hint():
		return
	_resolve_card_nodes()
	var theme_id := _editor_theme_id()
	_apply_theme_textures(theme_id)
	_build_suit_textures(theme_id)
	if is_instance_valid(_card_bg):
		_card_bg.color = _card_bg_color(theme_id)
	if not _pending_card_label.is_empty():
		_apply_card_label(_pending_card_label)
	for child in get_children():
		ThemedEditorPreview.apply_preview_theme_subtree(child, theme_id)
	queue_redraw()


func _resolve_card_nodes() -> void:
	if not is_instance_valid(_content):
		_content = get_node_or_null("Content") as Control
	if not is_instance_valid(_frame):
		_frame = get_node_or_null("Content/Frame") as TextureRect
	if not is_instance_valid(_card_back):
		_card_back = get_node_or_null("Content/CardBack") as TextureRect
	if not is_instance_valid(_card_bg):
		_card_bg = get_node_or_null("Content/CardBg") as ColorRect
	if not is_instance_valid(_rank_label):
		_rank_label = get_node_or_null("Content/RankLabel") as Label
	if not is_instance_valid(_suit_icon):
		_suit_icon = get_node_or_null("Content/SuitIcon") as TextureRect


func _card_bg_color(theme_id: String) -> Color:
	if theme_id.is_empty():
		return UiConstants.color_card_bg()
	return ThemeRegistry.get_game_color_for_theme(theme_id, "color_card_bg", UiConstants.color_card_bg())


func _apply_theme_textures(theme_id: String = "") -> void:
	var frame := _frame if is_instance_valid(_frame) else get_node_or_null("Content/Frame") as TextureRect
	var back := _card_back if is_instance_valid(_card_back) else get_node_or_null("Content/CardBack") as TextureRect
	if theme_id.is_empty():
		var assets := ThemeRegistry.get_active_game_assets()
		if assets == null:
			return
		if frame != null:
			var frame_path := ThemeRegistry.resolve_game_asset_path(assets, "card_frame")
			var frame_tex := ThemeRegistry.resolve_texture(frame_path)
			if frame_tex != null:
				frame.texture = frame_tex
		if back != null:
			var back_path := ThemeRegistry.resolve_game_asset_path(assets, "card_back")
			var back_tex := ThemeRegistry.resolve_texture(back_path)
			if back_tex != null:
				back.texture = back_tex
		return
	if frame != null:
		var frame_path := ThemeRegistry.resolve_game_asset_path_for_theme(theme_id, "card_frame")
		var frame_tex := ThemeRegistry.resolve_texture(frame_path)
		if frame_tex != null:
			frame.texture = frame_tex
	if back != null:
		var back_path := ThemeRegistry.resolve_game_asset_path_for_theme(theme_id, "card_back")
		var back_tex := ThemeRegistry.resolve_texture(back_path)
		if back_tex != null:
			back.texture = back_tex


func _build_suit_textures(theme_id: String = "") -> void:
	_suit_textures.clear()
	for suit_key in SUIT_FIELD_BY_KEY.keys():
		var field: String = SUIT_FIELD_BY_KEY[suit_key]
		var path := ""
		if theme_id.is_empty():
			var assets := ThemeRegistry.get_active_game_assets()
			path = ThemeRegistry.resolve_game_asset_path(assets, field) if assets != null else ""
		else:
			path = ThemeRegistry.resolve_game_asset_path_for_theme(theme_id, field)
		var tex := ThemeRegistry.resolve_texture(path)
		if tex == null:
			continue
		if tex.get_width() >= 512 and tex.get_height() >= 512 and SUIT_REGIONS.has(suit_key):
			var atlas := AtlasTexture.new()
			atlas.atlas = tex
			atlas.region = SUIT_REGIONS[suit_key]
			_suit_textures[suit_key] = atlas
		else:
			_suit_textures[suit_key] = tex


func setup(card_label: String) -> void:
	_pending_card_label = card_label
	if is_node_ready():
		_apply_card_label(card_label)


func _apply_card_label(card_label: String) -> void:
	var parsed := parse_card_label(card_label)
	var rank := str(parsed.get("rank", "?"))
	var suit_key: String = str(parsed.get("suit", ""))

	var rank_label := _rank_label if is_instance_valid(_rank_label) else get_node_or_null("Content/RankLabel") as Label
	if rank_label != null:
		rank_label.text = rank
		rank_label.add_theme_color_override("font_color", _rank_color_for_suit(suit_key))

	var suit_icon := _suit_icon if is_instance_valid(_suit_icon) else get_node_or_null("Content/SuitIcon") as TextureRect
	if suit_icon == null:
		return
	if _suit_textures.has(suit_key):
		suit_icon.texture = _suit_textures[suit_key]
		suit_icon.show()
	else:
		suit_icon.texture = null
		suit_icon.hide()


func set_hidden(hidden: bool) -> void:
	## Face cachée : dos + halo « Voilée » (visuel uniquement — règles côté Python).
	_hidden = hidden
	if is_node_ready():
		_apply_hidden_display()


func _setup_hidden_veil_nodes() -> void:
	if is_instance_valid(_hidden_veil_halo):
		var halo_style := StyleBoxFlat.new()
		halo_style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
		halo_style.border_color = COLOR_VEIL_HALO
		halo_style.set_border_width_all(2)
		halo_style.set_corner_radius_all(6)
		halo_style.shadow_color = COLOR_VEIL_HALO_GLOW
		halo_style.shadow_size = 8
		_hidden_veil_halo.add_theme_stylebox_override("panel", halo_style)
		_hidden_veil_halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(_hidden_veil_overlay):
		_hidden_veil_overlay.color = COLOR_VEIL_HALO_GLOW
		_hidden_veil_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if is_instance_valid(_hidden_veil_label):
		_hidden_veil_label.text = I18n.tr_key("ui.card.hidden_veil")
		_hidden_veil_label.add_theme_color_override("font_color", COLOR_VEIL_HALO)
		_hidden_veil_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_hidden_veil_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_hidden_veil_label.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _apply_hidden_display() -> void:
	var back := _card_back if is_instance_valid(_card_back) else get_node_or_null("Content/CardBack") as TextureRect
	if back != null:
		back.visible = _hidden
		back.modulate = COLOR_VEIL_BACK_TINT if _hidden else Color.WHITE
	if is_instance_valid(_frame):
		_frame.visible = not _hidden
	var rank_label := _rank_label if is_instance_valid(_rank_label) else get_node_or_null("Content/RankLabel") as Label
	if rank_label != null:
		rank_label.visible = not _hidden
	var suit_icon := _suit_icon if is_instance_valid(_suit_icon) else get_node_or_null("Content/SuitIcon") as TextureRect
	if suit_icon != null:
		suit_icon.visible = not _hidden
	if is_instance_valid(_hidden_veil_halo):
		_hidden_veil_halo.visible = _hidden
	if is_instance_valid(_hidden_veil_overlay):
		_hidden_veil_overlay.visible = _hidden
	if is_instance_valid(_hidden_veil_label):
		_hidden_veil_label.visible = _hidden


func set_playable(playable: bool) -> void:
	## Legal cards stay full opacity; illegal ones are dimmed (visible but unplayable).
	_playable = playable
	if is_node_ready():
		_apply_playable()


func _apply_playable() -> void:
	modulate.a = ALPHA_PLAYABLE if _playable else ALPHA_NOT_PLAYABLE
	var tint := _disabled_tint if is_instance_valid(_disabled_tint) else get_node_or_null("Content/DisabledTint") as ColorRect
	if tint != null:
		tint.visible = not _playable


func set_hover_border(enabled: bool) -> void:
	## Subtle 1px light border while hovering a legal card. Illegal cards never show it.
	var border := _hover_border if is_instance_valid(_hover_border) else get_node_or_null("Content/HoverBorder") as Panel
	if border != null:
		border.visible = enabled and _playable and not _hidden


func _rank_color_for_suit(suit_key: String) -> Color:
	if suit_key == "H" or suit_key == "D":
		return UiConstants.color_rank_red()
	return UiConstants.color_rank_gold()


func set_highlight(enabled: bool) -> void:
	_apply_highlight(enabled)


func _apply_highlight(enabled: bool) -> void:
	var highlight := _highlight if is_instance_valid(_highlight) else get_node_or_null("Content/HighlightBorder") as Panel
	if highlight != null:
		highlight.visible = enabled
	if enabled:
		modulate = Color(1.15, 1.1, 1.0)
	else:
		modulate = Color.WHITE
	_apply_playable()
