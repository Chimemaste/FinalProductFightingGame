extends Node2D
## Draws hitbox/hurtbox/pushbox overlays on top of the fighter sprite
## for debugging purposes.

# Cached reference set by Fighter during _ready()
var fighter: Node2D = null

# Line width for box outlines
const LINE_WIDTH := 2.0
# Alpha for fill
const FILL_ALPHA := 0.15
# Alpha for border
const BORDER_ALPHA := 0.7


func _draw() -> void:
	if not fighter:
		return

	var f := fighter
	if not f.has_method("get_pushbox"):
		return

	# Only draw when debug boxes are explicitly enabled
	if not f.show_debug_boxes:
		return

	var font := ThemeDB.fallback_font
	var font_size := ThemeDB.fallback_font_size - 2
	var label_color := Color(1.0, 1.0, 1.0, 0.8)
	var label_row := 1

	# --- Pushbox (green) ---
	# Read actual position from the CollisionShape2D node
	var pb_local := Rect2(-f.pushbox_extents, f.pushbox_extents * 2)
	if f.get_child_count() > 0:
		for i in f.get_child_count():
			var c := f.get_child(i)
			if c is CollisionShape2D and c.name == "CollisionShape2D":
				pb_local.position = c.position - f.pushbox_extents
				break
	draw_rect(pb_local, Color(0.0, 1.0, 0.0, FILL_ALPHA), true)
	draw_rect(pb_local, Color(0.0, 1.0, 0.0, BORDER_ALPHA), false, LINE_WIDTH)
	draw_string(font, pb_local.position + Vector2(2, font_size * label_row + 2),
		"PUSH", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, label_color)
	label_row += 1

	# --- Hurtbox (red) ---
	var hurt_local := Rect2(-f.pushbox_extents, f.pushbox_extents * 2)
	if f.get("_hurtbox_area"):
		var hb_area: Area2D = f._hurtbox_area
		hurt_local.position = hb_area.position
		if hb_area.get_child_count() > 0 and hb_area.get_child(0) is CollisionShape2D:
			var cs: CollisionShape2D = hb_area.get_child(0) as CollisionShape2D
			if cs.shape is RectangleShape2D:
				hurt_local.size = (cs.shape as RectangleShape2D).size
				hurt_local.position -= hurt_local.size / 2.0
	draw_rect(hurt_local, Color(1.0, 0.0, 0.0, FILL_ALPHA), true)
	draw_rect(hurt_local, Color(1.0, 0.0, 0.0, BORDER_ALPHA), false, LINE_WIDTH)
	draw_string(font, hurt_local.position + Vector2(2, font_size * label_row + 2),
		"HURT", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, label_color)
	label_row += 1

	# --- Kick Hurtbox (orange, P2 only) ---
	if f.get("_hurtbox_kick_area"):
		var kick_hurt := Rect2()
		var khb_area: Area2D = f._hurtbox_kick_area
		kick_hurt.position = khb_area.position
		if khb_area.get_child_count() > 0 and khb_area.get_child(0) is CollisionShape2D:
			var cs_k: CollisionShape2D = khb_area.get_child(0) as CollisionShape2D
			if cs_k.shape is RectangleShape2D:
				kick_hurt.size = (cs_k.shape as RectangleShape2D).size
				kick_hurt.position -= kick_hurt.size / 2.0
		draw_rect(kick_hurt, Color(1.0, 0.5, 0.0, FILL_ALPHA), true)
		draw_rect(kick_hurt, Color(1.0, 0.5, 0.0, BORDER_ALPHA), false, LINE_WIDTH)
		draw_string(font, kick_hurt.position + Vector2(2, font_size * label_row + 2),
			"KICK", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1.0, 0.5, 0.0, 0.8))
		label_row += 1

	# --- Hitbox (blue) ---
	var hitbox_pos: Vector2 = Vector2.ZERO
	var hitbox_size := Vector2(f.HITBOX_WIDTH, f.HITBOX_HEIGHT)

	if f.get("_attack_pivot") and f.get("_hitbox_area"):
		var pivot: Node2D = f._attack_pivot
		var hb_area: Area2D = f._hitbox_area
		var pivot_pos := pivot.position
		var area_pos := hb_area.position * pivot.scale
		hitbox_pos = pivot_pos + area_pos
	else:
		var facing_sign: float = 1.0
		if f.get("facing") != null:
			facing_sign = f.facing
		hitbox_pos = Vector2(f.HITBOX_OFFSET * facing_sign, 0)

	var hitbox_local := Rect2(
		hitbox_pos.x - hitbox_size.x / 2.0,
		hitbox_pos.y - hitbox_size.y / 2.0,
		hitbox_size.x,
		hitbox_size.y
	)
	draw_rect(hitbox_local, Color(0.0, 0.0, 1.0, FILL_ALPHA), true)
	draw_rect(hitbox_local, Color(0.0, 0.0, 1.0, BORDER_ALPHA), false, LINE_WIDTH)
	draw_string(font, hitbox_local.position + Vector2(2, font_size * label_row + 2),
		"HIT", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, label_color)
