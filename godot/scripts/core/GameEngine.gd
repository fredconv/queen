extends RefCounted
class_name GameEngine

## Interface moteur Phase A — implémentée par BridgeEngine (PR3).

signal connected
signal connection_failed(reason: String)
signal disconnected(reason: String)
signal line_received(payload: Dictionary)
signal bridge_ready(version: int)


func connect_bridge() -> void:
	push_error("GameEngine.connect_bridge() non implémenté")


func disconnect_bridge() -> void:
	push_error("GameEngine.disconnect_bridge() non implémenté")


func abort_connect() -> void:
	pass


func notify_server_closed() -> void:
	push_error("GameEngine.notify_server_closed() non implémenté")


func is_bridge_connected() -> bool:
	return false


func is_connecting() -> bool:
	return false


func start_run(_debug_starting_gold: int) -> bool:
	push_error("GameEngine.start_run() non implémenté")
	return false


func play_card(_index: int) -> bool:
	push_error("GameEngine.play_card() non implémenté")
	return false


func choose_shop(_option: int) -> bool:
	push_error("GameEngine.choose_shop() non implémenté")
	return false


func skip_shop() -> bool:
	push_error("GameEngine.skip_shop() non implémenté")
	return false


func quit() -> bool:
	push_error("GameEngine.quit() non implémenté")
	return false


func launch_bridge() -> int:
	push_error("GameEngine.launch_bridge() non implémenté")
	return -1
