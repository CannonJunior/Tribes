# PlayerState.gd
# Per-player state slice: health, hand, deck, discard, resource, and active effects.
#
# Reason: keeping player state in its own class (rather than fields on a god-object GameState)
# means each player is independently serializable and testable. See ARCHITECTURE.md.
class_name PlayerState

const SYNERGY_WINDOW: float = 5.0  # Seconds after a card play that synergy discount is active

var player_id: int = 0
var max_health: int = 30
var current_health: int = 30
var hand: Array[CardData] = []
var deck: Array[CardData] = []
var discard: Array[CardData] = []
var resource_state: ResourceState
var active_effects: Array[ActiveEffect] = []
var last_played_card: CardData = null  # Enables synergy/comboPrimes discount
var last_played_time: float = 0.0     # Unix time; synergy valid for SYNERGY_WINDOW seconds

func _init(pid: int = 0) -> void:
	player_id = pid
	max_health = 30
	current_health = 30
	resource_state = ResourceState.new()

## Returns true if card qualifies for a synergy discount based on the last card played.
## Inspired by Warchief's comboPrimes: if the previous card lists card.id in synergizes_with,
## the next play is discounted.
func has_synergy_for(card: CardData) -> bool:
	if last_played_card == null:
		return false
	if Time.get_unix_time_from_system() - last_played_time > SYNERGY_WINDOW:
		return false
	return card.id in last_played_card.synergizes_with

func to_dict() -> Dictionary:
	return {
		"player_id": player_id,
		"max_health": max_health,
		"current_health": current_health,
		"hand": hand.map(func(c): return c.to_dict()),
		"deck_size": deck.size(),
		"discard_size": discard.size(),
		"resource": resource_state.to_dict(),
		"active_effects": active_effects.map(func(e): return e.to_dict()),
		"last_played_card_id": last_played_card.id if last_played_card != null else "",
		"last_played_time": last_played_time,
	}
