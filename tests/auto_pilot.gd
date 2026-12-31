extends Node
## tests/auto_pilot.gd — 自动驾驶员:横穿 MENU→…→ENDED 全流程并打印阶段结果。
## 通过 Input.action_* 模拟真实按键,通过直接调用 GameFlow 私有方法推进 UI 阶段。

const SKY := preload("res://scripts/core/sky_aircraft.gd")

var fl: Node
var ok_all := true


func _ready() -> void:
	fl = get_tree().root.get_node_or_null("Main")
	if fl == null:
		_fail("Main scene not found")
		return
	fl.plane.crash_event.connect(func(imp: float) -> void:
		print("[AUTO][event] plane CRASHED impact=%.2f flow=%d pos=(%.0f,%.0f,%.2f) hdg=%.0f spd=%.0fkt" % [
			imp, GameState.flow, fl.plane.pos().x, fl.plane.pos().y, fl.plane.pos().z,
			fl.plane.heading_deg(), fl.plane.speed_kt()])
	)
	GameState.flow_changed.connect(func(f: int) -> void:
		print("[AUTO][event] flow -> %d" % f)
	)
	await _sleep(1.0)
	print("[AUTO] begin — stage MENU")
	if not fl.menu.visible:
		_fail("menu should be visible on boot")
	print("[AUTO] MENU PASS")
	_run()


func _run() -> void:
	# ---------- HANGAR ----------
	fl._on_menu_start()
	if not await _until(func() -> bool: return GameState.flow == GameState.Flow.HANGAR, 5.0, "enter HANGAR"):
		return
	print("[AUTO] HANGAR PASS")

	# ---------- MANUAL ----------
	fl._on_aircraft_chosen(FlightDB.get_aircraft("lark"))
	if not await _until(func() -> bool: return GameState.flow == GameState.Flow.MANUAL, 5.0, "enter MANUAL"):
		return
	if not fl.manual_panel.visible:
		_fail("manual panel should be visible")
		return
	# 重新在最新飞机实例上监听坠毁
	fl.plane.crash_event.connect(func(imp: float) -> void:
		print("[AUTO][event] plane CRASHED impact=%.2f flow=%d pos=(%.0f,%.0f,%.2f) hdg=%.0f spd=%.0fkt vel=%s" % [
			imp, GameState.flow, fl.plane.pos().x, fl.plane.pos().y, fl.plane.pos().z,
			fl.plane.heading_deg(), fl.plane.speed_kt(), str(fl.plane.body.linear_velocity)])
	)
	print("[AUTO] MANUAL PASS")

	# ---------- CHECKLIST ----------
	fl._on_callsign("CSN1024", "1024")
	if not await _until(func() -> bool: return GameState.flow == GameState.Flow.CHECKLIST, 5.0, "enter CHECKLIST"):
		return
	if not fl.checklist_panel.visible:
		_fail("checklist panel should be visible")
		return
	print("[AUTO] CHECKLIST PASS")

	# ---------- ATC ----------
	fl._on_checklist_done()
	if not await _until(func() -> bool: return GameState.flow == GameState.Flow.ATC, 5.0, "enter ATC"):
		return
	if not fl.atc_panel.visible:
		_fail("atc panel should be visible")
		return
	print("[AUTO] ATC PASS")

	# ---------- TAXI ----------
	fl.atc_panel.confirmed.emit()
	if not await _until(func() -> bool: return GameState.flow == GameState.Flow.TAXI, 5.0, "enter TAXI"):
		return
	print("[AUTO] TAXI PASS (engine warming)")
	await _sleep(2.0)
	if not fl.plane.engine_running():
		_fail("engine should be running at taxi start")
		return

	Input.action_release("throttle_up")
	Input.action_release("throttle_down")
	Input.action_release("turn_left")
	Input.action_release("turn_right")
	var taxi_ok := true
	taxi_ok = taxi_ok and await _drive_taxi()
	Input.action_release("throttle_up")
	Input.action_release("throttle_down")
	Input.action_release("turn_left")
	Input.action_release("turn_right")
	if not taxi_ok:
		return
	print("[AUTO] reached runway hold-short, TAKEOFF entered")

	# ---------- TAKEOFF ----------
	# 对正跑道
	fl.plane.reset_to(Vector3(0.0, SKY.GEAR_REST_Y, -560.0), 180.0)
	fl.plane.engine_on()
	Input.action_press("throttle_up")
	var air_time := 0.0
	while GameState.flow == GameState.Flow.TAKEOFF:
		await get_tree().physics_frame
		air_time += get_physics_process_delta_time()
		if int(air_time / 5.0) != int((air_time - get_physics_process_delta_time()) / 5.0):
			print("[AUTO][takeoff] t=%.0f pos=(%.0f,%.0f) hdg=%.0f spd=%.0fkt alt=%.0f thr=%.2f engine=%s" % [
				air_time, fl.plane.pos().x, fl.plane.pos().z, fl.plane.heading_deg(),
				fl.plane.speed_kt(), fl.plane.altitude_m(), fl.plane.throttle_now(), str(fl.plane.engine_running())])
		if air_time > 130.0:
			_fail("takeoff timeout")
			return
	Input.action_release("throttle_down")
	if not await _until(func() -> bool: return GameState.flow == GameState.Flow.AIRBORNE, 2.0, "AIRBORNE confirm"):
		return
	print("[AUTO] TAKEOFF PASS v=%.0fkt alt=%.0fm" % [fl.plane.speed_kt(), fl.plane.altitude_m()])
	# 继续保持 W 直到爬升完成
	await _sleep(3.0)
	Input.action_release("throttle_up")

	# ---------- AIRBORNE:爬升至巡航 ----------
	if not await _until(func() -> bool: return fl.plane.altitude_m() >= 220.0, 120.0, "climb to 220m"):
		return
	print("[AUTO] CLIMB PASS alt=%.0fm v=%.0fkt" % [fl.plane.altitude_m(), fl.plane.speed_kt()])
	# 收油巡航(满油门会持续上飘)
	Input.action_release("throttle_up")
	fl._throttle_target = 0.5

	# 到达 ALPHA
	var alpha_t := 0.0
	while not (fl._task in [2, 3]):
		await get_tree().physics_frame
		alpha_t += get_physics_process_delta_time()
		if int(alpha_t / 10.0) != int((alpha_t - get_physics_process_delta_time()) / 10.0):
			var p3: Vector3 = fl.plane.pos()
			print("[AUTO][alpha] t=%.0f pos=(%.0f,%.0f) hdg=%.0f spd=%.0fkt alt=%.0f task=%d thr=%.2f" % [
				alpha_t, p3.x, p3.z, fl.plane.heading_deg(), fl.plane.speed_kt(),
				fl.plane.altitude_m(), fl._task, fl.plane.throttle_now()])
		if alpha_t > 240.0:
			_fail("TIMEOUT while waiting: reach ALPHA (task RETURN/FINAL)")
			return
	print("[AUTO] ALPHA PASS (turn back)")

	# ---------- 返场掉头(压坡盘旋)----------
	Input.action_press("turn_right")
	if not await _until(func() -> bool:
		var h: float = fl.plane.heading_deg()
		return absf(wrapf(h - 360.0, -180.0, 180.0)) < 14.0
	, 150.0, "turn back to heading 360"):
		return
	Input.action_release("turn_right")
	await _sleep(2.0)
	if not fl.plane.altitude_m() > 100.0:
		_fail("altitude dropped during turnback alt=%.0f" % fl.plane.altitude_m())
		return
	print("[AUTO] TURNBACK PASS heading=%.0f" % fl.plane.heading_deg())

	# ---------- 下降与着陆(脉动俯仰 + 调功)----------
	await _approach_land()
	if not ok_all:
		return

	# ---------- ENDED ----------
	var rating := "—"
	await _until(func() -> bool:
		rating = fl._result_rating.text
		return GameState.flow == GameState.Flow.ENDED
	, 60.0, "ENDED result")
	if not ok_all:
		return
	print("[AUTO] ENDED PASS rating=%s distance=%.1fkm points=%d" % [rating, GameState.air_distance_km, GameState.mission_points])
	if rating == "D":
		_fail("landed but rated D (crash)")
		return
	print("ALL STAGES PASSED")
	get_tree().quit(0)


