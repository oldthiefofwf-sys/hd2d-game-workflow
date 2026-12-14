extends Node
## Autoplayer skeleton. Register as an autoload; it only activates with `-- --autotest`.
## Run muted and in the background:
##   godot --audio-driver Dummy --path . -- --autotest [--quick]
## Then read the log (STUCK lines, state checkpoints, COMPLETE) and look at the screenshots.
##
## Adapt the four hooks at the bottom (world(), world_idle(), in_battle(), battle_step()) to your game.

var shots_dir := ""
var _t0 := 0
var stuck_count := 0


func _ready() -> void:
	if not "--autotest" in OS.get_cmdline_user_args():
		queue_free()
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), true)
	Engine.time_scale = 2.5
	_t0 = Time.get_ticks_msec()
	shots_dir = ProjectSettings.globalize_path("res://").path_join("../autotest_shots")
	DirAccess.make_dir_recursive_absolute(shots_dir)
	get_tree().create_timer(1500.0, true, false, true).timeout.connect(func():
		note("HARD TIMEOUT")
		get_tree().quit(2))
	_run.call_deferred()


func note(s: String) -> void:
	print("[AUTOTEST %6.1fs] %s" % [(Time.get_ticks_msec() - _t0) / 1000.0, s])


func tap(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame
	var r := InputEventAction.new()
	r.action = action
	Input.parse_input_event(r)
	await get_tree().process_frame


func wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func until(cond: Callable, timeout := 120.0) -> bool:
	var t := 0.0
	while not cond.call():
		await get_tree().process_frame
		t += get_process_delta_time() / Engine.time_scale
		if t > timeout:
			note("TIMEOUT waiting")
			return false
	return true


func shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shots_dir.path_join(shot_name + ".png"))
	note("shot " + shot_name)


func release_moves() -> void:
	for a in ["move_left", "move_right", "move_up", "move_down", "run"]:
		Input.action_release(a)


## Steer toward a point; wait out events; report and teleport when stuck.
func walk_to(target: Vector3, tol := 0.6, timeout := 40.0) -> bool:
	var t := 0.0
	var stuck := 0.0
	var last := Vector3.INF
	while true:
		var w = world()
		if w == null:
			release_moves()
			return false
		if not world_idle():
			release_moves()
			await get_tree().process_frame
			last = Vector3.INF
			continue
		var p: Vector3 = w.player.position
		var d := Vector2(target.x - p.x, target.z - p.z)
		if d.length() < tol:
			release_moves()
			return true
		var dir := d.normalized()
		Input.action_press("run")
		Input.action_press("move_right", maxf(dir.x, 0.0))
		Input.action_press("move_left", maxf(-dir.x, 0.0))
		Input.action_press("move_down", maxf(dir.y, 0.0))
		Input.action_press("move_up", maxf(-dir.y, 0.0))
		await get_tree().physics_frame
		var dt := get_physics_process_delta_time()
		t += dt
		stuck = stuck + dt if last != Vector3.INF and p.distance_to(last) < 0.002 else 0.0
		last = p
		if stuck > 1.2 or t > timeout:
			note("STUCK at %s going to %s" % [p, target])
			release_moves()
			w.player.position = Vector3(target.x, 0, target.z)
			return false
	return false


func go(points: Array) -> void:
	for pt in points:
		if not await walk_to(pt):
			stuck_count += 1
		await until(world_idle, 900)


## Approach the last point tightly (interaction radii are small), then interact.
func talk_at(points: Array) -> void:
	await go(points.slice(0, points.size() - 1))
	if not await walk_to(points[-1], 0.25):
		stuck_count += 1
	await until(world_idle, 900)
	await tap("interact")
	await wait(0.3)
	await until(world_idle, 90)


var _tap_cd := 0.0


func _process(delta: float) -> void:
	# Auto-advance dialogue and drive battles while the script below is waiting.
	_tap_cd -= delta
	if dialogue_active() and _tap_cd <= 0.0:
		_tap_cd = 0.1
		tap("interact")
	if in_battle():
		battle_step()


func _run() -> void:
	await until(func(): return world() != null, 60)
	await until(world_idle, 60)
	await shot("01_start")
	# ── Your route: waypoints, conversations, chests, checkpoints ──
	# await talk_at([Vector3(2, 0, 3), Vector3(1.8, 0, 2.9)])
	# note("quest state: %s" % GameState.quests)
	# await go([Vector3(20, 0, 1), Vector3(40, 0, 1)])
	# await shot("02_field")
	note("COMPLETE stuck=%d" % stuck_count)
	get_tree().quit()


# ── Hooks to adapt ──

func world():
	return get_tree().current_scene          # return your world/map node (with .player)


func world_idle() -> bool:
	return world() != null and not dialogue_active() and not in_battle()


func dialogue_active() -> bool:
	return false


func in_battle() -> bool:
	return false


func battle_step() -> void:
	pass                                     # pick skills/items when a command menu is waiting
