class_name Fighter
extends CharacterBody2D

enum State { IDLE, WALK_FORWARD, WALK_BACKWARD, JUMP, CROUCH, LIGHT_PUNCH,
	MEDIUM_PUNCH, HEAVY_PUNCH, LIGHT_KICK, MEDIUM_KICK, HEAVY_KICK, HITSTUN,
	BLOCKSTUN, KNOCKDOWN, AIRBORNE }

enum Facing { RIGHT = 1, LEFT = -1 }

@export var player_id: int = 0
@export var walk_speed := 200.0
@export var walk_accel := 1800.0
@export var walk_friction := 2600.0
@export var jump_velocity := -1298.0
@export var gravity := 2000.0
@export var pushbox_extents := Vector2(126, 70)
@export var opponent_path: NodePath
@export var debug_color: Color = Color.CORNFLOWER_BLUE
@export var show_debug_boxes: bool = false

const ACHILLES_IDLE := preload("res://assets/sprites/characters/AchillesIdle.png")
const ERLANG_IDLE := preload("res://assets/sprites/characters/ErlangShenIdle.png")
const ACHILLES_PUNCH := preload("res://assets/sprites/characters/AchillesRPunchSpritesheet.png")
const ERLANG_PUNCH := preload("res://assets/sprites/characters/ErlangShenRPunchSpritesheet.png")
const ERLANG_KICK := preload("res://assets/sprites/characters/ErlangShenRKickSpritesheet.png")

const ATTACK_DAMAGE := {
	"light_punch": 80,
	"medium_punch": 100,
	"heavy_punch": 150,
	"light_kick": 50,
	"medium_kick": 100,
	"heavy_kick": 150,
}

const ATTACK_STARTUP := 5
const ATTACK_ACTIVE := 15
const ATTACK_RECOVERY := 10
const ATTACK_TOTAL := ATTACK_STARTUP + ATTACK_ACTIVE + ATTACK_RECOVERY

const KNOCKBACK_SPEED := 300.0
const KNOCKBACK_DURATION := 12
const KNOCKBACK_FRICTION := 800.0

const HITBOX_OFFSET := 280.0
const HITBOX_WIDTH := 560.0
const HITBOX_HEIGHT := 160.0

const GameManagerScript := preload("res://scripts/autoload/game_manager.gd")
const DebugDrawScript := preload("res://scripts/characters/debug_draw.gd")

var state: State = State.IDLE
var facing: Facing = Facing.RIGHT
var _opponent: Fighter
var _attack_frame := 0
var _attack_has_hit := false
var _current_attack_damage := 0
var _game_manager: Node
var _attack_pivot: Node2D
var _hurtbox_area: Area2D
var _hurtbox_kick_area: Area2D
var _hitbox_area: Area2D
var _debug_draw: Node2D
var _pushbox_offset: Vector2
var _knockback_timer := 0
var _knockback_velocity := Vector2.ZERO
var _is_kick := false
var _knockback_mult := 1.0
var _speed_mod := 1.0
static var _inputs_setup := false


func _ready() -> void:
	_setup_inputs()
	if opponent_path:
		_opponent = get_node(opponent_path) as Fighter
	_setup_collision_shape()
	_setup_hurtbox()
	_setup_attack_pivot()
	_setup_hitbox()
	_setup_sprite()
	_setup_debug_draw()
	if player_id == 1:
		_speed_mod = 1.3
	_game_manager = get_node("/root/GameManager")
	_game_manager.round_started.connect(_on_round_started)


func _tag() -> String:
	return "P1" if player_id == 0 else "P2"


func _opponent_tag() -> String:
	return _opponent._tag()


func _on_round_started(_round_num: int) -> void:
	_attack_frame = 0
	_attack_has_hit = false
	state = State.IDLE
	_knockback_timer = 0
	_knockback_velocity = Vector2.ZERO
	_is_kick = false
	if _hitbox_area:
		_hitbox_area.monitoring = false
	var idle := get_node_or_null("IdleSprite")
	var punch := get_node_or_null("PunchSprite")
	var kick := get_node_or_null("KickSprite")
	if idle:
		idle.show()
	if punch:
		punch.hide()
		punch.stop()
	if kick:
		kick.hide()
		kick.stop()