# ---------------- 子流程 ----------------
func _drive_taxi() -> bool:
	var wps: Array = FlightDB.TAXI_WAYPOINTS
	var idx := 0
	var elapsed := 0.0
	while GameState.flow == GameState.Flow.TAXI:
		await get_tree().physics_frame
		await get_tree().physics_frame
		elapsed += get_physics_process_delta_time() * 2.0
		if elapsed > 200.0:
			_fail("taxi timeout")
			return false
		var p: Vector3 = fl.plane.pos()
		# 前进到下一个点
		while idx < wps.size() - 1 and Vector3(p.x, 0, p.z).distance_to(wps[idx]) < 14.0:
			idx += 1
		var target: Vector3 = wps[mini(idx, wps.size() - 1)]
		var dx := target.x - p.x
		var dz := target.z - p.z
		var bearing := fposmod(rad_to_deg(atan2(dx, -dz)), 360.0)
		var err := wrapf(bearing - fl.plane.heading_deg(), -180.0, 180.0)
		# 限速 + 转向(err 为正 = 目标在右侧 → 向右转)
		var speed: float = fl.plane.speed_kt()
		if int(elapsed * 10.0) % 30 == 0:
			print("[AUTO][taxi] t=%.0f pos=(%.0f,%.0f) hdg=%.0f brg=%.0f spd=%.0fkt thr=%.2f target=(%.0f,%.0f) idx=%d" % [
				elapsed, p.x, p.z, fl.plane.heading_deg(), bearing, speed, fl.plane.throttle_now(), target.x, target.z, idx])
		if speed > 13.0:
			Input.action_press("throttle_down")
			Input.action_release("throttle_up")
		else:
			Input.action_press("throttle_up")
			Input.action_release("throttle_down")
		if err > 7.0:
			Input.action_press("turn_right")
			Input.action_release("turn_left")
		elif err < -7.0:
			Input.action_press("turn_left")
			Input.action_release("turn_right")
		else:
			Input.action_release("turn_left")
			Input.action_release("turn_right")
		# 边缘情况:偏离当前航段过远(按 prev→target 线段判定)
		var idx_now := mini(idx, wps.size() - 1)
		var prev: Vector3 = wps[maxi(idx_now - 1, 0)]
		var target_now: Vector3 = wps[idx_now]
		var ab: Vector3 = target_now - prev
		var abv: Vector3 = Vector3(p.x, 0, p.z) - prev
		var seg_len2: float = ab.length_squared()
		var seg_close: Vector3 = prev if seg_len2 < 0.01 else prev + ab * clampf(abv.dot(ab) / seg_len2, 0.0, 1.0)
		if Vector3(p.x, 0, p.z).distance_to(seg_close) > 130.0:
			_fail("taxi strayed too far from waypoints (dist=%.0f)" % Vector3(p.x, 0, p.z).distance_to(seg_close))
			return false
	return GameState.flow != GameState.Flow.TAXI


