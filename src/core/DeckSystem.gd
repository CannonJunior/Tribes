# DeckSystem.gd
# Handles deck shuffling, card drawing, and initial hand setup.
# Always uses the GameState's seeded RNG — never bare randf()/randi().
#
# Reason: Seeded RNG is critical for:
# - Networking: both devices produce identical shuffles from the same match_seed
# - Replay: store seed + command log = full game reproduction
# - Debugging: reproduce any game state exactly by replaying from the same seed
class_name DeckSystem

## Fisher-Yates in-place shuffle using the game's seeded RNG.
static func shuffle(deck: Array[CardData], rng: RandomNumberGenerator) -> void:
	var n := deck.size()
	for i in range(n - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var temp := deck[i]
		deck[i] = deck[j]
		deck[j] = temp

## Draw `count` cards from deck to hand. Reshuffles discard into deck if it runs out.
## Emits card_drawn for each card drawn.
static func draw(state: GameState, player_id: int, count: int = 1) -> void:
	var player := state.players[player_id]
	for _i in range(count):
		if player.deck.is_empty():
			if player.discard.is_empty():
				return  # No cards available anywhere — draw does nothing
			# Reshuffle discard pile back into deck
			player.deck = player.discard.duplicate()
			player.discard.clear()
			shuffle(player.deck, state._rng)
		var card: CardData = player.deck.pop_back()
		player.hand.append(card)
		state.card_drawn.emit(player_id, card)

## Assign a fresh shuffled deck to a player and deal their opening hand.
## Call this once per player at game start.
static func setup_player_deck(
		state: GameState,
		player_id: int,
		card_list: Array[CardData],
		opening_hand_size: int = 3) -> void:
	var player := state.players[player_id]
	player.deck = card_list.duplicate()
	player.hand.clear()
	player.discard.clear()
	shuffle(player.deck, state._rng)
	draw(state, player_id, opening_hand_size)
