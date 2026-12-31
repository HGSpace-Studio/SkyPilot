class_name GameCam
extends Camera3D
## GameCam — 追踪 SkyAircraft 的相机。
## ORBIT:主菜单环绕展示机场;CHASE:第三人称跟随;COCKPIT/WING:座舱/翼尖视角。

enum CamMode { ORBIT, CHASE, COCKPIT, WING }

const KT_PER_MS := 1.94384

var mode: int = CamMode.ORBIT
var target: SkyAircraft
var follow_speed_lerp := 5.2

var _orbit_angle := 0.6
var _smoothed := false
var _fov_base := 70.0
var _cam_pos := Vector3.ZERO
var _cam_quat := Quaternion.IDENTITY
var _shake := 0.0
var _snap_next_frame := false


func setup(t: SkyAircraft) -> void:
	target = t
	current = true
	fov = 52.0
	near = 0.2
	far = 12000.0
	_snap_next_frame = true


func set_mode(m: int) -> void:
	if mode != m:
		mode = m
		_snap_next_frame = true


func cycle_flight_mode() -> void:
	if mode == CamMode.COCKPIT:
		set_mode(CamMode.CHASE)
	else:
		set_mode(CamMode.COCKPIT)


func _process(delta: float) -> void:
	_process_shake(delta)
	if target == null or (not target.is_inside_tree()):
		return

	match mode:
		CamMode.ORBIT:
			_orbit_angle += delta * 0.055
			var c := target.pos()
			var radius := 21.5 + sin(_orbit_angle * 0.4) * 2.5
			var height := 4.6 + sin(_orbit_angle * 0.7) * 0.9
			var desired := c + Vector3(cos(_orbit_angle) * radius, height, sin(_orbit_angle) * radius)
			global_position = desired
			look_at(c + Vector3(0, 1.9, 0), Vector3.UP)
			fov = 42.0
		CamMode.CHASE:
			_chase(delta)
		CamMode.COCKPIT:
			global_transform = target.global_transform.translated_local(Vector3(0, 0.92, -1.95))
			_update_fov(delta, target.speed_kt(), 74.0)
		CamMode.WING:
			global_transform = target.global_transform.translated_local(Vector3(3.6, 1.1, 0.3))
			look_at(target.pos() + target.forward_vec() * 3.0, Vector3.UP)
			_update_fov(delta, target.speed_kt(), 72.0)


func _chase(delta: float) -> void:
	var speed_factor := clampf(target.speed_kt() / 160.0, 0.0, 1.0)
	var offset := Vector3(0.0, 5.6 + speed_factor * 0.8, 15.0 + speed_factor * 3.0)
	var desired_pos := target.global_transform * offset
	desired_pos.y = maxf(desired_pos.y, 1.2)

	if _snap_next_frame or not _smoothed:
		_cam_pos = desired_pos
		_smoothed = true
		_snap_next_frame = false
	else:
		_cam_pos = _cam_pos.lerp(desired_pos, 1.0 - exp(-delta * follow_speed_lerp))

	# 目标朝向:略向前看,机翼坡度只带入 30%,保持地平线稳定
	var look_ahead := 16.0 + speed_factor * 14.0
	var look_point := target.pos() + target.forward_vec() * look_ahead + Vector3(0, 2.2, 0)
	var blended_up := (Vector3.UP * 0.72 + target.global_transform.basis.y.normalized() * 0.28).normalized()
	if blended_up.length() < 0.1:
		blended_up = Vector3.UP
	var desired_basis := Basis.looking_at(look_point - _cam_pos, blended_up)
	var desired_q := desired_basis.get_rotation_quaternion()
	_cam_quat = _cam_quat.slerp(desired_q, 1.0 - exp(-delta * 4.2))
	global_transform = Transform3D(Basis(_cam_quat), _cam_pos)
	_update_fov(delta, target.speed_kt(), 60.0)


func _update_fov(delta: float, speed_kt: float, base: float) -> void:
	var target_fov := base + clampf(speed_kt - 80.0, 0.0, 90.0) * 0.07
	fov = lerpf(fov, target_fov, 1.0 - exp(-delta * 4.0))


func kick_shake(strength: float) -> void:
	_shake = strength


func _process_shake(delta: float) -> void:
	if _shake > 0.01:
		h_offset = randf_range(-1, 1) * _shake
		v_offset = randf_range(-1, 1) * _shake
		_shake = lerpf(_shake, 0.0, 1.0 - exp(-delta * 5.0))
	else:
		h_offset = 0.0
		v_offset = 0.0