func _approach_land() -> void:
	# 进近占空比驾驶:低头=短脉冲;抬头=放手让自动改平(±1.0 权限)主导;坡度修正=短脉冲
	await _sleep(1.0)
	Input.action_release("turn_left")
	Input.action_release("turn_right")
	Input.action_release("pitch_up")
	Input.action_release("pitch_down")
	Input.action_release("throttle_up")
	fl._throttle_target = 0.25
	var t := 0.0
	var pd_until := 0.0
	var rl_until := 0.0
	var rr_until := 0.0
	var eval_at := 0.0
	var eval_r := 0.0
	while true:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if t > 300.0:
			_fail("approach timeout")
			return
		if GameState.flow == GameState.Flow.ENDED:
			print("[AUTO] ENDED during approach")
			break
		var alt: float = fl.plane.altitude_m()
		var vs: float = fl.plane.vspeed_mps()
		var speed: float = fl.plane.speed_kt()
		# 功率控制
		if alt < 25.0:
			fl._throttle_target = 0.18 if alt > 6.0 else 0.25
		elif speed > 85.0:
			fl._throttle_target = 0.0
		elif speed < 52.0:
			fl._throttle_target = 0.5
		# 中线修正:短脉冲压坡(0.35s),只在不太低时做
		var px: float = fl.plane.pos().x
		if alt > 25.0 and absf(px) > 6.0 and t >= eval_r:
			eval_r = t + 0.5
			if px < 0.0:
				rl_until = 0.0
				rr_until = t + 0.35
			else:
				rr_until = 0.0
				rl_until = t + 0.35
		var roll_cmd := 0
		if t < rr_until:
			roll_cmd = 1
		elif t < rl_until:
			roll_cmd = -1
		match roll_cmd:
			1:
				Input.action_press("turn_right")
				Input.action_release("turn_left")
			-1:
				Input.action_press("turn_left")
				Input.action_release("turn_right")
			_:
				Input.action_release("turn_left")
				Input.action_release("turn_right")
		# 姿态恢复优先:大俯仰角速率或大姿态角时一律放手
		var pr: float = fl.plane.pitch_rate()
		var fy: float = fl.plane.forward_vec().y
		var recovering := absf(pr) > 0.5 or absf(fy) > 0.38
		# 占空比俯仰:低头短脉冲;需要抬头时不按键(交给 auto-level)
		var pitch_cmd := 0
		if alt <= 8.0 and alt > 0.4 and vs < -4.5:
			pitch_cmd = 1
		elif alt > 3.0 and not recovering:
			if t < pd_until:
				pitch_cmd = -1
			elif t >= eval_at and alt > 8.0:
				eval_at = t + 0.4
				var target: float = -2.2 if alt < 30.0 else -5.0
				if vs > target + 1.2:
					pd_until = t + 0.5
		match pitch_cmd:
			-1:
				Input.action_press("pitch_down")
				Input.action_release("pitch_up")
			_:
				Input.action_release("pitch_down")
				Input.action_release("pitch_up")
		if int(t * 10.0) % 50 == 0:
			print("[AUTO][appr] t=%.0f pos=(%.0f,%.0f) alt=%.0f vs=%.1f spd=%.0fkt fy=%.2f pr=%.2f thr=%.2f" % [
				t, fl.plane.pos().x, fl.plane.pos().z, alt, vs, speed, fy, pr, fl.plane.throttle_now()])
	print("[AUTO] touchdown observed, waiting stop...")
	var t2 := 0.0
	while GameState.flow != GameState.Flow.ENDED and t2 < 90.0:
		await get_tree().physics_frame
		t2 += get_physics_process_delta_time()
	if GameState.flow != GameState.Flow.ENDED:
		_fail("did not stabilize after touchdown")
func _sleep(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _until(cond: Callable, timeout: float, what: String) -> bool:
	var t := 0.0
	while not cond.call():
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if t >= timeout:
			_fail("TIMEOUT while waiting: " + what)
			return false
	return true


func _fail(msg: String) -> void:
	ok_all = false
	print("[AUTO][FAIL] " + msg)
	get_tree().quit(1)
