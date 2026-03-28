# SummonEffect.gd
# Places a unit card from the CardRegistry onto the board for the casting player.
# unit_card_id must match a card with card_type == UNIT registered in CardRegistry.
class_name SummonEffect extends CardEffect

@export var unit_card_id: String = ""  # e.g. "warrior_01"

func resolve(state: GameState, owner_id: int, source: CardData) -> void:
	var card_data: CardData = CardRegistry.get_card(unit_card_id)
	if card_data == null:
		push_error("SummonEffect: unknown card id '%s'" % unit_card_id)
		return
	var slot := state.board.find_open_slot(owner_id)
	if slot == -1:
		return  # Board full — summon fizzles silently
	var unit := BoardUnit.new_unit(card_data, owner_id, slot)
	state.board.place_unit(owner_id, unit, slot)
	state.unit_placed.emit(owner_id, unit, slot)
	state.effect_resolved.emit(self, source, [unit])
