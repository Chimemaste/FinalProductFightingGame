@tool
extends EditorPlugin

# Hitbox Editor Plugin - v2 (Robust rewrite)

var dock: Control
var data_mgr
var vp_handler

# Fighter state
var fighter_root: Node2D = null
var sprite: Node2D = null
var anim_player: AnimationPlayer = null
var current_animation: String = ""
var current_frame: int = 0
var max_frames: int = 1
var _vp_control: Control = null

const _Dock = preload("dock.gd")
const _DataManager = preload("data_manager.gd")
const _ViewportHandler = preload("viewport_handler.gd")


func _enter_tree():
    print("=== HitboxEditor: _enter_tree() ===")
    data_mgr = _DataManager.new()
    vp_handler = _ViewportHandler.new()
    vp_handler.plugin_ref = self
    dock = _Dock.new()
    dock.plugin_ref = self
    dock.custom_minimum_size = Vector2(260, 300)
    add_control_to_dock(DOCK_SLOT_RIGHT_UL, dock)
    print("=== HitboxEditor: Dock added ===")
    EditorInterface.get_selection().selection_changed.connect(_on_selection_changed)
    var tree := get_tree()
    if tree:
        tree.node_removed.connect(_on_node_removed)


func _exit_tree():
    print("=== HitboxEditor: _exit_tree() ===")
    if data_mgr:
        data_mgr.save()
    if EditorInterface.get_selection() \
            and EditorInterface.get_selection().selection_changed.is_connected(_on_selection_changed):
        EditorInterface.get_selection().selection_changed.disconnect(_on_selection_changed)
    var tree := get_tree()
    if tree and tree.node_removed.is_connected(_on_node_removed):
        tree.node_removed.disconnect(_on_node_removed)
    if is_instance_valid(dock):
        remove_control_from_docks(dock)
        dock.queue_free()


# ======================================================================
#  Scene detection
# ======================================================================

func _on_selection_changed():
    var sel = EditorInterface.get_selection().get_selected_nodes()
    if sel.is_empty():
        _clear_fighter()
        return
    _scan_fighter(sel[0])


func _on_node_removed(node: Node):
    if node == fighter_root or node == sprite or node == anim_player:
        _clear_fighter()


func _scan_fighter(node: Node) -> void:
    print("=== HitboxEditor: _scan_fighter('", node.name, "') ===")
    _clear_fighter()

    if not (node is Node2D):
        print("HitboxEditor: selected node is not Node2D")
        return
    fighter_root = node as Node2D

    # Find sprite
    for child in _all_children(node):
        if child is Sprite2D or child is AnimatedSprite2D:
            sprite = child
            break
    if sprite == null and (node is Sprite2D or node is AnimatedSprite2D):
        sprite = node

    # Find AnimationPlayer
    for child in _all_children(node):
        if child is AnimationPlayer:
            anim_player = child
            break
    if anim_player == null and node is AnimationPlayer:
        anim_player = node

    if sprite == null:
        print("HitboxEditor: no Sprite2D/AnimatedSprite2D found")
        _clear_fighter()
        return
    if anim_player == null:
        print("HitboxEditor: no AnimationPlayer found")
        _clear_fighter()
        return

    print("HitboxEditor: found sprite=", sprite.name, " anim_player=", anim_player.name)

    # Get animation list
    var anims = anim_player.get_animation_list()
    print("HitboxEditor: animation list: ", anims)

    if not is_instance_valid(dock):
        return

    dock.set_fighter_name(fighter_root.name)
    dock.set_animation_list(PackedStringArray(anims))

    # Determine the current animation
    current_animation = anim_player.current_animation
    if current_animation.is_empty() and not anims.is_empty():
        current_animation = anims[0]

    print("HitboxEditor: using anim='", current_animation, "'")

    # Load existing hitbox data
    data_mgr.load_for_scene(fighter_root)

    # Apply sprite setup FROM the animation's first keyframe
    _apply_anim_setup(current_animation)

    # Count frames
    _count_frames(current_animation)
    print("HitboxEditor: max_frames=", max_frames)

    # Set initial sprite frame
    current_frame = 0
    if is_instance_valid(sprite) and "frame" in sprite:
        sprite.set("frame", 0)

    # Update UI
    dock.set_enabled(true)
    dock.update_animation_display(current_animation)
    dock.update_frame_display(current_frame, max_frames)
    dock.update_box_list(data_mgr.get_boxes(current_animation, current_frame))

    print("=== HitboxEditor: READY '", fighter_root.name, "' anim='", current_animation, "' frame=", current_frame, "/", max_frames, " ===")
    update_overlays()


