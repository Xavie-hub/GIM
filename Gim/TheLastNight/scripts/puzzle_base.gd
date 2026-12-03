extends Node3D
class_name PuzzleBase

## Reusable puzzle contract from the GDD. The procedural terminals in main.gd
## use the same stable-ID and idempotent completion rules.

signal puzzle_completed(puzzle_id: String)

@export var puzzle_id := "puzzle_unknown"
var is_solved := false

func complete_puzzle() -> void:
	if is_solved:
		return
	is_solved = true
	puzzle_completed.emit(puzzle_id)
