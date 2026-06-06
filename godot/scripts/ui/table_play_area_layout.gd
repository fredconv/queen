class_name TablePlayAreaLayout
extends RefCounted

## Centre et agrandit le groupe sièges + cartes pour remplir la surface verte de la table.

const SEAT_CLIP_PATH := (
	"MarginContainer/RootHBox/MainVBox/TableRow/TrickPanel/TrickMargin/SeatClip"
)
const TRICK_MARGIN_PATH := (
	"MarginContainer/RootHBox/MainVBox/TableRow/TrickPanel/TrickMargin"
)
const TABLE_FELT_PATH := (
	"MarginContainer/RootHBox/MainVBox/TableRow/TrickPanel/TableFelt"
)
## Marge intérieure supplémentaire au-delà du cadre bois (patch) du tapis.
const FELT_INNER_PADDING := 10
## Fraction de SeatClip utilisée — laisser de l'air pour cartes aux extrémités.
const PLAY_AREA_FILL_RATIO := 0.84
const PLAY_AREA_MIN_SCALE := 1.0
const PLAY_AREA_MAX_SCALE := 2.4


static func install(root: Control) -> void:
	if root == null:
		return
	_sync_trick_margins(root)
	var seat_clip := root.get_node_or_null(SEAT_CLIP_PATH) as Control
	if seat_clip == null:
		return
	_ensure_wrapper(seat_clip)
	if seat_clip.has_meta("table_play_area_layout_hook"):
		refresh(root)
		return
	seat_clip.set_meta("table_play_area_layout_hook", true)
	seat_clip.resized.connect(func() -> void:
		refresh(root)
	)
	refresh(root)


static func refresh(root: Control) -> void:
	if root == null:
		return
	var seat_clip := root.get_node_or_null(SEAT_CLIP_PATH) as Control
	if seat_clip == null or not seat_clip.has_meta("table_play_scale_root"):
		return
	var scale_root: Control = seat_clip.get_meta("table_play_scale_root")
	var seat_layout: Control = seat_clip.get_meta("table_play_seat_layout")
	if scale_root == null or seat_layout == null:
		return

	seat_layout.scale = Vector2.ONE
	seat_layout.position = Vector2.ZERO
	scale_root.custom_minimum_size = Vector2.ZERO
	scale_root.size = Vector2.ZERO

	seat_layout.queue_sort()
	var content := seat_layout.get_combined_minimum_size()
	if content.x < 8.0 or content.y < 8.0:
		return

	var area := seat_clip.size
	if area.x < 8.0 or area.y < 8.0:
		return

	var target := area * PLAY_AREA_FILL_RATIO
	var scale_factor := minf(target.x / content.x, target.y / content.y)
	scale_factor = clampf(scale_factor, PLAY_AREA_MIN_SCALE, PLAY_AREA_MAX_SCALE)

	var scaled_size := content * scale_factor
	scale_root.custom_minimum_size = scaled_size
	scale_root.size = scaled_size
	seat_layout.scale = Vector2(scale_factor, scale_factor)


static func _ensure_wrapper(seat_clip: Control) -> void:
	if seat_clip.get_node_or_null("PlayAreaCenter") != null:
		return
	var seat_layout := seat_clip.get_node_or_null("SeatLayout") as Control
	if seat_layout == null:
		return

	seat_clip.remove_child(seat_layout)

	var center := CenterContainer.new()
	center.name = "PlayAreaCenter"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var scale_root := Control.new()
	scale_root.name = "PlayAreaScaleRoot"
	scale_root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	scale_root.add_child(seat_layout)
	center.add_child(scale_root)
	seat_clip.add_child(center)

	seat_clip.set_meta("table_play_scale_root", scale_root)
	seat_clip.set_meta("table_play_seat_layout", seat_layout)


static func _sync_trick_margins(root: Control) -> void:
	var trick_margin := root.get_node_or_null(TRICK_MARGIN_PATH) as MarginContainer
	var felt := root.get_node_or_null(TABLE_FELT_PATH) as NinePatchRect
	if trick_margin == null or felt == null:
		return
	var pad := FELT_INNER_PADDING
	trick_margin.add_theme_constant_override("margin_left", felt.patch_margin_left + pad)
	trick_margin.add_theme_constant_override("margin_top", felt.patch_margin_top + pad)
	trick_margin.add_theme_constant_override("margin_right", felt.patch_margin_right + pad)
	trick_margin.add_theme_constant_override("margin_bottom", felt.patch_margin_bottom + pad)
