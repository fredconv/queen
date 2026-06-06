class_name MenuIconAtlas
extends RefCounted

## Icônes menu — PNG par thème (ThemeData.menu_icons_dir + menu_icon_suffix).

const DEFAULT_ICONS_DIR := "res://assets/themes/gothic/queen_gothic_icons_contour_cropped/"
const DEFAULT_ICON_SUFFIX := ""

# Ligne 1 du spritesheet (boutons menu accueil)
const ID_NEW_RUN := "01_icon_new_run_crown"
const ID_CODEX := "02_icon_codex_book"
const ID_RELICS := "03_icon_relics_pendant"
const ID_STATS := "04_icon_stats_bars"
const ID_OPTIONS := "05_icon_options_cog"

# Alias legacy (grille 5×5 row 0) — compat icon_grid dans les .tscn
const ICON_CROWN := Vector2i(0, 0)
const ICON_BOOK := Vector2i(1, 0)
const ICON_AMULET := Vector2i(2, 0)
const ICON_BAR_CHART := Vector2i(3, 0)
const ICON_GEAR := Vector2i(4, 0)


static func icons_dir() -> String:
	if Engine.is_editor_hint():
		return DEFAULT_ICONS_DIR
	var theme := ThemeRegistry.get_active_theme()
	if theme != null and not theme.menu_icons_dir.is_empty():
		return theme.menu_icons_dir
	return DEFAULT_ICONS_DIR


static func icon_suffix() -> String:
	if Engine.is_editor_hint():
		return DEFAULT_ICON_SUFFIX
	var theme := ThemeRegistry.get_active_theme()
	if theme != null:
		return theme.menu_icon_suffix
	return DEFAULT_ICON_SUFFIX


static func path_for(icon_id: String) -> String:
	if icon_id.begins_with("res://"):
		return icon_id
	var dir := icons_dir()
	if not dir.ends_with("/"):
		dir += "/"
	return dir + icon_id + icon_suffix() + ".png"


static func load_icon(icon_id: String) -> Texture2D:
	if icon_id.is_empty():
		push_error("MenuIconAtlas: icon_id vide")
		return null
	var path := path_for(icon_id)
	if not ResourceLoader.exists(path):
		push_error("MenuIconAtlas: texture introuvable %s" % path)
		return null
	return load(path) as Texture2D


static func icon_id_for_grid(grid: Vector2i) -> String:
	match grid:
		ICON_CROWN:
			return ID_NEW_RUN
		ICON_BOOK:
			return ID_CODEX
		ICON_AMULET:
			return ID_RELICS
		ICON_BAR_CHART:
			return ID_STATS
		ICON_GEAR:
			return ID_OPTIONS
		_:
			push_warning("MenuIconAtlas: grille inconnue %s — couronne par défaut" % grid)
			return ID_NEW_RUN


## Compat — préférer load_icon(icon_id).
static func create_icon_texture(grid_pos: Vector2i, _region_offset: Vector2i = Vector2i.ZERO) -> Texture2D:
	return load_icon(icon_id_for_grid(grid_pos))
