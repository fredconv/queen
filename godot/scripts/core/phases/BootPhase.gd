extends BasePhase
class_name BootPhase

## Phase initiale au chargement de GameTable (PR4).


func get_id() -> GamePhaseMachine.Phase:
	return GamePhaseMachine.Phase.BOOT


func is_action_allowed(action_id: String) -> bool:
	return action_id in ["connect", "launch_bridge", "auto_connect"]
