class_name ThemeGameAssets
extends Resource

## Sprites in-game d'un thème (table, HUD, cartes, portraits, boutique).

@export var fallback_assets_path: String = ""

# Table / HUD
@export var hud_panel: String = ""
@export var table_background: String = ""

# Cartes
@export var card_frame: String = ""
@export var card_back: String = ""
@export var relic_frame: String = ""
@export var suit_heart: String = ""
@export var suit_diamond: String = ""
@export var suit_spade: String = ""
@export var suit_club: String = ""

# Portraits (noms bridge)
@export var portrait_player: String = ""
@export var portrait_accountant: String = ""
@export var portrait_butcher: String = ""
@export var portrait_widow: String = ""

# Boutique / overlays plein écran
@export var shop_background: String = ""
@export var shop_bg_texture_size: Vector2 = Vector2(1369, 1149)
@export var buttons_ui_sheet: String = ""

# Couleurs UI gameplay (remplace les constantes gothiques hardcodées)
@export var color_text: Color = Color("#D8C090")
@export var color_text_on_background: Color = Color("#D8C090")
@export var color_trick_player: Color = Color("#E8D4A8")
@export var color_panel_bg: Color = Color("#0A0A12")
@export var color_panel_border: Color = Color("#C4A574")
@export var color_leader: Color = Color("#E8C97A")
@export var color_border_recent: Color = Color("#B33A3A")
@export var color_border_played: Color = Color("#5A5A5A")
@export var color_shop_feedback: Color = Color("#C44A4A")
@export var color_round_end_title: Color = Color("#E8C97A")
@export var color_round_end_quote: Color = Color("#C44A4A")
@export var color_round_end_winner: Color = Color("#E8C97A")
@export var color_card_bg: Color = Color("#1E1E2A")
@export var color_rank_red: Color = Color("#E85D5D")
@export var color_rank_gold: Color = Color("#C4A574")


func portrait_path_for(player_name: String) -> String:
	match player_name:
		"RunPlayer":
			return portrait_player
		"Accountant":
			return portrait_accountant
		"Butcher":
			return portrait_butcher
		"Widow":
			return portrait_widow
		_:
			return ""


func suit_path_for(suit_key: String) -> String:
	match suit_key:
		"H":
			return suit_heart
		"D":
			return suit_diamond
		"S":
			return suit_spade
		"C":
			return suit_club
		_:
			return ""
