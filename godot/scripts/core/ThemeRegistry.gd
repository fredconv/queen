extends Node

## Autoload : index themes + sound packs depuis content/base (repo root + fallback res://).

const THEMES_DIR_TRES := "res://content/base/themes"
const SOUND_PACKS_DIR_TRES := "res://content/base/sound_packs"
const DEFAULT_THEME_ID := "theme.gothic"
const ACTIVE_THEME_SAVE := "user://active_theme.txt"

const LAYOUT_SCENES := {
	"layout.gothic": "res://scenes/main_menu/layouts/GothicMainMenuLayout.tscn",
	"layout.snes_main_menu": "res://scenes/main_menu/layouts/SnesMainMenuLayout.tscn",
}

var _themes_by_id: Dictionary = {}
var _sound_packs_by_id: Dictionary = {}
var _active_theme_id: String = DEFAULT_THEME_ID

var _missing_assets: PackedStringArray = PackedStringArray()
var _duplicate_ids: PackedStringArray = PackedStringArray()


func _ready() -> void:
	_load_all()
	_load_persisted_theme()
	if not _themes_by_id.has(_active_theme_id):
		push_error("ThemeRegistry: default theme missing: %s" % _active_theme_id)
	_print_boot_log()


func _repo_content_base() -> String:
	return RepoPaths.content_base_dir()


func _load_all() -> void:
	_missing_assets.clear()
	_duplicate_ids.clear()
	_themes_by_id.clear()
	_sound_packs_by_id.clear()
	_scan_themes_repo()
	_scan_sound_packs_repo()
	_scan_themes_tres_fallback()
	_scan_sound_packs_tres_fallback()
	_validate_theme_assets()


func _scan_themes_repo() -> void:
	_scan_resource_dir(_repo_content_base().path_join("themes"), _register_theme)


func _scan_sound_packs_repo() -> void:
	_scan_resource_dir(_repo_content_base().path_join("sound_packs"), _register_sound_pack)


func _scan_themes_tres_fallback() -> void:
	_scan_resource_dir_tres(THEMES_DIR_TRES, _register_theme_tres)


func _scan_sound_packs_tres_fallback() -> void:
	_scan_resource_dir_tres(SOUND_PACKS_DIR_TRES, _register_sound_pack_tres)


func _scan_resource_dir(dir_path: String, register_fn: Callable) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if not dir.current_is_dir() and entry.ends_with(".tres"):
			if entry.ends_with("_game_assets.tres"):
				entry = dir.get_next()
				continue
			var full_path := dir_path.path_join(entry)
			var resource: Variant = ResourceLoader.load(full_path)
			if resource == null:
				push_warning("ThemeRegistry: failed to load %s" % full_path)
			else:
				register_fn.call(resource, full_path)
		entry = dir.get_next()
	dir.list_dir_end()


func _scan_resource_dir_tres(dir_path: String, register_fn: Callable) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if not dir.current_is_dir() and entry.ends_with(".tres"):
			if entry.ends_with("_game_assets.tres"):
				entry = dir.get_next()
				continue
			var full_path := dir_path + "/" + entry
			var resource: Variant = load(full_path)
			if resource == null:
				push_warning("ThemeRegistry: failed to load %s" % full_path)
			else:
				register_fn.call(resource, full_path)
		entry = dir.get_next()
	dir.list_dir_end()


func _register_theme(resource: Variant, source_path: String) -> void:
	if not resource is ThemeData:
		push_warning("ThemeRegistry: not ThemeData %s" % source_path)
		return
	_register_theme_data(resource as ThemeData, source_path)


func _register_theme_tres(resource: Variant, source_path: String) -> void:
	if not resource is ThemeData:
		push_warning("ThemeRegistry: not ThemeData %s" % source_path)
		return
	var theme := resource as ThemeData
	if _themes_by_id.has(theme.id):
		return
	_register_theme_data(theme, source_path)


func _register_theme_data(theme: ThemeData, source_path: String) -> void:
	if theme.id.is_empty():
		push_warning("ThemeRegistry: theme missing id in %s" % source_path)
		return
	if _themes_by_id.has(theme.id):
		var msg := 'Duplicate theme id "%s" (%s)' % [theme.id, source_path]
		_duplicate_ids.append(msg)
		push_error("ThemeRegistry: %s" % msg)
		return
	_themes_by_id[theme.id] = theme


func _register_sound_pack(resource: Variant, source_path: String) -> void:
	if not resource is SoundPackData:
		push_warning("ThemeRegistry: not SoundPackData %s" % source_path)
		return
	_register_sound_pack_data(resource as SoundPackData, source_path)


