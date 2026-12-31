class_name SkyAircraft
extends Node3D
## SkyAircraft — 将 simplified_flightsim 的 Aircraft(RigidBody)+ 模块组装为 SkyPilot 飞机。
## 职责:
##   1. 按 FlightDB 数据配置 Aircraft 物理参数(LiftFactor/DragFactor/Engine.PowerFactor)
##   2. 程序化搭建机身模型(驾驶舱/机翼/平尾/垂尾 + example 的活动面视觉)
##   3. 暴露导航读数(速度/高度/航向/垂直速度/燃油)与控制接口(油门/舵面/起落架/襟翼)
##   4. 坠毁爆炸(example Explosion.tscn)+ 复位 respawn()

signal crash_event(impact: float)
signal stall_event(state: bool)

const KT_PER_MS := 1.94384          # 1 m/s = 1.94 节
const GEAR_REST_Y := 1.62           # 起落架触地时机身原点离地高度
const FUEL_CAPACITY := 600.0        # 燃油总量(单位),满油约 8 分钟满油门

const AIRCRAFT_SCENE := preload("res://addons/simplified_flightsim/Aircraft/Aircraft.tscn")
const EXPLOSION_SCENE := preload("res://example/scenes/Explosion/Explosion.tscn")
const M_TANK := preload("res://addons/simplified_flightsim/aircraft_modules/EnergyContainer/EnergyContainer.tscn")
const M_ENGINE := preload("res://addons/simplified_flightsim/aircraft_modules/Engine/Engine.tscn")
const M_STEERING := preload("res://addons/simplified_flightsim/aircraft_modules/Steering/Steering.tscn")
const M_FLAPS := preload("res://addons/simplified_flightsim/aircraft_modules/Flaps/Flaps.tscn")
const M_GEAR := preload("res://addons/simplified_flightsim/aircraft_modules/LandingGear/LandingGear.tscn")
const SFX_FLAP_LOOP := preload("res://example/sfx/aircraft_modules/flaps/flap_loop.ogg")
const V_ENGINE := preload("res://example/scenes/Airplane/visuals/Engine/Engine.tscn")
const V_STEERING := preload("res://example/scenes/Airplane/visuals/Steering/Steering.tscn")
const V_FLAPS := preload("res://example/scenes/Airplane/visuals/Flaps/Flaps.tscn")
const V_GEAR := preload("res://example/scenes/Airplane/visuals/LandingGear/LandingGear.tscn")
const CRAFT_MODEL := preload("res://assets/lark.glb")

var data: Dictionary = {}
var body: Aircraft
var engine_m: AircraftModule_Engine
var steer_m: AircraftModule_Steering
var flaps_m: AircraftModule_Flaps
var gear_m: AircraftModule_LandingGear
var tank_m: AircraftModule_EnergyContainer

var _last_crash_ms := -10000


func setup(aircraft_data: Dictionary, accent: Color) -> void:
	data = aircraft_data

	body = AIRCRAFT_SCENE.instantiate()
	body.name = "Body"

	# ---- 物理参数(库假设 mass=1,重力为固定 9.8N,因此 mass 保持 1)----
	body.mass = 1.0
	body.LiftFactor = float(aircraft_data["lift_factor"])
	body.LiftPointDistance = float(aircraft_data["lift_point"])
	body.DragFactor = aircraft_data["drag_factor"]
	body.DragPointDistance = float(aircraft_data["drag_point"])
	body.AirDensity = 1.0
	body.AirTemperature = 23.0
	body.EnableTemperatureCalculations = false
	body.MaxLandingForce = 8.0
	body.GForceFactor = 1.0

	# ---- 碰撞体(中途库的 safe collider 逻辑:起落架形状 = 允许接地)----
	var hull := CollisionShape3D.new()
	hull.name = "HullShape"
	var hull_shape := BoxShape3D.new()
	hull_shape.size = Vector3(8.0, 1.0, 6.0)
	hull.shape = hull_shape
	hull.position = Vector3(0.0, 0.016, -0.22)
	body.add_child(hull)

	var gear_shape := CollisionShape3D.new()
	gear_shape.name = "GearShape"
	var gear_box := BoxShape3D.new()
	gear_box.size = Vector3(1.6, 1.4, 3.4)
	gear_shape.shape = gear_box
	gear_shape.position = Vector3(0.0, -0.872, -0.8)
	body.add_child(gear_shape)

	# ---- 模块(必须先挂到 body 上,再入树,body._ready 才会枚举到)----
	tank_m = M_TANK.instantiate()
	tank_m.name = "Tank"
	tank_m.MaxCapacity = FUEL_CAPACITY * (1.0 + 0.0)  # 加成经 bonus_fuel 折算为更省油,不加容量
	engine_m = M_ENGINE.instantiate()
	engine_m.name = "EngineModule"
	engine_m.PowerFactor = float(aircraft_data["power_factor"])
	engine_m.FuelRate = float(aircraft_data["fuel_rate"])
	steer_m = M_STEERING.instantiate()
	steer_m.name = "SteeringModule"
	steer_m.PowerFactor = 1.0
	steer_m.XPointDistance = 1.0
	steer_m.YPointDistance = 0.5
	steer_m.ZPointDistance = 1.0
	flaps_m = M_FLAPS.instantiate()
	flaps_m.name = "FlapsModule"
	flaps_m.FlapSoundLoop = SFX_FLAP_LOOP
	gear_m = M_GEAR.instantiate()
	gear_m.name = "GearModule"
	gear_m.GearCollisionShape = NodePath("../GearShape")
	gear_m.InitialState = 1  # DEPLOYED
	for m in [tank_m, engine_m, steer_m, flaps_m, gear_m]:
		body.add_child(m)

	# ---- 机身模型 ----
	var model := _build_model(Color(aircraft_data["livery"]), accent)
	body.add_child(model)

	# ---- 活动面视觉的信号连接(与 example 一致)----
	var mv_engine := model.get_node("MovingParts/Engine")
	var mv_steer := model.get_node("MovingParts/Steering")
	var mv_flaps := model.get_node("MovingParts/Flaps")
	var mv_gear := model.get_node("MovingParts/LandingGear")
	engine_m.connect("update_interface", Callable(mv_engine, "_on_Engine_update_interface"))
	steer_m.connect("update_interface", Callable(mv_steer, "_on_Steering_update_interface"))
	flaps_m.connect("update_interface", Callable(mv_flaps, "_on_Flaps_update_interface"))
	gear_m.connect("update_interface", Callable(mv_gear, "_on_LandingGear_update_interface"))

	# ---- 事件转发 ----
	body.connect("crashed", Callable(self, "_on_body_crashed"))
	body.connect("stall_changed", Callable(self, "_on_body_stall"))

	# 最后才把 body 加入场景树(保证模块已在 body 里)
	add_child(body)


