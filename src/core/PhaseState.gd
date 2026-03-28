# PhaseState.gd
# Tracks which phase the game is in and global time counters.
class_name PhaseState

enum Phase { PREGAME, PLAYING, PAUSED, GAME_OVER }

var current_phase: Phase = Phase.PREGAME
var round_number: int = 0
var elapsed_time: float = 0.0  # Total seconds since game started
var winner_id: int = -1        # Set when phase == GAME_OVER

func start_game() -> void:
	current_phase = Phase.PLAYING
	round_number = 1
	elapsed_time = 0.0
	winner_id = -1

func end_game(winner: int) -> void:
	current_phase = Phase.GAME_OVER
	winner_id = winner

func to_dict() -> Dictionary:
	return {
		"current_phase": current_phase,
		"round_number": round_number,
		"elapsed_time": elapsed_time,
		"winner_id": winner_id,
	}