static func _setup_inputs() -> void:
	if _inputs_setup:
		return
	_inputs_setup = true

	var bindings := {
		"jp1_left": KEY_A, "jp1_right": KEY_D, "jp1_up": KEY_W, "jp1_down": KEY_S,
		"jp1_light_punch": KEY_J, "jp1_medium_punch": KEY_K, "jp1_heavy_punch": KEY_L,
		"jp1_light_kick": KEY_U, "jp1_medium_kick": KEY_I,
		"jp2_left": KEY_LEFT, "jp2_right": KEY_RIGHT, "jp2_up": KEY_UP, "jp2_down": KEY_DOWN,
		"jp2_light_punch": KEY_P, "jp2_medium_punch": KEY_2, "jp2_heavy_punch": KEY_3,
		"jp2_light_kick": KEY_4, "jp2_medium_kick": KEY_5, "jp2_heavy_kick": KEY_L
	}

	for action_name in bindings:
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		var event := InputEventKey.new()
		event.keycode = bindings[action_name]
		InputMap.action_add_event(action_name, event)


func _setup_collision_shape() -> void:
	if has_node("CollisionShape2D"):
		return
	_pushbox_offset = Vector2(91, 0) if player_id == 0 else Vector2(-91, 0)
	var shape := CollisionShape2D.new()
	shape.name = "CollisionShape2D"
	shape.position = _pushbox_offset
	var rect := RectangleShape2D.new()
	rect.size = pushbox_extents * 2
	shape.shape = rect
	add_child(shape)
	move_child(shape, 0)


func _setup_hurtbox() -> void:
	_hurtbox_area = Area2D.new()
	_hurtbox_area.name = "Hurtbox"
	_hurtbox_area.collision_layer = 2
	_hurtbox_area.collision_mask = 0
	_hurtbox_area.monitoring = true

	# P1: width 40, center 0, spans [-20, 20]
	# P2 punch: width 180, center -210, spans [-300, -120]
	var hurt_size: Vector2
	var hurt_off: Vector2
	if player_id == 0:
		hurt_size = Vector2(40, pushbox_extents.y * 2)
		hurt_off = Vector2(0, 0)
	else:
		hurt_size = Vector2(180, pushbox_extents.y * 2)
		hurt_off = Vector2(-210, 0)

	_hurtbox_area.position = hurt_off

	var shape_node := CollisionShape2D.new()
	shape_node.name = "HurtboxShape"
	var rect := RectangleShape2D.new()
	rect.size = hurt_size
	shape_node.shape = rect
	_hurtbox_area.add_child(shape_node)

	add_child(_hurtbox_area)

	# P2 kick hurtbox: 2× size toward left
	# width 360, center -300, spans [-480, -120]
	_hurtbox_kick_area = Area2D.new()
	_hurtbox_kick_area.name = "HurtboxKick"
	_hurtbox_kick_area.collision_layer = 2
	_hurtbox_kick_area.collision_mask = 0
	_hurtbox_kick_area.monitoring = true
	_hurtbox_kick_area.position = Vector2(-300, 0)

	var kick_shape := CollisionShape2D.new()
	kick_shape.name = "HurtboxKickShape"
	var kick_rect := RectangleShape2D.new()
	kick_rect.size = Vector2(360, pushbox_extents.y * 2)
	kick_shape.shape = kick_rect
	_hurtbox_kick_area.add_child(kick_shape)

	add_child(_hurtbox_kick_area)


func _setup_attack_pivot() -> void:
	_attack_pivot = Node2D.new()
	_attack_pivot.name = "AttackPivot"
	_attack_pivot.position = Vector2.ZERO
	add_child(_attack_pivot)


