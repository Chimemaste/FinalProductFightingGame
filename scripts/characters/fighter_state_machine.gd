class_name FighterStateMachine
extends Node

const Fighter = preload("res://scripts/characters/fighter.gd")

signal state_changed(from: Fighter.State, to: Fighter.State)

@export var fighter: Fighter

var _state: Fighter.State = Fighter.State.IDLE
var _state_timer := 0.0


func _ready() -> void:
	if not fighter:
		fighter = get_parent() as Fighter


func change_state(new_state: Fighter.State) -> void:
	if new_state == _state:
		return
	var old = _state
	_state = new_state
	_state_timer = 0.0
	state_changed.emit(old, new_state)


func get_state() -> Fighter.State:
	return _state


func get_state_time() -> float:
	return _state_timer


func _process(delta: float) -> void:
	_state_timer += delta
