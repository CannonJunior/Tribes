# CombatSystem.gd
# Handles damage, healing, unit auto-attacks, and active effect ticks.
# Static utility class — no instance state, no Godot node dependency.
class_name CombatSystem

## Deal damage to a player. Emits health_changed and game_over if HP reaches 0.
static func apply_damage_to_player(
		state: GameState,
		target_player_id: int,
		amount: int,
		_source_card: CardData = null) -> void:
	var player := state.players[target_player_id]
	var old_hp := player.current_health
	player.current_health = max(0, player.current_health - amount)
	if player.current_health != old_hp:
		state.health_changed.emit(target_player_id, old_hp, player.current_health)
	if player.current_health <= 0 and state.phase.current_phase == PhaseState.Phase.PLAYING:
		state.phase.end_game(1 - target_player_id)
		state.game_over.emit(1 - target_player_id)

## Deal damage to a board unit. Removes it from the board and emits unit_destroyed if killed.
static func apply_damage_to_unit(state: GameState, unit: BoardUnit, amount: int) -> void:
	unit.take_damage(amount)
	if not unit.is_alive():
		state.board.remove_unit(unit.owner_id, unit.slot)
		state.unit_destroyed.emit(unit.owner_id, unit)

## Restore HP to a player. Clamped to max_health.
static func heal_player(state: GameState, target_player_id: int, amount: int) -> void:
	var player := state.players[target_player_id]
	var old_hp := player.current_health
	player.current_health = min(player.max_health, player.current_health + amount)
	if player.current_health != old_hp:
		state.health_changed.emit(target_player_id, old_hp, player.current_health)

## Restore HP to a board unit. Clamped to its card's base health.
static func heal_unit(_state: GameState, unit: BoardUnit, amount: int) -> void:
	unit.current_health = min(unit.card_data.health, unit.current_health + amount)

## Tick all unit attack timers. When a unit's timer fires it attacks the opposing player
## for its current_attack stat. Stunned units are skipped.
static func process_unit_attacks(state: GameState, delta: float) -> void:
	if state.phase.current_phase != PhaseState.Phase.PLAYING:
		return
	for p in range(2):
		for unit in state.board.get_units(p):
			if unit.has_status("STUN"):
				continue
			unit.attack_timer += delta
			if unit.attack_timer >= BoardUnit.ATTACK_INTERVAL:
				unit.attack_timer -= BoardUnit.ATTACK_INTERVAL
				apply_damage_to_player(state, 1 - unit.owner_id, unit.current_attack)

## Tick all active effects on players and units. Applies DoT and removes expired effects.
static func process_active_effects(state: GameState, delta: float) -> void:
	# Player effects
	for player in state.players:
		var to_remove: Array[int] = []
		for i in range(player.active_effects.size()):
			var ae: ActiveEffect = player.active_effects[i]
			if ae.should_tick_dot(delta):
				apply_damage_to_player(state, player.player_id, int(ae.damage_per_tick))
			if not ae.tick(delta):
				# Remove any regen modifier this effect installed
				if ae.effect_type == "REGEN_BUFF":
					player.resource_state.remove_modifier(ae.source_card_id + "_buff")
				to_remove.append(i)
		# Remove in reverse order to preserve indices
		for i in range(to_remove.size() - 1, -1, -1):
			player.active_effects.remove_at(to_remove[i])

	# Unit effects
	for unit in state.board.get_all_units():
		var to_remove: Array[int] = []
		for i in range(unit.active_effects.size()):
			var ae: ActiveEffect = unit.active_effects[i]
			if ae.should_tick_dot(delta):
				apply_damage_to_unit(state, unit, int(ae.damage_per_tick))
				if not unit.is_alive():
					break  # Unit died from DoT; stop processing its effects
			if not ae.tick(delta):
				to_remove.append(i)
		for i in range(to_remove.size() - 1, -1, -1):
			unit.active_effects.remove_at(to_remove[i])
