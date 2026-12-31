extends Node
## tests/probe_pitch_body.gd — 探针主体:分三段测量俯仰响应。

const SKY := preload("res://scripts/core/sky_aircraft.gd")

var plane: SkyAircraft
var phase := 0
var t := 0.0


func _ready() -> void:
	var fl: Node = get_tree().root.get_node("Main")
	plane = fl.plane
	await get_tree().create_timer(0.5).timeout
	# 空中平飞初始条件:40 m/s 朝南,高度 300
	plane.body.freeze = true
	plane.body.global_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(0, 300, 0))
	plane.body.linear_velocity = Vector3(0, 0, 40)   # 朝 +Z(南)
	plane.body.angular_velocity = Vector3.ZERO
	plane.body.freeze = false
	plane.engine_on()
	plane.set_throttle(0.6)
	print("[probe] phase 0: free flight, no input (natural stability)")
	t = 0.0
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	t += delta
	if phase == 0 and t > 3.0:
		phase = 1
		t = 0.0
		plane.steer_pitch(+1.0)
		print("[probe] phase 1: set_x(+1.0) for 1.5s")
	elif phase == 1 and t > 1.5:
		phase = 2
		t = 0.0
		plane.steer_pitch(-1.0)
		print("[probe] phase 2: set_x(-1.0) for 1.5s")
	elif phase == 2 and t > 1.5:
		phase = 3
		t = 0.0
		plane.steer_pitch(0.0)
		print("[probe] phase 3: released, observe")
	elif phase == 3 and t > 3.0:
		print("[probe] done")
		set_physics_process(false)
		get_tree().quit(0)
		return
	if int(t * 10.0) % 5 == 0:
		var fwd := plane.forward_vec()
		print("[probe] ph=%d t=%.1f pitch_angle=%.1fdeg pitch_rate=%.2f fAS=%.0f alt=%.0f" % [
			phase, t, rad_to_deg(asin(clampf(fwd.y, -1, 1))), plane.pitch_rate(),
			plane.body.forward_air_speed, plane.altitude_m()])
