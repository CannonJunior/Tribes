# GameScene.gd
# Root game scene. Creates and owns the GameState, runs the game loop,
# connects all signals to UI update methods, and orchestrates AnimationQueue.
#
# Game loop tick order (from Warchief's frame update sequence):
#   1. Phase elapsed time
#   2. ResourceSystem.tick()      — resource regen
#   3. CombatSystem.process_unit_attacks()  — unit auto-attacks
#   4. CombatSystem.process_active_effects() — DoT/HoT/duration effects
#   5. Throttled UI refresh every 10 frames  — card playability indicators
#
# Reason for throttled UI: calling refresh every frame for non-critical static elements
# (hand playability, card tinting) wastes CPU/GPU. 10-frame throttle is imperceptible.
extends Control

const STARTING_HAND := 3

var game_state: GameState
var anim_queue: AnimationQueue

@onready var p1_frame: PlayerFrame = $P1Side/PlayerFrame
@onready var p2_frame: PlayerFrame = $P2Side/PlayerFrame
@onready var p1_board: BoardZone   = $P1Side/BoardZone
@onready var p2_board: BoardZone   = $P2Side/BoardZone
@onready var p1_hand: HandView     = $P1Side/HandView
@onready var p2_hand: HandView     = $P2Side/HandView

var _frame_counter: int = 0

func _ready() -> void:
	anim_queue = AnimationQueue.new()

	game_state = GameState.new()
	game_state.initialize()

	# Connect all state signals to UI handlers
	game_state.resource_changed.connect(_on_resource_changed)
	game_state.health_changed.connect(_on_health_changed)
	game_state.card_played.connect(_on_card_played)
	game_state.card_drawn.connect(_on_card_drawn)
	game_state.unit_placed.connect(_on_unit_placed)
	game_state.unit_destroyed.connect(_on_unit_destroyed)
	game_state.game_over.connect(_on_game_over)
	game_state.synergy_triggered.connect(_on_synergy_triggered)

	# Configure board zones
	p1_board.player_id = 0
	p2_board.player_id = 1
	p1_hand.player_id = 0
	p2_hand.player_id = 1

	# Setup player frames
	p1_frame.setup(0, game_state.players[0].max_health)
	p2_frame.setup(1, game_state.players[1].max_health)

	# Wire hand play requests — bind() adds player_id as last argument
	p1_hand.card_play_requested.connect(_on_card_play_requested.bind(0))
	p2_hand.card_play_requested.connect(_on_card_play_requested.bind(1))

	# Deal starting decks
	DeckSystem.setup_player_deck(game_state, 0, StarterDeck.build(), STARTING_HAND)
	DeckSystem.setup_player_deck(game_state, 1, StarterDeck.build(), STARTING_HAND)

	game_state.phase.start_game()
	_refresh_hands()

func _process(delta: float) -> void:
	if game_state.phase.current_phase != PhaseState.Phase.PLAYING:
		return

	game_state.phase.elapsed_time += delta

	ResourceSystem.tick(game_state, delta)
	CombatSystem.process_unit_attacks(game_state, delta)
	CombatSystem.process_active_effects(game_state, delta)

	# Throttle playability refresh to every 10 frames
	_frame_counter += 1
	if _frame_counter % 10 == 0:
		_refresh_hand_playability()

# ── Signal handlers ────────────────────────────────────────────────────────

func _on_resource_changed(player_id: int, _old: float, new_val: float) -> void:
	if player_id == 0:
		p1_frame.update_resource(new_val)
	else:
		p2_frame.update_resource(new_val)

func _on_health_changed(player_id: int, _old: int, new_val: int) -> void:
	var max_hp := game_state.players[player_id].max_health
	if player_id == 0:
		p1_frame.update_health(new_val, max_hp)
	else:
		p2_frame.update_health(new_val, max_hp)

func _on_card_played(_player_id: int, _card: CardData, _zone_id: int) -> void:
	_refresh_hands()

func _on_card_drawn(player_id: int, _card: CardData) -> void:
	_refresh_hand(player_id)

func _on_unit_placed(player_id: int, unit: BoardUnit, _slot: int) -> void:
	if player_id == 0:
		p1_board.place_unit(unit)
	else:
		p2_board.place_unit(unit)

func _on_unit_destroyed(player_id: int, unit: BoardUnit) -> void:
	if player_id == 0:
		p1_board.remove_unit(unit)
	else:
		p2_board.remove_unit(unit)

func _on_game_over(winner_id: int) -> void:
	var label := Label.new()
	label.text = "Player %d Wins!" % (winner_id + 1)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.theme_override_font_sizes/font_size = 48
	label.theme_override_colors/font_color = Color(0.298, 0.788, 0.941, 1)
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	add_child(label)
	await get_tree().create_timer(3.0).timeout
	get_tree().change_scene_to_file("res://src/ui/MainMenu.tscn")

func _on_synergy_triggered(_player_id: int, _card: CardData, _discount: float) -> void:
	# TODO: push a brief visual flash / label to the AnimationQueue
	pass

func _on_card_play_requested(card: CardData, zone_id: int, player_id: int) -> void:
	CardSystem.play_card(game_state, player_id, card, zone_id)

# ── UI helpers ─────────────────────────────────────────────────────────────

func _refresh_hands() -> void:
	_refresh_hand(0)
	_refresh_hand(1)

func _refresh_hand(player_id: int) -> void:
	var player := game_state.players[player_id]
	var playable_ids := _get_playable_ids(player_id)
	if player_id == 0:
		p1_hand.refresh_hand(player.hand, playable_ids)
	else:
		p2_hand.refresh_hand(player.hand, playable_ids)

func _refresh_hand_playability() -> void:
	for pid in range(2):
		var playable_ids := _get_playable_ids(pid)
		var hand_view: HandView = p1_hand if pid == 0 else p2_hand
		for child in hand_view.get_children():
			if child is CardView and child.card_data != null:
				child.set_playable(child.card_data.id in playable_ids)

func _get_playable_ids(player_id: int) -> Array[String]:
	var result: Array[String] = []
	for c in CardSystem.get_playable_cards(game_state, player_id):
		result.append(c.id)
	return result
