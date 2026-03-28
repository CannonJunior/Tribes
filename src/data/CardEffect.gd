# CardEffect.gd
# Base class for all composable card effects.
# Each CardData carries an Array[CardEffect]; when played, each effect resolves in order.
# Never instantiate CardEffect directly — always subclass and override resolve().
class_name CardEffect extends Resource

## Subclasses must override this. Called by CardSystem during card play resolution.
func resolve(state: GameState, owner_id: int, source: CardData) -> void:
	push_error("CardEffect.resolve() not implemented in: " + get_class())
