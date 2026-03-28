# ActiveEffect.gd
# Runtime instance of a status effect applied to a unit or player.
# Tracks remaining duration and handles DoT/HoT tick logic.
#
# Reason (from Warchief's ActiveEffect): duration, damage_per_tick, strength, source_id
# covers the full vocabulary of timed effects. source_id enables named removal
# (e.g. removing a regen buff when its source card is destroyed).
class_name ActiveEffect

const TICK_INTERVAL: float = 1.0  # DoT/HoT fires every 1 second

var effect_type: String = ""       # StatusEffect.StatusType key, e.g. "BURN"
var duration_remaining: float = 0.0
var damage_per_tick: float = 0.0   # 0 = no DoT
var strength: float = 1.0          # multiplier / percentage / stat amount
var source_card_id: String = ""
var _tick_timer: float = 0.0

func _init(type: String, duration: float, str_val: float, source_id: String) -> void:
	effect_type = type
	duration_remaining = duration
	strength = str_val
	source_card_id = source_id

## Advance by delta seconds. Returns true if the effect is still active.
func tick(delta: float) -> bool:
	duration_remaining -= delta
	return duration_remaining > 0.0

## Returns true if a DoT tick should fire this frame (resets the tick timer internally).
func should_tick_dot(delta: float) -> bool:
	if damage_per_tick <= 0.0:
		return false
	_tick_timer += delta
	if _tick_timer >= TICK_INTERVAL:
		_tick_timer -= TICK_INTERVAL
		return true
	return false

func to_dict() -> Dictionary:
	return {
		"effect_type": effect_type,
		"duration_remaining": duration_remaining,
		"damage_per_tick": damage_per_tick,
		"strength": strength,
		"source_card_id": source_card_id,
	}
