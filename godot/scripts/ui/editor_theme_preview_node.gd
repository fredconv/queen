@tool
extends Node

## Sélectionne ce nœud dans l’arbre → **Aperçu thème → Preview Theme**.

signal preview_theme_changed(theme_id: String)

@export_category("Aperçu thème")
@export_enum("theme.gothic", "theme.snes") var preview_theme: String = "theme.gothic"

var _last_notified_theme: String = ""


func _enter_tree() -> void:
	if Engine.is_editor_hint():
		set_process(true)
		_last_notified_theme = ""
		call_deferred("_notify_parent")


func _exit_tree() -> void:
	if Engine.is_editor_hint():
		set_process(false)


func _process(_delta: float) -> void:
	if not Engine.is_editor_hint():
		return
	if preview_theme == _last_notified_theme:
		return
	_notify_parent()


func _notify_parent() -> void:
	_last_notified_theme = preview_theme
	preview_theme_changed.emit(preview_theme)
	var parent_node := get_parent()
	if parent_node == null:
		return
	if parent_node.has_method("_on_child_editor_theme_changed"):
		parent_node.call("_on_child_editor_theme_changed", preview_theme)
