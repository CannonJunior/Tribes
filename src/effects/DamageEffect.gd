# DamageEffect.gd
# Deals direct damage to a player or units.
class_name DamageEffect extends CardEffect

@export var amount: int = 1
@export var target_mode: CardData.TargetMode = CardData.TargetMode.ENEMY_PLAYER

func resolve(state: GameState, owner_id: int, source: CardData) -> void:
	var targets := EffectSystem.get_targets(state, owner_id, target_mode)
	for target in targets:
		if target is PlayerState:
			CombatSystem.apply_damage_to_player(state, target.player_id, amount, source)
		elif target is BoardUnit:
			CombatSystem.apply_damage_to_unit(state, target, amount)
	state.effect_resolved.emit(self, source, targets)
