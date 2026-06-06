extends RefCounted
class_name SpriteUI

## Styles boutons et StyleBox depuis la feuille de sprites Phase A.

const BUTTON_MARGIN := 16
const BUTTON_CONTENT_MARGIN := 8


static func apply_button_styles(button: Button) -> void:
	var sheet_path := _resolve_buttons_sheet_path()
	if sheet_path.is_empty():
		return
	var tex := ThemeRegistry.resolve_texture(sheet_path)
	if tex == null:
		return
	var sheet_w := float(tex.get_width()) / 3.0
	var sheet_h := float(tex.get_height())
	var base := _make_stylebox(tex, 0, sheet_w, sheet_h)
	button.add_theme_stylebox_override("normal", base)
	button.add_theme_stylebox_override("hover", base.duplicate())
	button.add_theme_stylebox_override("pressed", base.duplicate())
	button.add_theme_stylebox_override("disabled", base.duplicate())
	button.add_theme_stylebox_override("focus", base.duplicate())
	var text_color := UiConstants.color_panel_border()
	button.add_theme_color_override("font_color", text_color)
	button.add_theme_color_override("font_hover_color", text_color)
	button.add_theme_color_override("font_pressed_color", text_color)
	button.add_theme_color_override("font_disabled_color", text_color.darkened(0.35))
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if button.custom_minimum_size.y < 44.0:
		button.custom_minimum_size.y = 44.0
	_hook_button_modulate_hover(button)


static func _resolve_buttons_sheet_path() -> String:
	var assets := ThemeRegistry.get_active_game_assets()
	if assets == null:
		return ""
	return ThemeRegistry.resolve_game_asset_path(assets, "buttons_ui_sheet")


static func _hook_button_modulate_hover(button: Button) -> void:
	if button.has_meta("sprite_ui_modulate_hook"):
		return
	button.set_meta("sprite_ui_modulate_hook", true)
	button.mouse_entered.connect(func() -> void:
		if not button.disabled:
			button.modulate = Color(1.14, 1.1, 1.02)
	)
	button.mouse_exited.connect(func() -> void:
		button.modulate = Color.WHITE
	)
	button.button_down.connect(func() -> void:
		if not button.disabled:
			button.modulate = Color(0.88, 0.86, 0.82)
	)
	button.button_up.connect(func() -> void:
		if not button.disabled and button.is_hovered():
			button.modulate = Color(1.14, 1.1, 1.02)
		else:
			button.modulate = Color.WHITE
	)


static func make_transparent_button_style() -> StyleBoxEmpty:
	return StyleBoxEmpty.new()


static func _make_stylebox(
	sheet: Texture2D, state_index: int, region_w: float, region_h: float
) -> StyleBoxTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(state_index * region_w, 0.0, region_w, region_h)
	var style := StyleBoxTexture.new()
	style.texture = atlas
	style.set_texture_margin_all(BUTTON_MARGIN)
	style.content_margin_left = BUTTON_CONTENT_MARGIN
	style.content_margin_top = BUTTON_CONTENT_MARGIN
	style.content_margin_right = BUTTON_CONTENT_MARGIN
	style.content_margin_bottom = BUTTON_CONTENT_MARGIN
	style.draw_center = true
	return style