func _setup_hitbox() -> void:
	_hitbox_area = Area2D.new()
	_hitbox_area.name = "Hitbox"
	_hitbox_area.collision_layer = 1
	_hitbox_area.collision_mask = 2
	_hitbox_area.monitoring = false
	_hitbox_area.position = Vector2(HITBOX_OFFSET, 0)

	var shape_node := CollisionShape2D.new()
	shape_node.name = "HitboxShape"
	var rect := RectangleShape2D.new()
	rect.size = Vector2(HITBOX_WIDTH, HITBOX_HEIGHT)
	shape_node.shape = rect
	_hitbox_area.add_child(shape_node)

	_attack_pivot.add_child(_hitbox_area)


func _setup_sprite() -> void:
	if not has_node("IdleSprite"):
		var idle := Sprite2D.new()
		idle.name = "IdleSprite"

		var tex: Texture2D
		var tex_h: float
		if player_id == 0:
			tex = ACHILLES_IDLE
			tex_h = 384.0
		else:
			tex = ERLANG_IDLE
			tex_h = 2048.0

		var s := 3.0 * 384.0 / tex_h
		idle.texture = tex
		idle.scale = Vector2(s, s)
		idle.position.y = 80 - tex_h / 2.0 * s + 96
		add_child(idle)

	if not has_node("PunchSprite"):
		var punch := AnimatedSprite2D.new()
		punch.name = "PunchSprite"
		punch.hide()

		var psf := SpriteFrames.new()
		psf.add_animation("punch")
		psf.set_animation_speed("punch", 16.0)
		psf.set_animation_loop("punch", false)

		var punch_tex: Texture2D
		var fw := 2048
		var fh := 2048
		if player_id == 0:
			punch_tex = ACHILLES_PUNCH
		else:
			punch_tex = ERLANG_PUNCH

		var pps: float
		if player_id == 0:
			pps = 3.0 * 384.0 / fw * 1.15
		else:
			pps = 3.0 * 384.0 / fw
		for i in range(8):
			var atlas := AtlasTexture.new()
			atlas.atlas = punch_tex
			atlas.region = Rect2((i % 4) * fw, (i / 4) * fh, fw, fh)
			psf.add_frame("punch", atlas)

		punch.sprite_frames = psf
		punch.scale = Vector2(pps, pps)
		punch.position.y = 80 - fh / 2.0 * pps + 96
		add_child(punch)

	# Kick sprite for P2 only (4 cols × 3 rows)
	if player_id == 1 and not has_node("KickSprite"):
		var kick := AnimatedSprite2D.new()
		kick.name = "KickSprite"
		kick.hide()

		var ksf := SpriteFrames.new()
		ksf.add_animation("kick")
		ksf.set_animation_speed("kick", 24.0)
		ksf.set_animation_loop("kick", false)

		var kick_tex := ERLANG_KICK
		var tex_w := kick_tex.get_width()
		var tex_h := kick_tex.get_height()
		var cell_w := tex_w / 4
		var cell_h := tex_h / 3
		var kps: float = 3.0 * 384.0 / cell_h
		for i in range(12):
			var atlas := AtlasTexture.new()
			atlas.atlas = kick_tex
			atlas.region = Rect2((i % 4) * cell_w, (i / 4) * cell_h, cell_w, cell_h)
			ksf.add_frame("kick", atlas)

		kick.sprite_frames = ksf
		kick.scale = Vector2(kps, kps)
		kick.position.y = 80 - cell_h / 2.0 * kps + 96
		add_child(kick)


func _setup_debug_draw() -> void:
	if not show_debug_boxes:
		return
	_debug_draw = Node2D.new()
	_debug_draw.name = "DebugDraw"
	_debug_draw.set_script(DebugDrawScript)
	_debug_draw.fighter = self
	add_child(_debug_draw)


