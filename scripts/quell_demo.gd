extends Control
# Quell for Godot demo: a synthetic flashing scene rendered into a
# SubViewport, shown through QuellFilter, gated behind a static
# photosensitivity warning screen and safety controls.
#   Hold Enter 3 s  start (Quell ON)
#   1-4             pattern (luminance flash, red flash, stripes, mixed)
#   Space           Quell on / off (turning off requires Y confirmation; 10 s limit)
#   Esc             stop and return to warning screen (quit from warning screen)

const MODES := [
	{"name": "LUMINANCE FLASH", "flash_hz": 8.0, "red_hz": 0.0, "stripe_cycles": 2.0, "unsafe_area": 0.72},
	{"name": "RED FLASH", "flash_hz": 1.0, "red_hz": 6.0, "stripe_cycles": 2.0, "unsafe_area": 0.64},
	{"name": "STRIPES", "flash_hz": 1.0, "red_hz": 0.0, "stripe_cycles": 14.0, "unsafe_area": 1.0},
	{"name": "MIXED", "flash_hz": 9.0, "red_hz": 6.0, "stripe_cycles": 12.0, "unsafe_area": 0.78},
]

const BG_COLOR := Color(0.12, 0.12, 0.12, 1.0)
const TEXT_COLOR := Color(0.86, 0.86, 0.86, 1.0)
const BAR_TRACK_COLOR := Color(0.24, 0.24, 0.24, 1.0)
const BAR_FILL_COLOR := Color(0.62, 0.62, 0.62, 1.0)
const PANEL_BG_COLOR := Color(0.15, 0.15, 0.15, 0.96)

const WARNING_TEXT := """PHOTOSENSITIVITY WARNING

This sample deliberately shows intense flashing, red flashes and high-contrast
stripes. These can trigger seizures in people with photosensitive epilepsy,
and can cause discomfort in others.

- Do not run it if you, or anyone who can see the screen, has a history of
  seizures or epilepsy, or is unsure.
- Quell is not a medical device. It may fail to reduce the flashing, and the
  flashing is shown unfiltered when Quell is off.
- If you feel dizziness, altered vision, eye or muscle twitching,
  disorientation or any discomfort, press Esc, look away and stop at once.
- View in a well-lit room, at a distance from the screen.

光過敏性発作に関する警告

このサンプルは、強い明滅・赤の点滅・高コントラストの縞模様を意図的に表示します。
光過敏性てんかんのある方に発作を起こすおそれがあり、そうでない方にも不快感を
与えることがあります。

- ご自身または画面が見える場所にいる方に、発作やてんかんの経験がある場合、
  またはわからない場合は実行しないでください。
- Quell は医療機器ではありません。明滅を抑えられないことがあり、Quell を
  オフにすると明滅がそのまま表示されます。
- めまい、見え方の異常、目や筋肉のけいれん、方向感覚の喪失、その他の不快感を
  感じたら、すぐに Esc を押して画面から目をそらし、中止してください。
- 明るい部屋で、画面から離れてご覧ください。

[Hold ENTER 3 s] start (Quell ON)    [ESC] quit
[ENTER を 3 秒長押し] 開始（Quell オン）    [ESC] 終了"""

const CONFIRM_TEXT := (
	"Quell OFF shows the flashing UNFILTERED. Press Y to confirm, any other key to cancel.\n\n"
	+ "Quell をオフにすると、フラッシュがそのまま表示されます。Y で確定、他のキーで取り消し。"
)

var _safety := QuellDemoSafety.new()
var _viewport: SubViewport
var _viewport_bg: ColorRect
var _pattern: ColorRect
var _label: Label
var _filter: Node
var _notice: Control
var _ui_layer: CanvasLayer
var _warning_screen: ColorRect
var _hold_fill: ColorRect
var _confirm_box: CenterContainer
var _off_banner: ColorRect
var _off_banner_label: Label
var _mode := 0
var _time := 0.0


func _ready() -> void:
	if ClassDB.class_exists("QuellFilter"):
		_build_pattern_scene()
	else:
		_build_missing_core_notice()
	_build_safety_ui()
	_apply_safety()


func _build_pattern_scene() -> void:
	_viewport = SubViewport.new()
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_viewport)
	_viewport_bg = ColorRect.new()
	_viewport_bg.color = BG_COLOR
	_viewport.add_child(_viewport_bg)
	_pattern = ColorRect.new()
	_pattern.visible = false
	_pattern.material = ShaderMaterial.new()
	_pattern.material.shader = preload("res://shaders/demo_pattern.gdshader")
	_viewport.add_child(_pattern)
	_label = Label.new()
	_label.position = Vector2(24, 52)
	_label.add_theme_font_size_override("font_size", 22)
	_viewport.add_child(_label)
	_filter = ClassDB.instantiate("QuellFilter")
	_filter.source_viewport = _viewport
	_filter.enabled = true
	_filter.set("visible", false)
	add_child(_filter)
	get_viewport().size_changed.connect(_fit)
	_fit()
	_set_mode(0)


func _build_missing_core_notice() -> void:
	var bg := ColorRect.new()
	bg.color = BG_COLOR
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.visible = false
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 48)
	margin.add_theme_constant_override("margin_top", 48)
	margin.add_theme_constant_override("margin_right", 48)
	margin.add_theme_constant_override("margin_bottom", 48)
	bg.add_child(margin)
	var notice := Label.new()
	notice.text = "Quell core is not installed: run tools/sync_private_core.ps1 (see README)."
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.add_theme_color_override("font_color", TEXT_COLOR)
	notice.add_theme_font_size_override("font_size", 20)
	margin.add_child(notice)
	_notice = bg


