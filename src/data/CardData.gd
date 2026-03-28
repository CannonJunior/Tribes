# CardData.gd
# Immutable data resource describing a card's identity, cost, and composable effects.
# Designed to be defined in .tres files — designers can add cards without touching code.
#
# Reason (from Warchief's AbilityData model): a rich immutable data class with toJson/fromJson
# means cards are data-driven. New cards require zero code changes. Everything lives in .tres files
# editable in Godot's inspector.
class_name CardData extends Resource

enum CardType { UNIT, SPELL, STRUCTURE, REACTION }
enum ZoneType { BOARD, IMMEDIATE }
enum TargetMode {
	NONE,
	ENEMY_PLAYER,
	FRIENDLY_PLAYER,
	ENEMY_UNIT,
	FRIENDLY_UNIT,
	ANY_UNIT,
	ALL_ENEMIES,
	ALL_FRIENDLIES,
}

@export var id: String = ""
@export var display_name: String = ""
@export var description: String = ""
@export var resource_cost: float = 1.0
@export var card_type: CardType = CardType.SPELL
@export var play_zone: ZoneType = ZoneType.IMMEDIATE
@export var attack: int = 0
@export var health: int = 0
# comboPrimes-inspired (from Warchief): if this card was just played, any card whose id
# is in this list costs 30% less when played as the immediate follow-up.
# Rewards deck-building combos and creates fast-paced chain moments.
@export var synergizes_with: Array[String] = []
@export var effects: Array[CardEffect] = []
@export var artwork_path: String = ""

func to_dict() -> Dictionary:
	return {
		"id": id,
		"display_name": display_name,
		"description": description,
		"resource_cost": resource_cost,
		"card_type": card_type,
		"play_zone": play_zone,
		"attack": attack,
		"health": health,
		"synergizes_with": synergizes_with.duplicate(),
		"artwork_path": artwork_path,
	}
