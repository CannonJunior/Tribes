# BoardZone.gd
# Displays the 5-slot board row for one player.
# Slots are empty Panels that hold a CardView when a unit is placed.
extends HBoxContainer

const CARD_SCENE := preload("res://src/ui/components/CardView.tscn")

var player_id: int = 0
var _slots: Array[Panel] = []

func _ready() -> void:
	for i in range(BoardState.BOARD_SLOTS):
		var slot := Panel.new()
		slot.custom_minimum_size = Vector2(66, 96)
		slot.name = "Slot%d" % i
		# Dark empty-slot style
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.1, 0.1, 0.2, 0.5)
		sb.border_width_left = 1
		sb.border_width_right = 1
		sb.border_width_top = 1
		sb.border_width_bottom = 1
		sb.border_color = Color(0.3, 0.3, 0.5, 0.4)
		sb.corner_radius_top_left = 4
		sb.corner_radius_top_right = 4
		sb.corner_radius_bottom_left = 4
		sb.corner_radius_bottom_right = 4
		slot.add_theme_stylebox_override("panel", sb)
		add_child(slot)
		_slots.append(slot)

## Called when game_state emits unit_placed.
func place_unit(unit: BoardUnit) -> void:
	if unit.slot < 0 or unit.slot >= _slots.size():
		return
	# Remove any existing card in this slot
	for child in _slots[unit.slot].get_children():
		child.queue_free()
	var view := CARD_SCENE.instantiate() as CardView
	_slots[unit.slot].add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.setup(unit.card_data, unit.owner_id)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE  # Board units are not draggable

## Called when game_state emits unit_destroyed.
func remove_unit(unit: BoardUnit) -> void:
	if unit.slot < 0 or unit.slot >= _slots.size():
		return
	for child in _slots[unit.slot].get_children():
		if child is CardView:
			child.play_destroy_animation()
