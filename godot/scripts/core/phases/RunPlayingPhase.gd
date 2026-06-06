extends BasePhase
class_name RunPlayingPhase

## Run active — plis et saisie carte (PR4).


func get_id() -> GamePhaseMachine.Phase:
	return GamePhaseMachine.Phase.RUN_PLAYING


func is_action_allowed(action_id: String) -> bool:
	return action_id in ["play_card", "quit"]


func handle_bridge_event(machine: GamePhaseMachine, event_type: String, payload: Dictionary) -> bool:
	match event_type:
		"RoundEnded":
			machine.set_round_end_payload(payload)
			machine.transition_to(GamePhaseMachine.Phase.ROUND_END)
			return true
		"InputRequired":
			if str(payload.get("input", "")) == "shop":
				machine.buffer_shop_payload(payload)
				machine.transition_to(GamePhaseMachine.Phase.ROUND_END, {"needs_scoreboard_fallback": true})
				return true
			if str(payload.get("input", "")) == "run_modifier":
				machine.buffer_run_modifier_payload(payload)
				return true
		"RunSessionEnded":
			machine.clear_shop_buffer()
			machine.clear_round_end_payload()
			machine.set_run_end_payload(payload)
			machine.transition_to(GamePhaseMachine.Phase.RUN_END)
			return true
		"RoundStarted":
			machine.clear_round_end_payload()
			return false
	return false
