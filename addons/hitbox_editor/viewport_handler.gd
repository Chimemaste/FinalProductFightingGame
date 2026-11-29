@tool
extends RefCounted

# Handles viewport overlay drawing and mouse input for hitbox editing.

var plugin_ref: EditorPlugin

var current_draw_type: String = "hitboxes"
var sel_type: String = ""
var sel_index: int = -1

enum DragMode { NONE, CREATING, MOVING, RESIZE_TL, RESIZE_TR, RESIZE_BL, RESIZE_BR }
var _drag_mode: int = DragMode.NONE
var _drag_start_local: Vector2 = Vector2.ZERO
var _drag_orig_box: Dictionary = {}
var _drag_preview: Dictionary = {}

const HANDLE_SIZE: float = 8.0
const MIN_BOX_SIZE: float = 2.0


func clear_selection() -> void:
    sel_type = ""
    sel_index = -1
    _drag_mode = DragMode.NONE


func select_box(btype: String, index: int) -> void:
    sel_type = btype
    sel_index = index


# ======================================================================
#  Drawing
# ======================================================================

func draw(vp_control: Control, sprite: Node2D, boxes: Dictionary, visibility: Dictionary) -> void:
    if not is_instance_valid(vp_control):
        return

    var canvas_xform = vp_control.get_canvas_transform()
    var sprite_xform = sprite.global_transform

    _draw_sprite_bounds(vp_control, sprite, canvas_xform, sprite_xform)

    var draw_order := [
        ["hitboxes", visibility.get("hit", true)],
        ["hurtboxes", visibility.get("hurt", true)],
        ["pushboxes", visibility.get("push", true)]
    ]

    for entry in draw_order:
        var btype = entry[0]
        var visible = entry[1]
        if not visible:
            continue
        if btype not in boxes:
            continue
        var arr = boxes[btype]
        for i in arr.size():
            var box = arr[i]
            var is_selected = (btype == sel_type and i == sel_index)
            _draw_one_box(vp_control, canvas_xform, sprite_xform, box, btype, is_selected)

    # Creation preview
    if _drag_mode == DragMode.CREATING and _drag_preview:
        _draw_one_box(vp_control, canvas_xform, sprite_xform, _drag_preview, current_draw_type, false, true)

    # Selection handles
    if sel_index >= 0 and not sel_type.is_empty():
        var arr = boxes.get(sel_type, [])
        if sel_index < arr.size():
            _draw_handles(vp_control, canvas_xform, sprite_xform, arr[sel_index])


func _draw_one_box(vp_control: Control, canvas_xform: Transform2D, \
                    sprite_xform: Transform2D, box: Dictionary, \
                    btype: String, selected: bool, preview: bool = false) -> void:

    var fill_color: Color
    var border_color: Color
    var label: String

    match btype:
        "hitboxes":
            fill_color = Color(0.8, 0.15, 0.15, 0.25)
            border_color = Color(1.0, 0.25, 0.25, 0.85)
            label = "HIT"
        "hurtboxes":
            fill_color = Color(0.15, 0.35, 0.85, 0.25)
            border_color = Color(0.25, 0.5, 1.0, 0.85)
            label = "HURT"
        "pushboxes":
            fill_color = Color(0.15, 0.85, 0.15, 0.25)
            border_color = Color(0.25, 1.0, 0.25, 0.85)
            label = "PUSH"

    if preview:
        fill_color.a = 0.15
        border_color.a = 0.5

    var local_pos = Vector2(box.x, box.y)
    var local_size = Vector2(box.w, box.h)
    var global_pos = sprite_xform * local_pos
    var global_size = local_size * sprite_xform.get_scale()
    var screen_pos = canvas_xform * global_pos
    var screen_scale = canvas_xform.get_scale()
    var screen_size = global_size * screen_scale
    var rect = Rect2(screen_pos, screen_size)

    # Fill
    vp_control.draw_rect(rect, fill_color, true)

    # Border
    var border_w := 2.0 if not selected else 3.0
    if selected:
        border_color = Color(1.0, 1.0, 0.2, 1.0)
    vp_control.draw_rect(rect, border_color, false, border_w)

    # Label
    var font = ThemeDB.fallback_font
    var font_size = ThemeDB.fallback_font_size - 1
    var text_size = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
    var label_pos = screen_pos + Vector2(2, text_size.y + 2)
    var label_bg := Rect2(label_pos - Vector2(1, 0), text_size + Vector2(4, 2))
    vp_control.draw_rect(label_bg, Color(0, 0, 0, 0.6), true)
    vp_control.draw_string(font, label_pos + Vector2(1, 0), label, \
        HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, border_color)


