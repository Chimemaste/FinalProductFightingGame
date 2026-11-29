@tool
extends Control

# Dock panel UI for the Hitbox Editor.
# Created programmatically — no .tscn needed.

var plugin_ref: EditorPlugin
var _fighter_label: Label
var _anim_option: OptionButton
var _frame_label: Label
var _frame_slider: HSlider
var _btn_hit: Button
var _btn_hurt: Button
var _btn_push: Button
var _chk_hit: CheckButton
var _chk_hurt: CheckButton
var _chk_push: CheckButton
var _box_list: ItemList
var _info_label: Label
var _btn_copy: Button
var _btn_mirror: Button
var _btn_delete: Button
var _btn_prev: Button
var _btn_next: Button

var _animations: PackedStringArray = []


func _ready() -> void:
    if Engine.is_editor_hint():
        _build_ui()
        set_enabled(false)
        print("=== Hitbox Dock: UI built ===")


func _build_ui() -> void:
    # Outer panel background
    var panel := Panel.new()
    panel.anchor_right = 1.0
    panel.anchor_bottom = 1.0
    add_child(panel)

    var margin := MarginContainer.new()
    margin.anchor_right = 1.0
    margin.anchor_bottom = 1.0
    margin.add_theme_constant_override("margin_left", 4)
    margin.add_theme_constant_override("margin_right", 4)
    margin.add_theme_constant_override("margin_top", 4)
    margin.add_theme_constant_override("margin_bottom", 4)
    add_child(margin)

    var vbox := VBoxContainer.new()
    vbox.size_flags_horizontal = SIZE_EXPAND_FILL
    margin.add_child(vbox)

    _add_header(vbox)
    vbox.add_child(_hsep())
    _add_animation_row(vbox)
    vbox.add_child(_hsep())
    _add_frame_row(vbox)
    _add_slider(vbox)
    vbox.add_child(_hsep())
    _add_box_type_row(vbox)
    _add_visibility_row(vbox)
    vbox.add_child(_hsep())
    _add_action_row(vbox)
    vbox.add_child(_hsep())
    _add_info(vbox)
    _add_box_list(vbox)
    _add_hotkey_hint(vbox)


func _add_header(vbox: VBoxContainer) -> void:
    var h := HBoxContainer.new()
    var lbl := Label.new()
    lbl.text = "Fighter:"
    lbl.custom_minimum_size.x = 55
    h.add_child(lbl)
    _fighter_label = Label.new()
    _fighter_label.text = "(none)"
    _fighter_label.size_flags_horizontal = SIZE_EXPAND_FILL
    _fighter_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    h.add_child(_fighter_label)
    vbox.add_child(h)


func _add_animation_row(vbox: VBoxContainer) -> void:
    var h := HBoxContainer.new()
    var lbl := Label.new()
    lbl.text = "Anim:"
    lbl.custom_minimum_size.x = 55
    h.add_child(lbl)
    _anim_option = OptionButton.new()
    _anim_option.size_flags_horizontal = SIZE_EXPAND_FILL
    _anim_option.item_selected.connect(_on_anim_selected)
    h.add_child(_anim_option)
    vbox.add_child(h)


func _add_frame_row(vbox: VBoxContainer) -> void:
    var h := HBoxContainer.new()
    _btn_prev = Button.new()
    _btn_prev.text = "<"
    _btn_prev.tooltip_text = "Previous frame"
    _btn_prev.custom_minimum_size.x = 28
    _btn_prev.pressed.connect(_on_prev_frame)
    h.add_child(_btn_prev)

    _frame_label = Label.new()
    _frame_label.text = "0 / 1"
    _frame_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _frame_label.size_flags_horizontal = SIZE_EXPAND_FILL
    h.add_child(_frame_label)

    _btn_next = Button.new()
    _btn_next.text = ">"
    _btn_next.tooltip_text = "Next frame"
    _btn_next.custom_minimum_size.x = 28
    _btn_next.pressed.connect(_on_next_frame)
    h.add_child(_btn_next)
    vbox.add_child(h)


func _add_slider(vbox: VBoxContainer) -> void:
    _frame_slider = HSlider.new()
    _frame_slider.min_value = 0
    _frame_slider.max_value = 1
    _frame_slider.step = 1
    _frame_slider.tick_count = 0
    _frame_slider.drag_ended.connect(_on_slider_drag_ended)
    vbox.add_child(_frame_slider)


