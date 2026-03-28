# BoardState.gd
# Manages the two board rows (one per player), each with BOARD_SLOTS slots.
# Row 0 = Player 0's units (bottom of screen).
# Row 1 = Player 1's units (top of screen, rotated 180°).
class_name BoardState

const BOARD_SLOTS: int = 5

# rows[player_id][slot] = BoardUnit | null
var rows: Array = []

func _init() -> void:
	rows = [[], []]
	for _p in range(2):
		var row: Array = []
		for _s in range(BOARD_SLOTS):
			row.append(null)
		rows[_p] = row

## Place a unit in a specific slot. Returns false if the slot is already occupied.
func place_unit(player_id: int, unit: BoardUnit, slot: int) -> bool:
	assert(slot >= 0 and slot < BOARD_SLOTS, "Invalid slot index: %d" % slot)
	if rows[player_id][slot] != null:
		return false
	rows[player_id][slot] = unit
	unit.slot = slot
	return true

## Remove and return the unit at a slot (returns null if the slot is empty).
func remove_unit(player_id: int, slot: int) -> BoardUnit:
	var unit: BoardUnit = rows[player_id][slot]
	rows[player_id][slot] = null
	return unit

## All live units for a player (skips null slots).
func get_units(player_id: int) -> Array[BoardUnit]:
	var result: Array[BoardUnit] = []
	for u in rows[player_id]:
		if u != null:
			result.append(u)
	return result

## All live units on the entire board.
func get_all_units() -> Array[BoardUnit]:
	var result: Array[BoardUnit] = []
	for p in range(2):
		result.append_array(get_units(p))
	return result

## First open slot for player_id, or -1 if the row is full.
func find_open_slot(player_id: int) -> int:
	for s in range(BOARD_SLOTS):
		if rows[player_id][s] == null:
			return s
	return -1

## Convenience: all enemy units relative to player_id.
func get_enemy_units(player_id: int) -> Array[BoardUnit]:
	return get_units(1 - player_id)

func to_dict() -> Dictionary:
	var d := {"rows": [[], []]}
	for p in range(2):
		for s in range(BOARD_SLOTS):
			var u: BoardUnit = rows[p][s]
			d["rows"][p].append(u.to_dict() if u != null else null)
	return d
