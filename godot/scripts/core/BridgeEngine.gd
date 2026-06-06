extends "res://scripts/core/GameEngine.gd"
class_name BridgeEngine

## Adaptateur BridgeClient — seul module qui formate les actions JSON TCP (PR3).

var _client = null


func setup(client) -> void:
	if _client != null:
		_disconnect_client_signals()
	_client = client
	if _client == null:
		return
	_client.line_received.connect(_on_line_received)
	_client.bridge_connected.connect(_on_bridge_connected)
	_client.connection_failed.connect(_on_connection_failed)
	_client.bridge_disconnected.connect(_on_bridge_disconnected)


func connect_bridge() -> void:
	if _client != null:
		_client.connect_to_bridge()


func disconnect_bridge() -> void:
	if _client != null:
		_client.disconnect_from_bridge()


func abort_connect() -> void:
	if _client != null:
		_client.abort_connect()


func notify_server_closed() -> void:
	if _client != null:
		_client.notify_server_closed()


func is_bridge_connected() -> bool:
	return _client != null and _client.is_bridge_connected()


func is_connecting() -> bool:
	return _client != null and _client.is_connecting()


func start_run(debug_starting_gold: int) -> bool:
	return _send({"type": "start_run", "debug_starting_gold": debug_starting_gold})


func play_card(index: int) -> bool:
	return _send({"type": "play_card", "index": index})


func choose_shop(option: int) -> bool:
	return _send({"type": "choose_shop_option", "option": option})


func skip_shop() -> bool:
	return _send({"type": "skip_shop"})


func choose_run_modifier(option: int) -> bool:
	return _send({"type": "choose_run_modifier_option", "option": option})


func skip_run_modifier() -> bool:
	return _send({"type": "skip_run_modifier"})


func quit() -> bool:
	return _send({"type": "quit"})


func launch_bridge() -> int:
	return -1


func _send(action: Dictionary) -> bool:
	if _client == null:
		return false
	return _client.send_action(action)


func _on_line_received(payload: Dictionary) -> void:
	line_received.emit(payload)
	if str(payload.get("type", "")) != "BridgeReady":
		return
	var version := int(payload.get("version", 0))
	var capabilities: Variant = payload.get("capabilities", [])
	if version >= 2 and _has_trick_table(capabilities):
		bridge_ready.emit(version)


func _on_bridge_connected() -> void:
	connected.emit()


func _on_connection_failed(reason: String) -> void:
	connection_failed.emit(reason)


func _on_bridge_disconnected(reason: String) -> void:
	disconnected.emit(reason)


func _disconnect_client_signals() -> void:
	if _client == null:
		return
	if _client.line_received.is_connected(_on_line_received):
		_client.line_received.disconnect(_on_line_received)
	if _client.bridge_connected.is_connected(_on_bridge_connected):
		_client.bridge_connected.disconnect(_on_bridge_connected)
	if _client.connection_failed.is_connected(_on_connection_failed):
		_client.connection_failed.disconnect(_on_connection_failed)
	if _client.bridge_disconnected.is_connected(_on_bridge_disconnected):
		_client.bridge_disconnected.disconnect(_on_bridge_disconnected)


func _has_trick_table(capabilities: Variant) -> bool:
	if typeof(capabilities) != TYPE_ARRAY:
		return false
	for entry in capabilities:
		if str(entry) == "trick_table":
			return true
	return false
