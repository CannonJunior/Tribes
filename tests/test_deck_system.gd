# test_deck_system.gd
# GUT test suite for DeckSystem.
extends GutTest

var state: GameState

func before_each() -> void:
	state = GameState.new()
	state.initialize(42)
	state.phase.start_game()

func _make_deck(size: int = 5) -> Array[CardData]:
	var deck: Array[CardData] = []
	for i in range(size):
		var c := CardData.new()
		c.id = "card_%d" % i
		c.display_name = "Card %d" % i
		c.resource_cost = 1.0
		c.card_type = CardData.CardType.SPELL
		deck.append(c)
	return deck

func test_shuffle_preserves_card_count() -> void:
	var deck := _make_deck(10)
	var original_ids := deck.map(func(c): return c.id)
	DeckSystem.shuffle(deck, state._rng)
	assert_eq(deck.size(), 10)
	for id in original_ids:
		var found := false
		for c in deck:
			if c.id == id:
				found = true
				break
		assert_true(found, "Card lost after shuffle: " + id)

func test_shuffle_is_deterministic_with_same_seed() -> void:
	var deck_a := _make_deck(10)
	var deck_b := _make_deck(10)
	var rng_a := RandomNumberGenerator.new()
	rng_a.seed = 999
	var rng_b := RandomNumberGenerator.new()
	rng_b.seed = 999
	DeckSystem.shuffle(deck_a, rng_a)
	DeckSystem.shuffle(deck_b, rng_b)
	for i in range(deck_a.size()):
		assert_eq(deck_a[i].id, deck_b[i].id,
			"Same seed must produce identical order at index %d" % i)

func test_draw_removes_from_deck() -> void:
	state.players[0].deck = _make_deck(5)
	DeckSystem.draw(state, 0, 1)
	assert_eq(state.players[0].deck.size(), 4)

func test_draw_adds_to_hand() -> void:
	state.players[0].deck = _make_deck(5)
	state.players[0].hand.clear()
	DeckSystem.draw(state, 0, 1)
	assert_eq(state.players[0].hand.size(), 1)

func test_draw_multiple_cards() -> void:
	state.players[0].deck = _make_deck(10)
	state.players[0].hand.clear()
	DeckSystem.draw(state, 0, 3)
	assert_eq(state.players[0].hand.size(), 3)
	assert_eq(state.players[0].deck.size(), 7)

func test_draw_reshuffles_discard_when_deck_empty() -> void:
	state.players[0].deck.clear()
	state.players[0].discard = _make_deck(5)
	state.players[0].hand.clear()
	DeckSystem.draw(state, 0, 1)
	assert_eq(state.players[0].hand.size(), 1, "Should draw after reshuffling discard")
	assert_eq(state.players[0].discard.size(), 0, "Discard cleared after reshuffle")

func test_draw_does_nothing_when_both_empty() -> void:
	state.players[0].deck.clear()
	state.players[0].discard.clear()
	state.players[0].hand.clear()
	DeckSystem.draw(state, 0, 1)
	assert_eq(state.players[0].hand.size(), 0)

func test_draw_emits_card_drawn_signal() -> void:
	state.players[0].deck = _make_deck(3)
	watch_signals(state)
	DeckSystem.draw(state, 0, 1)
	assert_signal_emitted(state, "card_drawn")

func test_setup_player_deck_deals_opening_hand() -> void:
	var cards := _make_deck(20)
	DeckSystem.setup_player_deck(state, 0, cards, 3)
	assert_eq(state.players[0].hand.size(), 3)
	assert_eq(state.players[0].deck.size(), 17)