func _clear_fighter() -> void:
    fighter_root = null
    sprite = null
    anim_player = null
    current_animation = ""
    current_frame = 0
    max_frames = 1
    if is_instance_valid(dock):
        dock.set_enabled(false)
        dock.set_fighter_name("")
        dock.update_frame_display(0, 1)
    if vp_handler:
        vp_handler.clear_selection()
    update_overlays()


static func _all_children(node: Node) -> Array:
    var out: Array = []
    var stack: Array = [node]
    while not stack.is_empty():
        var n = stack.pop_back() as Node
        out.append(n)
        for c in n.get_children():
            stack.append(c)
    return out


# ======================================================================
#  Animation data reading (READ ONLY - never writes to AnimationPlayer)
# ======================================================================

# Read texture/hframes/vframes from animation track 0 and apply to sprite
func _apply_anim_setup(anim_name: String) -> void:
    if anim_name.is_empty() or not is_instance_valid(sprite):
        print("HitboxEditor: _apply_anim_setup skipped (empty anim or no sprite)")
        return
    if not is_instance_valid(anim_player) or not anim_player.has_animation(anim_name):
        print("HitboxEditor: _apply_anim_setup skipped (no anim '", anim_name, "')")
        return
    var anim = anim_player.get_animation(anim_name)
    if anim == null:
        return

    print("HitboxEditor: _apply_anim_setup for '", anim_name, "' (", anim.get_track_count(), " tracks)")

    for i in anim.get_track_count():
        if anim.get_track_key_count(i) == 0:
            continue
        var ps = str(anim.track_get_path(i))
        var val = anim.track_get_key_value(i, 0)
        var tname = ps

        if ps.ends_with(":texture") and val is Texture2D:
            sprite.set("texture", val)
            print("  - set texture")
        elif ps.ends_with(":hframes"):
            sprite.set("hframes", int(val))
            print("  - set hframes=", int(val))
        elif ps.ends_with(":vframes"):
            sprite.set("vframes", int(val))
            print("  - set vframes=", int(val))


# Count total frames for an animation
func _count_frames(anim_name: String) -> int:
    max_frames = 1

    if anim_name.is_empty() or not is_instance_valid(anim_player):
        return max_frames

    if not anim_player.has_animation(anim_name):
        print("HitboxEditor: animation '", anim_name, "' not found")
        return max_frames

    var anim = anim_player.get_animation(anim_name)
    if anim == null:
        return max_frames

    # Strategy 1: Read :frame track key values
    for i in anim.get_track_count():
        var ps = str(anim.track_get_path(i))
        if not ps.ends_with(":frame"):
            continue
        var kc = anim.get_track_key_count(i)
        print("HitboxEditor: '", anim_name, "' track '", ps, "' ", kc, " keyframes")

        if kc == 0:
            continue

        # Find the highest frame value
        var highest = -1
        for j in kc:
            var raw_val = anim.track_get_key_value(i, j)
            var v = int(raw_val)
            print("  frame key j=", j, " raw=", raw_val, " as_int=", v)
            if v > highest:
                highest = v

        if highest >= 0:
            max_frames = highest + 1
            print("HitboxEditor: '", anim_name, "' max_frames=", max_frames, " (highest key=", highest, ")")
            return max_frames

    # Strategy 2: Use hframes * vframes from animation tracks
    var hf = -1
    var vf = -1
    for i in anim.get_track_count():
        var ps = str(anim.track_get_path(i))
        if ps.ends_with(":hframes") and anim.get_track_key_count(i) > 0:
            hf = int(anim.track_get_key_value(i, 0))
        elif ps.ends_with(":vframes") and anim.get_track_key_count(i) > 0:
            vf = int(anim.track_get_key_value(i, 0))
    if hf > 0 and vf > 0:
        max_frames = hf * vf
        print("HitboxEditor: '", anim_name, "' spritesheet ", hf, "x", vf, " = ", max_frames)
        return max_frames

    # Strategy 3: Current sprite hframes/vframes
    if is_instance_valid(sprite) and sprite is Sprite2D:
        var s2d = sprite as Sprite2D
        if s2d.hframes > 0 and s2d.vframes > 0:
            max_frames = s2d.hframes * s2d.vframes
            print("HitboxEditor: '", anim_name, "' current sprite ", s2d.hframes, "x", s2d.vframes, " = ", max_frames)
            return max_frames

    print("HitboxEditor: '", anim_name, "' fallback max_frames=1")
    return max_frames


