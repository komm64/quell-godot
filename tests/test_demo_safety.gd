extends SceneTree
# Headless verification for QuellDemoSafety and scenes/main.tscn.
# Run with: godot --headless --path . -s tests/test_demo_safety.gd

const SafetyScript = preload("res://scripts/quell_demo_safety.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	_run()


func _check(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("FAIL: " + msg)


func _check_approx(actual: float, expected: float, msg: String, eps := 1e-4) -> void:
	_check(absf(actual - expected) <= eps, "%s (got %f, expected %f)" % [msg, actual, expected])


func _run() -> void:
	_test_state_machine()
	await _test_main_scene()
	if _failures.is_empty():
		print("ALL PASS")
		quit(0)
	else:
		for f in _failures:
			print("FAIL: " + f)
		quit(1)


func _test_state_machine() -> void:
	var s = SafetyScript.new()

	# 1. Warning screen first
	_check(s.state == SafetyScript.State.WARNING, "initial state is WARNING")
	_check(not s.pattern_visible, "pattern hidden on start")
	_check(not s.pattern_time_advances, "pattern time stopped on start")
	_check_approx(s.pattern_alpha, 0.0, "pattern alpha 0 on start")
	_check(s.quell_enabled, "quell enabled on start")
	_check_approx(s.hold_progress, 0.0, "hold progress 0 on start")
	_check(not s.quit_requested, "quit not requested on start")

	# 2. Deliberate consent: 2.9 s then release -> still WARNING
	s.key_down(KEY_ENTER)
	s.tick(2.9)
	_check(s.state == SafetyScript.State.WARNING, "still WARNING at 2.9 s")
	_check(not s.pattern_visible, "pattern still hidden at 2.9 s")
	_check_approx(s.hold_progress, 2.9 / 3.0, "hold progress at 2.9 s")
	s.key_up(KEY_ENTER)
	_check(s.state == SafetyScript.State.WARNING, "still WARNING after early release")
	_check_approx(s.hold_progress, 0.0, "hold progress resets on early release")

	# 3. Hold 3.0 s -> RUNNING with quell_enabled, linear fade-in over 1.0 s
	s.key_down(KEY_ENTER)
	for i in range(30):
		s.tick(0.1)
	s.key_up(KEY_ENTER)
	_check(s.state == SafetyScript.State.RUNNING, "RUNNING after 3.0 s hold")
	_check(s.quell_enabled, "quell starts ON")
	_check(s.pattern_visible, "pattern visible in RUNNING")
	_check(s.pattern_time_advances, "pattern time advances in RUNNING")
	_check_approx(s.pattern_alpha, 0.0, "pattern alpha starts at 0.0")

	s.tick(0.5)
	_check_approx(s.pattern_alpha, 0.5, "pattern alpha 0.5 after 0.5 s")
	s.tick(0.5)
	_check_approx(s.pattern_alpha, 1.0, "pattern alpha 1.0 after 1.0 s")
	s.tick(0.5)
	_check_approx(s.pattern_alpha, 1.0, "pattern alpha stays clamped at 1.0")

	# 4. Turning Quell OFF needs confirmation
	s.key_down(KEY_SPACE)
	_check(s.state == SafetyScript.State.CONFIRM_OFF, "Space enters CONFIRM_OFF")
	_check(s.pattern_visible, "pattern stays visible (frozen) in CONFIRM_OFF")
	_check(not s.pattern_time_advances, "pattern time paused in CONFIRM_OFF")
	_check(s.quell_enabled, "quell stays ON during CONFIRM_OFF")

	s.key_down(KEY_N)
	_check(s.state == SafetyScript.State.RUNNING, "N cancels CONFIRM_OFF back to RUNNING")
	_check(s.quell_enabled, "quell stays ON after cancel")
	_check(s.pattern_time_advances, "pattern time resumes after cancel")

	s.key_down(KEY_SPACE)
	_check(s.state == SafetyScript.State.CONFIRM_OFF, "Space enters CONFIRM_OFF again")
	s.key_down(KEY_Y)
	_check(s.state == SafetyScript.State.RUNNING, "Y resumes RUNNING")
	_check(not s.quell_enabled, "Y turns quell OFF")
	_check_approx(s.off_seconds_left, 10.0, "off_seconds_left starts at 10.0")

	# Space while OFF turns Quell back ON immediately (no confirmation)
	s.key_down(KEY_SPACE)
	_check(s.state == SafetyScript.State.RUNNING, "Space while OFF stays RUNNING")
	_check(s.quell_enabled, "Space while OFF turns quell ON immediately")
	_check_approx(s.off_seconds_left, 0.0, "off_seconds_left 0 when ON")

	# 5. OFF is time-limited to 10.0 s
	s.key_down(KEY_SPACE)
	s.key_down(KEY_Y)
	_check(not s.quell_enabled, "quell OFF before 10 s countdown")
	s.tick(5.0)
	_check(not s.quell_enabled, "quell still OFF at 5.0 s")
	_check_approx(s.off_seconds_left, 5.0, "5.0 s left halfway through OFF limit")
	s.tick(5.0)
	_check(s.quell_enabled, "quell auto-ON after 10.0 s")
	_check_approx(s.off_seconds_left, 0.0, "off_seconds_left 0 after auto-ON")

	# 6. Esc stops at once in RUNNING (including while OFF) and in CONFIRM_OFF
	s.key_down(KEY_SPACE)
	s.key_down(KEY_Y)
	_check(not s.quell_enabled, "quell OFF before Esc")
	s.key_down(KEY_ESCAPE)
	_check(s.state == SafetyScript.State.WARNING, "Esc in RUNNING returns to WARNING")
	_check(not s.pattern_visible, "pattern hidden after Esc")
	_check(not s.pattern_time_advances, "time stopped after Esc")
	_check(s.quell_enabled, "quell reset to ON after Esc")
	_check(not s.quit_requested, "Esc in RUNNING does not quit")

	# Re-consent, enter CONFIRM_OFF, Esc returns to WARNING
	s.key_down(KEY_ENTER)
	s.tick(3.0)
	s.key_up(KEY_ENTER)
	s.key_down(KEY_SPACE)
	_check(s.state == SafetyScript.State.CONFIRM_OFF, "in CONFIRM_OFF before Esc")
	s.key_down(KEY_ESCAPE)
	_check(s.state == SafetyScript.State.WARNING, "Esc in CONFIRM_OFF returns to WARNING")
	_check(not s.pattern_visible, "pattern hidden after Esc in CONFIRM_OFF")
	_check(s.quell_enabled, "quell ON after Esc in CONFIRM_OFF")

	# 7. Focus loss stops
	s.key_down(KEY_ENTER)
	s.tick(3.0)
	s.key_up(KEY_ENTER)
	s.key_down(KEY_SPACE)
	s.key_down(KEY_Y)
	s.focus_lost()
	_check(s.state == SafetyScript.State.WARNING, "focus_lost in RUNNING returns to WARNING")
	_check(not s.pattern_visible, "pattern hidden after focus_lost")
	_check(s.quell_enabled, "quell ON after focus_lost")
	_check(not s.quit_requested, "focus_lost does not quit")

	# Focus loss during WARNING resets hold without quitting
	s.key_down(KEY_ENTER)
	s.tick(1.5)
	s.focus_lost()
	_check(s.state == SafetyScript.State.WARNING, "focus_lost in WARNING stays WARNING")
	_check_approx(s.hold_progress, 0.0, "focus_lost resets hold_progress")
	_check(not s.quit_requested, "focus_lost in WARNING does not quit")

	# Esc in WARNING quits
	s.key_down(KEY_ESCAPE)
	_check(s.quit_requested, "Esc in WARNING requests quit")


func _test_main_scene() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	_check(packed != null, "scenes/main.tscn loads")
	if packed == null:
		return
	var scene := packed.instantiate()
	root.add_child(scene)
	for i in range(3):
		await process_frame
	_check(scene._safety.state == SafetyScript.State.WARNING, "main scene starts in WARNING")
	_check(not scene._safety.pattern_visible, "main scene pattern_visible is false on start")
	_check(scene._warning_screen != null and scene._warning_screen.visible, "warning screen is visible on start")
	if scene._viewport != null:
		_check(
			scene._viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED,
			"pattern viewport update disabled on start"
		)
	if scene._pattern != null:
		_check(not scene._pattern.visible, "pattern node not visible on start")
	if scene._filter != null:
		_check(not scene._filter.get("visible"), "filter not visible on start")
	if scene._notice != null:
		_check(not scene._notice.visible, "missing-core notice hidden on warning screen")
	scene.queue_free()
	await process_frame
