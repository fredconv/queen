extends BasePhase
class_name ConnectingPhase

## Connexion bridge ou attente BridgeReady avant run (PR4).


func get_id() -> GamePhaseMachine.Phase:
	return GamePhaseMachine.Phase.CONNECTING


func is_action_allowed(action_id: String) -> bool:
	return action_id in ["connect", "launch_bridge", "start_run"]