func _register_sound_pack_tres(resource: Variant, source_path: String) -> void:
	if not resource is SoundPackData:
		push_warning("ThemeRegistry: not SoundPackData %s" % source_path)
		return
	var pack := resource as SoundPackData
	if _sound_packs_by_id.has(pack.id):
		return
	_register_sound_pack_data(pack, source_path)


func _register_sound_pack_data(pack: SoundPackData, source_path: String) -> void:
	if pack.id.is_empty():
		push_warning("ThemeRegistry: sound pack missing id in %s" % source_path)
		return
	if _sound_packs_by_id.has(pack.id):
		var msg := 'Duplicate sound pack id "%s" (%s)' % [pack.id, source_path]
		_duplicate_ids.append(msg)
		push_error("ThemeRegistry: %s" % msg)
		return
	_sound_packs_by_id[pack.id] = pack


func _validate_theme_assets() -> void:
	for theme_id in _themes_by_id:
		var theme: ThemeData = _themes_by_id[theme_id]
		for field_name in [
			"main_menu_background",
			"home_button_background",
			"hud_panel",
			"table_background",
		]:
			var path := str(theme.get(field_name))
			if path.is_empty():
				continue
			if not ResourceLoader.exists(path):
				_missing_assets.append("%s (%s)" % [theme_id, field_name])


func _print_boot_log() -> void:
	var dup_text := "none"
	if _duplicate_ids.size() > 0:
		dup_text = str(_duplicate_ids.size())
	var miss_text := "none"
	if _missing_assets.size() > 0:
		miss_text = ", ".join(_missing_assets)
	print("[ThemeRegistry] Loaded themes: %d" % _themes_by_id.size())
	print("[ThemeRegistry] Loaded sound packs: %d" % _sound_packs_by_id.size())
	print("[ThemeRegistry] Active theme: %s" % _active_theme_id)
	print("[ThemeRegistry] Duplicate IDs: %s" % dup_text)
	print("[ThemeRegistry] Missing assets: %s" % miss_text)
	for dup in _duplicate_ids:
		print("[ThemeRegistry] ERROR duplicate: %s" % dup)
	for miss in _missing_assets:
		push_warning("ThemeRegistry missing asset: %s" % miss)


func get_theme_by_id(theme_id: String) -> ThemeData:
	var theme: Variant = _themes_by_id.get(theme_id)
	if theme is ThemeData:
		return theme
	return null


func get_active_theme() -> ThemeData:
	var theme := get_theme_by_id(_active_theme_id)
	if theme != null:
		return theme
	return get_theme_by_id(DEFAULT_THEME_ID)


func set_active_theme(theme_id: String) -> void:
	if not _themes_by_id.has(theme_id):
		push_warning("ThemeRegistry: unknown theme id %s" % theme_id)
		return
	_active_theme_id = theme_id
	print("[ThemeRegistry] Active theme set to: %s" % theme_id)
	AudioManager.refresh_from_active_theme()


func persist_active_theme() -> void:
	var file := FileAccess.open(ACTIVE_THEME_SAVE, FileAccess.WRITE)
	if file == null:
		push_warning("ThemeRegistry: cannot write %s" % ACTIVE_THEME_SAVE)
		return
	file.store_string(_active_theme_id)
	file.close()


func get_active_theme_id() -> String:
	return _active_theme_id


## IDs triés pour listes déroulantes éditeur (s’agrandit quand on ajoute un .tres thème).
func get_registered_theme_ids() -> PackedStringArray:
	var ids: Array = []
	for key in _themes_by_id.keys():
		ids.append(str(key))
	ids.sort()
	return PackedStringArray(ids)


func get_game_assets_for_theme(theme_id: String) -> ThemeGameAssets:
	var theme := get_theme_by_id(theme_id)
	if theme != null and theme.game_assets != null:
		return theme.game_assets
	if theme_id != DEFAULT_THEME_ID:
		return get_game_assets_for_theme(DEFAULT_THEME_ID)
	return null


func resolve_game_asset_path_for_theme(theme_id: String, field: String) -> String:
	var visited: Dictionary = {}
	return _resolve_game_asset_path_for_theme_impl(theme_id, field, visited)


