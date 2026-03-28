# DrawEffect.gd
# Causes a player to draw additional cards from their deck.
class_name DrawEffect extends CardEffect

@export var count: int = 1
@export var target_player: int = -1  # -1 = owner, 0 = player 0, 1 = player 1

func resolve(state: GameState, owner_id: int, source: CardData) -> void:
	var pid := owner_id if target_player == -1 else target_player
	DeckSystem.draw(state, pid, count)
	state.effect_resolved.emit(self, source, [state.players[pid]])
