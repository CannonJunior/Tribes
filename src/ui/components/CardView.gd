# CardView.gd
# Visual representation of a single card. Supports drag-and-drop play.
#
# Animation timings (from top card game analysis):
#   Lift on touch:       0.12s
#   Drop/snap back:      0.18s  (easeOut back — satisfying physical feel)
#   Deal from deck:      0.30s
#   Destroy:             0.30s
extends PanelContainer

signal card_play_requested(card: CardData, zone_id: int)

const DRAG_SCALE    := Vector2(1.2, 1.2)
const LIFT_DURATION := 0.12
const DROP_DURATION := 0.18

var card_data: CardData = null
var owner_player_id: int = 0
var is_dragging: bool = false
var _drag_offset: Vector2 = Vector2.ZERO
var _original_pos: Vector2 = Vector2.ZERO

@onready var name_label: Label = %NameLabel
@onready var cost_label: Label = %CostLabel
@onready var desc_label: Label = %DescLabel
@onready var stats_label: Label = %StatsLabel

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	pivot_offset = size / 2.0

func setup(data: CardData, pid: int) -> void:
	card_data = data
	owner_player_id = pid
	await get_tree().process_frame  # Wait one frame so size is valid
	pivot_offset = size / 2.0
	_refresh_visuals()

func _refresh_visuals() -> void:
	if card_data == null:
		return
	name_label.text = card_data.display_name
	cost_label.text = str(int(card_data.resource_cost))
	desc_label.text = card_data.description
	if card_data.card_type == CardData.CardType.UNIT:
		stats_label.text = "%d/%d" % [card_data.attack, card_data.health]
		stats_label.visible = true
	else:
		stats_label.visible = false
	# Tint background by card type
	var color := _get_card_color()
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.border_width_left = 1
	sb.border_width_right = 1
	sb.border_width_top = 1
	sb.border_width_bottom = 1
	sb.border_color = color.lightened(0.3)
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6
	add_theme_stylebox_override("panel", sb)

func _get_card_color() -> Color:
	match card_data.card_type:
		CardData.CardType.UNIT:      return Color(0.15, 0.25, 0.55, 0.9)
		CardData.CardType.SPELL:     return Color(0.55, 0.12, 0.12, 0.9)
		CardData.CardType.STRUCTURE: return Color(0.12, 0.45, 0.18, 0.9)
		CardData.CardType.REACTION:  return Color(0.55, 0.48, 0.05, 0.9)
	return Color(0.2, 0.2, 0.2, 0.9)

## Grey out the card when it can't be played.
func set_playable(can_play: bool) -> void:
	modulate.a = 1.0 if can_play else 0.45

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_start_drag(event.global_position)
		else:
			_end_drag(event.global_position)
	elif event is InputEventMouseMotion and is_dragging:
		global_position = event.global_position - _drag_offset

func _start_drag(gpos: Vector2) -> void:
	is_dragging = true
	_drag_offset = gpos - global_position
	_original_pos = global_position
	z_index = 100
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "scale", DRAG_SCALE, LIFT_DURATION) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _end_drag(_gpos: Vector2) -> void:
	is_dragging = false
	z_index = 0
	# Emit the play request; GameScene decides if it's valid
	card_play_requested.emit(card_data, -1)
	# Snap back — GameScene will queue_free this card from the hand on success
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "scale", Vector2.ONE, DROP_DURATION)
	tween.tween_property(self, "global_position", _original_pos, DROP_DURATION) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Deal animation: fly in from `from_pos`. Async — use with AnimationQueue.
func play_deal_animation(from_pos: Vector2) -> void:
	var dest := global_position
	global_position = from_pos
	modulate.a = 0.0
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "global_position", dest, 0.3) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 1.0, 0.18)
	await tween.finished

## Destroy animation: burst and fade. Async — use with AnimationQueue.
func play_destroy_animation() -> void:
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "scale", Vector2(1.4, 1.4), 0.1)
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	await tween.finished
	queue_free()
