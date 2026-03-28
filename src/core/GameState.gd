# GameState.gd
# Central coordinator of all game state slices. Emits signals that the UI layer observes.
# No Godot node dependencies — pure GDScript. Fully serializable for networking.
#
# Architecture: GameState is a coordinator, NOT a god object.
# All data lives in PlayerState[2], BoardState, and PhaseState.
# Systems (ResourceSystem, CombatSystem, etc.) are static utility classes that
# receive a GameState parameter — they do not own state themselves.
#
# Reason: Warchief's 1,200-line GameState god object with 4 additional part files made
# state reasoning difficult and prevented independent subsystem testing. Slicing state
# by domain keeps each slice small and independently testable.
class_name GameState extends RefCounted

## Emitted when a player plays a card (after all effects resolve).
signal card_played(player_id: int, card: CardData, zone_id: int)
## Emitted every time a player's resource meter changes.
signal resource_changed(player_id: int, old_val: float, new_val: float)
## Emitted after each individual card effect resolves.
signal effect_resolved(effect: CardEffect, source_card: CardData, targets: Array)
## Emitted when either player reaches 0 HP.
signal game_over(winner_id: int)
## Emitted when a card enters a player's hand from the deck.
signal card_drawn(player_id: int, card: CardData)
## Emitted when a player's HP changes.
signal health_changed(player_id: int, old_val: int, new_val: int)
## Emitted when a unit is placed on the board.
signal unit_placed(player_id: int, unit: BoardUnit, slot: int)
## Emitted when a unit is destroyed (health reaches 0).
signal unit_destroyed(player_id: int, unit: BoardUnit)
## Emitted when a card play benefits from a synergy/comboPrimes discount.
signal synergy_triggered(player_id: int, card: CardData, discount: float)

var players: Array[PlayerState] = []
var board: BoardState
var phase: PhaseState
var match_seed: int = 0
var _rng: RandomNumberGenerator  # Always use this — never bare randf()/randi()

## Initialize a fresh game. seed=0 generates a random seed from system time.
## The match_seed is stored and should be shared with the opponent for networking.
func initialize(seed: int = 0) -> void:
	match_seed = seed if seed != 0 else int(Time.get_ticks_msec())
	_rng = RandomNumberGenerator.new()
	_rng.seed = match_seed

	players.clear()
	players.append(PlayerState.new(0))
	players.append(PlayerState.new(1))
	board = BoardState.new()
	phase = PhaseState.new()

## Serialize game state for networking or replay. Does not include card definitions
## (those are looked up by ID from CardRegistry on the receiving end).
func to_dict() -> Dictionary:
	return {
		"match_seed": match_seed,
		"phase": phase.to_dict(),
		"players": players.map(func(p): return p.to_dict()),
		"board": board.to_dict(),
	}
