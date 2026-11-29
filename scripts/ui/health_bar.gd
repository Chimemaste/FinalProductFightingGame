class_name HealthBar
extends Control

## A simple health bar that renders via _draw().
## Set player_id to 0 (P1) or 1 (P2); bar fills toward center.
## No text — just the colored bar.

@export var player_id: int = 0
@export var max_value: int = 1000

var _current: int = 1000

const BAR_WIDTH := 1200.0
const BAR_HEIGHT := 96.0
const BG_COLOR := Color(0.1, 0.1, 0.1, 0.85)
const BORDER_COLOR := Color(0.6, 0.6, 0.6, 0.9)

# Per-player fill colors
const P1_COLOR := Color(0.25, 0.55, 1.0, 0.9)
const P2_COLOR := Color(1.0, 0.25, 0.25, 0.9)
const LOW_COLOR := Color(1.0, 0.15, 0.15, 0.95)
const LOW_THRESHOLD := 0.3


func _ready() -> void:
	custom_minimum_size = Vector2(BAR_WIDTH, BAR_HEIGHT + 20)
	size = custom_minimum_size
	GameManager.health_updated.connect(_on_health_updated)
	_on_health_updated(GameManager.p1_health, GameManager.p2_health)


func _on_health_updated(p1: int, p2: int) -> void:
	_current = p1 if player_id == 0 else p2
	queue_redraw()


func _draw() -> void:
	var ratio := clampf(float(_current) / float(max_value), 0.0, 1.0)
	var fill_color := P1_COLOR if player_id == 0 else P2_COLOR
	if ratio < LOW_THRESHOLD:
		fill_color = LOW_COLOR

	# Bar rect — full width, no text offset needed
	var bar_rect := Rect2(Vector2.ZERO, Vector2(BAR_WIDTH, BAR_HEIGHT))

	# Background
	draw_rect(bar_rect, BG_COLOR, true)
	draw_rect(bar_rect, BORDER_COLOR, false, 4.0)

	# Fill
	var fill_w := bar_rect.size.x * ratio
	if player_id == 1:
		# P2 fills from right to left
		var fill_rect := Rect2(
			bar_rect.position.x + bar_rect.size.x - fill_w,
			bar_rect.position.y,
			fill_w,
			bar_rect.size.y
		)
		draw_rect(fill_rect, fill_color, true)
	else:
		# P1 fills from left to right
		var fill_rect := Rect2(bar_rect.position, Vector2(fill_w, bar_rect.size.y))
		draw_rect(fill_rect, fill_color, true)
