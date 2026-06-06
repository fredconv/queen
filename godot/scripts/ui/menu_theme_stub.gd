class_name MenuThemeStub
extends RefCounted

## Deprecated — délègue à ThemeRegistry / ThemeData (PR Theme Foundation).
## Conservé pour compat éditeur @tool et chemins legacy.

const BACKGROUND_COLOR := Color("#0A0A12")
const PANEL_BG := Color("#12121C")
const PANEL_BORDER := Color("#C4A574")
const TITLE_COLOR := Color("#E8C97A")
const SUBTITLE_COLOR := Color("#C44A4A")
const TAGLINE_COLOR := Color("#D8C090")
const DECOR_ACCENT := Color("#B33A3A")

const HUD_PANEL_TEXTURE := "res://assets/themes/gothic/sprites/hud_panel_left.png"
const BUTTON_TEXTURE := "res://assets/themes/gothic/sprites/buttons_ui_sheet.png"
const MAIN_MENU_BACKGROUND := "res://assets/themes/gothic/sprites/layout_accueil_no_menu.png"
const HOME_BUTTON_BACKGROUND := "res://assets/themes/gothic/sprites/hud_home_bouton_background.png"
const MENU_ICONS_SHEET := "res://assets/themes/gothic/ui_icons_master_gothic.png"


static func get_active_theme() -> ThemeData:
	if Engine.is_editor_hint():
		return null
	return ThemeRegistry.get_active_theme()


static func home_button_background_path() -> String:
	var theme := get_active_theme()
	if theme != null and not theme.home_button_background.is_empty():
		return theme.home_button_background
	return HOME_BUTTON_BACKGROUND


static func main_menu_background_path() -> String:
	var theme := get_active_theme()
	if theme != null and not theme.main_menu_background.is_empty():
		return theme.main_menu_background
	return MAIN_MENU_BACKGROUND


static func title_color() -> Color:
	var theme := get_active_theme()
	if theme != null:
		return theme.color_title
	return TITLE_COLOR


static func make_panel_style() -> StyleBoxFlat:
	var theme := get_active_theme()
	var style := StyleBoxFlat.new()
	style.bg_color = theme.color_panel_bg if theme != null else PANEL_BG
	style.border_color = theme.color_panel_border if theme != null else PANEL_BORDER
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(8)
	return style
