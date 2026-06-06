@tool
extends EditorInspectorPlugin

const PROP_NAME := "editor_preview_theme_id"


func _can_handle(object: Object) -> bool:
	return _object_has_preview_property(object)


func _object_has_preview_property(object: Object) -> bool:
	if object == null:
		return false
	for prop in object.get_property_list():
		if str(prop.name) == PROP_NAME:
			return true
	return false


func _parse_property(
	_object: Object,
	_type: Variant.Type,
	name: String,
	_hint_type: PropertyHint,
	_hint_string: String,
	_usage_flags: PropertyUsageFlags,
	_wide: bool
) -> bool:
	if name != PROP_NAME:
		return false
	if not _object_has_preview_property(_object):
		return false
	var editor := ThemePreviewPropertyEditor.new()
	if editor == null:
		return false
	add_property_editor(PROP_NAME, editor)
	return true
