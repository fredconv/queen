@tool
class_name ShopOverlay
extends CanvasLayer

## Overlay boutique plein écran — arbre UI dans `scenes/ui/Shop.tscn` (PR UI Composition).

signal input_action(action: Dictionary)
signal relic_tooltip_show(relic_name: String, description: String)
signal relic_tooltip_hide()

const RELIC_WIDGET_SCENE := preload("res://scenes/relic_widget.tscn")
## Pas de preload de Shop.tscn ici (cycle : la scène référence ce script).
const SHOP_SCENE_PATH := "res://scenes/ui/Shop.tscn"

@export_group("Editor Preview")
## Thème affiché dans l’éditeur / F6 (liste : plugin Queen Editor ou enum ci-dessous).
@export_enum("theme.gothic", "theme.snes") var editor_preview_theme_id: String = "theme.gothic"

@onready var _dimmer: ColorRect = %ShopDimmer
@onready var _bg_panel: Control = %ShopBgPanel
@onready var _bg_texture: TextureRect = %ShopBackground
@onready var _slot: Control = %ShopSlot
@onready var _strip: HBoxContainer = %ShopStrip
@onready var _feedback: Label = %ShopFeedback

var _gold: int = 0
var _cost: int = 0
var _feedback_tween: Tween
var _editor_last_preview_theme: String = ""
var _standalone_preview_active: bool = false


static func create() -> ShopOverlay:
	var packed := load(SHOP_SCENE_PATH) as PackedScene
	if packed == null:
		push_error("ShopOverlay: cannot load %s" % SHOP_SCENE_PATH)
		return null
	return packed.instantiate() as ShopOverlay


func _enter_tree() -> void:
	if Engine.is_editor_hint():
		set_process(true)
		_sync_preview_theme_from_child()
		_editor_last_preview_theme = editor_preview_theme_id


func _exit_tree() -> void:
	if _standalone_preview_active and not Engine.is_editor_hint():
		_standalone_preview_active = false
		AudioManager.clear_preview_ambient_theme()
	if Engine.is_editor_hint():
		set_process(false)


func _process(_delta: float) -> void:
	if not Engine.is_editor_hint():
		return
	if not _sync_preview_theme_from_child():
		return
	_editor_last_preview_theme = editor_preview_theme_id
	_apply_editor_theme_preview()


func _ready() -> void:
	layer = 60
	_apply_slot_anchors()
	if not get_viewport().size_changed.is_connected(_on_viewport_resized):
		get_viewport().size_changed.connect(_on_viewport_resized)
	if Engine.is_editor_hint():
		call_deferred("_apply_editor_theme_preview")
	elif _is_standalone_scene_run():
		_sync_preview_theme_from_child()
		_run_standalone_preview()
	else:
		_apply_runtime_theme()
		visible = false


func _on_child_editor_theme_changed(theme_id: String) -> void:
	editor_preview_theme_id = theme_id
	_editor_last_preview_theme = theme_id
	_apply_editor_theme_preview()


func _sync_preview_theme_from_child() -> bool:
	var child := get_node_or_null("ThemePreviewEditor")
	if child == null:
		return false
	var theme_id: Variant = child.get("preview_theme")
	if theme_id == null or str(theme_id).is_empty():
		return false
	var next_id := str(theme_id)
	if next_id == editor_preview_theme_id:
		return false
	editor_preview_theme_id = next_id
	return true


func _apply_runtime_theme() -> void:
	_dimmer.color = Color(0.0, 0.0, 0.0, UiConstants.SHOP_DIMMER_ALPHA)
	_feedback.add_theme_color_override("font_color", UiConstants.color_shop_feedback())
	_apply_shop_background_texture("")


func _apply_editor_theme_preview() -> void:
	if not Engine.is_editor_hint():
		return
	_resolve_scene_nodes()
	var theme_id := ThemedEditorPreview.resolve_theme_id(editor_preview_theme_id)
	if is_instance_valid(_dimmer):
		_dimmer.color = Color(0.0, 0.0, 0.0, UiConstants.SHOP_DIMMER_ALPHA)
	if is_instance_valid(_feedback):
		_feedback.add_theme_color_override(
			"font_color",
			ThemeRegistry.get_game_color_for_theme(
				theme_id, "color_shop_feedback", UiConstants.color_shop_feedback()
			)
		)
	_apply_shop_background_texture(theme_id)
	visible = true
	_layout_panel()
	for child in get_children():
		if child.name == "ThemePreviewEditor":
			continue
		ThemedEditorPreview.apply_preview_theme_subtree(child, theme_id)
	if is_instance_valid(_bg_texture):
		_bg_texture.queue_redraw()


