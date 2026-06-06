extends Node



## Autoload : scan content/base (JSON canonique repo root), index adversaires & reliques par id stable.

## Fallback : godot/content/base/*.tres si JSON absent (workflow éditeur).



const CONTENT_BASE_TRES := "res://content/base"

const OPPONENTS_DIR_TRES := CONTENT_BASE_TRES + "/opponents"

const RELICS_DIR_TRES := CONTENT_BASE_TRES + "/relics"



var _opponents_by_id: Dictionary = {}

var _opponents_by_player_name: Dictionary = {}

var _relics_by_id: Dictionary = {}

var _relics_by_bridge_name: Dictionary = {}



var _missing_assets: PackedStringArray = PackedStringArray()

var _duplicate_ids: PackedStringArray = PackedStringArray()





func _ready() -> void:

	_load_all()

	_print_boot_log()





func _repo_content_base() -> String:

	return RepoPaths.content_base_dir()





func _load_all() -> void:

	_missing_assets.clear()

	_duplicate_ids.clear()

	_opponents_by_id.clear()

	_opponents_by_player_name.clear()

	_relics_by_id.clear()

	_relics_by_bridge_name.clear()

	_scan_opponents_json()

	_scan_relics_json()

	_scan_opponents_tres_fallback()

	_scan_relics_tres_fallback()





func _scan_opponents_json() -> void:

	var dir_path := _repo_content_base().path_join("opponents")

	_scan_json_dir(dir_path, _register_opponent_from_json)





func _scan_relics_json() -> void:

	var dir_path := _repo_content_base().path_join("relics")

	_scan_json_dir(dir_path, _register_relic_from_json)





func _scan_opponents_tres_fallback() -> void:

	_scan_resource_dir(OPPONENTS_DIR_TRES, _register_opponent_tres)





func _scan_relics_tres_fallback() -> void:

	_scan_resource_dir(RELICS_DIR_TRES, _register_relic_tres)





func _scan_json_dir(dir_path: String, register_fn: Callable) -> void:

	var dir := DirAccess.open(dir_path)

	if dir == null:

		return

	dir.list_dir_begin()

	var entry := dir.get_next()

	while entry != "":

		if not dir.current_is_dir() and entry.ends_with(".json"):

			var full_path := dir_path.path_join(entry)

			register_fn.call(full_path)

		entry = dir.get_next()

	dir.list_dir_end()





func _scan_resource_dir(dir_path: String, register_fn: Callable) -> void:

	var dir := DirAccess.open(dir_path)

	if dir == null:

		return

	dir.list_dir_begin()

	var entry := dir.get_next()

	while entry != "":

		if not dir.current_is_dir() and entry.ends_with(".tres"):

			var full_path := dir_path + "/" + entry

			var resource: Variant = load(full_path)

			if resource == null:

				push_warning("ContentRegistry: failed to load %s" % full_path)

			else:

				register_fn.call(resource, full_path)

		entry = dir.get_next()

	dir.list_dir_end()





func _register_opponent_from_json(source_path: String) -> void:

	var data: Variant = _read_json_file(source_path)

	if data == null or not data is Dictionary:

		return

	var opponent := _opponent_from_json(data as Dictionary, source_path)

	if opponent == null:

		return

	_register_opponent(opponent, source_path)





func _register_relic_from_json(source_path: String) -> void:

	var data: Variant = _read_json_file(source_path)

	if data == null or not data is Dictionary:

		return

	var relic := _relic_from_json(data as Dictionary, source_path)

	if relic == null:

		return

	_register_relic(relic, source_path)





func _read_json_file(path: String) -> Variant:

	if not FileAccess.file_exists(path):

		return null

	var file := FileAccess.open(path, FileAccess.READ)

	if file == null:

		push_warning("ContentRegistry: cannot read %s" % path)

		return null

	var text := file.get_as_text()

	file.close()

	var parsed: Variant = JSON.parse_string(text)

	if parsed == null:

		push_warning("ContentRegistry: invalid JSON %s" % path)

		return null

	return parsed





