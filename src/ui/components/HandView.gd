# HandView.gd
# Displays a player's hand of cards in a slight fan layout.
# Rebuilds fully on refresh_hand() — simple and correct over clever.
extends HBoxContainer

signal card_play_requested(card: CardData, zone_id: int)

const CARD_SCENE := preload("res://src/ui/components/CardView.tscn")
const FAN_MAX_DEG := 3.0  # Max rotation at the edges of the fan

var player_id: int = 0

## Rebuild the hand display from scratch.
## playable_ids: set of card IDs the player can currently afford.
func refresh_hand(hand: Array[CardData], playable_ids: Array[String]) -> void:
	for child in get_children():
		child.queue_free()

	var count := hand.size()
	for i in range(count):
		var data := hand[i]
		var view := CARD_SCENE.instantiate() as CardView
		add_child(view)
		view.setup(data, player_id)
		view.set_playable(data.id in playable_ids)
		# Fan: centre cards upright, edges tilt outward
		if count > 1:
			var t := float(i) / float(count - 1)  # 0.0 .. 1.0
			view.rotation_degrees = lerp(-FAN_MAX_DEG, FAN_MAX_DEG, t)
		view.card_play_requested.connect(_on_card_play_requested)

func _on_card_play_requested(card: CardData, zone_id: int) -> void:
	card_play_requested.emit(card, zone_id)
