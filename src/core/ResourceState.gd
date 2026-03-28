# ResourceState.gd
# Per-player resource bucket. Resources regenerate over time up to MAX_RESOURCE.
# Modifiers are keyed by source_id so named modifiers can be precisely removed
# when a card or effect expires — no floating-point accumulation errors.
class_name ResourceState

const MAX_RESOURCE: float = 10.0
const BASE_REGEN_RATE: float = 1.0  # units per second

var current: float = 0.0
var _modifiers: Dictionary = {}  # source_id (String) -> delta (float)

func _init() -> void:
	current = 0.0
	_modifiers = {}

## Adds a named regen rate modifier. Positive = faster regen, negative = slower.
func add_modifier(source_id: String, amount: float) -> void:
	_modifiers[source_id] = amount

## Removes a named modifier (e.g. when the granting structure is destroyed).
func remove_modifier(source_id: String) -> void:
	_modifiers.erase(source_id)

## Effective regen rate including all active modifiers. Minimum 0 (cannot go negative).
func get_effective_regen() -> float:
	var total: float = BASE_REGEN_RATE
	for v in _modifiers.values():
		total += v
	return maxf(total, 0.0)

func to_dict() -> Dictionary:
	return {
		"current": current,
		"modifiers": _modifiers.duplicate(),
	}

static func from_dict(d: Dictionary) -> ResourceState:
	var rs := ResourceState.new()
	rs.current = float(d.get("current", 0.0))
	rs._modifiers = d.get("modifiers", {}).duplicate()
	return rs
