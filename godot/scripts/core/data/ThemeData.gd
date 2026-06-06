class_name ThemeData
extends Resource

## Définition data-driven d'un thème visuel (PR Theme Foundation).

@export var id: String = ""
@export var name_key: String = ""
@export var layout_id: String = ""
@export var fallback_theme_id: String = ""

@export var main_menu_background: String = ""
@export var home_button_background: String = ""
@export var hud_panel: String = ""
@export var table_background: String = ""
@export var menu_icons_dir: String = ""
@export var menu_icon_suffix: String = ""

@export var color_title: Color = Color("#E8C97A")
@export var color_subtitle: Color = Color("#C44A4A")
@export var color_panel_border: Color = Color("#C4A574")
@export var color_panel_bg: Color = Color("#12121C")
@export var color_tagline: Color = Color("#D8C090")
@export var color_decor_accent: Color = Color("#B33A3A")
@export var color_background: Color = Color("#0A0A12")

@export var sound_pack_id: String = ""
@export var game_assets: ThemeGameAssets


func get_display_name() -> String:
	return I18n.tr_key(name_key)
