class_name MainMenu
extends Control


func _ready() -> void:
	# Load and display the cover image
	var cover := TextureRect.new()
	cover.name = "CoverImage"
	cover.texture = load("res://assets/sprites/CoverImage.png")
	cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cover)
	move_child(cover, 0)

	# Start button — centered, 75% larger, slim height
	var btn := Button.new()
	btn.name = "StartButton"
	btn.text = "START"
	# 200 → 350 (75% larger), 60 → 44 (slim, roughly 1/8 proportion of width)
	btn.custom_minimum_size = Vector2(700, 88)
	# Centered on screen, lowered toward bottom
	btn.anchor_left = 0.5
	btn.anchor_right = 0.5
	btn.anchor_top = 0.5
	btn.anchor_bottom = 0.5
	btn.offset_left = -350
	btn.offset_right = 350
	btn.offset_top = 120
	btn.offset_bottom = 208
	add_child(btn)

	# Normal style — dark amber/gold
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.6, 0.15, 0.02, 0.85)
	style.border_width_left = 3
	style.border_width_right = 3
	style.border_width_top = 3
	style.border_width_bottom = 3
	style.border_color = Color(0.95, 0.7, 0.15)
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	btn.add_theme_stylebox_override("normal", style)

	# Hover style — bright gold glow
	var hover_style := StyleBoxFlat.new()
	hover_style.bg_color = Color(0.85, 0.35, 0.05, 0.95)
	hover_style.border_width_left = 3
	hover_style.border_width_right = 3
	hover_style.border_width_top = 3
	hover_style.border_width_bottom = 3
	hover_style.border_color = Color(1.0, 0.85, 0.2)
	hover_style.corner_radius_top_left = 6
	hover_style.corner_radius_top_right = 6
	hover_style.corner_radius_bottom_left = 6
	hover_style.corner_radius_bottom_right = 6
	# Glow effect via shadow
	hover_style.shadow_size = 8
	hover_style.shadow_color = Color(1.0, 0.7, 0.1, 0.5)
	btn.add_theme_stylebox_override("hover", hover_style)

	# Pressed style
	var press_style := StyleBoxFlat.new()
	press_style.bg_color = Color(0.5, 0.1, 0.01, 0.95)
	press_style.border_width_left = 3
	press_style.border_width_right = 3
	press_style.border_width_top = 3
	press_style.border_width_bottom = 3
	press_style.border_color = Color(1.0, 0.6, 0.1)
	press_style.corner_radius_top_left = 6
	press_style.corner_radius_top_right = 6
	press_style.corner_radius_bottom_left = 6
	press_style.corner_radius_bottom_right = 6
	btn.add_theme_stylebox_override("pressed", press_style)

	# Font — 75% larger (28 → 49)
	var btn_font := SystemFont.new()
	btn_font.font_names = PackedStringArray(["Times New Roman"])
	btn_font.font_weight = 700
	btn.add_theme_font_override("font", btn_font)
	btn.add_theme_font_size_override("font_size", 98)
	btn.add_theme_color_override("font_color", Color(1.0, 0.9, 0.6))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.7))
	btn.add_theme_color_override("font_pressed_color", Color(0.8, 0.6, 0.3))

	btn.pressed.connect(_on_start_pressed)


func _on_start_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main/main.tscn")
