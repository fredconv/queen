extends Node

## Autoload : index des augments et events depuis content/base (repo root JSON).

var _augments_by_id: Dictionary = {}
var _events_by_id: Dictionary = {}
var _events_by_legacy_id: Dictionary = {}


func _ready() -> void:
	_load_all()
	print(
		"[ModifierRegistry] Loaded augments: %d, events: %d"
		% [_augments_by_id.size(), _events_by_id.size()]
	)


func _repo_content_base() -> String:
	return RepoPaths.content_base_dir()


func _load_all() -> void:
	_augments_by_id.clear()
	_events_by_id.clear()
	_events_by_legacy_id.clear()
	_load_json_dir("augments", _register_augment_from_json)
	_load_json_dir("events", _register_event_from_json)


func _load_json_dir(subdir: String, register_fn: Callable) -> void:
	var dir_path := _repo_content_base().path_join(subdir)
	var dir := DirAccess.open(dir_path)
	if dir == null:
		push_warning("ModifierRegistry: directory missing: %s" % dir_path)
		return
	dir.list_dir_begin()
	var entry := dir.get_next()
	while entry != "":
		if not dir.current_is_dir() and entry.ends_with(".json"):
			register_fn.call(dir_path.path_join(entry))
		entry = dir.get_next()
	dir.list_dir_end()


func _register_augment_from_json(source_path: String) -> void:
	var data: Variant = _read_json_file(source_path)
	if data == null or not data is Dictionary:
		return
	var augment := _augment_from_json(data as Dictionary, source_path)
	if augment == null:
		return
	if _augments_by_id.has(augment.id):
		push_error(
			'ModifierRegistry: duplicate augment id "%s" (%s)'
			% [augment.id, source_path]
		)
		return
	_augments_by_id[augment.id] = augment


func _register_event_from_json(source_path: String) -> void:
	var data: Variant = _read_json_file(source_path)
	if data == null or not data is Dictionary:
		return
	var event := _event_from_json(data as Dictionary, source_path)
	if event == null:
		return
	if _events_by_id.has(event.id):
		push_error(
			'ModifierRegistry: duplicate event id "%s" (%s)'
			% [event.id, source_path]
		)
		return
	_events_by_id[event.id] = event
	if event.id.begins_with("event."):
		var legacy_id := event.id.substr(6)
		if _events_by_legacy_id.has(legacy_id):
			push_error(
				'ModifierRegistry: duplicate event legacy id "%s" (%s)'
				% [legacy_id, source_path]
			)
			return
		_events_by_legacy_id[legacy_id] = event


func _read_json_file(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var text := file.get_as_text()
	file.close()
	return JSON.parse_string(text)


func _augment_from_json(data: Dictionary, source_path: String) -> AugmentData:
	var augment := AugmentData.new()
	augment.id = str(data.get("id", ""))
	augment.effect_id = str(data.get("effect_id", ""))
	augment.name_key = str(data.get("name_key", ""))
	augment.description_key = str(data.get("description_key", ""))
	augment.sprite_key = str(data.get("sprite_key", ""))
	augment.rarity = str(data.get("rarity", "common"))
	augment.slot_cost = int(data.get("slot_cost", 1))
	augment.cost_hint = int(data.get("cost_hint", 0))
	var tags: Variant = data.get("tags", [])
	if tags is Array:
		augment.tags = PackedStringArray(tags)
	if augment.id.is_empty():
		push_warning("ModifierRegistry: augment missing id in %s" % source_path)
		return null
	return augment


func _event_from_json(data: Dictionary, source_path: String) -> EventData:
	var event := EventData.new()
	event.id = str(data.get("id", ""))
	event.effect_id = str(data.get("effect_id", ""))
	event.name_key = str(data.get("name_key", ""))
	event.description_key = str(data.get("description_key", ""))
	event.art_key = str(data.get("art_key", ""))
	if event.id.is_empty():
		push_warning("ModifierRegistry: event missing id in %s" % source_path)
		return null
	return event


func get_augment_by_id(augment_id: String) -> AugmentData:
	var augment: Variant = _augments_by_id.get(augment_id)
	if augment is AugmentData:
		return augment
	return null


func get_event_by_id(event_id: String) -> EventData:
	var event: Variant = _events_by_id.get(event_id)
	if event is EventData:
		return event
	return null


func get_event_by_legacy_id(legacy_id: String) -> EventData:
	var event: Variant = _events_by_legacy_id.get(legacy_id)
	if event is EventData:
		return event
	return null


func enrich_augment_entry(augment_id: String, fallback_name: String, fallback_desc: String) -> Dictionary:
	var augment := get_augment_by_id(augment_id)
	if augment == null:
		return {"id": augment_id, "name": fallback_name, "description": fallback_desc}
	return {
		"id": augment.id,
		"name": augment.get_display_name(),
		"description": augment.get_description(),
	}
