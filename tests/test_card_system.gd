# test_card_system.gd
# GUT test suite for CardSystem.
extends GutTest

var state: GameState

func before_each() -> void:
	state = GameState.new()
	state.initialize(42)
	state.phase.start_game()

func _spell(cost: float = 2.0) -> CardData:
	var c := CardData.new()
	c.id = "spell_%d" % randi()
	c.display_name = "Test Spell"
	c.description = "A test spell."
	c.resource_cost = cost
	c.card_type = CardData.CardType.SPELL
	c.play_zone = CardData.ZoneType.IMMEDIATE
	return c

func _unit(cost: float = 2.0) -> CardData:
	var c := CardData.new()
	c.id = "unit_%d" % randi()
	c.display_name = "Test Unit"
	c.description = "A test unit."
	c.resource_cost = cost
	c.card_type = CardData.CardType.UNIT
	c.play_zone = CardData.ZoneType.BOARD
	c.attack = 2
	c.health = 3
	return c

func test_can_play_false_when_insufficient_resources() -> void:
	var card := _spell(5.0)
	state.players[0].hand.append(card)
	state.players[0].resource_state.current = 3.0
	assert_false(CardSystem.can_play(state, 0, card))

func test_can_play_true_when_affordable() -> void:
	var card := _spell(2.0)
	state.players[0].hand.append(card)
	state.players[0].resource_state.current = 5.0
	assert_true(CardSystem.can_play(state, 0, card))

func test_can_play_false_when_not_in_hand() -> void:
	var card := _spell(1.0)
	state.players[0].resource_state.current = 5.0
	assert_false(CardSystem.can_play(state, 0, card))

func test_play_removes_card_from_hand() -> void:
	var card := _spell(1.0)
	state.players[0].hand.append(card)
	state.players[0].resource_state.current = 5.0
	CardSystem.play_card(state, 0, card)
	assert_false(card in state.players[0].hand)

func test_play_spends_resources() -> void:
	var card := _spell(3.0)
	state.players[0].hand.append(card)
	state.players[0].resource_state.current = 5.0
	CardSystem.play_card(state, 0, card)
	assert_almost_eq(state.players[0].resource_state.current, 2.0, 0.001)

func test_play_emits_card_played_signal() -> void:
	var card := _spell(1.0)
	state.players[0].hand.append(card)
	state.players[0].resource_state.current = 5.0
	watch_signals(state)
	CardSystem.play_card(state, 0, card)
	assert_signal_emitted(state, "card_played")

func test_play_unit_places_on_board() -> void:
	var card := _unit(2.0)
	state.players[0].hand.append(card)
	state.players[0].resource_state.current = 5.0
	CardSystem.play_card(state, 0, card)
	assert_eq(state.board.get_units(0).size(), 1)

func test_play_spell_goes_to_discard() -> void:
	var card := _spell(1.0)
	state.players[0].hand.append(card)
	state.players[0].resource_state.current = 5.0
	CardSystem.play_card(state, 0, card)
	assert_true(card in state.players[0].discard)

func test_play_fails_without_resources() -> void:
	var card := _spell(5.0)
	state.players[0].hand.append(card)
	state.players[0].resource_state.current = 1.0
	var ok := CardSystem.play_card(state, 0, card)
	assert_false(ok)
	assert_true(card in state.players[0].hand, "Card stays in hand on failed play")

func test_get_playable_cards_filters_correctly() -> void:
	var affordable := _spell(2.0)
	var expensive := _spell(8.0)
	state.players[0].hand.append(affordable)
	state.players[0].hand.append(expensive)
	state.players[0].resource_state.current = 3.0
	var playable := CardSystem.get_playable_cards(state, 0)
	assert_true(affordable in playable)
	assert_false(expensive in playable)

func test_synergy_discount_triggers_on_matching_followup() -> void:
	var prime := _spell(1.0)
	prime.id = "synergy_prime"
	var follow := _spell(4.0)
	follow.id = "synergy_follow"
	prime.synergizes_with = ["synergy_follow"]

	state.players[0].hand.append(prime)
	state.players[0].hand.append(follow)
	state.players[0].resource_state.current = 10.0

	watch_signals(state)
	CardSystem.play_card(state, 0, prime)
	# Synergy is checked when effective_cost() is called, which happens in can_play/play_card
	var effective := ResourceSystem.effective_cost(state, 0, follow)
	assert_lt(effective, follow.resource_cost)