func _add_box_type_row(vbox: VBoxContainer) -> void:
    var h := HBoxContainer.new()
    _btn_hit = Button.new()
    _btn_hit.text = "HIT"
    _btn_hit.toggle_mode = true
    _btn_hit.tooltip_text = "Draw hitboxes (red)"
    _btn_hit.pressed.connect(_on_type_selected.bind("hitboxes"))
    _btn_hit.add_theme_color_override("font_color", Color(1, 0.3, 0.3))
    _btn_hit.custom_minimum_size.x = 50
    h.add_child(_btn_hit)

    _btn_hurt = Button.new()
    _btn_hurt.text = "HURT"
    _btn_hurt.toggle_mode = true
    _btn_hurt.tooltip_text = "Draw hurtboxes (blue)"
    _btn_hurt.pressed.connect(_on_type_selected.bind("hurtboxes"))
    _btn_hurt.add_theme_color_override("font_color", Color(0.3, 0.5, 1.0))
    _btn_hurt.custom_minimum_size.x = 50
    h.add_child(_btn_hurt)

    _btn_push = Button.new()
    _btn_push.text = "PUSH"
    _btn_push.toggle_mode = true
    _btn_push.tooltip_text = "Draw pushboxes (green)"
    _btn_push.pressed.connect(_on_type_selected.bind("pushboxes"))
    _btn_push.add_theme_color_override("font_color", Color(0.3, 1.0, 0.3))
    _btn_push.custom_minimum_size.x = 50
    h.add_child(_btn_push)

    # Default selection: hitboxes
    _btn_hit.button_pressed = true
    vbox.add_child(h)


func _add_visibility_row(vbox: VBoxContainer) -> void:
    var h := HBoxContainer.new()
    _chk_hit = CheckButton.new()
    _chk_hit.text = "H"
    _chk_hit.button_pressed = true
    _chk_hit.tooltip_text = "Toggle hitbox visibility"
    _chk_hit.toggled.connect(_on_vis_toggled)
    h.add_child(_chk_hit)

    _chk_hurt = CheckButton.new()
    _chk_hurt.text = "U"
    _chk_hurt.button_pressed = true
    _chk_hurt.tooltip_text = "Toggle hurtbox visibility"
    _chk_hurt.toggled.connect(_on_vis_toggled)
    h.add_child(_chk_hurt)

    _chk_push = CheckButton.new()
    _chk_push.text = "P"
    _chk_push.button_pressed = true
    _chk_push.tooltip_text = "Toggle pushbox visibility"
    _chk_push.toggled.connect(_on_vis_toggled)
    h.add_child(_chk_push)

    var spacer := Control.new()
    spacer.size_flags_horizontal = SIZE_EXPAND_FILL
    h.add_child(spacer)
    vbox.add_child(h)


func _add_action_row(vbox: VBoxContainer) -> void:
    var h := HBoxContainer.new()
    _btn_copy = Button.new()
    _btn_copy.text = "Copy Prev"
    _btn_copy.tooltip_text = "Copy boxes from previous frame"
    _btn_copy.pressed.connect(_on_copy)
    h.add_child(_btn_copy)

    _btn_mirror = Button.new()
    _btn_mirror.text = "Mirror H"
    _btn_mirror.tooltip_text = "Mirror boxes horizontally"
    _btn_mirror.pressed.connect(_on_mirror)
    h.add_child(_btn_mirror)

    _btn_delete = Button.new()
    _btn_delete.text = "Delete"
    _btn_delete.tooltip_text = "Delete selected box"
    _btn_delete.pressed.connect(_on_delete)
    h.add_child(_btn_delete)
    vbox.add_child(h)


func _add_info(vbox: VBoxContainer) -> void:
    _info_label = Label.new()
    _info_label.text = ""
    _info_label.autowrap_mode = TextServer.AUTOWRAP_WORD
    vbox.add_child(_info_label)


func _add_box_list(vbox: VBoxContainer) -> void:
    var lbl := Label.new()
    lbl.text = "Boxes:"
    vbox.add_child(lbl)

    _box_list = ItemList.new()
    _box_list.size_flags_vertical = SIZE_EXPAND_FILL
    _box_list.custom_minimum_size.y = 60
    _box_list.allow_reselect = false
    _box_list.select_mode = ItemList.SELECT_SINGLE
    _box_list.item_selected.connect(_on_box_list_selected)
    vbox.add_child(_box_list)


func _add_hotkey_hint(vbox: VBoxContainer) -> void:
    vbox.add_child(_hsep())
    var hint := Label.new()
    hint.text = "H=HIT  J=HURT  K=PUSH  DEL=Delete"
    hint.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))
    hint.add_theme_font_size_override("font_size", 10)
    vbox.add_child(hint)


static func _hsep() -> HSeparator:
    return HSeparator.new()


# ======================================================================
#  Public API
# ======================================================================

func set_fighter_name(name: String) -> void:
    if _fighter_label:
        _fighter_label.text = name


func set_animation_list(anims: PackedStringArray) -> void:
    _animations = anims
    if _anim_option:
        _anim_option.clear()
        for a in _animations:
            _anim_option.add_item(a)


func get_selected_animation() -> String:
    if not _anim_option:
        return ""
    var idx = _anim_option.selected
    if idx >= 0 and idx < _animations.size():
        return _animations[idx]
    return ""


func update_animation_display(anim: String) -> void:
    if not _anim_option:
        return
    var idx = _animations.find(anim)
    if idx >= 0:
        _anim_option.select(idx)
    _anim_option.text = anim


