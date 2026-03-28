# CardSystem.gd
# Orchestrates the full card-play pipeline: validation, resource deduction,
# board placement, effect resolution, and synergy tracking.
# Static utility class — no instance state, no Godot node dependency.
class_name CardSystem

## Returns true if player_id is allowed to play card right now.
static func can_play(state: GameState, player_id: int, card: CardData) -> bool:
	if state.phase.current_phase != PhaseState.Phase.PLAYING:
		return false
	var player := state.players[player_id]
	if not card in player.hand:
		return false
	var cost := ResourceSystem.effective_cost(state, player_id, card)
	return ResourceSystem.can_afford(state, player_id, cost)

## Full card-play pipeline. Returns true if the card was played successfully.
## zone_id: target board slot for UNIT cards (-1 = auto-assign first open slot).
static func play_card(state: GameState, player_id: int, card: CardData, zone_id: int = -1) -> bool:
	if not can_play(state, player_id, card):
		return false

	var player := state.players[player_id]

	# Step 1: Compute cost (may be discounted by synergy; synergy_triggered already emitted)
	var cost := ResourceSystem.effective_cost(state, player_id, card)

	# Step 2: Remove from hand
	var idx := player.hand.find(card)
	player.hand.remove_at(idx)

	# Step 3: Spend resources
	ResourceSystem.spend(state, player_id, cost)

	# Step 4: Place on board or send to discard
	if card.play_zone == CardData.ZoneType.BOARD and card.card_type == CardData.CardType.UNIT:
		var slot := zone_id if zone_id >= 0 else state.board.find_open_slot(player_id)
		if slot >= 0:
			var unit := BoardUnit.new_unit(card, player_id, slot)
			state.board.place_unit(player_id, unit, slot)
			state.unit_placed.emit(player_id, unit, slot)
		else:
			# Board is full — refund and abort
			player.hand.insert(idx, card)
			ResourceSystem.refund(state, player_id, cost)
			return false
	else:
		player.discard.append(card)

	# Step 5: Resolve all effects in order
	for effect in card.effects:
		EffectSystem.resolve(state, effect, player_id, card)

	# Step 6: Update synergy tracking for next card
	player.last_played_card = card
	player.last_played_time = Time.get_unix_time_from_system()

	# Step 7: Signal
	state.card_played.emit(player_id, card, zone_id)
	return true

## Returns all cards in a player's hand that they can currently afford.
static func get_playable_cards(state: GameState, player_id: int) -> Array[CardData]:
	var result: Array[CardData] = []
	for card in state.players[player_id].hand:
		if can_play(state, player_id, card):
			result.append(card)
	return result
