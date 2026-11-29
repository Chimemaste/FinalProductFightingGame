extends Node

enum Player { P1, P2 }

enum RoundResult { P1_WIN, P2_WIN, ROUND_DRAW }

signal round_started(round_num)
signal round_ended(result: RoundResult)
signal match_ended(winner: Player)
signal health_updated(p1: int, p2: int)

@export var max_health := 1000
@export var rounds_to_win := 1
@export var round_time := 99.0

var current_round := 1
var p1_rounds_won := 0
var p2_rounds_won := 0
var p1_health: int
var p2_health: int

var is_paused := false


func _ready() -> void:
	call_deferred("reset_match")


func start_round() -> void:
	round_started.emit(current_round)


func apply_damage(target_id: int, dmg: int) -> void:
	if target_id == 0:
		p1_health = clampi(p1_health - dmg, 0, max_health)
	else:
		p2_health = clampi(p2_health - dmg, 0, max_health)
	health_updated.emit(p1_health, p2_health)


func end_round(result: RoundResult) -> void:
	round_ended.emit(result)
	match result:
		RoundResult.P1_WIN:
			p1_rounds_won += 1
		RoundResult.P2_WIN:
			p2_rounds_won += 1

	# KO: freeze the entire game
	get_tree().paused = true


func reset_match() -> void:
	current_round = 1
	p1_rounds_won = 0
	p2_rounds_won = 0
	p1_health = max_health
	p2_health = max_health
	health_updated.emit(p1_health, p2_health)
	start_round()