func _draw_handles(vp_control: Control, canvas_xform: Transform2D, \
                    sprite_xform: Transform2D, box: Dictionary) -> void:

    var corners := [
        Vector2(box.x, box.y),
        Vector2(box.x + box.w, box.y),
        Vector2(box.x, box.y + box.h),
        Vector2(box.x + box.w, box.y + box.h)
    ]

    var half := HANDLE_SIZE * 0.5

    for c in corners:
        var global_pos = sprite_xform * c
        var screen_pos = canvas_xform * global_pos
        var handle_rect := Rect2(screen_pos - Vector2(half, half), Vector2(HANDLE_SIZE, HANDLE_SIZE))
        vp_control.draw_rect(handle_rect, Color.WHITE, true)
        vp_control.draw_rect(handle_rect, Color.BLACK, false, 1.0)


func _draw_sprite_bounds(vp_control: Control, sprite: Node2D, \
                          canvas_xform: Transform2D, sprite_xform: Transform2D) -> void:

    # Origin crosshair
    var origin_global = sprite_xform * Vector2.ZERO
    var origin_screen = canvas_xform * origin_global
    var cross := 6.0
    vp_control.draw_line(origin_screen + Vector2(-cross, 0), origin_screen + Vector2(cross, 0), \
        Color(1, 1, 1, 0.3), 1.0)
    vp_control.draw_line(origin_screen + Vector2(0, -cross), origin_screen + Vector2(0, cross), \
        Color(1, 1, 1, 0.3), 1.0)

    # Sprite texture bounds
    var texture: Texture2D = null
    var tex_offset := Vector2.ZERO

    var s2d := sprite as Sprite2D
    if s2d:
        texture = s2d.texture
        tex_offset = s2d.offset

    if texture == null:
        var a2d := sprite as AnimatedSprite2D
        if a2d:
            var sf = a2d.sprite_frames
            if sf and a2d.animation in sf.get_animation_names():
                texture = sf.get_frame_texture(a2d.animation, a2d.frame)

    if texture:
        var tex_size = texture.get_size() * sprite_xform.get_scale() * canvas_xform.get_scale()
        var origin = canvas_xform * (sprite_xform * (-tex_offset))
        var bound_rect := Rect2(origin, tex_size)
        vp_control.draw_rect(bound_rect, Color(1, 1, 1, 0.08), true)
        vp_control.draw_rect(bound_rect, Color(1, 1, 1, 0.15), false, 1.0)


# ======================================================================
#  Input handling
# ======================================================================

func handle_input(event: InputEvent, vp_control: Control, sprite: Node2D, \
                   anim: String, frame: int, data_mgr) -> bool:

    if event is InputEventMouseButton:
        return _handle_mouse_button(event, vp_control, sprite, anim, frame, data_mgr)
    if event is InputEventMouseMotion:
        return _handle_mouse_motion(event, vp_control, sprite, anim, frame, data_mgr)
    return false


func _handle_mouse_button(event: InputEventMouseButton, vp_control: Control, \
                            sprite: Node2D, anim: String, frame: int, data_mgr) -> bool:

    if event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed:
            return _on_left_press(event, vp_control, sprite, anim, frame, data_mgr)
        else:
            return _on_left_release(event, vp_control, sprite, anim, frame, data_mgr)
    return false


