class_name UiConstants
extends RefCounted

## Couleurs et constantes partagées par Shop, Table et RoundEnd (PR2).
## Couleurs gameplay : getters thématiques via ThemeRegistry (PR SNES in-game).

const _DEFAULT_COLOR_TEXT := Color("#D8C090")
const _DEFAULT_COLOR_TEXT_ON_BACKGROUND := Color("#D8C090")
const _DEFAULT_COLOR_TRICK_PLAYER := Color("#E8D4A8")
const _DEFAULT_COLOR_PANEL_BG := Color("#0A0A12")
const _DEFAULT_COLOR_PANEL_BORDER := Color("#C4A574")
const _DEFAULT_COLOR_LEADER := Color("#E8C97A")
const _DEFAULT_COLOR_BORDER_RECENT := Color("#B33A3A")
const _DEFAULT_COLOR_BORDER_PLAYED := Color("#5A5A5A")
const _DEFAULT_COLOR_SHOP_FEEDBACK := Color("#C44A4A")
const _DEFAULT_COLOR_ROUND_END_TITLE := Color("#E8C97A")
const _DEFAULT_COLOR_ROUND_END_QUOTE := Color("#C44A4A")
const _DEFAULT_COLOR_ROUND_END_WINNER := Color("#E8C97A")
const _DEFAULT_COLOR_CARD_BG := Color("#1E1E2A")
const _DEFAULT_COLOR_RANK_RED := Color("#E85D5D")
const _DEFAULT_COLOR_RANK_GOLD := Color("#C4A574")

const RUN_PLAYER_NAME := "RunPlayer"

const SEAT_BOTTOM := "BOTTOM"
const SEAT_TOP := "TOP"
const SEAT_LEFT := "LEFT"
const SEAT_RIGHT := "RIGHT"
const OPPONENT_SEAT_ORDER := [SEAT_TOP, SEAT_LEFT, SEAT_RIGHT]
const SIDE_RAIL_OPPONENT_ORDER := ["Accountant", "Widow", "Butcher"]
const SEAT_POSITION_BY_NAME := {
	"RunPlayer": SEAT_BOTTOM,
	"Accountant": SEAT_TOP,
	"Widow": SEAT_LEFT,
	"Butcher": SEAT_RIGHT,
}

const SEAT_PORTRAIT_SIZE := Vector2(50, 64)
const SEAT_CARD_SIZE_SIDE := Vector2(108, 162)
const SEAT_PLACEHOLDER_SCALE := 0.72

const SEAT_BORDER_NEUTRAL := 0
const SEAT_BORDER_PLAYED := 1
const SEAT_BORDER_RECENT := 2
const SEAT_BORDER_WINNER := 3

const RANK_ORDER := ["2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K", "A"]

const SEAT_PULSE_SEC := 0.55
const SEAT_CARD_LAND_SEC := 0.2
const TRICK_WINNER_HIGHLIGHT_SEC := 4.0

const CARD_HOVER_LIFT_PX := 11.0
const CARD_HOVER_TWEEN_SEC := 0.1

const ROUND_END_DIMMER_ALPHA := 0.72
const ROUND_END_PORTRAIT_SIZE := Vector2(72, 92)
const ROUND_END_WINNER_SCALE := 1.1
const ROUND_END_LOSER_MODULATE := 0.6
const ROUND_END_PLAYER_ORDER := ["Accountant", "Widow", "Butcher", "RunPlayer"]

const VICTORY_QUOTE_BY_NAME := {
	"RunPlayer": "La Reine règne. Encore.",
}

const SHOP_SLOT_RECT := Rect2(0.245, 0.25, 0.514, 0.30)
const SHOP_BG_VIEWPORT_FILL := 0.88
const SHOP_RELIC_SIZE := Vector2(100, 270)
const SHOP_DIMMER_ALPHA := 0.58
const SHOP_COST_FONT_SIZE := 18
const SHOP_FEEDBACK_FADE_SEC := 2.5


static func color_text() -> Color:
	return ThemeRegistry.get_game_color("color_text", _DEFAULT_COLOR_TEXT)


static func color_text_on_background() -> Color:
	return ThemeRegistry.get_game_color("color_text_on_background", _DEFAULT_COLOR_TEXT_ON_BACKGROUND)


static func color_trick_player() -> Color:
	return ThemeRegistry.get_game_color("color_trick_player", _DEFAULT_COLOR_TRICK_PLAYER)


static func color_panel_bg() -> Color:
	return ThemeRegistry.get_game_color("color_panel_bg", _DEFAULT_COLOR_PANEL_BG)


static func color_panel_border() -> Color:
	return ThemeRegistry.get_game_color("color_panel_border", _DEFAULT_COLOR_PANEL_BORDER)


static func color_leader() -> Color:
	return ThemeRegistry.get_game_color("color_leader", _DEFAULT_COLOR_LEADER)


static func color_border_recent() -> Color:
	return ThemeRegistry.get_game_color("color_border_recent", _DEFAULT_COLOR_BORDER_RECENT)


static func color_border_played() -> Color:
	return ThemeRegistry.get_game_color("color_border_played", _DEFAULT_COLOR_BORDER_PLAYED)


static func color_shop_cost_affordable() -> Color:
	return color_leader()


static func color_shop_cost_unaffordable() -> Color:
	return color_round_end_quote()


static func color_shop_feedback() -> Color:
	return ThemeRegistry.get_game_color("color_shop_feedback", _DEFAULT_COLOR_SHOP_FEEDBACK)


static func color_round_end_title() -> Color:
	return ThemeRegistry.get_game_color("color_round_end_title", _DEFAULT_COLOR_ROUND_END_TITLE)


static func color_round_end_quote() -> Color:
	return ThemeRegistry.get_game_color("color_round_end_quote", _DEFAULT_COLOR_ROUND_END_QUOTE)


static func color_round_end_winner() -> Color:
	return ThemeRegistry.get_game_color("color_round_end_winner", _DEFAULT_COLOR_ROUND_END_WINNER)


static func color_card_bg() -> Color:
	return ThemeRegistry.get_game_color("color_card_bg", _DEFAULT_COLOR_CARD_BG)


static func color_rank_red() -> Color:
	return ThemeRegistry.get_game_color("color_rank_red", _DEFAULT_COLOR_RANK_RED)


static func color_rank_gold() -> Color:
	return ThemeRegistry.get_game_color("color_rank_gold", _DEFAULT_COLOR_RANK_GOLD)


static func make_placeholder_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color_panel_bg()
	style.border_color = color_panel_border()
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(0)
	return style


static func make_seat_border_style(border_color: Color, border_width: int = 3) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0)
	style.border_color = border_color
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(0)
	return style


static func portrait_path_for(player_name: String) -> String:
	return ThemeRegistry.resolve_portrait(player_name)


static func portrait_texture_for(player_name: String) -> Texture2D:
	return ThemeRegistry.resolve_portrait_texture(player_name)


static func shop_background_path() -> String:
	return str(ThemeRegistry.resolve_shop_background().get("path", ""))


static func shop_bg_texture_size() -> Vector2:
	var resolved: Variant = ThemeRegistry.resolve_shop_background().get("size", Vector2.ZERO)
	if resolved is Vector2:
		return resolved
	return Vector2.ZERO


static func seat_display_name(player_name: String) -> String:
	return "%s (toi)" % player_name if player_name == RUN_PLAYER_NAME else player_name