# ======================================================================
#  Animation switching & frame scrubbing
#  RULE: Never call anim_player methods that modify state (seek, play,
#  set current_animation). AnimationPlayer in editor mode will fight
#  our frame values. Only read from animations, write to sprite directly.
# ======================================================================

func set_animation(anim_name: String) -> void:
    if anim_name == current_animation or anim_name.is_empty():
        print("HitboxEditor: set_animation skipped (same='", anim_name, "')")
        return
    print("HitboxEditor: set_animation('", anim_name, "') ===")

    current_animation = anim_name
    current_frame = 0

    # Apply sprite setup
    _apply_anim_setup(anim_name)

    # Count frames
    _count_frames(anim_name)

    # Set frame
    if is_instance_valid(sprite) and "frame" in sprite:
        sprite.set("frame", 0)

    # Update UI
    if is_instance_valid(dock):
        dock.update_animation_display(current_animation)
        dock.update_frame_display(current_frame, max_frames)
    if vp_handler:
        vp_handler.clear_selection()

    print("HitboxEditor: set_animation done '", anim_name, "' max_frames=", max_frames)
    update_overlays()


func set_frame(frame: int) -> void:
    if max_frames <= 0:
        max_frames = 1
    frame = clampi(frame, 0, maxi(0, max_frames - 1))
    if frame == current_frame:
        return

    # IMPORTANT: Only modify sprite.frame directly. Never touch the
    # AnimationPlayer's seek/play/current_animation in frame code.
    if is_instance_valid(sprite) and "frame" in sprite:
        sprite.set("frame", frame)

    current_frame = frame

    if is_instance_valid(dock):
        dock.update_frame_display(current_frame, max_frames)
    if vp_handler:
        vp_handler.clear_selection()

    update_overlays()


func go_to_next_frame() -> void:
    set_frame(current_frame + 1)


func go_to_prev_frame() -> void:
    set_frame(current_frame - 1)


# _process: detect external changes to animation or frame
func _process(_delta: float) -> void:
    if not is_instance_valid(anim_player) or not is_instance_valid(sprite):
        return
    if not is_instance_valid(dock):
        return

    var new_anim = anim_player.current_animation
    if new_anim.is_empty():
        new_anim = dock.get_selected_animation()

    # Detect animation change
    if new_anim != current_animation:
        print("HitboxEditor: _process detected anim change TO '", new_anim, "'")
        current_animation = new_anim
        _apply_anim_setup(current_animation)
        _count_frames(current_animation)

        current_frame = 0
        if "frame" in sprite:
            sprite.set("frame", 0)

        dock.update_animation_display(current_animation)
        dock.update_frame_display(current_frame, max_frames)
        if vp_handler:
            vp_handler.clear_selection()
        dock.update_box_list(data_mgr.get_boxes(current_animation, current_frame))
        update_overlays()
        return

    # Detect external frame change (Godot timeline scrub)
    if "frame" in sprite:
        var sf = sprite.get("frame")
        if sf != current_frame:
            current_frame = sf
            dock.update_frame_display(current_frame, max_frames)
            dock.update_box_list(data_mgr.get_boxes(current_animation, current_frame))
            update_overlays()