func _ready() -> void:
	pass


# ================= 控制接口 =================
func engine_on() -> void:
	if not engine_m.is_engine_working:
		engine_m.engine_start()


func engine_off() -> void:
	if engine_m.is_engine_working:
		engine_m.engine_stop()


func set_throttle(v: float) -> void:
	engine_m.engine_set_power(clampf(v, 0.0, 1.0))


func throttle_now() -> float:
	return engine_m.current_power


func engine_running() -> bool:
	return engine_m.is_engine_working


func set_flaps(v: float) -> void:
	flaps_m.flap_set_position(clampf(v, 0.0, 1.0))


func flaps_now() -> float:
	return flaps_m.flap_position


func flaps_target() -> float:
	return flaps_m.target_flap_position


func gear_up() -> void:
	if gear_m.is_deployed or gear_m.is_deploying:
		gear_m.stow()
	if _gear_visual != null:
		_gear_visual.visible = false


func gear_down() -> void:
	if not gear_m.is_deployed or gear_m.is_deploying or gear_m.is_stowing:
		gear_m.deploy()
	if _gear_visual != null:
		_gear_visual.visible = true


func gear_down_now() -> bool:
	return gear_m.is_deployed


## 俯仰:+1 = 抬头
func steer_pitch(v: float) -> void:
	steer_m.set_x(clampf(v, -1.0, 1.0))


## 偏航:+1 = 机头向左
func steer_yaw(v: float) -> void:
	steer_m.set_y(clampf(v, -1.0, 1.0))


## 滚转:+1 = 向右压坡
func steer_roll(v: float) -> void:
	steer_m.set_z(clampf(v, -1.0, 1.0))


func zero_surfaces() -> void:
	steer_m.set_x(0.0)
	steer_m.set_y(0.0)
	steer_m.set_z(0.0)


# ================= 导航读数 =================
func speed_kt() -> float:
	return body.air_velocity * KT_PER_MS


func forward_kt() -> float:
	return body.forward_air_speed * KT_PER_MS


func altitude_m() -> float:
	return body.local_altitude


func vspeed_mps() -> float:
	return body.linear_velocity.y


func pos() -> Vector3:
	return body.global_position


## 磁航向:0=北(-Z),90=东(+X),180=南(+Z),270=西(-X)
func heading_deg() -> float:
	var f := -body.global_transform.basis.z
	return fposmod(rad_to_deg(atan2(f.x, -f.z)), 360.0)


func fuel_pct() -> float:
	if tank_m.MaxCapacity <= 0.0:
		return 0.0
	return tank_m.current_level / tank_m.MaxCapacity


func is_on_ground() -> bool:
	return body.is_safe_touching and not body.is_unsafe_touching


func is_stalled() -> bool:
	return body.is_stalled


func is_engine_ok() -> bool:
	return engine_m.is_engine_working


## 机身水平方向单位向量
func forward_vec() -> Vector3:
	return -body.global_transform.basis.z


## 机身右翼方向单位向量
func right_vec() -> Vector3:
	return body.global_transform.basis.x


