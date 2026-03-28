# test_combat_system.gd
# GUT test suite for CombatSystem.
extends GutTest

var state: GameState

func before_each() -> void:
	state = GameState.new()
	state.initialize(42)
	state.phase.start_game()

func _unit_on_board(pid: int, atk: int = 2, hp: int = 3, slot: int = 0) -> BoardUnit:
	var c := CardData.new()
	c.id = "test_unit_%d_%d" % [pid, slot]
	c.display_name = "Test Unit"
	c.card_type = CardData.CardType.UNIT
	c.play_zone = CardData.ZoneType.BOARD
	c.attack = atk
	c.health = hp
	var unit := BoardUnit.new_unit(c, pid, slot)
	state.board.place_unit(pid, unit, slot)
	return unit

func test_damage_reduces_player_health() -> void:
	state.players[0].current_health = 20
	CombatSystem.apply_damage_to_player(state, 0, 5)
	assert_eq(state.players[0].current_health, 15)

func test_damage_clamps_at_zero() -> void:
	state.players[0].current_health = 3
	CombatSystem.apply_damage_to_player(state, 0, 10)
	assert_eq(state.players[0].current_health, 0)

func test_damage_emits_health_changed() -> void:
	watch_signals(state)
	CombatSystem.apply_damage_to_player(state, 0, 5)
	assert_signal_emitted(state, "health_changed")

func test_fatal_damage_emits_game_over() -> void:
	watch_signals(state)
	state.players[0].current_health = 1
	CombatSystem.apply_damage_to_player(state, 0, 5)
	assert_signal_emitted(state, "game_over")

func test_game_over_declares_correct_winner() -> void:
	var winner: int = -1
	state.game_over.connect(func(w): winner = w)
	state.players[0].current_health = 1
	CombatSystem.apply_damage_to_player(state, 0, 5)
	assert_eq(winner, 1, "Player 1 should win when Player 0 dies")

func test_heal_increases_health() -> void:
	state.players[0].current_health = 10
	CombatSystem.heal_player(state, 0, 5)
	assert_eq(state.players[0].current_health, 15)

func test_heal_clamps_at_max() -> void:
	state.players[0].current_health = 28
	CombatSystem.heal_player(state, 0, 10)
	assert_eq(state.players[0].current_health, state.players[0].max_health)

func test_damage_to_unit_reduces_health() -> void:
	var unit := _unit_on_board(0)
	CombatSystem.apply_damage_to_unit(state, unit, 2)
	assert_eq(unit.current_health, 1)

func test_killing_unit_removes_from_board() -> void:
	var unit := _unit_on_board(0, 2, 2)
	watch_signals(state)
	CombatSystem.apply_damage_to_unit(state, unit, 5)
	assert_false(unit.is_alive())
	assert_eq(state.board.get_units(0).size(), 0)
	assert_signal_emitted(state, "unit_destroyed")

func test_unit_attacks_after_interval() -> void:
	state.players[1].current_health = 30
	var unit := _unit_on_board(0, 3, 5)
	unit.attack_timer = BoardUnit.ATTACK_INTERVAL - 0.1
	CombatSystem.process_unit_attacks(state, 0.2)
	assert_eq(state.players[1].current_health, 27)

func test_unit_does_not_attack_before_interval() -> void:
	state.players[1].current_health = 30
	var unit := _unit_on_board(0, 3, 5)
	unit.attack_timer = 0.0
	CombatSystem.process_unit_attacks(state, 0.5)
	assert_eq(state.players[1].current_health, 30)

func test_stunned_unit_skips_attack() -> void:
	state.players[1].current_health = 30
	var unit := _unit_on_board(0, 3, 5)
	unit.attack_timer = BoardUnit.ATTACK_INTERVAL - 0.1
	EffectSystem.apply_status(state, unit, "STUN", 5.0, 1.0, "test")
	CombatSystem.process_unit_attacks(state, 0.2)
	assert_eq(state.players[1].current_health, 30, "Stunned unit must not attack")
