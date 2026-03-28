# BuffEffect.gd
# Modifies a unit's attack or health stat, or a player's resource regen rate.
# Negative amounts act as debuffs.
class_name BuffEffect extends CardEffect

enum StatTarget { ATTACK, HEALTH, REGEN }

@export var stat: StatTarget = StatTarget.ATTACK
@export var amount: int = 1           # positive = buff, negative = debuff
@export var duration: float = 0.0    # 0 = permanent for the rest of the game
@export var target_mode: CardData.TargetMode = CardData.TargetMode.FRIENDLY_UNIT

func resolve(state: GameState, owner_id: int, source: CardData) -> void:
	var targets := EffectSystem.get_targets(state, owner_id, target_mode)
	for target in targets:
		if target is BoardUnit:
			match stat:
				StatTarget.ATTACK:
					target.current_attack += amount
				StatTarget.HEALTH:
					target.current_health = clampi(
						target.current_health + amount, 0,
						target.card_data.health + amount)
			if duration > 0.0:
				EffectSystem.apply_status(
					state, target,
					"BUFF_" + StatTarget.keys()[stat],
					duration, float(amount), source.id)
		elif target is PlayerState:
			if stat == StatTarget.REGEN:
				target.resource_state.add_modifier(source.id + "_buff", float(amount) * 0.1)
				if duration > 0.0:
					EffectSystem.apply_status(
						state, target, "REGEN_BUFF",
						duration, float(amount) * 0.1, source.id)
	state.effect_resolved.emit(self, source, targets)