func _start_attack(damage: int, is_kick: bool = false) -> void:
	if _attack_frame > 0:
		return
	_attack_frame = 1
	_attack_has_hit = false
	_current_attack_damage = damage
	_is_kick = is_kick
	# Per-player damage: P1 punch=60 kick=140, P2 punch=120 kick=keep(150)
	if not is_kick:
		if player_id == 0:
			_current_attack_damage = 60
		else:
			_current_attack_damage = 120
	else:
		if player_id == 0:
			_current_attack_damage = 140
		else:
			_current_attack_damage = 150
	# Knockback: P1 = 0.75x, P2 = 6.0x
	if player_id == 0:
		_knockback_mult = 0.75
	else:
		_knockback_mult = 6.0
	state = State.LIGHT_PUNCH
	print(">>> ATTACK START %s dmg=%d kick=%s kb_mult=%.1f" % [_tag(), _current_attack_damage, is_kick, _knockback_mult])

	var idle := get_node_or_null("IdleSprite")
	if idle:
		idle.hide()

	if is_kick:
		var kick := get_node_or_null("KickSprite")
		if kick:
			kick.show()
			kick.play("kick")
	else:
		var punch := get_node_or_null("PunchSprite")
		if punch:
			punch.show()
			punch.play("punch")


func _end_attack() -> void:
	_attack_frame = 0
	state = State.IDLE
	_is_kick = false
	if _hitbox_area:
		_hitbox_area.monitoring = false
	var idle := get_node_or_null("IdleSprite")
	var punch := get_node_or_null("PunchSprite")
	var kick := get_node_or_null("KickSprite")
	if idle:
		idle.show()
	if punch:
		punch.hide()
		punch.stop()
	if kick:
		kick.hide()
		kick.stop()


func _check_hit() -> void:
	if _attack_has_hit:
		return
	if not _hitbox_area or not _opponent:
		return

	var areas := _hitbox_area.get_overlapping_areas()

	for area in areas:
		var target := area.get_parent() as Fighter
		if target and target == _opponent:
			_attack_has_hit = true
			var target_id: int = target.player_id
			var before_hp: int = _game_manager.p1_health if target_id == 0 else _game_manager.p2_health

			var kb_dir := signf(target.global_position.x - global_position.x)
			target.apply_knockback(kb_dir, _current_attack_damage)
			target.take_damage(_current_attack_damage)

			var after_hp: int = _game_manager.p1_health if target_id == 0 else _game_manager.p2_health
			print(">>> HIT: %s → %s dmg=%d hp=%d" % [_tag(), target._tag(), _current_attack_damage, after_hp])

			if after_hp <= 0:
				var winner = GameManagerScript.RoundResult.P1_WIN if player_id == 0 else GameManagerScript.RoundResult.P2_WIN
				_game_manager.end_round(winner)
			break


