# EffectSystem.gd
# Resolves card effects, resolves targets, and applies status conditions.
# Static utility class — no instance state, no Godot node dependency.
class_name EffectSystem

## Dispatch a single CardEffect to its resolve() implementation.
static func resolve(state: GameState, effect: CardEffect, owner_id: int, source: CardData) -> void:
	effect.resolve(state, owner_id, source)

## Return the array of targets (PlayerState or BoardUnit) for a given TargetMode.
static func get_targets(state: GameState, owner_id: int, target_mode: CardData.TargetMode) -> Array:
	var enemy_id := 1 - owner_id
	match target_mode:
		CardData.TargetMode.NONE:
			return []
		CardData.TargetMode.ENEMY_PLAYER:
			return [state.players[enemy_id]]
		CardData.TargetMode.FRIENDLY_PLAYER:
			return [state.players[owner_id]]
		CardData.TargetMode.ENEMY_UNIT:
			var units := state.board.get_enemy_units(owner_id)
			if units.is_empty():
				return []
			return [units[0]]  # Frontmost enemy unit by default
		CardData.TargetMode.FRIENDLY_UNIT:
			var units := state.board.get_units(owner_id)
			if units.is_empty():
				return []
			return [units[0]]
		CardData.TargetMode.ANY_UNIT:
			return state.board.get_all_units()
		CardData.TargetMode.ALL_ENEMIES:
			var result: Array = state.board.get_enemy_units(owner_id).duplicate()
			result.append(state.players[enemy_id])
			return result
		CardData.TargetMode.ALL_FRIENDLIES:
			var result: Array = state.board.get_units(owner_id).duplicate()
			result.append(state.players[owner_id])
			return result
	return []

## Apply a status condition to a player or unit.
## Stacks additively if the same type from a different source is already present.
static func apply_status(
		_state: GameState,
		target: Object,
		type_name: String,
		duration: float,
		strength: float,
		source_id: String) -> void:
	var ae := ActiveEffect.new(type_name, duration, strength, source_id)
	if target is PlayerState:
		target.active_effects.append(ae)
	elif target is BoardUnit:
		target.active_effects.append(ae)
