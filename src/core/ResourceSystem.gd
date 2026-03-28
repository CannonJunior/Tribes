# ResourceSystem.gd
# Handles all resource regeneration, spending, and synergy discounts.
# Static utility class — no instance state, no Godot node dependency.
#
# Reason (from Warchief's CombatSystem._() pattern): static systems that receive GameState
# as a parameter keep state and behaviour cleanly separated. Systems are unit-testable
# without spinning up any Godot scenes.
class_name ResourceSystem

const SYNERGY_DISCOUNT: float = 0.30  # 30% off when a synergy fires

## Advance resource regeneration for all players by delta seconds.
## Emits resource_changed only when the value actually changes (avoids signal spam).
static func tick(state: GameState, delta: float) -> void:
	for player in state.players:
		var rs := player.resource_state
		var old_val := rs.current
		var new_val := minf(rs.current + rs.get_effective_regen() * delta, ResourceState.MAX_RESOURCE)
		if not is_equal_approx(new_val, old_val):
			rs.current = new_val
			state.resource_changed.emit(player.player_id, old_val, new_val)

## Returns true if player_id currently has enough resources to pay cost.
static func can_afford(state: GameState, player_id: int, cost: float) -> bool:
	return state.players[player_id].resource_state.current >= cost

## Deducts cost from player_id. Returns true on success, false if insufficient funds.
## Does not emit synergy_triggered — call effective_cost() first if synergy may apply.
static func spend(state: GameState, player_id: int, cost: float) -> bool:
	if not can_afford(state, player_id, cost):
		return false
	var rs := state.players[player_id].resource_state
	var old_val := rs.current
	rs.current -= cost
	state.resource_changed.emit(player_id, old_val, rs.current)
	return true

## Refunds resources (e.g. cancelled card play). Clamped to MAX_RESOURCE.
static func refund(state: GameState, player_id: int, amount: float) -> void:
	var rs := state.players[player_id].resource_state
	var old_val := rs.current
	rs.current = minf(rs.current + amount, ResourceState.MAX_RESOURCE)
	if not is_equal_approx(rs.current, old_val):
		state.resource_changed.emit(player_id, old_val, rs.current)

## Returns the effective cost of a card for a player after any synergy discount.
## Emits synergy_triggered if a discount applies (so the UI can show feedback).
## Call this before spend() to get the actual amount to deduct.
static func effective_cost(state: GameState, player_id: int, card: CardData) -> float:
	var player := state.players[player_id]
	if player.has_synergy_for(card):
		var discount := card.resource_cost * SYNERGY_DISCOUNT
		state.synergy_triggered.emit(player_id, card, discount)
		return maxf(card.resource_cost - discount, 0.0)
	return card.resource_cost