func _physics_process(delta: float) -> void:
	if _opponent:
		facing = Facing.RIGHT if _opponent.global_position.x > global_position.x else Facing.LEFT

	if _attack_pivot:
		_attack_pivot.scale.x = facing

	var idle := get_node_or_null("IdleSprite")
	var punch := get_node_or_null("PunchSprite")
	var kick := get_node_or_null("KickSprite")
	if idle:
		idle.visible = _attack_frame == 0
	if punch:
		punch.visible = _attack_frame > 0 and not _is_kick
	if kick:
		kick.visible = _attack_frame > 0 and _is_kick

	# --- Knockback ---
	if _knockback_timer > 0:
		_knockback_timer -= 1
		velocity.x = _knockback_velocity.x
		if _knockback_velocity.x > 0:
			_knockback_velocity.x = max(0.0, _knockback_velocity.x - KNOCKBACK_FRICTION * delta)
		elif _knockback_velocity.x < 0:
			_knockback_velocity.x = min(0.0, _knockback_velocity.x + KNOCKBACK_FRICTION * delta)
		if not is_on_floor():
			velocity.y += gravity * delta
		move_and_slide()
		if _knockback_timer <= 0:
			_knockback_velocity = Vector2.ZERO
			state = State.IDLE
		if show_debug_boxes and _debug_draw:
			_debug_draw.queue_redraw()
		return

	# --- Attack state ---
	if _attack_frame > 0:
		_attack_frame += 1

		if _attack_frame == ATTACK_STARTUP + 1 and _hitbox_area:
			_hitbox_area.monitoring = true

		if _attack_frame > ATTACK_STARTUP + 1 and _attack_frame <= ATTACK_STARTUP + ATTACK_ACTIVE + 1:
			_check_hit()

		if _attack_frame == ATTACK_STARTUP + ATTACK_ACTIVE + 2 and _hitbox_area:
			_hitbox_area.monitoring = false

		if not is_on_floor():
			velocity.y += gravity * delta
		move_and_slide()
		_push_apart()

		if _attack_frame > ATTACK_TOTAL:
			_end_attack()

		if show_debug_boxes and _debug_draw:
			_debug_draw.queue_redraw()
		return

	# --- Non-attacking state ---
	var prefix := "jp1_" if player_id == 0 else "jp2_"

	if Input.is_action_just_pressed(prefix + "light_punch"):
		_start_attack(ATTACK_DAMAGE["light_punch"])
		return

	if player_id == 1 and Input.is_action_just_pressed(prefix + "heavy_kick"):
		_start_attack(ATTACK_DAMAGE["heavy_kick"], true)
		return

	var move_dir := Vector2.ZERO

	if Input.is_action_pressed(prefix + "left"):
		move_dir.x -= 1
	if Input.is_action_pressed(prefix + "right"):
		move_dir.x += 1

	if move_dir.x != 0:
		velocity.x = move_toward(velocity.x, move_dir.x * walk_speed * _speed_mod, walk_accel * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, walk_friction * delta)

	if Input.is_action_just_pressed(prefix + "up") and is_on_floor():
		velocity.y = jump_velocity

	if not is_on_floor():
		velocity.y += gravity * delta

	move_and_slide()
	_update_state(move_dir)
	_push_apart()

	if show_debug_boxes and _debug_draw:
		_debug_draw.queue_redraw()


func _push_apart() -> void:
	if not _opponent or not is_instance_valid(_opponent):
		return
	var my_pb := get_pushbox()
	var op_pb := _opponent.get_pushbox()
	if not my_pb.intersects(op_pb, true):
		return
	var overlap: float
	if global_position.x < _opponent.global_position.x:
		overlap = my_pb.end.x - op_pb.position.x
	else:
		overlap = op_pb.end.x - my_pb.position.x
	if overlap > 0:
		var half := overlap / 2.0
		if global_position.x < _opponent.global_position.x:
			position.x -= half
			_opponent.position.x += half
		else:
			position.x += half
			_opponent.position.x -= half


func _update_state(move_dir: Vector2) -> void:
	if not is_on_floor():
		state = State.JUMP
	elif move_dir.x != 0:
		if _opponent:
			var to_opp := signf(_opponent.global_position.x - global_position.x)
			state = State.WALK_FORWARD if signf(move_dir.x) == to_opp else State.WALK_BACKWARD
		else:
			state = State.WALK_FORWARD
	else:
		state = State.IDLE


func apply_knockback(direction: float, damage: int) -> void:
	var multiplier := (damage / 50.0) * _knockback_mult
	_knockback_velocity = Vector2(direction * KNOCKBACK_SPEED * multiplier, -KNOCKBACK_SPEED * 0.5 * multiplier)
	_knockback_timer = KNOCKBACK_DURATION
	state = State.HITSTUN


func take_damage(amount: int) -> void:
	_game_manager.apply_damage(player_id, amount)


func is_facing_left() -> bool:
	return facing == Facing.LEFT


func get_pushbox() -> Rect2:
	var pos := global_position + _pushbox_offset
	return Rect2(pos.x - pushbox_extents.x, pos.y - pushbox_extents.y,
		pushbox_extents.x * 2, pushbox_extents.y * 2)