func _resolve_scene_nodes() -> void:
	if not is_instance_valid(_dimmer):
		_dimmer = _find_scene_node("%ShopDimmer", "Root/ShopDimmer") as ColorRect
	if not is_instance_valid(_bg_panel):
		_bg_panel = _find_scene_node("%ShopBgPanel", "Root/ShopCenter/ShopBgPanel") as Control
	if not is_instance_valid(_bg_texture):
		_bg_texture = _find_scene_node(
			"%ShopBackground", "Root/ShopCenter/ShopBgPanel/ShopBackground"
		) as TextureRect
	if not is_instance_valid(_slot):
		_slot = _find_scene_node("%ShopSlot", "Root/ShopCenter/ShopBgPanel/ShopSlot") as Control
	if not is_instance_valid(_strip):
		_strip = _find_scene_node(
			"%ShopStrip", "Root/ShopCenter/ShopBgPanel/ShopSlot/SlotVBox/ShopStrip"
		) as HBoxContainer
	if not is_instance_valid(_feedback):
		_feedback = _find_scene_node(
			"%ShopFeedback", "Root/ShopCenter/ShopBgPanel/ShopSlot/SlotVBox/ShopFeedback"
		) as Label


func _find_scene_node(unique_name: String, fallback_path: String) -> Node:
	var node := get_node_or_null(NodePath(unique_name))
	if node == null and not fallback_path.is_empty():
		node = get_node_or_null(NodePath(fallback_path))
	return node


func _is_standalone_scene_run() -> bool:
	## F6 sur Shop.tscn : scène racine = cette couche (pas le cas dans GameTable).
	return not Engine.is_editor_hint() and get_tree().current_scene == self


func _run_standalone_preview() -> void:
	_standalone_preview_active = true
	var theme_id := ThemedEditorPreview.resolve_theme_id(editor_preview_theme_id)
	AudioManager.set_preview_ambient_theme(theme_id)
	_apply_shop_background_texture(theme_id)
	_feedback.add_theme_color_override(
		"font_color",
		ThemeRegistry.get_game_color_for_theme(
			theme_id, "color_shop_feedback", UiConstants.color_shop_feedback()
		)
	)
	visible = true
	_layout_panel()
	show_shop({
		"cost": 10,
		"gold": 15,
		"options": [
			{
				"index": 1,
				"name": "Pacte de Sang (aperçu)",
				"description": "Relique pilote — scène Shop.tscn lancée seule (F6).",
				"item_type": "relic",
			},
			{
				"index": 2,
				"name": "Augment (aperçu)",
				"description": "Badge augment — données fictives pour l’éditeur.",
				"item_type": "augment",
			},
		],
	})


func _apply_shop_background_texture(theme_id: String = "") -> void:
	_resolve_scene_nodes()
	var bg := _bg_texture
	if not is_instance_valid(bg):
		return
	var path := ""
	if theme_id.is_empty():
		path = str(ThemeRegistry.resolve_shop_background().get("path", ""))
	else:
		path = ThemedEditorPreview.resolve_shop_background_path(theme_id)
	if path.is_empty() or not ResourceLoader.exists(path):
		return
	var tex: Texture2D = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
	if tex == null:
		tex = load(path) as Texture2D
	if tex == null:
		return
	bg.texture = tex
	bg.queue_redraw()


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
	_resolve_scene_nodes()
	if not is_instance_valid(_bg_panel):
		return
	var viewport_size := get_viewport().get_visible_rect().size
	var bg_size := _shop_bg_size_for_layout()
	var scale := minf(
		viewport_size.x * UiConstants.SHOP_BG_VIEWPORT_FILL / bg_size.x,
		viewport_size.y * UiConstants.SHOP_BG_VIEWPORT_FILL / bg_size.y
	)
	var display_size := bg_size * scale
	_bg_panel.custom_minimum_size = display_size
	_bg_panel.size = display_size


func _shop_bg_size_for_layout() -> Vector2:
	if Engine.is_editor_hint() or _is_standalone_scene_run():
		var resolved: Dictionary = ThemeRegistry.resolve_shop_background_for_theme(
			ThemedEditorPreview.resolve_theme_id(editor_preview_theme_id)
		)
		var size: Variant = resolved.get("size", Vector2.ZERO)
		if size is Vector2 and (size as Vector2).x > 0:
			return size
	return UiConstants.shop_bg_texture_size()