func _resolve_game_asset_path_for_theme_impl(theme_id: String, field: String, visited: Dictionary) -> String:
	if theme_id.is_empty() or visited.has(theme_id):
		return ""
	visited[theme_id] = true
	var theme := get_theme_by_id(theme_id)
	if theme == null:
		if theme_id != DEFAULT_THEME_ID:
			return _resolve_game_asset_path_for_theme_impl(DEFAULT_THEME_ID, field, visited)
		return ""
	var assets := theme.game_assets
	if assets != null:
		var path := _game_asset_field_path(assets, field)
		if not path.is_empty() and ResourceLoader.exists(path):
			return path
		if not assets.fallback_assets_path.is_empty():
			var fallback := load(assets.fallback_assets_path) as ThemeGameAssets
			if fallback != null:
				var fb_path := _game_asset_field_path(fallback, field)
				if not fb_path.is_empty() and ResourceLoader.exists(fb_path):
					return fb_path
	if not theme.fallback_theme_id.is_empty() and theme.fallback_theme_id != theme_id:
		return _resolve_game_asset_path_for_theme_impl(theme.fallback_theme_id, field, visited)
	if theme_id != DEFAULT_THEME_ID:
		return _resolve_game_asset_path_for_theme_impl(DEFAULT_THEME_ID, field, visited)
	return ""


func resolve_shop_background_for_theme(theme_id: String) -> Dictionary:
	var path := resolve_game_asset_path_for_theme(theme_id, "shop_background")
	var size := Vector2(1369, 1149)
	var theme := get_theme_by_id(theme_id)
	if theme == null and theme_id != DEFAULT_THEME_ID:
		return resolve_shop_background_for_theme(DEFAULT_THEME_ID)
	if theme != null and theme.game_assets != null and theme.game_assets.shop_bg_texture_size.x > 0:
		size = theme.game_assets.shop_bg_texture_size
	elif theme_id != DEFAULT_THEME_ID:
		var resolved: Dictionary = resolve_shop_background_for_theme(DEFAULT_THEME_ID)
		size = resolved.get("size", size)
	if path.is_empty():
		path = _LEGACY_SHOP_BACKGROUND
	return {"path": path, "size": size}


func get_game_color_for_theme(theme_id: String, property: String, default: Color) -> Color:
	var assets := get_game_assets_for_theme(theme_id)
	if assets == null:
		return default
	var value: Variant = assets.get(property)
	if value is Color:
		return value
	if theme_id != DEFAULT_THEME_ID:
		return get_game_color_for_theme(DEFAULT_THEME_ID, property, default)
	return default


func get_main_menu_layout_scene(theme: ThemeData = null) -> String:
	if theme == null:
		theme = get_active_theme()
	var layout_id := theme.layout_id if theme != null else ""
	if LAYOUT_SCENES.has(layout_id):
		return LAYOUT_SCENES[layout_id]
	return LAYOUT_SCENES["layout.gothic"]


func _load_persisted_theme() -> void:
	if not FileAccess.file_exists(ACTIVE_THEME_SAVE):
		return
	var file := FileAccess.open(ACTIVE_THEME_SAVE, FileAccess.READ)
	if file == null:
		return
	var theme_id := file.get_as_text().strip_edges()
	file.close()
	if theme_id.is_empty() or not _themes_by_id.has(theme_id):
		return
	_active_theme_id = theme_id


func get_sound_pack_by_id(pack_id: String) -> SoundPackData:
	var pack: Variant = _sound_packs_by_id.get(pack_id)
	if pack is SoundPackData:
		return pack
	return null


func get_active_sound_pack() -> SoundPackData:
	var theme := get_active_theme()
	if theme == null or theme.sound_pack_id.is_empty():
		return null
	return get_sound_pack_by_id(theme.sound_pack_id)


func get_active_game_assets() -> ThemeGameAssets:
	var theme := get_active_theme()
	if theme == null or theme.game_assets == null:
		return null
	return theme.game_assets


func resolve_game_asset_path(assets: ThemeGameAssets, field: String) -> String:
	if assets == null:
		return ""
	var path := _game_asset_field_path(assets, field)
	if not path.is_empty() and ResourceLoader.exists(path):
		return path
	if not assets.fallback_assets_path.is_empty():
		var fallback := load(assets.fallback_assets_path) as ThemeGameAssets
		if fallback != null:
			var fb_path := _game_asset_field_path(fallback, field)
			if not fb_path.is_empty() and ResourceLoader.exists(fb_path):
				return fb_path
	var theme := get_active_theme()
	if theme != null and not theme.fallback_theme_id.is_empty() and theme.fallback_theme_id != theme.id:
		var fb_theme := get_theme_by_id(theme.fallback_theme_id)
		if fb_theme != null and fb_theme.game_assets != null:
			var fb_path := _game_asset_field_path(fb_theme.game_assets, field)
			if not fb_path.is_empty() and ResourceLoader.exists(fb_path):
				return fb_path
	return ""


func resolve_portrait(player_name: String) -> String:
	var assets := get_active_game_assets()
	if assets != null:
		var field := _portrait_asset_field(player_name)
		if not field.is_empty():
			var path := resolve_game_asset_path(assets, field)
			if not path.is_empty():
				return path
	return _legacy_portrait_path(player_name)


