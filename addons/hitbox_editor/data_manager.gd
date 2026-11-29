@tool
extends RefCounted

# Persistence layer: stores/loads hitbox JSON beside fighter scene.

var _data: Dictionary = {}
var _save_path: String = ""
var _dirty: bool = false


func load_for_scene(fighter: Node) -> void:
    var scene_root = EditorInterface.get_edited_scene_root()
    if scene_root and scene_root.scene_file_path:
        _save_path = scene_root.scene_file_path.get_base_dir().path_join("hitboxes.json")
        _load_from_disk()
    else:
        _save_path = ""
        _data = {}


func save() -> void:
    if not _dirty or _save_path.is_empty():
        return
    _write_to_disk()
    _dirty = false


func force_save() -> void:
    _save_to_path(_save_path)


# ======================================================================
#  Box CRUD
# ======================================================================

func get_boxes(anim: String, frame: int) -> Dictionary:
    if anim.is_empty():
        return {}
    return _data.get(anim, {}).get(str(frame), {})


func set_boxes(anim: String, frame: int, boxes: Dictionary) -> void:
    if anim.is_empty():
        return
    _ensure_animation(anim)
    _data[anim][str(frame)] = boxes
    _dirty = true


func add_box(anim: String, frame: int, type: String, box: Dictionary) -> void:
    if anim.is_empty():
        return
    _ensure_frame(anim, frame)
    var frame_key = str(frame)
    if type not in _data[anim][frame_key]:
        _data[anim][frame_key][type] = []
    _data[anim][frame_key][type].append(box)
    _dirty = true


func remove_box(anim: String, frame: int, type: String, index: int) -> void:
    if anim.is_empty():
        return
    _ensure_frame(anim, frame)
    var frame_key = str(frame)
    if type in _data[anim][frame_key]:
        var arr = _data[anim][frame_key][type]
        if index >= 0 and index < arr.size():
            arr.remove_at(index)
            _dirty = true


func update_box(anim: String, frame: int, type: String, index: int, box: Dictionary) -> void:
    if anim.is_empty():
        return
    _ensure_frame(anim, frame)
    var frame_key = str(frame)
    if type in _data[anim][frame_key]:
        var arr = _data[anim][frame_key][type]
        if index >= 0 and index < arr.size():
            arr[index] = box
            _dirty = true


func get_box_count(anim: String, frame: int) -> int:
    var boxes = get_boxes(anim, frame)
    var total := 0
    for bt in ["hitboxes", "hurtboxes", "pushboxes"]:
        if bt in boxes:
            total += boxes[bt].size()
    return total


func has_boxes_for_anim(anim: String) -> bool:
    if anim.is_empty() or anim not in _data:
        return false
    for frame_str in _data.get(anim, {}):
        var boxes = _data[anim][frame_str]
        for bt in ["hitboxes", "hurtboxes", "pushboxes"]:
            if bt in boxes and not boxes[bt].is_empty():
                return true
    return false


# ======================================================================
#  Helpers
# ======================================================================

func _ensure_animation(anim: String) -> void:
    if anim not in _data:
        _data[anim] = {}


func _ensure_frame(anim: String, frame: int) -> void:
    _ensure_animation(anim)
    var f := str(frame)
    if f not in _data[anim]:
        _data[anim][f] = {}


# ======================================================================
#  Disk I/O
# ======================================================================

func _load_from_disk() -> void:
    if not FileAccess.file_exists(_save_path):
        _data = {}
        return

    var file := FileAccess.open(_save_path, FileAccess.READ)
    if file == null:
        _data = {}
        return

    var json_str := file.get_as_text()
    file.close()

    var json := JSON.new()
    var err := json.parse(json_str)
    if err == OK and typeof(json.data) == TYPE_DICTIONARY:
        _data = json.data
    else:
        _data = {}


func _write_to_disk() -> void:
    var dir := _save_path.get_base_dir()
    if not DirAccess.dir_exists_absolute(dir):
        if DirAccess.make_dir_recursive_absolute(dir) != OK:
            push_error("HitboxEditor: Failed to create dir: ", dir)
            return

    var file := FileAccess.open(_save_path, FileAccess.WRITE)
    if file == null:
        push_error("HitboxEditor: Failed to write: ", _save_path)
        return

    var json_str := JSON.new().stringify(_data, "\t", false)
    file.store_string(json_str)
    file.close()


func _save_to_path(path: String) -> void:
    var dir := path.get_base_dir()
    if not DirAccess.dir_exists_absolute(dir):
        DirAccess.make_dir_recursive_absolute(dir)
    var file := FileAccess.open(path, FileAccess.WRITE)
    if file == null:
        return
    var json_str := JSON.new().stringify(_data, "\t", false)
    file.store_string(json_str)
    file.close()
