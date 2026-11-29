extends RefCounted

# Runtime helper for loading hitbox data created by the Hitbox Editor plugin.
#
# Use:
#   var loader = HitboxLoader.new()
#   if loader.load_from_file("res://fighters/ryu/hitboxes.json") == OK:
#       var boxes = loader.get_boxes("jab", 3)
#       for hitbox in boxes.get("hitboxes", []):
#           print("Hitbox at: ", hitbox.x, ", ", hitbox.y)

var _data: Dictionary = {}
var _loaded: bool = false

# --------------------------------------------------------------------------
#  Load
# --------------------------------------------------------------------------

func load_from_file(path: String) -> int:
    if not FileAccess.file_exists(path):
        push_error("HitboxLoader: File not found: ", path)
        return ERR_FILE_NOT_FOUND

    var file := FileAccess.open(path, FileAccess.READ)
    if file == null:
        push_error("HitboxLoader: Failed to open: ", path)
        return ERR_FILE_CANT_OPEN

    var json_str := file.get_as_text()
    file.close()

    var json := JSON.new()
    var err := json.parse(json_str)
    if err != OK:
        push_error("HitboxLoader: JSON parse error: ", json.get_error_message())
        return ERR_PARSE_ERROR

    if typeof(json.data) != TYPE_DICTIONARY:
        push_error("HitboxLoader: Invalid data format")
        return ERR_INVALID_DATA

    _data = json.data
    _loaded = true
    return OK


func is_loaded() -> bool:
    return _loaded


func get_raw_data() -> Dictionary:
    return _data


# --------------------------------------------------------------------------
#  Query
# --------------------------------------------------------------------------

# Returns a dictionary with keys "hitboxes", "hurtboxes", "pushboxes"
# each containing an Array of {x, y, w, h} dictionaries.
# Returns empty dict if nothing found for the given anim/frame.
func get_boxes(animation_name: String, frame_number: int) -> Dictionary:
    if not _loaded:
        return {}

    var anim_data = _data.get(animation_name, {})
    if anim_data.is_empty():
        return {}

    var frame_data = anim_data.get(str(frame_number), {})
    if frame_data.is_empty():
        return {}

    return frame_data


# Returns all box types flattened into one array with "type" metadata.
func get_all_boxes(animation_name: String, frame_number: int) -> Array:
    var result: Array = []
    var frame = get_boxes(animation_name, frame_number)
    if frame.is_empty():
        return result

    for bt in ["hitboxes", "hurtboxes", "pushboxes"]:
        if bt in frame:
            for b in frame[bt]:
                var entry = b.duplicate()
                entry.type = bt.trim_suffix("es").trim_suffix("s")
                result.append(entry)

    return result


# Returns true if the given animation has ANY boxes on ANY frame.
func has_animation_data(animation_name: String) -> bool:
    if not _loaded:
        return false
    var anim_data = _data.get(animation_name, {})
    return not anim_data.is_empty()


# Returns an array of frame numbers that have boxes for the given animation.
func get_frames_with_data(animation_name: String) -> Array[int]:
    if not _loaded:
        return []
    var anim_data = _data.get(animation_name, {})
    var frames: Array[int] = []
    for key in anim_data.keys():
        var f := int(key)
        frames.append(f)
    frames.sort()
    return frames
