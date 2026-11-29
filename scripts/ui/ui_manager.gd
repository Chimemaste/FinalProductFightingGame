class_name UIManager
extends CanvasLayer

const RoundManager = preload("res://scripts/game/round_manager.gd")

@export var round_label: Label
@export var timer_label: Label
@export var round_manager: RoundManager

var game_manager: GameManager
var _p1_bar: HealthBar
var _p2_bar: HealthBar
var _ko_overlay: Control


func _ready() -> void:
	game_manager = GameManager

	# Manual resolution — @export NodePaths don't resolve on CanvasLayer in Godot 4.5
	if not round_manager:
		round_manager = get_node("../RoundManager") as RoundManager
	if not timer_label:
		timer_label = get_node("TimerLabel") as Label
	if not round_label:
		round_label = get_node("RoundLabel") as Label

	# Remove old text-based health label if it exists
	var old_label := get_node_or_null("HealthDebugLabel")
	if old_label:
		old_label.queue_free()

	# Create P1 health bar (top-left)
	_p1_bar = HealthBar.new()
	_p1_bar.player_id = 0
	_p1_bar.max_value = game_manager.max_health
	_p1_bar.position = Vector2(40, 32)
	add_child(_p1_bar)

	# Create P2 health bar (top-right)
	_p2_bar = HealthBar.new()
	_p2_bar.player_id = 1
	_p2_bar.max_value = game_manager.max_health
	_p2_bar.position = Vector2(3840 - 40 - 1200, 32)
	add_child(_p2_bar)

	game_manager.round_started.connect(_on_round_started)
	game_manager.round_ended.connect(_on_round_ended)
	if round_manager:
		round_manager.timer_tick.connect(_on_timer_tick)


func _on_timer_tick(second: int) -> void:
	if timer_label:
		timer_label.text = "%d" % second


func _on_round_started(round_num: int) -> void:
	if round_label:
		round_label.text = "ROUND %d" % round_num
	# Hide KO overlay if it was showing
	if _ko_overlay:
		_ko_overlay.queue_free()
		_ko_overlay = null


func _on_round_ended(result: GameManager.RoundResult) -> void:
	if not round_label:
		return
	match result:
		GameManager.RoundResult.P1_WIN:
			round_label.text = "P1 WINS"
		GameManager.RoundResult.P2_WIN:
			round_label.text = "P2 WINS"
		GameManager.RoundResult.ROUND_DRAW:
			round_label.text = "DRAW"

	# Show KO image overlay
	_show_ko_overlay()


func _show_ko_overlay() -> void:
	if _ko_overlay:
		return

	_ko_overlay = Control.new()
	_ko_overlay.name = "KOOverlay"
	_ko_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ko_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Darken background
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.6)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ko_overlay.add_child(bg)

	# KO image
	var ko_tex := load("res://assets/sprites/KOImage.png")
	if ko_tex:
		var img := TextureRect.new()
		img.texture = ko_tex
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		img.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_ko_overlay.add_child(img)

	add_child(_ko_overlay)


func _return_to_menu() -> void:
	get_tree().change_scene_to_file("res://scenes/main/main_menu.tscn")