## 绕机体 X 轴的角速率(俯仰速率,抬头为正)
func pitch_rate() -> float:
	return body.angular_velocity.dot(body.global_transform.basis.x)


## 绕机体 Z 轴的角速率(滚转速率,右压为正)
func roll_rate() -> float:
	return body.angular_velocity.dot(body.global_transform.basis.z)


# ================= 复位 / 坠毁 =================
func reset_to(world_pos: Vector3, heading: float) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(-heading))
	body.freeze = true
	body.global_transform = Transform3D(b, world_pos)
	body.linear_velocity = Vector3.ZERO
	body.angular_velocity = Vector3.ZERO
	body.sleeping = false
	body.freeze = false
	zero_surfaces()


func respawn(start_pos: Vector3, heading: float) -> void:
	body.visible = true
	tank_m.current_level = tank_m.MaxCapacity
	if not gear_m.is_deployed:
		gear_m.deploy()
	reset_to(start_pos, heading)


func explode_and_hide() -> void:
	if Time.get_ticks_msec() - _last_crash_ms < 2500:
		return
	_last_crash_ms = Time.get_ticks_msec()
	body.visible = false
	body.freeze = true
	body.linear_velocity = Vector3.ZERO
	body.angular_velocity = Vector3.ZERO
	zero_surfaces()
	var ex := EXPLOSION_SCENE.instantiate()
	add_child(ex)
	ex.global_transform.origin = body.global_transform.origin
	ex.explode()


# ================= 内部 =================
func _on_body_crashed(impact: float) -> void:
	crash_event.emit(impact)


func _on_body_stall(state: bool) -> void:
	stall_event.emit(state)


# ------------------------------------------------------------------
# 程序化机身模型(坐标沿用 example 飞机布局:机头朝 -Z)
# ------------------------------------------------------------------
func _build_model(base: Color, accent: Color) -> Node3D:
	var model := Node3D.new()
	model.name = "Model"

	var visual := CRAFT_MODEL.instantiate()
	visual.name = "Visual"
	model.add_child(visual)
	_tint_visual(visual, base, accent)
	_gear_visual = visual.find_child("GearVisual", true, false) as Node3D
	if _gear_visual != null:
		_gear_visual.visible = true

	var moving := Node3D.new()
	moving.name = "MovingParts"
	model.add_child(moving)
	var v_engine := V_ENGINE.instantiate()
	v_engine.name = "Engine"
	v_engine.position = Vector3(0, 0, 2.61)
	moving.add_child(v_engine)
	var v_steer := V_STEERING.instantiate()
	v_steer.name = "Steering"
	moving.add_child(v_steer)
	var v_flaps := V_FLAPS.instantiate()
	v_flaps.name = "Flaps"
	moving.add_child(v_flaps)
	var v_gear := V_GEAR.instantiate()
	v_gear.name = "LandingGear"
	moving.add_child(v_gear)

	# 航行灯(夜间点亮:左红/右绿/尾白)
	_nav_mats.clear()
	_nav_sphere(model, Color(1.0, 0.15, 0.15), Vector3(-4.08, 0.24, 0.66))
	_nav_sphere(model, Color(0.2, 1.0, 0.35), Vector3(4.08, 0.24, 0.66))
	_nav_sphere(model, Color(1.0, 1.0, 1.0), Vector3(0, 1.78, 4.98))
	return model


func _tint_visual(node: Node, base: Color, accent: Color) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var mesh := mi.mesh
		if mesh != null:
			for i in mesh.get_surface_count():
				var mat := mesh.surface_get_material(i)
				if mat is StandardMaterial3D:
					var sname := str(mat.resource_name)
					if sname == "Livery" or sname == "Accent":
						var dup := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
						dup.albedo_color = base if sname == "Livery" else accent
						dup.metallic = 0.32
						dup.roughness = 0.34
						mi.set_surface_override_material(i, dup)
	for c in node.get_children():
		_tint_visual(c, base, accent)


var _nav_mats: Array[StandardMaterial3D] = []
var _gear_visual: Node3D

func _nav_sphere(parent: Node3D, color: Color, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = 0.17
	m.height = 0.34
	mi.mesh = m
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.0
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	_nav_mats.append(mat)


func apply_brake(delta: float, strength := 3.5) -> void:
	if body == null:
		return
	if not is_on_ground():
		return
	var k := clampf(1.0 - delta * strength, 0.0, 1.0)
	var v := body.linear_velocity
	body.linear_velocity = Vector3(v.x * k, v.y, v.z * k)


func set_night_lights(on: bool) -> void:
	for mat in _nav_mats:
		mat.emission_energy_multiplier = 3.0 if on else 0.0


func _flat_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.62
	m.metallic = 0.18
	return m


func _box_mesh(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func _capsule_mesh(radius: float, height: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = radius
	c.height = height
	return c


func _cyl_mesh(radius: float, height: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = height
	return c


func _add_mesh(parent: Node3D, mesh: Mesh, mat: Material, basis: Basis, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = Transform3D(basis, pos)
	parent.add_child(mi)
	return mi
