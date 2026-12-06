class_name QuellDemoSafety
extends RefCounted
# Pure state machine for the quell-godot demo photosensitivity warning gate
# and safety controls. No scene-tree or node dependencies.

enum State { WARNING, RUNNING, CONFIRM_OFF }

const WARNING := State.WARNING
const RUNNING := State.RUNNING
const CONFIRM_OFF := State.CONFIRM_OFF

const HOLD_SECONDS := 3.0
const FADE_SECONDS := 1.0
const OFF_LIMIT_SECONDS := 10.0
const _EPSILON := 1e-6

var _state: int = State.WARNING
var _quell_enabled := true
var _enter_held := false
var _hold_time := 0.0
var _fade_time := 0.0
var _off_seconds_left := 0.0
var _quit_requested := false

var state: int:
	get:
		return _state

var pattern_visible: bool:
	get:
		return _state != State.WARNING

var pattern_time_advances: bool:
	get:
		return _state == State.RUNNING

var pattern_alpha: float:
	get:
		if _state == State.WARNING:
			return 0.0
		return clampf(_fade_time / FADE_SECONDS, 0.0, 1.0)

var quell_enabled: bool:
	get:
		return _quell_enabled

var hold_progress: float:
	get:
		if _state != State.WARNING:
			return 0.0
		return clampf(_hold_time / HOLD_SECONDS, 0.0, 1.0)

var off_seconds_left: float:
	get:
		if _state == State.RUNNING and not _quell_enabled:
			return _off_seconds_left
		return 0.0

var quit_requested: bool:
	get:
		return _quit_requested


func tick(delta: float) -> void:
	if delta <= 0.0:
		return
	match _state:
		State.WARNING:
			if _enter_held:
				_hold_time += delta
				if _hold_time >= HOLD_SECONDS - _EPSILON:
					_state = State.RUNNING
					_quell_enabled = true
					_enter_held = false
					_hold_time = 0.0
					_fade_time = 0.0
					_off_seconds_left = 0.0
		State.RUNNING:
			if _fade_time < FADE_SECONDS:
				_fade_time = minf(_fade_time + delta, FADE_SECONDS)
			if not _quell_enabled:
				_off_seconds_left -= delta
				if _off_seconds_left <= _EPSILON:
					_quell_enabled = true
					_off_seconds_left = 0.0
		State.CONFIRM_OFF:
			pass


func key_down(keycode: int) -> void:
	match _state:
		State.WARNING:
			if keycode == KEY_ENTER or keycode == KEY_KP_ENTER:
				_enter_held = true
			elif keycode == KEY_ESCAPE:
				_quit_requested = true
		State.RUNNING:
			if keycode == KEY_ESCAPE:
				_return_to_warning()
			elif keycode == KEY_SPACE:
				if _quell_enabled:
					_state = State.CONFIRM_OFF
				else:
					_quell_enabled = true
					_off_seconds_left = 0.0
		State.CONFIRM_OFF:
			if keycode == KEY_ESCAPE:
				_return_to_warning()
			elif keycode == KEY_Y:
				_quell_enabled = false
				_off_seconds_left = OFF_LIMIT_SECONDS
				_state = State.RUNNING
			else:
				_quell_enabled = true
				_state = State.RUNNING


func key_up(keycode: int) -> void:
	if keycode == KEY_ENTER or keycode == KEY_KP_ENTER:
		_enter_held = false
		_hold_time = 0.0


func focus_lost() -> void:
	if _state != State.WARNING:
		_return_to_warning()
	else:
		_enter_held = false
		_hold_time = 0.0


func _return_to_warning() -> void:
	_state = State.WARNING
	_quell_enabled = true
	_enter_held = false
	_hold_time = 0.0
	_fade_time = 0.0
	_off_seconds_left = 0.0
