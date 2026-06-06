@tool
extends EditorProperty

const PROP_NAME := "editor_preview_theme_id"

var _option: OptionButton


func _init() -> void:
	_option = OptionButton.new()
	_option.item_selected.connect(_on_item_selected)
	add_child(_option)
	add_focusable(_option)


func _on_item_selected(index: int) -> void:
	if index < 0 or index >= _option.item_count:
		return
	var theme_id := _option.get_item_text(index)
	emit_changed(get_edited_property(), theme_id)
	var edited: Object = get_edited_object()
	if edited is Node:
		call_deferred("_deferred_apply_preview", edited as Node, theme_id)


func _deferred_apply_preview(root: Node, theme_id: String) -> void:
	if not is_instance_valid(root):
		return
	root.set(ThemedEditorPreview.EXPORT_PROPERTY_NAME, theme_id)
	ThemedEditorPreview.apply_preview_theme_subtree(root, theme_id)


func _update_property() -> void:
	var edited := get_edited_object()
	if edited == null:
		return
	var current: Variant = edited.get(get_edited_property())
	var current_id := str(current) if current != null else "theme.gothic"
	_option.clear()
	var ids := ThemedEditorPreview.collect_theme_ids()
	if ids.is_empty():
		ids = PackedStringArray(["theme.gothic", "theme.snes"])
	var select_idx := 0
	for i in range(ids.size()):
		var theme_id := str(ids[i])
		_option.add_item(theme_id)
		if theme_id == current_id:
			select_idx = i
	_option.select(select_idx)
