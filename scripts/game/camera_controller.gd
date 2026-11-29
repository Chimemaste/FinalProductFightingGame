class_name CameraController
extends Camera2D

const Fighter = preload("res://scripts/characters/fighter.gd")

@export var p1_fighter: Fighter
@export var p2_fighter: Fighter
@export var lerp_speed := 4.0

var _offset := Vector2.ZERO


func _ready() -> void:
	_offset = position


func _process(delta: float) -> void:
	if not p1_fighter or not p2_fighter:
		return

	var midpoint = (p1_fighter.global_position + p2_fighter.global_position) * 0.5
	var target = midpoint + _offset
	global_position = global_position.lerp(target, delta * lerp_speed)