func _on_left_press(event: InputEventMouseButton, vp_control: Control, \
                     sprite: Node2D, anim: String, frame: int, data_mgr) -> bool:

    var local_mouse = _screen_to_local(event.position, vp_control, sprite)

    # Check resize handles of selected box
    if sel_index >= 0 and not sel_type.is_empty():
        var boxes = data_mgr.get_boxes(anim, frame)
        var arr = boxes.get(sel_type, [])
        if sel_index < arr.size():
            var handle = _hit_test_handle(local_mouse, vp_control, sprite, arr[sel_index])
            if handle != -1:
                _drag_mode = handle
                _drag_start_local = local_mouse
                _drag_orig_box = arr[sel_index].duplicate()
                return true

    # Check if clicking a box → select + prepare move
    var hit = _hit_test_box(local_mouse, sprite, data_mgr, anim, frame)
    if hit[0] != -1:
        sel_type = hit[1]
        sel_index = hit[0]
        _drag_mode = DragMode.MOVING
        _drag_start_local = local_mouse
        _drag_orig_box = data_mgr.get_boxes(anim, frame).get(sel_type, [])[sel_index].duplicate()

        if is_instance_valid(plugin_ref) and is_instance_valid(plugin_ref.dock):
            plugin_ref.dock.select_box_in_list(sel_type, sel_index)
        return true

    # Click empty space → deselect + start creation
    sel_type = ""
    sel_index = -1
    if is_instance_valid(plugin_ref) and is_instance_valid(plugin_ref.dock):
        plugin_ref.dock.clear_box_selection()

    _drag_mode = DragMode.CREATING
    _drag_start_local = local_mouse
    _drag_preview = {"x": local_mouse.x, "y": local_mouse.y, "w": 0, "h": 0}
    return true


func _on_left_release(event: InputEventMouseButton, vp_control: Control, \
                       sprite: Node2D, anim: String, frame: int, data_mgr) -> bool:

    var handled := false
    if _drag_mode == DragMode.CREATING:
        handled = _finalize_creation(data_mgr, anim, frame)
    elif _drag_mode == DragMode.MOVING:
        handled = true
    elif _drag_mode >= DragMode.RESIZE_TL and _drag_mode <= DragMode.RESIZE_BR:
        handled = true

    _drag_mode = DragMode.NONE
    _drag_preview = {}
    return handled


func _finalize_creation(data_mgr, anim: String, frame: int) -> bool:
    var box = _drag_preview.duplicate()
    if abs(box.w) < MIN_BOX_SIZE and abs(box.h) < MIN_BOX_SIZE:
        return false

    if box.w < 0:
        box.x += box.w
        box.w = abs(box.w)
    if box.h < 0:
        box.y += box.h
        box.h = abs(box.h)

    box.w = max(box.w, MIN_BOX_SIZE)
    box.h = max(box.h, MIN_BOX_SIZE)
    box.x = round(box.x)
    box.y = round(box.y)
    box.w = round(box.w)
    box.h = round(box.h)

    data_mgr.add_box(anim, frame, current_draw_type, box)

    var boxes_dict = data_mgr.get_boxes(anim, frame)
    var arr = boxes_dict.get(current_draw_type, [])
    sel_type = current_draw_type
    sel_index = arr.size() - 1
    _drag_preview = {}
    return true


func _handle_mouse_motion(event: InputEventMouseMotion, vp_control: Control, \
                           sprite: Node2D, anim: String, frame: int, data_mgr) -> bool:

    var local_mouse = _screen_to_local(event.position, vp_control, sprite)

    if _drag_mode == DragMode.NONE:
        return false

    if _drag_mode == DragMode.CREATING:
        var delta = local_mouse - _drag_start_local
        _drag_preview = {"x": _drag_start_local.x, "y": _drag_start_local.y, "w": delta.x, "h": delta.y}
        return true

    if _drag_mode == DragMode.MOVING:
        var delta = local_mouse - _drag_start_local
        var orig = _drag_orig_box
        data_mgr.update_box(anim, frame, sel_type, sel_index, {
            "x": round(orig.x + delta.x),
            "y": round(orig.y + delta.y),
            "w": orig.w,
            "h": orig.h
        })
        return true

    if _drag_mode >= DragMode.RESIZE_TL and _drag_mode <= DragMode.RESIZE_BR:
        _apply_resize(local_mouse, data_mgr, anim, frame)
        return true

    return false


