class_name ThemedEditorPreview
extends RefCounted

## Aide éditeur : liste déroulante des thèmes + aperçu par `theme_id` (fallback gothique).

const EXPORT_PROPERTY_NAME := "editor_preview_theme_id"
## Secours si le plugin éditeur est désactivé — compléter quand un nouveau thème est ajouté.
const FALLBACK_ENUM_HINT := "theme.gothic,theme.snes"
const THEME_SCAN_DIRS := [
	"res://content/base/themes",
	"res://godot/content/base/themes",
]
## Chemins boutique connus (éditeur si ThemeRegistry pas encore chargé).
const SHOP_BACKGROUND_PATHS := {
	"theme.gothic": "res://assets/themes/gothic/sprites/boutique_background.png",
	"theme.snes": "res://assets/themes/snes/sprites/boutique_background.png",
}


static func default_theme_id() -> String:
	return ThemeRegistry.DEFAULT_THEME_ID


static func collect_theme_ids() -> PackedStringArray:
	if Engine.is_editor_hint():
		var tree := Engine.get_main_loop()
		if tree is SceneTree:
			var registry: Node = (tree as SceneTree).root.get_node_or_null("/root/ThemeRegistry")
			if registry != null and registry.has_method("get_registered_theme_ids"):
				var ids: PackedStringArray = registry.get_registered_theme_ids()
				if not ids.is_empty():
					return ids
	return _scan_theme_ids_from_disk()


static func enum_hint_string() -> String:
	var ids := collect_theme_ids()
	if ids.is_empty():
		return FALLBACK_ENUM_HINT
	return ",".join(ids)


## Inspector : menu déroulant (ne pas utiliser de setter custom sur l’@export).
static func enrich_theme_property(property: Dictionary) -> void:
	if str(property.name) != EXPORT_PROPERTY_NAME:
		return
	if not Engine.is_editor_hint():
		return
	var hint := enum_hint_string()
	if hint.is_empty():
		return
	property["hint"] = PROPERTY_HINT_ENUM
	property["hint_string"] = hint


static func resolve_theme_id(theme_id: String) -> String:
	if theme_id.is_empty():
		return default_theme_id()
	if ThemeRegistry.get_theme_by_id(theme_id) != null:
		return theme_id
	if SHOP_BACKGROUND_PATHS.has(theme_id):
		return theme_id
	return default_theme_id()


static func resolve_shop_background_path(theme_id: String) -> String:
	var resolved := resolve_theme_id(theme_id)
	if SHOP_BACKGROUND_PATHS.has(resolved):
		var direct: String = SHOP_BACKGROUND_PATHS[resolved]
		if ResourceLoader.exists(direct):
			return direct
	var registry: Dictionary = ThemeRegistry.resolve_shop_background_for_theme(resolved)
	return str(registry.get("path", ""))


## Applique le thème sur un nœud et tous ses descendants (scènes instanciées incluses).
static func apply_preview_theme_subtree(root: Node, theme_id: String) -> void:
	if root == null:
		return
	var resolved := resolve_theme_id(theme_id)
	_apply_preview_on_node(root, resolved)
	for child in root.get_children():
		apply_preview_theme_subtree(child, resolved)


static func _apply_preview_on_node(node: Node, theme_id: String) -> void:
	if _node_has_preview_property(node):
		node.set(EXPORT_PROPERTY_NAME, theme_id)
	if node.has_method("_apply_editor_theme_preview"):
		node.call("_apply_editor_theme_preview")
	elif node.has_method("refresh_theme"):
		node.call("refresh_theme")


static func _node_has_preview_property(node: Object) -> bool:
	for prop in node.get_property_list():
		if str(prop.name) == EXPORT_PROPERTY_NAME:
			return true
	return false


static func _scan_theme_ids_from_disk() -> PackedStringArray:
	var found: Dictionary = {}
	for dir_path in THEME_SCAN_DIRS:
		_scan_dir_for_themes(dir_path, found)
	var ids: Array = found.keys()
	ids.sort()
	return PackedStringArray(ids)


static func _scan_dir_for_themes(dir_path: String, found: Dictionary) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if not dir.current_is_dir() and entry.ends_with(".tres") and not entry.ends_with("_game_assets.tres"):
			var full := dir_path.path_join(entry)
			var res: Variant = ResourceLoader.load(full)
			if res is ThemeData and not (res as ThemeData).id.is_empty():
				found[(res as ThemeData).id] = true
		entry = dir.get_next()
	dir.list_dir_end()
