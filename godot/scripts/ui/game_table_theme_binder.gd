class_name GameTableThemeBinder
extends RefCounted

## Applique textures + couleurs du thème actif sur GameTable (PR SNES in-game).

const _HUD_PATCH_PATH := "MarginContainer/RootHBox/HudPanel/HudPatch"
const _TABLE_FELT_PATH := "MarginContainer/RootHBox/MainVBox/TableRow/TrickPanel/TableFelt"
const _BG_PATH := "Background"


static func apply(root: Control) -> void:
	if root == null:
		return
	var theme := ThemeRegistry.get_active_theme()
	var assets := ThemeRegistry.get_active_game_assets()
	_apply_background(root, theme)
	_apply_hud_patch(root, assets)
	_apply_table_felt(root, assets)


static func _apply_background(root: Control, theme: ThemeData) -> void:
	var bg := root.get_node_or_null(_BG_PATH) as ColorRect
	if bg != null and theme != null:
		bg.color = theme.color_background


static func _apply_hud_patch(root: Control, assets: ThemeGameAssets) -> void:
	var patch := root.get_node_or_null(_HUD_PATCH_PATH) as NinePatchRect
	if patch == null:
		return
	var path := ThemeRegistry.resolve_game_asset_path(assets, "hud_panel") if assets != null else ""
	if path.is_empty():
		return
	var tex := ThemeRegistry.resolve_texture(path)
	if tex == null:
		return
	patch.texture = tex
	patch.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


static func _apply_table_felt(root: Control, assets: ThemeGameAssets) -> void:
	var felt := root.get_node_or_null(_TABLE_FELT_PATH) as NinePatchRect
	if felt == null:
		return
	var path := ""
	if assets != null:
		path = ThemeRegistry.resolve_game_asset_path(assets, "table_background")
	if path.is_empty() and ThemeRegistry.get_active_theme() != null:
		path = ThemeRegistry.get_active_theme().table_background
	if path.is_empty():
		return
	var tex := ThemeRegistry.resolve_texture(path)
	if tex == null:
		return
	felt.texture = tex
	felt.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
