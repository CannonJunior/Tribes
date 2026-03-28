# HealEffect.gd
# Restores health to a player or unit.
class_name HealEffect extends CardEffect

@export var amount: int = 1
@export var target_mode: CardData.TargetMode = CardData.TargetMode.FRIENDLY_PLAYER

func resolve(state: GameState, owner_id: int, source: CardData) -> void:
	var targets := EffectSystem.get_targets(state, owner_id, target_mode)
	for target in targets:
		if target is PlayerState:
			CombatSystem.heal_player(state, target.player_id, amount)
		elif target is BoardUnit:
			CombatSystem.heal_unit(state, target, amount)
	state.effect_resolved.emit(self, source, targets)
