# BoardUnit.gd
# A card that has been placed on the board. Holds live combat stats and active effects.
# Units auto-attack the opposing player on ATTACK_INTERVAL.
class_name BoardUnit

const ATTACK_INTERVAL: float = 2.0  # Seconds between auto-attacks

var card_data: CardData
var owner_id: int
var slot: int                         # 0–4 board position
var current_health: int
var current_attack: int
var active_effects: Array[ActiveEffect] = []
var attack_timer: float = 0.0         # Counts up; fires when >= ATTACK_INTERVAL

## Factory method — use instead of BoardUnit.new() directly.
static func new_unit(card: CardData, owner: int, board_slot: int) -> BoardUnit:
	var u := BoardUnit.new()
	u.card_data = card
	u.owner_id = owner
	u.slot = board_slot
	u.current_health = card.health
	u.current_attack = card.attack
	u.attack_timer = 0.0
	return u

func is_alive() -> bool:
	return current_health > 0

func take_damage(amount: int) -> void:
	current_health = max(0, current_health - amount)

## Returns true if this unit currently has the given status type active.
func has_status(type_name: String) -> bool:
	for ae in active_effects:
		if ae.effect_type == type_name:
			return true
	return false

func to_dict() -> Dictionary:
	return {
		"card_id": card_data.id,
		"owner_id": owner_id,
		"slot": slot,
		"current_health": current_health,
		"current_attack": current_attack,
		"attack_timer": attack_timer,
		"active_effects": active_effects.map(func(e): return e.to_dict()),
	}
