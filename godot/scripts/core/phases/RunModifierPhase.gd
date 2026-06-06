extends BasePhase
class_name RunModifierPhase

## Overlay modificateur de run — après boutique, avant prochaine manche.


func get_id() -> GamePhaseMachine.Phase:
	return GamePhaseMachine.Phase.RUN_MODIFIER


func is_action_allowed(action_id: String) -> bool:
	if InputBlockedPhase.is_blocking():
		return false
	return action_id in ["choose_run_modifier_option", "skip_run_modifier", "quit"]


func handle_bridge_event(machine: GamePhaseMachine, event_type: String, payload: Dictionary) -> bool:
	match event_type:
		"RoundStarted":
			machine.clear_run_modifier_buffer()
			machine.transition_to(GamePhaseMachine.Phase.RUN_PLAYING)
			return true
		"RunSessionEnded":
			machine.clear_run_modifier_buffer()
			machine.clear_round_end_payload()
			machine.set_run_end_payload(payload)
			machine.transition_to(GamePhaseMachine.Phase.RUN_END)
			return true
		"RunModifierChoiceMade":
			return false
	return false
