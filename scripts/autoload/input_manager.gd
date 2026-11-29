extends Node

const P1_PREFIX := "jp1_"
const P2_PREFIX := "jp2_"

enum AttackButton { LIGHT_PUNCH, MEDIUM_PUNCH, HEAVY_PUNCH, LIGHT_KICK, MEDIUM_KICK, HEAVY_KICK }

var _last_directional: Dictionary = {}
var _input_setup_done := false


func _ready() -> void:
	_setup_all_inputs()


func _add_action(action: String, keycode: int) -> void:
	InputMap.add_action(action)
	var event := InputEventKey.new()
	event.keycode = keycode
	InputMap.action_add_event(action, event)


func _setup_all_inputs() -> void:
	if _input_setup_done:
		return
	_input_setup_done = true

	# Wipe all jp1_*/jp2_* actions so input_manager.gd is the single source of truth.
	var actions := InputMap.get_actions()
	for action in actions:
		if action.begins_with("jp1_") or action.begins_with("jp2_"):
			InputMap.erase_action(action)

	# P1 — WASD + JKL UIO
	_add_action(P1_PREFIX + "left", KEY_A)
	_add_action(P1_PREFIX + "right", KEY_D)
	_add_action(P1_PREFIX + "up", KEY_W)
	_add_action(P1_PREFIX + "down", KEY_S)
	_add_action(P1_PREFIX + "light_punch", KEY_J)
	_add_action(P1_PREFIX + "medium_punch", KEY_K)
	_add_action(P1_PREFIX + "heavy_punch", KEY_L)
	_add_action(P1_PREFIX + "light_kick", KEY_U)
	_add_action(P1_PREFIX + "medium_kick", KEY_I)
	_add_action(P1_PREFIX + "heavy_kick", KEY_O)

	# P2 — Arrow keys + 1-6
	_add_action(P2_PREFIX + "left", KEY_LEFT)
	_add_action(P2_PREFIX + "right", KEY_RIGHT)
	_add_action(P2_PREFIX + "up", KEY_UP)
	_add_action(P2_PREFIX + "down", KEY_DOWN)
	_add_action(P2_PREFIX + "light_punch", KEY_P)
	_add_action(P2_PREFIX + "medium_punch", KEY_2)
	_add_action(P2_PREFIX + "heavy_punch", KEY_3)
	_add_action(P2_PREFIX + "light_kick", KEY_4)
	_add_action(P2_PREFIX + "medium_kick", KEY_5)
	_add_action(P2_PREFIX + "heavy_kick", KEY_6)

	# Debug: verify every action got its binding
	print("=== InputManager: rebuilt jp1_/jp2_ bindings ===")
	for a in [P1_PREFIX, P2_PREFIX]:
		for name in ["left", "right", "up", "down", "light_punch", "medium_punch",
				"heavy_punch", "light_kick", "medium_kick", "heavy_kick"]:
			var action_name = a + name
			var count = InputMap.action_get_events(action_name).size()
			print("  %s → %d event(s)" % [action_name, count])


func _prefix(player: int) -> String:
	return P1_PREFIX if player == 0 else P2_PREFIX


func get_movement(player: int) -> Vector2:
	var p: String = _prefix(player)
	var dir := Vector2.ZERO
	if Input.is_action_pressed(p + "left"):
		dir.x -= 1
	if Input.is_action_pressed(p + "right"):
		dir.x += 1
	if Input.is_action_pressed(p + "up"):
		dir.y -= 1
	if Input.is_action_pressed(p + "down"):
		dir.y += 1
	return dir


func is_jump_just_pressed(player: int) -> bool:
	return Input.is_action_just_pressed(_prefix(player) + "up")


func is_attack_just_pressed(player: int, button: AttackButton) -> bool:
	return Input.is_action_just_pressed(_prefix(player) + _button_name(button))


func is_attack_pressed(player: int, button: AttackButton) -> bool:
	return Input.is_action_pressed(_prefix(player) + _button_name(button))


func get_last_directional_input(player: int) -> Vector2:
	return _last_directional.get(player, Vector2.ZERO)


func _button_name(button: AttackButton) -> String:
	match button:
		AttackButton.LIGHT_PUNCH:   return "light_punch"
		AttackButton.MEDIUM_PUNCH:  return "medium_punch"
		AttackButton.HEAVY_PUNCH:   return "heavy_punch"
		AttackButton.LIGHT_KICK:    return "light_kick"
		AttackButton.MEDIUM_KICK:   return "medium_kick"
		AttackButton.HEAVY_KICK:    return "heavy_kick"
	return ""


func _process(_delta: float) -> void:
	for player in [0, 1]:
		var dir := get_movement(player)
		if dir != Vector2.ZERO:
			_last_directional[player] = dir