# ======================================================================
#  Hit testing
# ======================================================================

func _hit_test_box(local_pos: Vector2, sprite: Node2D, data_mgr, \
                    anim: String, frame: int) -> Array:

    var order = ["pushboxes", "hurtboxes", "hitboxes"]
    var boxes = data_mgr.get_boxes(anim, frame)

    for btype in order:
        if btype not in boxes:
            continue
        var arr = boxes[btype]
        for i in range(arr.size() - 1, -1, -1):
            var b = arr[i]
            if Rect2(b.x, b.y, b.w, b.h).has_point(local_pos):
                return [i, btype]

    return [-1, ""]


func _hit_test_handle(local_mouse: Vector2, vp_control: Control, \
                       sprite: Node2D, box: Dictionary) -> int:

    var screen_scale = vp_control.get_canvas_transform().get_scale()
    var global_scale = sprite.global_transform.get_scale()
    var threshold = (HANDLE_SIZE + 4.0) / (screen_scale * global_scale).length() * 0.5

    var corners = {
        DragMode.RESIZE_TL: Vector2(box.x, box.y),
        DragMode.RESIZE_TR: Vector2(box.x + box.w, box.y),
        DragMode.RESIZE_BL: Vector2(box.x, box.y + box.h),
        DragMode.RESIZE_BR: Vector2(box.x + box.w, box.y + box.h)
    }

    for handle in corners:
        if local_mouse.distance_to(corners[handle]) < threshold:
            return handle

    return -1


# ======================================================================
#  Resize
# ======================================================================

func _apply_resize(local_mouse: Vector2, data_mgr, anim: String, frame: int) -> void:
    var orig = _drag_orig_box
    var new_x = orig.x
    var new_y = orig.y
    var new_w = orig.w
    var new_h = orig.h

    match _drag_mode:
        DragMode.RESIZE_BR:
            new_w = max(MIN_BOX_SIZE, local_mouse.x - orig.x)
            new_h = max(MIN_BOX_SIZE, local_mouse.y - orig.y)
        DragMode.RESIZE_BL:
            new_x = local_mouse.x
            new_w = max(MIN_BOX_SIZE, (orig.x + orig.w) - local_mouse.x)
            new_h = max(MIN_BOX_SIZE, local_mouse.y - orig.y)
        DragMode.RESIZE_TR:
            new_y = local_mouse.y
            new_w = max(MIN_BOX_SIZE, local_mouse.x - orig.x)
            new_h = max(MIN_BOX_SIZE, (orig.y + orig.h) - local_mouse.y)
        DragMode.RESIZE_TL:
            new_x = local_mouse.x
            new_y = local_mouse.y
            new_w = max(MIN_BOX_SIZE, (orig.x + orig.w) - local_mouse.x)
            new_h = max(MIN_BOX_SIZE, (orig.y + orig.h) - local_mouse.y)

    new_x = round(new_x)
    new_y = round(new_y)
    new_w = round(new_w)
    new_h = round(new_h)

    data_mgr.update_box(anim, frame, sel_type, sel_index, {
        "x": new_x, "y": new_y, "w": new_w, "h": new_h
    })


# ======================================================================
#  Coordinate conversion
# ======================================================================

func _screen_to_local(screen_pos: Vector2, vp_control: Control, sprite: Node2D) -> Vector2:
    var canvas_xform = vp_control.get_canvas_transform()
    var scene_pos = canvas_xform.affine_inverse() * screen_pos
    var local_pos = sprite.global_transform.affine_inverse() * scene_pos
    return local_pos
