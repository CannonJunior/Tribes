# CardRegistry.gd
# Global autoload: read-only registry of all CardData definitions.
# Loaded once at startup by scanning res://src/data/cards/ for .tres files.
# Any system that needs to look up a card by ID (e.g. SummonEffect) uses this.
#
# Registered as an autoload in project.godot:
#   [autoload]
#   CardRegistry="*res://src/data/CardRegistry.gd"
extends Node

var _cards: Dictionary = {}  # id (String) -> CardData

func _ready() -> void:
	_load_all_cards()

func _load_all_cards() -> void:
	var dir := DirAccess.open("res://src/data/cards/")
	if dir == null:
		push_warning("CardRegistry: res://src/data/cards/ not found — no cards loaded")
		return
	dir.list_dir_begin()
	var fname := dir.get_next()
	while fname != "":
		if fname.ends_with(".tres"):
			var path := "res://src/data/cards/" + fname
			var card := load(path) as CardData
			if card != null and card.id != "":
				_cards[card.id] = card
			elif card != null:
				push_warning("CardRegistry: card at %s has no id — skipped" % path)
		fname = dir.get_next()
	dir.list_dir_end()

## Look up a CardData by its string ID. Returns null if not found.
func get_card(card_id: String) -> CardData:
	return _cards.get(card_id, null)

## Returns all registered CardData instances.
func get_all_cards() -> Array[CardData]:
	var result: Array[CardData] = []
	for c in _cards.values():
		result.append(c)
	return result

## Returns cards matching a predicate: predicate(CardData) -> bool.
func filter_cards(predicate: Callable) -> Array[CardData]:
	var result: Array[CardData] = []
	for c in _cards.values():
		if predicate.call(c):
			result.append(c)
	return result