func _opponent_from_json(data: Dictionary, source_path: String) -> OpponentData:

	var opponent := OpponentData.new()

	opponent.id = str(data.get("id", ""))

	opponent.player_name = str(data.get("player_name", ""))

	opponent.ai_profile = str(data.get("ai_profile", ""))

	opponent.name_key = str(data.get("name_key", ""))

	opponent.subtitle_key = str(data.get("subtitle_key", ""))

	opponent.style_key = str(data.get("style_key", ""))

	opponent.description_key = str(data.get("description_key", ""))

	opponent.style_description_key = str(data.get("style_description_key", ""))

	opponent.quote_key = str(data.get("quote_key", ""))

	opponent.victory_quote_key = str(data.get("victory_quote_key", ""))

	opponent.table_gaze_key = str(data.get("table_gaze_key", ""))

	opponent.intention_key = str(data.get("intention_key", ""))

	opponent.intention_probability = int(data.get("intention_probability", 0))

	var behavior: Variant = data.get("behavior", {})

	if behavior is Dictionary:

		opponent.behavior = (behavior as Dictionary).duplicate(true)

	var observation_keys: Variant = data.get("observation_keys", [])

	if observation_keys is Array:

		opponent.observation_keys = PackedStringArray(observation_keys)

	var knowledge_keys: Variant = data.get("knowledge_entry_keys", [])

	if knowledge_keys is Array:

		opponent.knowledge_entry_keys = PackedStringArray(knowledge_keys)

	var thresholds: Variant = data.get("knowledge_unlock_thresholds", [])

	if thresholds is Array:

		var packed := PackedInt32Array()

		for value in thresholds:

			packed.append(int(value))

		opponent.knowledge_unlock_thresholds = packed

	var portrait_path := str(data.get("portrait_path", ""))

	if not portrait_path.is_empty():

		var res_path := "res://" + portrait_path

		if ResourceLoader.exists(res_path):

			opponent.portrait = load(res_path) as Texture2D

		else:

			push_warning("ContentRegistry: portrait missing %s (%s)" % [res_path, source_path])

	if opponent.id.is_empty():

		push_warning("ContentRegistry: opponent missing id in %s" % source_path)

		return null

	return opponent





func _relic_from_json(data: Dictionary, source_path: String) -> RelicData:

	var relic := RelicData.new()

	relic.id = str(data.get("id", ""))

	relic.bridge_name = str(data.get("bridge_name", ""))

	relic.effect_id = str(data.get("effect_id", ""))

	relic.name_key = str(data.get("name_key", ""))

	relic.description_key = str(data.get("description_key", ""))

	relic.flavor_key = str(data.get("flavor_key", ""))

	relic.rarity = str(data.get("rarity", "common"))

	relic.cost_hint = int(data.get("cost_hint", 0))

	var sprite_path := str(data.get("sprite_path", ""))

	if not sprite_path.is_empty():

		var res_path := "res://" + sprite_path

		if ResourceLoader.exists(res_path):

			relic.sprite = load(res_path) as Texture2D

		else:

			push_warning("ContentRegistry: sprite missing %s (%s)" % [res_path, source_path])

	if relic.id.is_empty():

		push_warning("ContentRegistry: relic missing id in %s" % source_path)

		return null

	return relic





func _register_opponent_tres(resource: Variant, source_path: String) -> void:

	if not resource is OpponentData:

		push_warning("ContentRegistry: not OpponentData %s" % source_path)

		return

	var opponent := resource as OpponentData

	if _opponents_by_id.has(opponent.id):

		return

	_register_opponent(opponent, source_path)





func _register_relic_tres(resource: Variant, source_path: String) -> void:

	if not resource is RelicData:

		push_warning("ContentRegistry: not RelicData %s" % source_path)

		return

	var relic := resource as RelicData

	if _relics_by_id.has(relic.id):

		return

	_register_relic(relic, source_path)





