extends Control
# Quell for Godot demo: a synthetic flashing scene rendered into a
# SubViewport, shown through QuellFilter. QuellFilter draws the frame and the
# developer-alpha HUD itself; this script only builds the scene and handles
# the keys.
#   1-4    pattern (luminance flash, red flash, stripes, mixed)
#   Space  Quell on / off (off shows the flashing as it is)
#   Esc    quit

const MODES := [
	{"name": "LUMINANCE FLASH", "flash_hz": 8.0, "red_hz": 0.0, "stripe_cycles": 2.0, "unsafe_area": 0.72},
	{"name": "RED FLASH", "flash_hz": 1.0, "red_hz": 6.0, "stripe_cycles": 2.0, "unsafe_area": 0.64},
	{"name": "STRIPES", "flash_hz": 1.0, "red_hz": 0.0, "stripe_cycles": 14.0, "unsafe_area": 1.0},
	{"name": "MIXED", "flash_hz": 9.0, "red_hz": 6.0, "stripe_cycles": 12.0, "unsafe_area": 0.78},
]

var _viewport: SubViewport
var _pattern: ColorRect
var _label: Label
var _filter: Node
var _mode := 0
var _time := 0.0


func _ready() -> void:
	if not ClassDB.class_exists("QuellFilter"):
		var notice := Label.new()
		notice.text = "Quell core is not installed: run tools/sync_private_core.ps1 (see README)."
		add_child(notice)
		return
	_viewport = SubViewport.new()
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)
	_pattern = ColorRect.new()
	_pattern.material = ShaderMaterial.new()
	_pattern.material.shader = preload("res://shaders/demo_pattern.gdshader")
	_viewport.add_child(_pattern)
	_label = Label.new()
	_label.position = Vector2(24, 20)
	_label.add_theme_font_size_override("font_size", 22)
	_viewport.add_child(_label)
	_filter = ClassDB.instantiate("QuellFilter")
	_filter.source_viewport = _viewport
	add_child(_filter)
	get_viewport().size_changed.connect(_fit)
	_fit()
	_set_mode(0)


func _fit() -> void:
	var size := Vector2i(get_viewport().get_visible_rect().size)
	_viewport.size = size
	_pattern.size = Vector2(size)


func _set_mode(mode: int) -> void:
	_mode = mode
	var m: Dictionary = MODES[mode]
	var material := _pattern.material as ShaderMaterial
	material.set_shader_parameter("mode", mode)
	for key in ["flash_hz", "red_hz", "stripe_cycles", "unsafe_area"]:
		material.set_shader_parameter(key, m[key])
	_label.text = "%d/4 %s   [1-4] PATTERN   [SPACE] QUELL ON/OFF   [ESC] QUIT" % [mode + 1, m["name"]]


func _process(delta: float) -> void:
	if _pattern == null:
		return
	_time += delta
	(_pattern.material as ShaderMaterial).set_shader_parameter("time_seconds", _time)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_1, KEY_2, KEY_3, KEY_4:
			if _pattern != null:
				_set_mode(event.keycode - KEY_1)
		KEY_SPACE:
			if _filter != null:
				_filter.enabled = not _filter.enabled
		KEY_ESCAPE:
			get_tree().quit()