func update_frame_display(frame: int, total: int) -> void:
    if _frame_label:
        _frame_label.text = "%d / %d" % [frame, total]
    if _frame_slider:
        _frame_slider.max_value = maxi(0, total - 1)
        _frame_slider.value = frame


func update_box_list(boxes: Dictionary) -> void:
    if not _box_list:
        return
    _box_list.clear()
    var count := 0

    for bt in ["hitboxes", "hurtboxes", "pushboxes"]:
        if bt not in boxes:
            continue
        var prefix: String
        var color: Color
        match bt:
            "hitboxes":
                prefix = "HIT"
                color = Color(1, 0.3, 0.3)
            "hurtboxes":
                prefix = "HURT"
                color = Color(0.3, 0.5, 1.0)
            "pushboxes":
                prefix = "PUSH"
                color = Color(0.3, 1.0, 0.3)
        for i in boxes[bt].size():
            var b = boxes[bt][i]
            var txt = "%s #%d  (%d,%d) %dx%d" % [prefix, i, b.x, b.y, b.w, b.h]
            _box_list.add_item(txt, null, false)
            _box_list.set_item_custom_fg_color(count, color)
            _box_list.set_item_metadata(count, {"type": bt, "index": i})
            count += 1


func get_visibility() -> Dictionary:
    return {
        "hit": _chk_hit.button_pressed if _chk_hit else true,
        "hurt": _chk_hurt.button_pressed if _chk_hurt else true,
        "push": _chk_push.button_pressed if _chk_push else true
    }


func select_box_in_list(type: String, index: int) -> void:
    if not _box_list:
        return
    for i in _box_list.item_count:
        var meta = _box_list.get_item_metadata(i)
        if typeof(meta) == TYPE_DICTIONARY and meta.get("type") == type and meta.get("index") == index:
            _box_list.select(i)
            _box_list.ensure_current_is_visible()
            if _info_label and plugin_ref and plugin_ref.data_mgr:
                var boxes = plugin_ref.data_mgr.get_boxes(
                    plugin_ref.current_animation, plugin_ref.current_frame)
                if type in boxes and index < boxes[type].size():
                    var b = boxes[type][index]
                    var tn = type.trim_suffix("es").trim_suffix("s").to_upper()
                    _info_label.text = "Selected: %s #%d\npos=(%d,%d)  size=%dx%d" % [
                        tn, index, b.x, b.y, b.w, b.h]
            return
    if _info_label:
        _info_label.text = ""


func clear_box_selection() -> void:
    if _box_list:
        _box_list.deselect_all()
    if _info_label:
        _info_label.text = ""


func set_enabled(enabled: bool) -> void:
    for c in [_anim_option, _btn_prev, _btn_next,
              _btn_hit, _btn_hurt, _btn_push,
              _chk_hit, _chk_hurt, _chk_push,
              _btn_copy, _btn_mirror, _btn_delete]:
        if c and c.has_method("set_disabled"):
            c.set_disabled(not enabled)

    # HSlider doesn't expose disabled property, handle separately
    if _frame_slider:
        _frame_slider.mouse_filter = MOUSE_FILTER_IGNORE if not enabled else MOUSE_FILTER_STOP


func set_box_type_ui(type: String) -> void:
    if _btn_hit:
        _btn_hit.button_pressed = (type == "hitboxes")
    if _btn_hurt:
        _btn_hurt.button_pressed = (type == "hurtboxes")
    if _btn_push:
        _btn_push.button_pressed = (type == "pushboxes")
    if plugin_ref:
        plugin_ref.set_box_type(type)


# ======================================================================
#  Handlers
# ======================================================================

func _on_anim_selected(idx: int) -> void:
    if idx >= 0 and idx < _animations.size() and plugin_ref:
        plugin_ref.set_animation(_animations[idx])


func _on_prev_frame() -> void:
    if plugin_ref:
        plugin_ref.go_to_prev_frame()


func _on_next_frame() -> void:
    if plugin_ref:
        plugin_ref.go_to_next_frame()


func _on_slider_drag_ended(value_changed: bool) -> void:
    if value_changed and plugin_ref and _frame_slider:
        plugin_ref.set_frame(int(_frame_slider.value))


func _on_type_selected(type: String) -> void:
    set_box_type_ui(type)


func _on_vis_toggled(_toggled: bool) -> void:
    if plugin_ref:
        plugin_ref.update_overlays()


func _on_copy() -> void:
    if plugin_ref:
        plugin_ref.copy_prev_frame()


func _on_mirror() -> void:
    if plugin_ref:
        plugin_ref.mirror_horizontal()


func _on_delete() -> void:
    if plugin_ref:
        plugin_ref.delete_selected_box()


func _on_box_list_selected(idx: int) -> void:
    if not _box_list:
        return
    var meta = _box_list.get_item_metadata(idx)
    if typeof(meta) == TYPE_DICTIONARY:
        var t = meta.get("type", "")
        var i = meta.get("index", -1)
        if plugin_ref and plugin_ref.vp_handler:
            plugin_ref.vp_handler.select_box(t, i)
            plugin_ref.update_overlays()