# ======================================================================
#  Viewport overlay
# ======================================================================

func _forward_canvas_draw_over_viewport(viewport_control: Control) -> void:
    _vp_control = viewport_control
    if not is_instance_valid(sprite) or not is_instance_valid(fighter_root):
        return
    var boxes = data_mgr.get_boxes(current_animation, current_frame)
    var vis = dock.get_visibility() if is_instance_valid(dock) else {"hit": true, "hurt": true, "push": true}
    if vp_handler:
        vp_handler.draw(viewport_control, sprite, boxes, vis)


func _forward_canvas_gui_input(event: InputEvent) -> bool:
    if not is_instance_valid(sprite) or not is_instance_valid(fighter_root):
        return false
    if not is_instance_valid(_vp_control) or not vp_handler:
        return false

    var handled = vp_handler.handle_input(event, _vp_control, sprite, \
        current_animation, current_frame, data_mgr)

    if handled:
        if data_mgr:
            data_mgr.save()
        if is_instance_valid(dock):
            dock.update_box_list(data_mgr.get_boxes(current_animation, current_frame))
        update_overlays()

    return handled


# ======================================================================
#  Dock callbacks
# ======================================================================

func delete_selected_box() -> void:
    if not vp_handler:
        return
    var st = vp_handler.sel_type
    var si = vp_handler.sel_index
    if st.is_empty() or si < 0:
        return
    data_mgr.remove_box(current_animation, current_frame, st, si)
    vp_handler.clear_selection()
    data_mgr.save()
    if is_instance_valid(dock):
        dock.update_box_list(data_mgr.get_boxes(current_animation, current_frame))
    update_overlays()


func copy_prev_frame() -> void:
    if current_frame <= 0:
        return
    var prev = data_mgr.get_boxes(current_animation, current_frame - 1)
    var cur = data_mgr.get_boxes(current_animation, current_frame)
    if prev.is_empty():
        return
    for bt in ["hitboxes", "hurtboxes", "pushboxes"]:
        if bt in prev:
            if bt not in cur:
                cur[bt] = []
            for b in prev[bt]:
                cur[bt].append(b.duplicate())
    data_mgr.set_boxes(current_animation, current_frame, cur)
    data_mgr.save()
    if is_instance_valid(dock):
        dock.update_box_list(data_mgr.get_boxes(current_animation, current_frame))
    update_overlays()


func mirror_horizontal() -> void:
    if not is_instance_valid(sprite):
        return
    var cur = data_mgr.get_boxes(current_animation, current_frame)
    if cur.is_empty():
        return
    for bt in ["hitboxes", "hurtboxes", "pushboxes"]:
        if bt in cur:
            for b in cur[bt]:
                b.x = -b.x - b.w
    data_mgr.set_boxes(current_animation, current_frame, cur)
    data_mgr.save()
    if is_instance_valid(dock):
        dock.update_box_list(data_mgr.get_boxes(current_animation, current_frame))
    update_overlays()


func set_box_type(btype: String) -> void:
    if vp_handler:
        vp_handler.current_draw_type = btype


# ======================================================================
#  Keyboard shortcuts
# ======================================================================

func _input(event: InputEvent) -> void:
    if not is_instance_valid(dock) or not dock.visible:
        return
    if not is_instance_valid(sprite) or not vp_handler:
        return
    if event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_DELETE, KEY_BACKSPACE:
                if vp_handler.sel_index >= 0 and not vp_handler.sel_type.is_empty():
                    delete_selected_box()
                    event.accept()
            KEY_H:
                set_box_type("hitboxes")
                if is_instance_valid(dock):
                    dock.set_box_type_ui("hitboxes")
                event.accept()
            KEY_J:
                set_box_type("hurtboxes")
                if is_instance_valid(dock):
                    dock.set_box_type_ui("hurtboxes")
                event.accept()
            KEY_K:
                set_box_type("pushboxes")
                if is_instance_valid(dock):
                    dock.set_box_type_ui("pushboxes")
                event.accept()
