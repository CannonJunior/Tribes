# test_resource_system.gd
# GUT test suite for ResourceSystem.
# Run headlessly: godot --headless --script addons/gut/gut_cmdln.gd -gdir=res://tests/
extends GutTest

var state: GameState

func before_each() -> void:
	state = GameState.new()
	state.initialize(42)  # Fixed seed for determinism
	state.phase.start_game()

func test_resource_starts_at_zero() -> void:
	assert_eq(state.players[0].resource_state.current, 0.0)
	assert_eq(state.players[1].resource_state.current, 0.0)

func test_tick_increases_resource() -> void:
	ResourceSystem.tick(state, 1.0)
	assert_almost_eq(
		state.players[0].resource_state.current,
		ResourceState.BASE_REGEN_RATE, 0.001)

func test_resource_caps_at_max() -> void:
	state.players[0].resource_state.current = ResourceState.MAX_RESOURCE - 0.1
	ResourceSystem.tick(state, 1.0)
	assert_almost_eq(
		state.players[0].resource_state.current,
		ResourceState.MAX_RESOURCE, 0.001,
		"Resource must not exceed MAX_RESOURCE")

func test_can_afford_true_when_sufficient() -> void:
	state.players[0].resource_state.current = 5.0
	assert_true(ResourceSystem.can_afford(state, 0, 3.0))

func test_can_afford_false_when_insufficient() -> void:
	state.players[0].resource_state.current = 2.0
	assert_false(ResourceSystem.can_afford(state, 0, 3.0))

func test_can_afford_exact_amount() -> void:
	state.players[0].resource_state.current = 3.0
	assert_true(ResourceSystem.can_afford(state, 0, 3.0))

func test_spend_deducts_correctly() -> void:
	state.players[0].resource_state.current = 5.0
	var ok := ResourceSystem.spend(state, 0, 2.0)
	assert_true(ok)
	assert_almost_eq(state.players[0].resource_state.current, 3.0, 0.001)

func test_spend_returns_false_when_insufficient() -> void:
	state.players[0].resource_state.current = 1.0
	var ok := ResourceSystem.spend(state, 0, 3.0)
	assert_false(ok)
	assert_almost_eq(state.players[0].resource_state.current, 1.0, 0.001,
		"Balance unchanged on failed spend")

func test_refund_restores_resource() -> void:
	state.players[0].resource_state.current = 5.0
	ResourceSystem.spend(state, 0, 2.0)
	ResourceSystem.refund(state, 0, 2.0)
	assert_almost_eq(state.players[0].resource_state.current, 5.0, 0.001)

func test_refund_clamps_to_max() -> void:
	state.players[0].resource_state.current = ResourceState.MAX_RESOURCE - 0.5
	ResourceSystem.refund(state, 0, 5.0)
	assert_almost_eq(
		state.players[0].resource_state.current,
		ResourceState.MAX_RESOURCE, 0.001)

func test_modifier_increases_regen() -> void:
	state.players[0].resource_state.add_modifier("test", 1.0)  # double regen
	ResourceSystem.tick(state, 1.0)
	assert_almost_eq(state.players[0].resource_state.current, 2.0, 0.001,
		"Modifier should double regen rate")

func test_resource_changed_signal_emitted() -> void:
	watch_signals(state)
	state.players[0].resource_state.current = 0.0
	ResourceSystem.tick(state, 1.0)
	assert_signal_emitted(state, "resource_changed")

func test_synergy_discount_reduces_effective_cost() -> void:
	var prime := CardData.new()
	prime.id = "prime"
	prime.resource_cost = 1.0
	prime.card_type = CardData.CardType.SPELL
	prime.synergizes_with = ["follow"]

	var follow := CardData.new()
	follow.id = "follow"
	follow.resource_cost = 4.0
	follow.card_type = CardData.CardType.SPELL

	state.players[0].last_played_card = prime
	state.players[0].last_played_time = Time.get_unix_time_from_system()

	var effective := ResourceSystem.effective_cost(state, 0, follow)
	assert_lt(effective, follow.resource_cost, "Follow card should cost less after synergy")