func show_shop(payload: Dictionary) -> void:
	if not is_instance_valid(_strip):
		return
	hide_shop()
	_cost = int(payload.get("cost", 0))
	_gold = int(payload.get("gold", 0))
	var affordable := _gold >= _cost
	var cost_label := "Coût : %d" % _cost
	var options: Array = payload.get("options", [])
	for option_data in options:
		if typeof(option_data) != TYPE_DICTIONARY:
			continue
		var option_index := int(option_data.get("index", 0))
		var option_name := str(option_data.get("name", "?"))
		var option_desc := str(option_data.get("description", ""))
		var item_type := str(option_data.get("item_type", "relic"))
		_strip.add_child(_make_shop_option(
			option_name,
			option_desc,
			cost_label,
			affordable,
			item_type,
			func() -> void:
				_on_relic_pressed(option_index)
		))
	var skip_btn := _make_choice_button(I18n.tr_key("ui.shop.skip"), func() -> void:
		input_action.emit({"type": "skip_shop"})
	)
	skip_btn.custom_minimum_size = Vector2(200, 52)
	_strip.add_child(skip_btn)
	_layout_panel()
	visible = true


func hide_shop() -> void:
	visible = false
	_clear_feedback()
	if not is_instance_valid(_strip):
		return
	for child in _strip.get_children():
		_strip.remove_child(child)
		child.queue_free()


func show_feedback(message: String) -> void:
	if not is_instance_valid(_feedback):
		return
	_clear_feedback()
	_feedback.text = message
	_feedback.modulate.a = 1.0
	_feedback.visible = true
	_feedback_tween = _feedback.create_tween()
	_feedback_tween.tween_interval(UiConstants.SHOP_FEEDBACK_FADE_SEC * 0.65)
	_feedback_tween.tween_property(_feedback, "modulate:a", 0.0, UiConstants.SHOP_FEEDBACK_FADE_SEC * 0.35)
	_feedback_tween.tween_callback(func() -> void:
		if is_instance_valid(_feedback):
			_feedback.visible = false
			_feedback.modulate.a = 1.0
	)


func show_cannot_afford(gold: int, cost: int) -> void:
	show_feedback("Pas assez d'or (tu as %d, il faut %d)" % [gold, cost])


func update_gold_cost(gold: int, cost: int) -> void:
	_gold = gold
	_cost = cost


func update_gold(gold: int) -> void:
	_gold = gold


func get_gold() -> int:
	return _gold


func get_cost() -> int:
	return _cost


func set_strip_locked(locked: bool) -> void:
	if is_instance_valid(_strip):
		_set_buttons_disabled_recursive(_strip, locked)


func refresh_theme() -> void:
	if Engine.is_editor_hint():
		_apply_editor_theme_preview()
	else:
		_apply_runtime_theme()


func _on_relic_pressed(option_index: int) -> void:
	if _gold < _cost:
		show_cannot_afford(_gold, _cost)
		return
	input_action.emit({"type": "choose_shop_option", "option": option_index})


func _clear_feedback() -> void:
	if _feedback_tween != null and _feedback_tween.is_valid():
		_feedback_tween.kill()
		_feedback_tween = null
	if is_instance_valid(_feedback):
		_feedback.visible = false
		_feedback.text = ""
		_feedback.modulate.a = 1.0


func _make_shop_option(
	relic_name: String,
	description: String,
	cost_label: String,
	affordable: bool,
	item_type: String,
	callback: Callable
) -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	column.size_flags_vertical = Control.SIZE_SHRINK_BEGIN

	if item_type == "augment":
		var badge := Label.new()
		badge.text = I18n.tr_key("ui.shop.augment")
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.add_theme_color_override("font_color", UiConstants.color_shop_feedback())
		badge.add_theme_font_size_override("font_size", 14)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(badge)

	var card_button := Button.new()
	card_button.flat = true
	card_button.focus_mode = Control.FOCUS_NONE
	card_button.custom_minimum_size = UiConstants.SHOP_RELIC_SIZE
	card_button.mouse_default_cursor_shape = (
		Control.CURSOR_POINTING_HAND if affordable else Control.CURSOR_ARROW
	)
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
	card.set_relic_name(relic_name)
	card.set_description(description)
	card.set_playable(affordable)

	card_button.pressed.connect(callback)
	card_button.mouse_entered.connect(func() -> void:
		_set_card_lift(card, affordable)
		card.set_hover_border(affordable)
		if affordable:
			relic_tooltip_show.emit(relic_name, description)
	)
	card_button.mouse_exited.connect(func() -> void:
		_set_card_lift(card, false)
		card.set_hover_border(false)
		relic_tooltip_hide.emit()
	)
	column.add_child(card_button)

	var cost := Label.new()
	cost.text = cost_label
	cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var cost_color := (
		UiConstants.color_shop_cost_affordable() if affordable
		else UiConstants.color_shop_cost_unaffordable()
	)
	cost.add_theme_color_override("font_color", cost_color)
	cost.add_theme_font_size_override("font_size", UiConstants.SHOP_COST_FONT_SIZE)
	cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(cost)
	return column


func _make_choice_button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(160, 44)
	button.clip_text = true
	button.autowrap_mode = TextServer.AUTOWRAP_OFF
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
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
