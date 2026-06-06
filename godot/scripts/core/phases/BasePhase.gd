extends RefCounted
class_name BasePhase

## Base pour les phases GameTable (PR4) — présentation uniquement.


func get_id() -> GamePhaseMachine.Phase:
	push_error("BasePhase.get_id() must be overridden")
	return GamePhaseMachine.Phase.BOOT


func on_enter(_machine: GamePhaseMachine, _context: Dictionary) -> void:
	pass


func on_exit(_machine: GamePhaseMachine) -> void:
	pass


func is_action_allowed(_action_id: String) -> bool:
	return false


func handle_bridge_event(_machine: GamePhaseMachine, _event_type: String, _payload: Dictionary) -> bool:
	return false
