# StatusEffect.gd
# Applies a timed status condition to a unit or player.
# Follows Warchief's ActiveEffect pattern: duration, damage_per_tick, strength, source_id.
class_name StatusEffect extends CardEffect

enum StatusType {
	STUN,    # Unit cannot attack while stunned
	BURN,    # DoT damage per tick
	ROOT,    # Unit cannot be moved or swapped
	SLOW,    # Unit attack interval doubled
	SHIELD,  # Reduces incoming damage by strength%
	HASTE,   # Unit attack interval halved
}

@export var status_type: StatusType = StatusType.BURN
@export var duration: float = 3.0
@export var strength: float = 1.0          # Multiplier / percentage / stat amount
@export var damage_per_tick: float = 0.0   # For BURN: damage per TICK_INTERVAL
@export var target_mode: CardData.TargetMode = CardData.TargetMode.ENEMY_UNIT

func resolve(state: GameState, owner_id: int, source: CardData) -> void:
	var targets := EffectSystem.get_targets(state, owner_id, target_mode)
	var type_name := StatusType.keys()[status_type]
	for target in targets:
		EffectSystem.apply_status(state, target, type_name, duration, strength, source.id)
		# Patch the ActiveEffect we just added to carry the DoT tick damage
		if damage_per_tick > 0.0 and target is BoardUnit:
			target.active_effects.back().damage_per_tick = damage_per_tick
		elif damage_per_tick > 0.0 and target is PlayerState:
			target.active_effects.back().damage_per_tick = damage_per_tick
	state.effect_resolved.emit(self, source, targets)
