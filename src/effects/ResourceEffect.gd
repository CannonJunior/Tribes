# ResourceEffect.gd
# Grants or drains resources for a player immediately.
# Positive amount = grant resources. Negative = drain.
class_name ResourceEffect extends CardEffect

@export var amount: float = 1.0
@export var target_player: int = -1  # -1 = owner, 0 = player 0, 1 = player 1

func resolve(state: GameState, owner_id: int, source: CardData) -> void:
	var pid := owner_id if target_player == -1 else target_player
	if amount > 0.0:
		var rs := state.players[pid].resource_state
		var old_val := rs.current
		rs.current = minf(rs.current + amount, ResourceState.MAX_RESOURCE)
		if not is_equal_approx(rs.current, old_val):
			state.resource_changed.emit(pid, old_val, rs.current)
	elif amount < 0.0:
		ResourceSystem.spend(state, pid, -amount)
	state.effect_resolved.emit(self, source, [state.players[pid]])