func _build_safety_ui() -> void:
	_ui_layer = CanvasLayer.new()
	_ui_layer.layer = 10
	add_child(_ui_layer)

	_warning_screen = ColorRect.new()
	_warning_screen.color = BG_COLOR
	_warning_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui_layer.add_child(_warning_screen)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 72)
	margin.add_theme_constant_override("margin_right", 72)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	_warning_screen.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 14)
	margin.add_child(vbox)

	var warn_label := Label.new()
	warn_label.text = WARNING_TEXT
	warn_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	warn_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	warn_label.add_theme_color_override("font_color", TEXT_COLOR)
	warn_label.add_theme_font_size_override("font_size", 15)
	vbox.add_child(warn_label)

	var bar_track := ColorRect.new()
	bar_track.color = BAR_TRACK_COLOR
	bar_track.custom_minimum_size = Vector2(0, 12)
	bar_track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(bar_track)

	_hold_fill = ColorRect.new()
	_hold_fill.color = BAR_FILL_COLOR
	_hold_fill.anchor_left = 0.0
	_hold_fill.anchor_top = 0.0
	_hold_fill.anchor_right = 0.0
	_hold_fill.anchor_bottom = 1.0
	bar_track.add_child(_hold_fill)

	_off_banner = ColorRect.new()
	_off_banner.color = PANEL_BG_COLOR
	_off_banner.anchor_left = 0.0
	_off_banner.anchor_right = 1.0
	_off_banner.anchor_top = 0.0
	_off_banner.anchor_bottom = 0.0
	_off_banner.offset_bottom = 40.0
	_off_banner.visible = false
	_ui_layer.add_child(_off_banner)

	_off_banner_label = Label.new()
	_off_banner_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_off_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_off_banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_off_banner_label.add_theme_color_override("font_color", TEXT_COLOR)
	_off_banner_label.add_theme_font_size_override("font_size", 18)
	_off_banner.add_child(_off_banner_label)

	_confirm_box = CenterContainer.new()
	_confirm_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirm_box.visible = false
	_ui_layer.add_child(_confirm_box)

	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_BG_COLOR
	style.border_color = TEXT_COLOR
	style.set_border_width_all(1)
	style.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", style)
	_confirm_box.add_child(panel)

	var confirm_label := Label.new()
	confirm_label.text = CONFIRM_TEXT
	confirm_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	confirm_label.custom_minimum_size = Vector2(640, 0)
	confirm_label.add_theme_color_override("font_color", TEXT_COLOR)
	confirm_label.add_theme_font_size_override("font_size", 18)
	panel.add_child(confirm_label)


func _fit() -> void:
	if _viewport == null:
		return
	var size := Vector2i(get_viewport().get_visible_rect().size)
	_viewport.size = size
	_viewport_bg.size = Vector2(size)
	_pattern.size = Vector2(size)


func _set_mode(mode: int) -> void:
	_mode = mode
	var m: Dictionary = MODES[mode]
	var material := _pattern.material as ShaderMaterial
	material.set_shader_parameter("mode", mode)
	for key in ["flash_hz", "red_hz", "stripe_cycles", "unsafe_area"]:
		material.set_shader_parameter(key, m[key])
	_label.text = "%d/4 %s   [1-4] PATTERN   [SPACE] QUELL ON/OFF   [ESC] STOP" % [mode + 1, m["name"]]


func _process(delta: float) -> void:
	_safety.tick(delta)
	if _pattern != null and _safety.pattern_time_advances:
		_time += delta
		(_pattern.material as ShaderMaterial).set_shader_parameter("time_seconds", _time)
	_apply_safety()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or event.echo:
		return
	if event.pressed:
		if _safety.state == QuellDemoSafety.State.RUNNING and _pattern != null:
			if event.keycode >= KEY_1 and event.keycode <= KEY_4:
				_set_mode(event.keycode - KEY_1)
		_safety.key_down(event.keycode)
	else:
		_safety.key_up(event.keycode)
	_apply_safety()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_safety.focus_lost()
		_apply_safety()


func _apply_safety() -> void:
	if _safety.quit_requested:
		get_tree().quit()
		return
	if _warning_screen == null:
		return
	var show_pattern := _safety.pattern_visible and _filter != null
	_warning_screen.visible = not _safety.pattern_visible
	_hold_fill.anchor_right = _safety.hold_progress
	if _notice != null:
		_notice.visible = _safety.pattern_visible
	if _viewport != null:
		_viewport.render_target_update_mode = (
			SubViewport.UPDATE_ALWAYS if show_pattern else SubViewport.UPDATE_DISABLED
		)
	if _pattern != null:
		_pattern.visible = show_pattern
		_pattern.modulate.a = _safety.pattern_alpha
	if _filter != null:
		_filter.set("visible", show_pattern)
		_filter.enabled = _safety.quell_enabled
	_confirm_box.visible = _safety.state == QuellDemoSafety.State.CONFIRM_OFF and _filter != null
	var show_off := (
		show_pattern
		and _safety.state == QuellDemoSafety.State.RUNNING
		and not _safety.quell_enabled
	)
	_off_banner.visible = show_off
	if show_off:
		_off_banner_label.text = (
			"QUELL OFF - UNFILTERED FLASHING - [SPACE] or [ESC] to stop (auto-on in %ds)"
			% maxi(1, ceili(_safety.off_seconds_left))
		)
