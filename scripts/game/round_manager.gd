class_name RoundManager
extends Node

const Fighter = preload("res://scripts/characters/fighter.gd")
const Stage = preload("res://scripts/stages/stage.gd")

signal fight_ready()
signal fight()
signal timer_tick(second: int)

@export var p1_fighter: Fighter
@export var p2_fighter: Fighter
@export var stage: Stage

var game_manager: GameManager

var _phase := 0       # 0=ready countdown, 1=fighting, 2=round_end
var _ready_countdown := 0.0
var _round_time_left := 0.0
var _last_displayed_second := -1


func _ready() -> void:
	game_manager = GameManager
	game_manager.round_started.connect(_on_round_started)


func _on_round_started(_round_num: int) -> void:
	start_round_setup()


func start_round_setup() -> void:
	_phase = 0
	_ready_countdown = 2.0
	_last_displayed_second = -1
	_reset_fighter_positions()
	fight_ready.emit()


func _reset_fighter_positions() -> void:
	if not p1_fighter or not p2_fighter:
		return
	p1_fighter.global_position = Vector2(-300, 0)
	p2_fighter.global_position = Vector2(300, 0)


func _process(delta: float) -> void:
	match _phase:
		0:
			_ready_countdown -= delta
			if _ready_countdown <= 0:
				_phase = 1
				_round_time_left = game_manager.round_time
				_last_displayed_second = -1
				print("ROUND TIMER START: %d" % game_manager.round_time)
				fight.emit()

		1:
			_round_time_left -= delta
			if _round_time_left < 0.0:
				_round_time_left = 0.0
			_check_timer_display()
			if _round_time_left <= 0.0:
				_phase = 2
				print("ROUND END: TIME UP")
				game_manager.end_round(GameManager.RoundResult.ROUND_DRAW)

		2:
			pass


func _check_timer_display() -> void:
	var current_second := ceili(_round_time_left)
	if current_second != _last_displayed_second:
		_last_displayed_second = current_second
		print("EMIT timer_tick(%d)" % current_second);timer_tick.emit(current_second)
		print("ROUND TIMER: %d" % current_second)