func resolve_portrait_texture(player_name: String) -> Texture2D:
	var path := resolve_portrait(player_name)
	if path.is_empty():
		return null
	return resolve_texture(path)


func _portrait_asset_field(player_name: String) -> String:
	match player_name:
		"RunPlayer":
			return "portrait_player"
		"Accountant":
			return "portrait_accountant"
		"Butcher":
			return "portrait_butcher"
		"Widow":
			return "portrait_widow"
		_:
			return ""


func resolve_shop_background() -> Dictionary:
	var assets := get_active_game_assets()
	var path := ""
	var size := Vector2(1369, 1149)
	if assets != null:
		path = resolve_game_asset_path(assets, "shop_background")
		if assets.shop_bg_texture_size.x > 0:
			size = assets.shop_bg_texture_size
	if path.is_empty():
		path = _LEGACY_SHOP_BACKGROUND
	return {"path": path, "size": size}


func get_game_color(property: String, default: Color) -> Color:
	var assets := get_active_game_assets()
	if assets == null:
		return default
	var value: Variant = assets.get(property)
	if value is Color:
		return value
	return default


func _game_asset_field_path(assets: ThemeGameAssets, field: String) -> String:
	match field:
		"hud_panel":
			return assets.hud_panel
		"table_background":
			return assets.table_background
		"card_frame":
			return assets.card_frame
		"card_back":
			return assets.card_back
		"relic_frame":
			return assets.relic_frame
		"suit_heart":
			return assets.suit_heart
		"suit_diamond":
			return assets.suit_diamond
		"suit_spade":
			return assets.suit_spade
		"suit_club":
			return assets.suit_club
		"portrait_player":
			return assets.portrait_player
		"portrait_accountant":
			return assets.portrait_accountant
		"portrait_butcher":
			return assets.portrait_butcher
		"portrait_widow":
			return assets.portrait_widow
		"shop_background":
			return assets.shop_background
		"buttons_ui_sheet":
			return assets.buttons_ui_sheet
		_:
			return ""


func _legacy_portrait_path(player_name: String) -> String:
	match player_name:
		"RunPlayer":
			return _LEGACY_PORTRAIT_PLAYER
		"Accountant":
			return _LEGACY_PORTRAIT_ACCOUNTANT
		"Butcher":
			return _LEGACY_PORTRAIT_BUTCHER
		"Widow":
			return _LEGACY_PORTRAIT_WIDOW
		_:
			return ""


const _LEGACY_PORTRAIT_PLAYER := "res://assets/themes/gothic/sprites/personnage_player.png"
const _LEGACY_PORTRAIT_ACCOUNTANT := "res://assets/themes/gothic/sprites/personnage_comptable.png"
const _LEGACY_PORTRAIT_BUTCHER := "res://assets/themes/gothic/sprites/personnage_butcher.png"
const _LEGACY_PORTRAIT_WIDOW := "res://assets/themes/gothic/sprites/personnage_widow.png"
const _LEGACY_SHOP_BACKGROUND := "res://assets/themes/gothic/sprites/boutique_background.png"


func resolve_texture(path_or_key: String) -> Texture2D:
	var path := _resolve_texture_path(path_or_key)
	if path.is_empty():
		return null
	if not ResourceLoader.exists(path):
		push_warning("ThemeRegistry: missing texture %s" % path)
		return null
	return load(path) as Texture2D


func resolve_event_art(art_key: String) -> Texture2D:
	if art_key.is_empty():
		return null
	var tex := resolve_texture(art_key)
	if tex != null:
		return tex
	var slug := _event_art_slug_from_key(art_key)
	if slug.is_empty():
		return null
	var theme := get_active_theme()
	if theme == null or theme.id.is_empty():
		return null
	var theme_slug := theme.id
	if theme_slug.begins_with("theme."):
		theme_slug = theme_slug.substr(6)
	var path := "res://assets/themes/%s/events/%s.png" % [theme_slug, slug]
	return resolve_texture(path)


func _event_art_slug_from_key(art_key: String) -> String:
	if not art_key.begins_with("event.") or not art_key.ends_with(".art"):
		return ""
	var inner := art_key.substr(6, art_key.length() - 6 - 4)
	return inner


func _resolve_texture_path(path_or_key: String) -> String:
	if path_or_key.is_empty():
		return ""
	if path_or_key.begins_with("res://"):
		return path_or_key
	var theme := get_active_theme()
	if theme == null:
		return ""
	var path := str(theme.get(path_or_key))
	if not path.is_empty():
		return path
	if theme.fallback_theme_id.is_empty() or theme.fallback_theme_id == theme.id:
		return ""
	var fallback := get_theme_by_id(theme.fallback_theme_id)
	if fallback == null:
		return ""
	return str(fallback.get(path_or_key))