func _register_opponent(opponent: OpponentData, source_path: String) -> void:

	if opponent.id.is_empty():

		push_warning("ContentRegistry: opponent missing id in %s" % source_path)

		return

	if _opponents_by_id.has(opponent.id):

		var msg := 'Duplicate content id "%s" (%s)' % [opponent.id, source_path]

		_duplicate_ids.append(msg)

		push_error("ContentRegistry: %s" % msg)

		return

	_check_texture(opponent.portrait, opponent.id, "portrait")

	_opponents_by_id[opponent.id] = opponent

	if not opponent.player_name.is_empty():

		_opponents_by_player_name[opponent.player_name] = opponent





func _register_relic(relic: RelicData, source_path: String) -> void:

	if relic.id.is_empty():

		push_warning("ContentRegistry: relic missing id in %s" % source_path)

		return

	if _relics_by_id.has(relic.id):

		var msg := 'Duplicate content id "%s" (%s)' % [relic.id, source_path]

		_duplicate_ids.append(msg)

		push_error("ContentRegistry: %s" % msg)

		return

	_check_texture(relic.sprite, relic.id, "sprite")

	_relics_by_id[relic.id] = relic

	if not relic.bridge_name.is_empty():

		_relics_by_bridge_name[relic.bridge_name] = relic





func _check_texture(texture: Texture2D, content_id: String, field_name: String) -> void:

	if texture == null:

		_missing_assets.append("%s (%s)" % [content_id, field_name])





func _print_boot_log() -> void:

	var dup_text := "none"

	if _duplicate_ids.size() > 0:

		dup_text = str(_duplicate_ids.size())

	var miss_text := "none"

	if _missing_assets.size() > 0:

		miss_text = ", ".join(_missing_assets)

	print("[ContentRegistry] Loaded opponents: %d" % _opponents_by_id.size())

	print("[ContentRegistry] Loaded relics: %d" % _relics_by_id.size())

	print("[ContentRegistry] Duplicate IDs: %s" % dup_text)

	print("[ContentRegistry] Missing assets: %s" % miss_text)

	for dup in _duplicate_ids:

		print("[ContentRegistry] ERROR duplicate: %s" % dup)

	for miss in _missing_assets:

		push_warning("ContentRegistry missing asset: %s" % miss)





func has_opponent(player_name: String) -> bool:

	return _opponents_by_player_name.has(player_name)





func get_opponent_by_player_name(player_name: String) -> OpponentData:

	var opponent: Variant = _opponents_by_player_name.get(player_name)

	if opponent is OpponentData:

		return opponent

	return null





func get_opponent_by_id(opponent_id: String) -> OpponentData:

	var opponent: Variant = _opponents_by_id.get(opponent_id)

	if opponent is OpponentData:

		return opponent

	return null





func get_popup_profile(player_name: String) -> Dictionary:

	var opponent: Variant = _opponents_by_player_name.get(player_name)

	if opponent == null or not opponent is OpponentData:

		return {}

	return (opponent as OpponentData).to_popup_dictionary()





func get_victory_quote(player_name: String) -> String:

	var opponent: Variant = _opponents_by_player_name.get(player_name)

	if opponent == null or not opponent is OpponentData:

		return ""

	return (opponent as OpponentData).get_victory_quote()





func get_table_gaze(player_name: String) -> String:

	var opponent: Variant = _opponents_by_player_name.get(player_name)

	if opponent == null or not opponent is OpponentData:

		return ""

	return (opponent as OpponentData).get_table_gaze()





func get_relic_by_bridge_name(bridge_name: String) -> RelicData:

	var relic: Variant = _relics_by_bridge_name.get(bridge_name)

	if relic is RelicData:

		return relic

	return null





func enrich_relic_entry(relic_name: String, relic_desc: String) -> Dictionary:

	if not relic_desc.is_empty():

		return {"name": relic_name, "description": relic_desc}

	var relic := get_relic_by_bridge_name(relic_name)

	if relic == null:

		return {"name": relic_name, "description": relic_desc}

	return {

		"name": relic.get_display_name(),

		"description": relic.get_description(),

	}

