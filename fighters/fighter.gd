@tool
extends Node2D

# ======================================================================
#  FIGHTER
#  Hitbox = body, always active, used for push-apart.
#  Hurtbox = punch zone, appears during ACTIVE.
#  Damage: attacker's hurtbox overlaps enemy's hitbox.
#  Debug drawing via _draw().
# ======================================================================

enum State { IDLE, STARTUP, ACTIVE, RECOVERY }

@export var max_health: int = 100
@export var damage: int = 10
@export var startup_time: float = 0.1
@export var active_time: float = 0.15
@export var recovery_time: float = 0.25
@export var show_debug_boxes: bool = true

# Hitbox (body) — sprite-local rect, always active
# Achilles default: (-100, -150, 200, 300)
# ErlangShen: (-500, -750, 1000, 1500)
@export var hitbox_local: Rect2 = Rect2(-100, -150, 200, 300)

# Hurtbox (punch) — sprite-local rect, active during ACTIVE
# Achilles default: (250, -750, 500, 500)
# ErlangShen: (-1000, -500, 250, 250)
@export var hurtbox_local: Rect2 = Rect2(250, -750, 500, 500)

var health: int
var state: int = State.IDLE
var state_timer: float = 0.0
var facing: int = 1
var hit_this_attack: bool = false
var dead: bool = false
var enemy: Node2D = null

@onready var sprite: Sprite2D = $Sprite2D
@onready var anim_player: AnimationPlayer = $AnimationPlayer


func _ready():
	if Engine.is_editor_hint():
		return
	health = max_health
	add_to_group("fighters")
	find_enemy()
	print(name, ": ready")


func find_enemy():
	for node in get_tree().get_nodes_in_group("fighters"):
		if node != self:
			enemy = node
			print(name, ": enemy = ", enemy.name)
			return


func set_facing(dir: int) -> void:
	facing = 1 if dir >= 0 else -1
	sprite.scale.x = abs(sprite.scale.x) * facing


# Convert sprite-local Rect2 → global coordinates
func _local_to_global_rect(local: Rect2) -> Rect2:
	if local == Rect2():
		return local
	var corners = [
		sprite.global_transform.xform(local.position),
		sprite.global_transform.xform(local.position + Vector2(local.size.x, 0)),
		sprite.global_transform.xform(local.position + Vector2(0, local.size.y)),
		sprite.global_transform.xform(local.position + local.size),
	]
	var min_x = corners[0].x; var max_x = corners[0].x
	var min_y = corners[0].y; var max_y = corners[0].y
	for c in corners:
		if c.x < min_x: min_x = c.x
		if c.x > max_x: max_x = c.x
		if c.y < min_y: min_y = c.y
		if c.y > max_y: max_y = c.y
	return Rect2(min_x, min_y, max_x - min_x, max_y - min_y)


func get_hitbox_global() -> Rect2:
	return _local_to_global_rect(hitbox_local)


func get_hurtbox_global() -> Rect2:
	var hb = hurtbox_local
	if facing < 0:
		# Mirror horizontally: flip x across origin
		hb = Rect2(-(hb.position.x + hb.size.x), hb.position.y, hb.size.x, hb.size.y)
	return _local_to_global_rect(hb)


func attack_light_punch():
	if state != State.IDLE or dead:
		return
	state = State.STARTUP
	state_timer = 0.0
	hit_this_attack = false
	if anim_player and anim_player.has_animation("rpunch"):
		anim_player.play("rpunch")
	print(name, ": attack")


func _process(delta):
	if Engine.is_editor_hint():
		return

	if state != State.IDLE:
		state_timer += delta
		if state == State.STARTUP and state_timer >= startup_time:
			state = State.ACTIVE
			state_timer = 0.0
			_check_hit()
		elif state == State.ACTIVE:
			if state_timer >= active_time:
				state = State.RECOVERY
				state_timer = 0.0
			_check_hit()
		elif state == State.RECOVERY and state_timer >= recovery_time:
			_go_idle()

	_push_apart()
	queue_redraw()


func _draw():
	if not show_debug_boxes:
		return

	# Hitbox — green, always
	draw_rect(hitbox_local, Color(0, 1, 0.2, 0.25), true)
	draw_rect(hitbox_local, Color(0.2, 1, 0.2, 0.9), false, 2.0)
	_draw_label(hitbox_local, "HITBOX", Color(0.2, 1, 0.2, 0.9))

	# Hurtbox — blue, only during ACTIVE
	if state == State.ACTIVE:
		var hb = hurtbox_local
		if facing < 0:
			hb = Rect2(-(hb.position.x + hb.size.x), hb.position.y, hb.size.x, hb.size.y)
		draw_rect(hb, Color(0, 0.4, 1, 0.25), true)
		draw_rect(hb, Color(0.2, 0.5, 1, 0.9), false, 2.0)
		_draw_label(hb, "HURTBOX", Color(0.2, 0.5, 1, 0.9))


func _draw_label(rect: Rect2, text: String, color: Color):
	var font = ThemeDB.fallback_font
	var font_size = ThemeDB.fallback_font_size - 2
	var text_size = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var bg = Rect2(rect.position.x, rect.position.y - text_size.y - 4, text_size.x + 8, text_size.y + 4)
	draw_rect(bg, Color(0, 0, 0, 0.7), true)
	draw_string(font, rect.position + Vector2(4, -4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _check_hit():
	if hit_this_attack or not is_instance_valid(enemy) or dead:
		return
	var my_hurt = get_hurtbox_global()
	var en_hit = enemy.get_hitbox_global()
	if my_hurt.intersects(en_hit, true):
		hit_this_attack = true
		enemy.take_damage(damage)
		print(name, ": HIT!")


func _push_apart():
	if not is_instance_valid(enemy) or dead or enemy.dead:
		return
	var m = get_hitbox_global()
	var e = enemy.get_hitbox_global()
	if not m.intersects(e, true):
		return
	var overlap: float
	if m.position.x < e.position.x:
		overlap = m.end.x - e.position.x
	else:
		overlap = e.end.x - m.position.x
	if overlap > 0:
		var half = overlap / 2.0
		if global_position.x < enemy.global_position.x:
			position.x -= half
			enemy.position.x += half
		else:
			position.x += half
			enemy.position.x -= half


func _go_idle():
	state = State.IDLE
	state_timer = 0.0
	if anim_player and anim_player.has_animation("idle"):
		anim_player.play("idle")
	print(name, ": idle")


func take_damage(amount: int):
	health = maxi(0, health - amount)
	print(name, ": -", amount, "HP  (", health, "/", max_health, ")")
	if health <= 0 and not dead:
		dead = true
		print(name, ": KO!")
