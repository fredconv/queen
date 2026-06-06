extends RefCounted
class_name InputBlockedPhase

## Verrou transversal pendant l'attente d'une réponse bridge (PR4).
## Sous-état partagé — pas une phase top-level.

static var _blocked := false


static func set_blocking(blocked: bool) -> void:
	_blocked = blocked


static func is_blocking() -> bool:
	return _blocked


static func reset() -> void:
	_blocked = false
