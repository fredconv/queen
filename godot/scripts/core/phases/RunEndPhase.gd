extends BasePhase
class_name RunEndPhase

## Overlay fin de run — stats finales et retour menu / nouvelle run (PR Run End).


func get_id() -> GamePhaseMachine.Phase:
	return GamePhaseMachine.Phase.RUN_END


func is_action_allowed(action_id: String) -> bool:
	return action_id in ["run_end_menu", "run_end_new_run", "quit"]


func handle_bridge_event(machine: GamePhaseMachine, event_type: String, payload: Dictionary) -> bool:
	match event_type:
		"RunSessionEnded":
			machine.set_run_end_payload(payload)
			return true
		"RunStarting":
			machine.clear_run_end_payload()
			machine.transition_to(GamePhaseMachine.Phase.RUN_PLAYING)
			return true
	return false
