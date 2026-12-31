extends Node3D
## GameFlow — 主场景总控:程序化世界 + 流程状态机 + 输入处理 + 评分结算。
## 状态:MENU → HANGAR → MANUAL → CHECKLIST → ATC → TAXI → TAKEOFF → AIRBORNE → ENDED

enum FlightTask { CLIMB, ALPHA, RETURN, FINAL }

const KT_PER_MS := 1.94384
const ALIGN_HEADING_DEG := 180.0
const HOLD_POS := Vector3(0, 0, -570)           # 跑道入口对正点(与 TAXI_WAYPOINTS 末点一致)
const RUNWAY_Z_START := -600.0
const RUNWAY_Z_END := 600.0
const ALPHA_POS := Vector3(0, 0, 1800)
const CLIMB_TARGET_M := 260.0
const THRESHOLD_SOUTH := Vector3(0, 0, 600)    # 从南面返场进近的接地区(z=+600 端)

# ---------- 场景对象 ----------
var plane: SkyAircraft
var cam: GameCam
var minimap: MapCanvas
var hud: FlightHUD

var ui_root: Control
var menu: MainMenu
var world_map: WorldMapPanel
var hangar_panel: HangarPanel
var manual_panel: ManualPanel
var checklist_panel: ChecklistPanel
var atc_panel: AtcPanel
var captain_panel: CaptainPanel
var log_panel: LogPanel
var options_panel: OptionsPanel
var pause_menu: PauseMenu
var tutorial_panel: TutorialPanel

# ---------- 世界内部引用 ----------
var _sun: DirectionalLight3D
var _env: Environment
var _sky_mat: ProceduralSkyMaterial
var _ground_pm: PhysicsMaterial
var _runway_light_mat: StandardMaterial3D
var _taxi_line_mat: StandardMaterial3D
var _cloud_mats: Array[ShaderMaterial] = []

# ---------- 飞行状态 ----------
var _task: int = FlightTask.CLIMB
var _throttle_target := 0.0
var _accel_est := 2.2
var _prev_ground_speed := 0.0
var _not_aligned_msg_cooldown := 0.0
var _go_around_timer := 0.0
var _stall_announce_cooldown := 0.0
var _big_map := false
var _task_done_hint_timer := 0.0
var _touchdown: Dictionary = {}
var _was_on_ground := true
var _tutorial_idx := -1


# =====================================================================
# 建造
# =====================================================================
func _ready() -> void:
	_setup_inputs()
	UiKit.set_mode(GameState.theme_mode())
	_build_world()
	var start_ac: Dictionary = GameState.selected_aircraft
	if start_ac.is_empty():
		start_ac = FlightDB.get_aircraft("lark")
	_spawn_plane(start_ac, false)
	cam = GameCam.new()
	add_child(cam)
	cam.setup(plane)
	_build_ui()
	_apply_env(1)
	_enter_flow(GameState.Flow.MENU)


func _setup_inputs() -> void:
	_bind_key("toggle_view", KEY_F1)
	_bind_key("gear_toggle", KEY_Q)
	_bind_key("map_toggle", KEY_E)
	_bind_key("steer_left", KEY_LEFT)
	_bind_key("steer_right", KEY_RIGHT)


func _bind_key(action: String, keycode: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	InputMap.action_erase_events(action)
	var ev := InputEventKey.new()
	ev.keycode = keycode
	ev.physical_keycode = keycode
	InputMap.action_add_event(action, ev)


func _build_world() -> void:
	# --- 天空与光 ---
	var we := WorldEnvironment.new()
	_env = Environment.new()
	_sky_mat = ProceduralSkyMaterial.new()
	_sky_mat.sky_top_color = Color(0.10, 0.28, 0.62)
	_sky_mat.sky_horizon_color = Color(0.62, 0.78, 0.92)
	_sky_mat.ground_horizon_color = Color(0.52, 0.60, 0.68)
	_sky_mat.ground_bottom_color = Color(0.16, 0.22, 0.16)
	_sky_mat.sun_angle_max = 18.0
	_sky_mat.sky_energy_multiplier = 1.0
	_sky_mat.ground_energy_multiplier = 0.6
	_sky_mat.sun_curve = 0.12
	var sky := Sky.new()
	sky.sky_material = _sky_mat
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	_env.ambient_light_sky_contribution = 1.0
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.tonemap_exposure = 0.95
	_env.background_energy_multiplier = 1.0
	_env.glow_enabled = true
	_env.glow_intensity = 0.55
	_env.glow_bloom = 0.06
	_env.fog_enabled = true
	_env.fog_light_color = Color(0.66, 0.76, 0.88)
	_env.fog_density = 0.00018
	_env.fog_aerial_perspective = 0.4
	_env.adjustment_enabled = true
	_env.adjustment_saturation = 1.10
	_env.adjustment_contrast = 1.02
	we.environment = _env
	add_child(we)

	# --- 云层(两层半透明程序化云) ---
	var cloud_shader := load("res://assets/clouds.gdshader") as Shader
	for layer in [[175.0, 0.92], [300.0, 0.70], [470.0, 0.45]]:
		var cmat := ShaderMaterial.new()
		cmat.shader = cloud_shader
		cmat.set_shader_parameter("density", layer[1])
		var cmesh := PlaneMesh.new()
		cmesh.size = Vector2(12000, 12000)
		var clouds := MeshInstance3D.new()
		clouds.mesh = cmesh
		clouds.material_override = cmat
		clouds.position = Vector3(0, layer[0], 400)
		clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(clouds)
		_cloud_mats.append(cmat)

	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-38, 35, 0)
	_sun.light_energy = 1.35
	_sun.light_color = Color(1.0, 0.96, 0.90)
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 700.0
	_sun.shadow_blur = 1.4
	add_child(_sun)

	# --- 地面(带噪声草皮) ---
	_ground_pm = PhysicsMaterial.new()
	_ground_pm.friction = 0.55
	_ground_pm.bounce = 0.0
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	ground.physics_material_override = _ground_pm
	var ground_shape := CollisionShape3D.new()
	var gshape := BoxShape3D.new()
	gshape.size = Vector3(3600, 2, 4200)
	ground_shape.shape = gshape
	ground_shape.position = Vector3(0, -1.0, 400)
	ground.add_child(ground_shape)
	var ground_mesh := MeshInstance3D.new()
	var gmesh := PlaneMesh.new()
	gmesh.size = Vector2(4200, 4800)
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.26, 0.40, 0.21)
	gmat.roughness = 1.0
	var noise := FastNoiseLite.new()
	noise.seed = 11
	noise.frequency = 0.012
	noise.fractal_octaves = 3
	var ntex := NoiseTexture2D.new()
	ntex.width = 256
	ntex.height = 256
	ntex.seamless = true
	ntex.noise = noise
	var gramp := Gradient.new()
	gramp.colors = PackedColorArray([Color(0.70, 0.70, 0.70), Color(1, 1, 1)])
	ntex.color_ramp = gramp
	gmat.albedo_texture = ntex
	gmat.uv1_scale = Vector3(90, 90, 1)
	ground_mesh.mesh = gmesh
	ground_mesh.material_override = gmat
	ground_mesh.position = Vector3(0, -0.02, 400)
	ground.add_child(ground_mesh)
	add_child(ground)

	# --- 停机坪混凝土 ---
	var apron := MeshInstance3D.new()
	var apm := PlaneMesh.new()
	apm.size = Vector2(220, 300)
	var amat := StandardMaterial3D.new()
	amat.albedo_color = Color(0.34, 0.36, 0.38)
	amat.roughness = 0.92
	var anois := FastNoiseLite.new()
	anois.seed = 21
	anois.frequency = 0.04
	var atex := NoiseTexture2D.new()
	atex.width = 256
	atex.height = 256
	atex.seamless = true
	atex.noise = anois
	var aramp := Gradient.new()
	aramp.colors = PackedColorArray([Color(0.86, 0.86, 0.86), Color(1, 1, 1)])
	atex.color_ramp = aramp
	amat.albedo_texture = atex
	amat.uv1_scale = Vector3(30, 30, 1)
	apron.mesh = apm
	apron.material_override = amat
	apron.position = Vector3(-72, 0.005, 45)
	add_child(apron)

	# --- 跑道 18/36 ---
	var runway := StaticBody3D.new()
	runway.name = "Runway18"
	runway.physics_material_override = _ground_pm
	var rw := FlightDB.RUNWAY
	var rw_len := float(rw["z_to"]) - float(rw["z_from"])
	var rw_cz := (float(rw["z_to"]) + float(rw["z_from"])) * 0.5
	var rshape := CollisionShape3D.new()
	var rbox := BoxShape3D.new()
	rbox.size = Vector3(float(rw["width"]), 0.08, rw_len)
	rshape.shape = rbox
	rshape.position = Vector3(0, -0.04, rw_cz)
	runway.add_child(rshape)
	var rmesh := MeshInstance3D.new()
	var rboxm := BoxMesh.new()
	rboxm.size = Vector3(float(rw["width"]), 0.08, rw_len)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.23, 0.24, 0.26)
	rmat.roughness = 0.95
	var rnoise := FastNoiseLite.new()
	rnoise.seed = 33
	rnoise.frequency = 0.06
	var rtex := NoiseTexture2D.new()
	rtex.width = 256
	rtex.height = 256
	rtex.seamless = true
	rtex.noise = rnoise
	var rramp := Gradient.new()
	rramp.colors = PackedColorArray([Color(0.80, 0.80, 0.80), Color(1, 1, 1)])
	rtex.color_ramp = rramp
	rmat.albedo_texture = rtex
	rmat.uv1_scale = Vector3(6, 40, 1)
	rmesh.mesh = rboxm
	rmesh.material_override = rmat
	rmesh.position = rshape.position
	runway.add_child(rmesh)
	add_child(runway)

	# --- 跑道标线(单个 MultiMesh,减少 draw call) ---
	var marks: Array[Vector4] = []
	# 中线虚线
	for i in range(30):
		marks.append(Vector4(0.0, -560.0 + i * 40.0, 1.2, 22.0))
	# 两端入口条
	for i in range(8):
		var mx := -11.9 + i * 3.4
		marks.append(Vector4(mx, -576.0, 1.8, 30.0))
		marks.append(Vector4(mx, 576.0, 1.8, 30.0))
	# 瞄准点
	for side in [-1.0, 1.0]:
		marks.append(Vector4(side * 6.0, -480.0, 4.0, 34.0))
		marks.append(Vector4(side * 6.0, 480.0, 4.0, 34.0))
	# 接地带
	for i in range(3):
		for side in [-1.0, 1.0]:
			marks.append(Vector4(side * 7.5, -360.0 - i * 60.0, 2.4, 18.0))
			marks.append(Vector4(side * 7.5, 360.0 + i * 60.0, 2.4, 18.0))
	# 跑道边线
	for side in [-1.0, 1.0]:
		marks.append(Vector4(side * 14.3, 0.0, 0.55, 1180.0))
	var mark_mat := StandardMaterial3D.new()
	mark_mat.albedo_color = Color(0.90, 0.92, 0.88)
	mark_mat.roughness = 0.75
	var mark_node := _multimesh_boxes("RunwayMarks", marks, mark_mat, 0.075)
	mark_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mark_node)

	# 跑道边灯(夜间点亮)
	_runway_light_mat = StandardMaterial3D.new()
	_runway_light_mat.albedo_color = Color(0.85, 0.85, 0.75)
	_runway_light_mat.emission_enabled = true
	_runway_light_mat.emission = Color(1.0, 0.86, 0.5)
	_runway_light_mat.emission_energy_multiplier = 0.0
	var lights: Array[Vector4] = []
	for side in [-1.0, 1.0]:
		for i in range(16):
			lights.append(Vector4(side * 16.0, -580.0 + i * 77.0, 0.45, 0.45))
	# 进近灯(18 号跑道北侧)
	for i in range(14):
		lights.append(Vector4(0.0, -900.0 + i * 24.0, 0.4, 0.4))
	add_child(_multimesh_boxes("RunwayLights", lights, _runway_light_mat, 0.16, true))

	# 跑道号地面标字
	_ground_label("18", Vector3(0, 0.08, -570))
	_ground_label("36", Vector3(0, 0.08, 570))

	# --- 滑行道 ---
	var wps := FlightDB.TAXI_WAYPOINTS
	var taxi_surface: Array[Transform3D] = []
	var taxi_line: Array[Transform3D] = []
	for i in range(wps.size() - 1):
		var a := wps[i]
		var b := wps[i + 1]
		var seg := a.distance_to(b)
		if seg < 0.5:
			continue
		var mid := (a + b) * 0.5
		var dir := (b - a).normalized()
		var axis_z := Vector3(dir.z, 0, -dir.x)
		var basis := Basis(dir, Vector3.UP, axis_z).orthonormalized()
		taxi_surface.append(_box_instance(basis, mid + Vector3(0, 0.01, 0), Vector3(seg, 0.06, 10.0)))
		taxi_line.append(_box_instance(basis, mid + Vector3(0, 0.035, 0), Vector3(seg, 0.02, 0.55)))
	var taxi_mat := StandardMaterial3D.new()
	taxi_mat.albedo_color = Color(0.26, 0.28, 0.30)
	taxi_mat.roughness = 0.9
	add_child(_multimesh_raw("TaxiSurface", taxi_surface, taxi_mat))
	_taxi_line_mat = StandardMaterial3D.new()
	_taxi_line_mat.albedo_color = Color(0.45, 0.85, 1.0)
	_taxi_line_mat.emission_enabled = true
	_taxi_line_mat.emission = Color(0.35, 0.75, 1.0)
	_taxi_line_mat.emission_energy_multiplier = 0.35
	add_child(_multimesh_raw("TaxiLine", taxi_line, _taxi_line_mat))

	# --- 建筑碰撞(外观由 Blender 资产提供) ---
	for b in FlightDB.MAP_BUILDINGS:
		var kind := str(b["kind"])
		var h := 22.0 if kind == "tower" else (14.0 if kind == "terminal" else 10.0)
		var size := Vector3(float(b["w"]), h, float(b["d"]))
		var body := StaticBody3D.new()
		var shp := CollisionShape3D.new()
		var bshape := BoxShape3D.new()
		bshape.size = size
		shp.shape = bshape
		shp.position = Vector3(0, h * 0.5, 0)
		body.add_child(shp)
		body.position = Vector3(float(b["x"]), 0, float(b["z"]))
		add_child(body)

	# --- 机场建筑资产 ---
	if ResourceLoader.exists("res://assets/airport.glb"):
		var scene := load("res://assets/airport.glb") as PackedScene
		if scene != null:
			var airport := scene.instantiate()
			airport.name = "AirportVisuals"
			add_child(airport)

	# ALPHA 航点信标(一对发光柱)
	for sx in [-60.0, 60.0]:
		var beacon := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 1.2
		c.bottom_radius = 1.6
		c.height = 30.0
		var cmat := StandardMaterial3D.new()
		cmat.albedo_color = Color(0.95, 0.85, 0.3)
		cmat.emission_enabled = true
		cmat.emission = Color(0.9, 0.75, 0.2)
		cmat.emission_energy_multiplier = 0.6
		beacon.mesh = c
		beacon.material_override = cmat
		beacon.position = Vector3(sx, 15, ALPHA_POS.z)
		add_child(beacon)


func _box_instance(basis: Basis, pos: Vector3, size: Vector3) -> Transform3D:
	var b := basis.scaled(size)
	return Transform3D(b, pos)


func _multimesh_boxes(node_name: String, boxes: Array[Vector4], mat: Material, y := 0.02,
		emissive := false) -> MultiMeshInstance3D:
	var xforms: Array[Transform3D] = []
	for v in boxes:
		var b := Basis.IDENTITY.scaled(Vector3(v.z, 1.0, v.w))
		xforms.append(Transform3D(b, Vector3(v.x, y, v.y)))
	return _multimesh_raw(node_name, xforms, mat, emissive)


func _multimesh_raw(node_name: String, xforms: Array[Transform3D], mat: Material,
		emissive := false) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var unit := BoxMesh.new()
	unit.size = Vector3(1, 0.02, 1)
	mm.mesh = unit
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mmi


func _ground_label(txt: String, wpos: Vector3) -> void:
	var l := Label3D.new()
	l.text = txt
	l.font_size = 420
	l.pixel_size = 0.01
	l.modulate = Color(0.92, 0.95, 1.0)
	l.outline_size = 40
	l.rotation_degrees = Vector3(-90, 0, 180)
	l.position = wpos
	add_child(l)


## 生成/重建飞机(选机、更换机长皮肤均可触发)
func _spawn_plane(aircraft_data: Dictionary, place_at_apron := true) -> void:
	if is_instance_valid(plane):
		plane.queue_free()
	plane = SkyAircraft.new()
	plane.name = "PlayerPlane"
	var cap := Color(GameState.current_captain().get("color", Color.WHITE))
	plane.setup(aircraft_data, cap)
	add_child(plane)
	plane.crash_event.connect(_on_plane_crash)
	plane.stall_event.connect(_on_plane_stall)
	plane.body.parked.connect(_on_plane_parked)
	if place_at_apron:
		var p := FlightDB.START_POS
		plane.reset_to(Vector3(p.x, SkyAircraft.GEAR_REST_Y, p.z), FlightDB.START_HEADING_DEG)
		plane.engine_off()
		plane.set_flaps(0.0)
		plane.gear_down()
	if cam != null:
		cam.setup(plane)
	if hud != null:
		hud.plane = plane
	if minimap != null:
		minimap.set_plane(plane)


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "UILayer"
	add_child(layer)
	ui_root = Control.new()
	ui_root.name = "UIRoot"
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui_root)
	_fit_ui_root()
	if not get_viewport().size_changed.is_connected(_resize_ui):
		get_viewport().size_changed.connect(_resize_ui)

	# ---- 全屏页面:首页 / 世界地图 ----
	menu = MainMenu.new()
	ui_root.add_child(menu)
	menu.setup()
	_fit_panel(menu)
	menu.start_flight.connect(_on_menu_start)
	_connect_shell(menu.shell)
	menu.hide()

	world_map = WorldMapPanel.new()
	ui_root.add_child(world_map)
	world_map.setup()
	_fit_panel(world_map)
	world_map.fly_requested.connect(_on_world_fly)
	world_map.aircraft_requested.connect(_open_hangar)
	world_map.manual_requested.connect(func() -> void: _enter_flow(GameState.Flow.MANUAL))
	world_map.conditions_changed.connect(_on_conditions_changed)
	_connect_shell(world_map.shell)
	world_map.hide()

	# ---- 飞行 HUD ----
	minimap = MapCanvas.new()
	minimap.name = "BigMap"
	minimap.set_plane(plane)
	minimap.show_close_hint = true
	minimap.visible = false
	ui_root.add_child(minimap)

	hud = FlightHUD.new()
	hud.name = "HUD"
	ui_root.add_child(hud)
	hud.setup(plane, self)
	_fit_panel(hud)
	hud.show_hud = false

	tutorial_panel = TutorialPanel.new()
	ui_root.add_child(tutorial_panel)
	tutorial_panel.setup()
	tutorial_panel.skip_requested.connect(func() -> void:
		GameState.mark_tutorial_done()
		tutorial_panel.hide()
	)
	tutorial_panel.hide()

	# ---- 覆盖层 ----
	captain_panel = CaptainPanel.new()
	ui_root.add_child(captain_panel)
	captain_panel.setup()
	_fit_panel(captain_panel)
	captain_panel.close_requested.connect(captain_panel.hide)
	captain_panel.captain_selected.connect(func(_id: String) -> void:
		menu.refresh_settings()
		world_map.refresh()
	)

	log_panel = LogPanel.new()
	ui_root.add_child(log_panel)
	log_panel.setup()
	_fit_panel(log_panel)
	log_panel.close_requested.connect(log_panel.hide)

	options_panel = OptionsPanel.new()
	ui_root.add_child(options_panel)
	options_panel.setup()
	_fit_panel(options_panel)
	options_panel.close_requested.connect(options_panel.hide)
	options_panel.language_changed.connect(_on_language_changed)
	options_panel.ui_theme_changed.connect(_on_theme_changed)

	hangar_panel = HangarPanel.new()
	ui_root.add_child(hangar_panel)
	hangar_panel.setup()
	_fit_panel(hangar_panel)
	hangar_panel.aircraft_chosen.connect(_on_aircraft_chosen)
	hangar_panel.close_requested.connect(hangar_panel.hide)

	manual_panel = ManualPanel.new()
	ui_root.add_child(manual_panel)
	manual_panel.setup()
	_fit_panel(manual_panel)
	manual_panel.callsign_confirmed.connect(_on_callsign)
	manual_panel.back_requested.connect(func() -> void: _enter_flow(GameState.Flow.HANGAR))
	manual_panel.favorited.connect(func(cs: String) -> void:
		var ok_flag := GameState.add_flight_log_favorite(cs)
		_toast(I18n.t("Saved to callsign collection") if ok_flag else I18n.t("Already saved"))
	)

	checklist_panel = ChecklistPanel.new()
	ui_root.add_child(checklist_panel)
	checklist_panel.setup()
	_fit_panel(checklist_panel)
	checklist_panel.completed.connect(_on_checklist_done)
	checklist_panel.back_requested.connect(func() -> void: _enter_flow(GameState.Flow.HANGAR))

	atc_panel = AtcPanel.new()
	ui_root.add_child(atc_panel)
	atc_panel.setup()
	_fit_panel(atc_panel)
	atc_panel.confirmed.connect(func() -> void: _enter_flow(GameState.Flow.TAXI))
	atc_panel.back_requested.connect(func() -> void: _enter_flow(GameState.Flow.CHECKLIST))
	ATCSystem.message_added.connect(func(speaker: String, text: String) -> void:
		if atc_panel.visible:
			atc_panel._push_line(speaker, text)
	)

	pause_menu = PauseMenu.new()
	ui_root.add_child(pause_menu)
	pause_menu.setup()
	_fit_panel(pause_menu)
	pause_menu.resume_requested.connect(_close_pause)
	pause_menu.restart_requested.connect(_pause_restart)
	pause_menu.world_map_requested.connect(_pause_to_world_map)
	pause_menu.quit_requested.connect(func() -> void:
		get_tree().paused = false
		get_tree().quit()
	)

	_build_result_card()
	_build_toast()


func _fit_ui_root() -> void:
	if ui_root == null:
		return
	ui_root.set_anchors_preset(Control.PRESET_TOP_LEFT)
	ui_root.position = Vector2.ZERO
	ui_root.size = get_viewport().get_visible_rect().size


func _fit_panel(c: Control) -> void:
	if c == null:
		return
	c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	c.position = Vector2.ZERO
	c.size = get_viewport().get_visible_rect().size


func _resize_ui() -> void:
	_fit_ui_root()
	for c in [menu, world_map, hud, captain_panel, log_panel, options_panel, hangar_panel,
			manual_panel, checklist_panel, atc_panel, pause_menu]:
		_fit_panel(c)


func _connect_shell(shell: AppShell) -> void:
	if shell == null:
		return
	shell.nav_selected.connect(_on_nav)
	shell.theme_toggle_requested.connect(_toggle_theme)


func _on_nav(id: String) -> void:
	match id:
		"home":
			_enter_flow(GameState.Flow.MENU)
		"world":
			_enter_flow(GameState.Flow.HANGAR)
		"aircraft":
			_open_hangar()
		"captains":
			captain_panel.refresh()
			captain_panel.show()
		"log":
			log_panel.refresh()
			log_panel.show()
		"options":
			options_panel.open()


func _open_hangar() -> void:
	if GameState.is_flight_active():
		return
	var ac: Dictionary = GameState.selected_aircraft
	hangar_panel.open(str(ac.get("id", "")))


func _toggle_theme() -> void:
	var m := UiKit.toggle_mode()
	GameState.set_theme_mode(m)
	_on_theme_changed()


func _on_theme_changed() -> void:
	for p in [menu, world_map, captain_panel, log_panel, options_panel, hangar_panel,
			manual_panel, checklist_panel, atc_panel, pause_menu]:
		if p != null and p.has_method("refresh_theme"):
			p.refresh_theme()


func _on_language_changed() -> void:
	call_deferred("_rebuild_ui_for_language")


func _rebuild_ui_for_language() -> void:
	var flow := GameState.flow
	var old_layer := get_node_or_null("UILayer")
	if old_layer != null:
		remove_child(old_layer)
		old_layer.queue_free()
	_build_ui()
	if flow in [GameState.Flow.MENU, GameState.Flow.HANGAR]:
		_enter_flow(flow)
	else:
		_enter_flow(GameState.Flow.MENU)
	options_panel.open("language")


func _on_conditions_changed() -> void:
	GameState.roll_conditions()
	_apply_env(GameState.resolved_time)
	world_map.refresh()


func _apply_minimap_layout() -> void:
	minimap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	minimap.offset_left = 24
	minimap.offset_top = 20
	minimap.offset_right = -24
	minimap.offset_bottom = -20
	minimap.queue_redraw()


# ---------- 提示浮层 ----------
var _toast_label: Label
var _toast_tween: Tween

func _build_toast() -> void:
	_toast_label = Label.new()
	_toast_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_toast_label.anchor_left = 0.5
	_toast_label.anchor_right = 0.5
	_toast_label.offset_left = -320
	_toast_label.offset_right = 320
	_toast_label.offset_top = 96
	_toast_label.offset_bottom = 130
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 21)
	_toast_label.add_theme_color_override("font_color", Color(1, 0.95, 0.6))
	_toast_label.add_theme_color_override("font_outline_color", Color(0.05, 0.08, 0.15))
	_toast_label.add_theme_constant_override("outline_size", 10)
	_toast_label.modulate.a = 0.0
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(_toast_label)


func _toast(text: String) -> void:
	_toast_label.text = text
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_label.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.2)
	_toast_tween.tween_property(_toast_label, "modulate:a", 0.0, 0.8)


# ---------- 结算卡片 ----------
var _result_card: PanelContainer
var _result_title: Label
var _result_rating: Label
var _result_lines: Label
var _result_extra: Label

func _build_result_card() -> void:
	_result_card = UiKit.centered_card(880)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	_result_card.add_child(col)

	col.add_child(UiKit.eyebrow(I18n.t("Flight Report")))
	_result_title = UiKit.heading(I18n.t("Flight complete!"), 30)
	col.add_child(_result_title)
	col.add_child(UiKit.hairline())

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 22)
	col.add_child(body)

	var rating_card := UiKit.panel("accent")
	rating_card.custom_minimum_size = Vector2(168, 168)
	body.add_child(rating_card)
	var rating_box := VBoxContainer.new()
	rating_box.alignment = BoxContainer.ALIGNMENT_CENTER
	rating_card.add_child(rating_box)
	rating_box.add_child(UiKit.eyebrow(I18n.t("Rating")))
	_result_rating = UiKit.label("S", 96, "gold")
	_result_rating.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rating_box.add_child(_result_rating)

	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 8)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(info)
	_result_lines = UiKit.label("", 16, "text")
	_result_lines.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(_result_lines)
	info.add_child(UiKit.vspace(4))
	_result_extra = UiKit.label("", 13, "gold")
	_result_extra.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(_result_extra)

	col.add_child(UiKit.hairline())
	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_END
	btns.add_theme_constant_override("separation", 12)
	col.add_child(btns)
	btns.add_child(UiKit.button(I18n.t("Back to main menu"), func() -> void:
		_result_card.hide()
		_reset_for_flight()
		_enter_flow(GameState.Flow.MENU)
	, false, "ghost"))
	btns.add_child(UiKit.button(I18n.t("Return to world map"), func() -> void:
		_result_card.hide()
		_reset_for_flight()
		_enter_flow(GameState.Flow.HANGAR)
	, false, "ghost"))
	btns.add_child(UiKit.button(I18n.t("Fly again"), func() -> void:
		_result_card.hide()
		_restart_flight()
	, true))
	_result_card.hide()
	ui_root.add_child(_result_card)


# =====================================================================
# 流程
# =====================================================================
func _enter_flow(f: int) -> void:
	get_tree().paused = false
	GameState.set_flow(f)
	_hide_overlays()
	menu.hide()
	world_map.hide()
	if f in [GameState.Flow.MENU, GameState.Flow.HANGAR, GameState.Flow.MANUAL,
			GameState.Flow.CHECKLIST, GameState.Flow.ATC]:
		hud.show_hud = false
		minimap.visible = false
		_big_map = false
		if tutorial_panel != null:
			tutorial_panel.hide()
	match f:
		GameState.Flow.MENU:
			world_map.hide()
			menu.open_menu()
			hud.show_hud = false
			minimap.visible = false
			cam.set_mode(GameCam.CamMode.ORBIT)
		GameState.Flow.HANGAR:
			menu.hide()
			world_map.open()
			hud.show_hud = false
			minimap.visible = false
			cam.set_mode(GameCam.CamMode.ORBIT)
		GameState.Flow.MANUAL:
			world_map.hide()
			manual_panel.open_for(GameState.selected_aircraft)
		GameState.Flow.CHECKLIST:
			manual_panel.hide()
			checklist_panel.open()
		GameState.Flow.ATC:
			checklist_panel.hide()
			ATCSystem.reset()
			atc_panel.open()
		GameState.Flow.TAXI:
			world_map.hide()
			hud.callsign = GameState.callsign
			hud.show_hud = true
			hud.show_takeoff_bar = false
			minimap.visible = false
			minimap.highlight_runway = true
			minimap.waypoint_active = false
			cam.set_mode(GameCam.CamMode.CHASE)
			hud.phase_text = I18n.t("Taxi to runway {0}", [GameState.assigned_runway])
			hud.task_text = I18n.t("Follow the light-blue line")
			hud.input_hint = I18n.t("Taxi: W / A / D   ·   Brakes: S")
		GameState.Flow.TAKEOFF:
			world_map.hide()
			hud.phase_text = I18n.t("Reached runway {0} hold-short. Align and hold W to take off.", [GameState.assigned_runway])
			hud.task_text = I18n.t("Hold W at runway 18 hold-short to take off.")
			hud.input_hint = I18n.t("Takeoff roll — holding W")
			hud.show_takeoff_bar = true
			minimap.waypoint_active = false
			ATCSystem.announce_holdshort()
		GameState.Flow.AIRBORNE:
			world_map.hide()
			hud.show_takeoff_bar = false
			hud.input_hint = ""
			minimap.highlight_runway = true
			minimap.waypoint_active = true
			minimap.waypoint_target = ALPHA_POS
			_task = FlightTask.CLIMB
			hud.task_text = I18n.t("Climb to {0} m", [int(CLIMB_TARGET_M)])
			ATCSystem.announce_airborne()
		GameState.Flow.ENDED:
			hud.show_takeoff_bar = false
			minimap.highlight_runway = false
			minimap.waypoint_active = false
	_update_tutorial()


func _update_tutorial() -> void:
	if tutorial_panel == null:
		return
	if GameState.tutorial_done():
		tutorial_panel.hide()
		_tutorial_idx = -1
		return
	var idx := -1
	match GameState.flow:
		GameState.Flow.TAXI:
			idx = 0
		GameState.Flow.TAKEOFF:
			idx = 1
		GameState.Flow.AIRBORNE:
			match _task:
				FlightTask.CLIMB:
					idx = 2
				FlightTask.ALPHA:
					idx = 3
				_:
					idx = 4
	if idx < 0:
		tutorial_panel.hide()
		_tutorial_idx = -1
		return
	if idx == _tutorial_idx:
		return
	_tutorial_idx = idx
	var keys := [
		["Tutorial · Taxi", "Hold W to taxi, use A / D to steer and S to brake. Follow the light-blue line to runway 18."],
		["Tutorial · Takeoff", "Line up on the centerline and hold W. At rotate speed, hold Up to lift off, then keep climbing."],
		["Tutorial · Climb", "Hold W for full power and use Up / Down to hold a steady climb to 260 m."],
		["Tutorial · Waypoint", "Bank with A / D and follow the waypoint marker. A gentle turn is enough at this speed."],
		["Tutorial · Return", "Return to runway 18, slow to landing speed and flare just before touchdown."],
	]
	tutorial_panel.show_step(idx, 5, I18n.t(str(keys[idx][0])), I18n.t(str(keys[idx][1])))


func _hide_overlays() -> void:
	for p in [captain_panel, log_panel, options_panel, hangar_panel, manual_panel,
			checklist_panel, atc_panel, pause_menu, _result_card]:
		if p != null:
			p.hide()


func _on_menu_start() -> void:
	GameState.roll_conditions()
	_apply_env(GameState.resolved_time)
	_enter_flow(GameState.Flow.HANGAR)


func _on_world_fly() -> void:
	_enter_flow(GameState.Flow.MANUAL)


func _apply_env(t: int) -> void:
	var night := t == 3
	var dusk := t == 2
	GameState.resolved_time = t
	GameState.night_flight = night
	_sun.rotation_degrees = Vector3(-42, 145, 0)
	if night:
		_sun.light_energy = 0.08
		_sun.light_color = Color(0.5, 0.6, 0.9)
		_env.background_mode = Environment.BG_COLOR
		_env.background_color = Color(0.015, 0.02, 0.06)
		_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		_env.ambient_light_color = Color(0.10, 0.13, 0.24)
		_env.ambient_light_energy = 0.7
	elif dusk:
		_sun.rotation_degrees = Vector3(-9, 252, 0)
		_sun.light_energy = 0.55
		_sun.light_color = Color(1.0, 0.68, 0.42)
		_env.background_mode = Environment.BG_SKY
		_sky_mat.sky_top_color = Color(0.17, 0.24, 0.46)
		_sky_mat.sky_horizon_color = Color(0.98, 0.64, 0.38)
		_sky_mat.ground_horizon_color = Color(0.48, 0.40, 0.34)
		_sky_mat.ground_bottom_color = Color(0.16, 0.14, 0.13)
		_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		_env.ambient_light_sky_contribution = 0.85
		_env.ambient_light_energy = 0.9
	else:
		_sun.light_energy = 1.35
		_sun.light_color = Color(1, 0.96, 0.90)
		_env.background_mode = Environment.BG_SKY
		_sky_mat.sky_top_color = Color(0.22, 0.42, 0.72)
		_sky_mat.sky_horizon_color = Color(0.72, 0.82, 0.92)
		_sky_mat.ground_horizon_color = Color(0.55, 0.62, 0.7)
		_sky_mat.ground_bottom_color = Color(0.2, 0.28, 0.2)
		_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		_env.ambient_light_sky_contribution = 1.0
		_env.ambient_light_energy = 1.0
	for cm in _cloud_mats:
		if cm == null:
			continue
		if night:
			cm.set_shader_parameter("cloud_color", Color(0.10, 0.13, 0.20))
			cm.set_shader_parameter("shade_color", Color(0.04, 0.06, 0.11))
			cm.set_shader_parameter("coverage", 0.46)
		elif dusk:
			cm.set_shader_parameter("cloud_color", Color(1.0, 0.72, 0.55))
			cm.set_shader_parameter("shade_color", Color(0.52, 0.36, 0.42))
			cm.set_shader_parameter("coverage", 0.44)
		else:
			cm.set_shader_parameter("cloud_color", Color(1.0, 1.0, 1.0))
			cm.set_shader_parameter("shade_color", Color(0.66, 0.74, 0.86))
			cm.set_shader_parameter("coverage", 0.38)
	var runway_energy := 3.0 if night else (2.0 if dusk else 0.0)
	var taxi_energy := 2.2 if night else (1.6 if dusk else 0.35)
	if _runway_light_mat != null:
		_runway_light_mat.emission_energy_multiplier = runway_energy
	if _taxi_line_mat != null:
		_taxi_line_mat.emission_energy_multiplier = taxi_energy
	if plane != null:
		plane.set_night_lights(night or dusk)


func _on_aircraft_chosen(ac: Dictionary) -> void:
	GameState.selected_aircraft = ac
	_reset_for_flight()
	_spawn_plane(ac)
	hangar_panel.hide()
	world_map.refresh()
	menu.refresh_settings()
	_toast("%s  ·  %s" % [str(ac.get("reg", "")), I18n.t(str(ac.get("type_key", "")))])


func _on_callsign(callsign: String, flight_number: String) -> void:
	GameState.callsign = callsign
	GameState.flight_number = flight_number
	hud.callsign = callsign
	manual_panel.hide()
	_enter_flow(GameState.Flow.CHECKLIST)


func _on_checklist_done() -> void:
	checklist_panel.hide()
	plane.engine_on()
	plane.set_flaps(0.5)
	plane.gear_down()
	plane.set_throttle(0.0)
	_throttle_target = 0.0
	plane.set_night_lights(GameState.night_flight)
	_toast(I18n.t("Engines started. Ready for taxi."))
	_enter_flow(GameState.Flow.ATC)


func _reset_for_flight() -> void:
	GameState.mission_points = 0
	GameState.air_distance_km = 0.0
	_task = FlightTask.CLIMB
	_throttle_target = 0.0
	_accel_est = 2.2
	_prev_ground_speed = 0.0
	_go_around_timer = 0.0
	_touchdown.clear()
	_was_on_ground = true
	_task_done_hint_timer = 0.0
	if hud != null:
		hud.callsign = GameState.callsign
		hud.mission_visible = false
		hud.show_hud = false


func _restart_flight() -> void:
	_reset_for_flight()
	_spawn_plane(GameState.selected_aircraft)
	_enter_flow(GameState.Flow.CHECKLIST)


func _abort_to_menu() -> void:
	get_tree().paused = false
	_hide_overlays()
	_reset_for_flight()
	_enter_flow(GameState.Flow.MENU)


# =====================================================================
# 暂停
# =====================================================================
func _toggle_gear() -> void:
	if plane == null or not is_instance_valid(plane):
		return
	if plane.is_on_ground():
		_toast(I18n.t("Gear Down"))
		return
	if plane.gear_down_now():
		plane.gear_up()
		_toast(I18n.t("Gear Up"))
	else:
		plane.gear_down()
		_toast(I18n.t("Gear Down"))


func _toggle_big_map() -> void:
	_big_map = not _big_map
	minimap.visible = _big_map
	hud.show_hud = not _big_map
	if _big_map:
		if tutorial_panel != null:
			tutorial_panel.hide()
	else:
		_update_tutorial()
	_apply_minimap_layout()


func _open_pause() -> void:
	if not GameState.is_flight_active():
		return
	var ac := I18n.t(str(GameState.selected_aircraft.get("type_key", "")))
	var reg := str(GameState.selected_aircraft.get("reg", ""))
	pause_menu.open(GameState.callsign, "%s  ·  %s" % [ac, reg], hud.phase_text)
	get_tree().paused = true


func _close_pause() -> void:
	get_tree().paused = false
	pause_menu.hide()


func _pause_restart() -> void:
	get_tree().paused = false
	pause_menu.hide()
	_restart_flight()


func _pause_to_world_map() -> void:
	get_tree().paused = false
	pause_menu.hide()
	_reset_for_flight()
	_enter_flow(GameState.Flow.HANGAR)


# =====================================================================
# 输入
# =====================================================================
func _unhandled_input(event: InputEvent) -> void:
	var active := GameState.is_flight_active()
	if event.is_action_pressed("toggle_view") and active:
		cam.cycle_flight_mode()
	elif event.is_action_pressed("map_toggle") and active:
		_toggle_big_map()
	elif event.is_action_pressed("go_around") and active and GameState.flow == GameState.Flow.AIRBORNE:
		_try_go_around()
	elif event.is_action_pressed("ui_cancel"):
		if options_panel.visible:
			options_panel.hide()
		elif captain_panel.visible:
			captain_panel.hide()
		elif log_panel.visible:
			log_panel.hide()
		elif hangar_panel.visible:
			hangar_panel.hide()
		elif GameState.is_flight_active():
			_open_pause()
		elif GameState.flow == GameState.Flow.MANUAL:
			_enter_flow(GameState.Flow.HANGAR)
		elif GameState.flow == GameState.Flow.CHECKLIST:
			_enter_flow(GameState.Flow.HANGAR)
		elif GameState.flow == GameState.Flow.ATC:
			_enter_flow(GameState.Flow.CHECKLIST)
		elif GameState.flow == GameState.Flow.ENDED:
			_result_card.hide()
			_enter_flow(GameState.Flow.HANGAR)
		elif GameState.flow == GameState.Flow.HANGAR:
			_enter_flow(GameState.Flow.MENU)


# =====================================================================
# 物理/逻辑帧
# =====================================================================
func _physics_process(delta: float) -> void:
	match GameState.flow:
		GameState.Flow.TAXI:
			_tick_taxi(delta)
		GameState.Flow.TAKEOFF:
			_tick_takeoff(delta)
		GameState.Flow.AIRBORNE:
			_tick_airborne(delta)
	# 计量(空中距离)
	if plane != null and GameState.is_flight_active() and not plane.is_on_ground():
		GameState.air_distance_km += plane.speed_kt() / KT_PER_MS * delta / 1000.0
	# 加速估计(起飞进度条用)
	if plane != null:
		var gspeed := plane.speed_kt() / KT_PER_MS
		if delta > 0.0 and absf(gspeed - _prev_ground_speed) > 0.001:
			var insta := (gspeed - _prev_ground_speed) / delta
			var on_ground := plane.is_on_ground()
			if on_ground and gspeed > 2.0:
				_accel_est = lerpf(_accel_est, clampf(insta, 0.5, 6.0), 0.05)
		_prev_ground_speed = gspeed


# ---------------- TAXI ----------------
func _tick_taxi(delta: float) -> void:
	if Input.is_action_pressed("throttle_up"):
		_throttle_target = 0.35
	elif Input.is_action_pressed("throttle_down"):
		_throttle_target = 0.0
		plane.apply_brake(delta, 3.2)
	else:
		_throttle_target = lerpf(_throttle_target, 0.0, 0.9 * delta)
	plane.set_throttle(_throttle_target)
	var steer := 0.0
	if Input.is_action_pressed("turn_left"):
		steer += 0.9
	if Input.is_action_pressed("turn_right"):
		steer -= 0.9
	if Input.is_action_pressed("steer_left"):
		steer += 0.30
	if Input.is_action_pressed("steer_right"):
		steer -= 0.30
	plane.steer_yaw(clampf(steer, -1.0, 1.0))
	plane.steer_pitch(0.0)
	plane.steer_roll(0.0)
	# 到达跑道入口区(门槛附近) → 起飞阶段
	var p := plane.pos()
	if absf(p.x) < 26.0 and p.z < HOLD_POS.z + 20.0 and p.z > RUNWAY_Z_START - 4.0:
		_enter_flow(GameState.Flow.TAKEOFF)


# ---------------- TAKEOFF ----------------
func _tick_takeoff(delta: float) -> void:
	_not_aligned_msg_cooldown = maxf(0.0, _not_aligned_msg_cooldown - delta)
	var aligned := _is_aligned()
	if Input.is_action_pressed("throttle_down"):
		_throttle_target = 0.0
		plane.apply_brake(delta, 2.6)
	elif Input.is_action_pressed("throttle_up") and aligned:
		_throttle_target = 1.0
	elif Input.is_action_pressed("throttle_up") and not aligned:
		_throttle_target = 0.25
		if _not_aligned_msg_cooldown <= 0.0:
			_not_aligned_msg_cooldown = 4.0
			ATCSystem.announce_not_aligned()
	else:
		# 松手:进度保留(速度仍在),油门降回滑行推力
		_throttle_target = lerpf(_throttle_target, 0.35, delta * 1.6)
	plane.set_throttle(_throttle_target)

	# 入口低速自动对正助力
	var p := plane.pos()
	if p.z < -550.0 and plane.speed_kt() < 12.0 and absf(p.x) < 22.0:
		var diff := wrapf(ALIGN_HEADING_DEG - plane.heading_deg(), -180.0, 180.0)
		plane.steer_yaw(-clampf(diff, -40.0, 40.0) * 0.02)
	else:
		var roll := 0.0
		if Input.is_action_pressed("turn_left"):
			roll = 0.7
		elif Input.is_action_pressed("turn_right"):
			roll = -0.7
		plane.steer_yaw(roll)

	# HUD 数据
	var speed := plane.forward_kt()
	var vrot := float(GameState.selected_aircraft.get("v_rotate_kt", 80))
	hud.runway_left_m = RUNWAY_Z_END - p.z
	var v_ms := speed / KT_PER_MS
	hud.required_m = (v_ms * v_ms) / (2.0 * _accel_est)
	hud.phase_text = I18n.t("Takeoff roll — holding W")
	if not Input.is_action_pressed("throttle_up"):
		hud.phase_text = I18n.t("Throttle released — progress kept, hold W to resume")

	# 离地即接通俯仰稳定(约 10° 爬升角);升力随机体旋转 + 尾阻风标效应构成正反馈,
	# 必须闭环压住,否则会持续抬头后翻。
	if plane.altitude_m() > 1.0:
		var want := clampf((0.17 - plane.forward_vec().y) * 2.2 - plane.pitch_rate() * 1.2, -1.0, 1.0)
		plane.steer_pitch(want)
		if speed >= vrot - 1.0:
			hud.phase_text = I18n.t("Rotate! Pull up!")
		if plane.altitude_m() > 16.0:
			plane.zero_surfaces()
			_enter_flow(GameState.Flow.AIRBORNE)
	elif speed >= vrot - 1.0:
		hud.phase_text = I18n.t("Rotate! Pull up!")
		if Input.is_action_pressed("pitch_up"):
			var pr := plane.pitch_rate()
			plane.steer_pitch(0.28 if pr < 0.4 else 0.0)
	elif speed < 3.0 and p.z > RUNWAY_Z_END - 40.0:
		plane.set_throttle(0.0)
		_throttle_target = 0.0
		_end_flight("C", I18n.t("Runway excursion — rating capped at C"), false)


func _is_aligned() -> bool:
	var p := plane.pos()
	var hdiff := absf(wrapf(plane.heading_deg() - ALIGN_HEADING_DEG, -180.0, 180.0))
	return absf(p.x) < 12.0 and hdiff < 20.0


# ---------------- AIRBORNE ----------------
func _tick_airborne(delta: float) -> void:
	if Input.is_action_pressed("throttle_up"):
		_throttle_target = 1.0
	elif Input.is_action_pressed("throttle_down"):
		_throttle_target = 0.0
	plane.set_throttle(_throttle_target)

	var assist := GameState.use_assist()
	var pitch_in := 0.0
	var roll_in := 0.0
	var yaw_in := 0.0
	if Input.is_action_pressed("pitch_up"):
		pitch_in = 1.0
	elif Input.is_action_pressed("pitch_down"):
		pitch_in = -1.0
	if Input.is_action_pressed("turn_left"):
		roll_in = 1.0
	elif Input.is_action_pressed("turn_right"):
		roll_in = -1.0
	if Input.is_action_pressed("steer_left"):
		yaw_in = 1.0
	elif Input.is_action_pressed("steer_right"):
		yaw_in = -1.0

	var pitch_gain := 1.0
	var roll_gain := 1.0
	match assist:
		0:
			pitch_gain = 0.38
			roll_gain = 0.55
		1:
			pitch_gain = 0.62
			roll_gain = 0.85
		_:
			pitch_gain = 1.0
			roll_gain = 1.0

	var want_pitch := pitch_in * pitch_gain
	var want_roll := roll_in * roll_gain * 0.9 + yaw_in * 0.16

	if _go_around_timer > 0.0:
		_go_around_timer -= delta
		want_pitch = maxf(want_pitch, 0.42)
		plane.set_throttle(1.0)
		_throttle_target = 1.0

	# 新手/标准:无输入时自动改平(带角速率阻尼,给满舵权限防止翻转)
	if assist == 0 and roll_in == 0.0:
		want_roll = clampf(plane.right_vec().y * 2.4 - plane.roll_rate() * 1.0, -1.0, 1.0)
	if assist != 2 and pitch_in == 0.0:
		var damp := 1.2 if assist == 0 else 0.9
		want_pitch = clampf(-plane.forward_vec().y * 2.2 - plane.pitch_rate() * damp, -1.0, 1.0)

	plane.steer_pitch(clampf(want_pitch, -1.0, 1.0))
	plane.steer_roll(clampf(want_roll, -1.0, 1.0))
	plane.steer_yaw(clampf(yaw_in * 0.55 * roll_gain, -1.0, 1.0))

	# 任务推进
	match _task:
		FlightTask.CLIMB:
			hud.task_text = I18n.t("Climb to {0} m", [int(CLIMB_TARGET_M)])
			if plane.altitude_m() >= CLIMB_TARGET_M:
				_task = FlightTask.ALPHA
				GameState.mission_points += 1
				_update_tutorial()
		FlightTask.ALPHA:
			hud.task_text = I18n.t("Fly to waypoint ALPHA")
			# 水平距离判定(3D 距离会被巡航高度抬高而永不触发)
			var ap := plane.pos()
			if Vector2(ap.x, ap.z).distance_to(Vector2(ALPHA_POS.x, ALPHA_POS.z)) < 320.0:
				_task = FlightTask.RETURN
				GameState.mission_points += 1
				_task_done_hint_timer = 3.0
				minimap.waypoint_target = THRESHOLD_SOUTH
				_update_tutorial()
		FlightTask.RETURN:
			if _task_done_hint_timer > 0.0:
				_task_done_hint_timer -= delta
				hud.task_text = I18n.t("Waypoint ALPHA reached")
			else:
				hud.task_text = I18n.t("Return and land on runway {0}", [GameState.assigned_runway])
				var nearest_z := clampf(plane.pos().z, RUNWAY_Z_START, RUNWAY_Z_END)
				var horiz := Vector2(plane.pos().x, plane.pos().z).distance_to(Vector2(0, nearest_z))
				if horiz < 900.0 and absf(plane.pos().z) > RUNWAY_Z_END:
					_task = FlightTask.FINAL
					_update_tutorial()
		FlightTask.FINAL:
			hud.task_text = I18n.t("Final approach — watch your speed")

	_stall_announce_cooldown = maxf(0.0, _stall_announce_cooldown - delta)

	# 触地检测
	var on_ground := plane.is_on_ground()
	if on_ground and not _was_on_ground:
		_on_touchdown()
	_was_on_ground = on_ground

	# 触地后减速停稳 → 结算
	if not _touchdown.is_empty() and on_ground and plane.speed_kt() < 12.0:
		_finish_landing()


func _try_go_around() -> void:
	if plane.altitude_m() < 180.0 and _go_around_timer <= 0.0:
		_go_around_timer = 3.0
		ATCSystem.announce_goaround()
		hud.phase_text = I18n.t("GO-AROUND! Full thrust, climb!")
		_task = FlightTask.RETURN


func _on_touchdown() -> void:
	var vs := plane.vspeed_mps()
	var stability := GameState.bonus_stability()
	var crash_threshold := -(4.8 + stability * 5.0)
	if vs < crash_threshold:
		plane.explode_and_hide()
		_end_flight("D", I18n.t("Prototype crashed"), false)
		return
	if float(GameState.selected_aircraft.get("gear_retract", true)) and not plane.gear_down_now():
		plane.explode_and_hide()
		_end_flight("D", I18n.t("Prototype crashed"), false)
		return
	_touchdown = {
		"vspeed": vs,
		"speed": plane.forward_kt(),
		"dx": absf(plane.pos().x),
		"on_runway": _is_on_runway_row(),
	}


func _is_on_runway_row() -> bool:
	var p := plane.pos()
	return absf(p.x) < 22.0 and p.z > RUNWAY_Z_START - 40.0 and p.z < RUNWAY_Z_END + 40.0


func _on_plane_parked() -> void:
	if GameState.flow == GameState.Flow.AIRBORNE and plane.speed_kt() < 12.0 and not _touchdown.is_empty():
		_finish_landing()


func _finish_landing() -> void:
	if GameState.flow == GameState.Flow.ENDED:
		return
	var v_land := float(GameState.selected_aircraft.get("v_land_kt", 70))
	var vs := float(_touchdown.get("vspeed", -1.0))
	var spd := float(_touchdown.get("speed", 0.0))
	var dx := float(_touchdown.get("dx", 0.0))
	var on_runway := bool(_touchdown.get("on_runway", true))
	var rating := "C"
	var ok := on_runway
	if on_runway:
		if dx <= 4.0 and vs > -1.2 and spd <= v_land + 6.0:
			rating = "S"
		elif dx <= 10.0 and vs > -2.5 and spd <= v_land + 18.0:
			rating = "A"
		elif dx <= 20.0 and vs > -3.8 and spd <= v_land + 28.0:
			rating = "B"
	var notes: Array[String] = []
	if not on_runway:
		notes.append(I18n.t("Runway excursion — rating capped at C"))
	else:
		if dx > 4.0:
			notes.append(I18n.t("Centerline offset") + " %.1f m" % dx)
		if vs <= -3.0:
			notes.append(I18n.t("Touchdown rate") + " %.1f m/s" % vs)
		if spd > v_land + 6.0:
			notes.append(I18n.t("Ground speed") + " %d kt" % int(spd))
	match rating:
		"S": GameState.mission_points += 3
		"A": GameState.mission_points += 2
		"B": GameState.mission_points += 1
		"C": pass
	_end_flight(rating, "  ·  ".join(notes), ok)


func _on_plane_crash(_impact: float) -> void:
	if GameState.flow in [GameState.Flow.ENDED, GameState.Flow.MENU]:
		return
	if not _was_on_ground or plane.speed_kt() > 30.0:
		plane.explode_and_hide()
		_end_flight("D", I18n.t("Prototype crashed"), false)
	# 低速地面剐蹭:仅提示
	elif is_instance_valid(plane):
		plane.explode_and_hide()
		_end_flight("D", I18n.t("Prototype crashed"), false)


func _on_plane_stall(state: bool) -> void:
	if state and GameState.flow == GameState.Flow.AIRBORNE and _stall_announce_cooldown <= 0.0 and not plane.is_on_ground():
		_stall_announce_cooldown = 8.0
		ATCSystem.announce_stall()


## 任务面板行(Tab)
func mission_lines() -> Array[String]:
	var lines: Array[String] = []
	var t1 := GameState.flow in [GameState.Flow.AIRBORNE, GameState.Flow.ENDED] or _task != FlightTask.CLIMB
	var t2 := _task in [FlightTask.RETURN, FlightTask.FINAL]
	lines.append(("[x] " if t1 else "[ ] ") + I18n.t("Takeoff"))
	lines.append(("[x] " if t2 else "[ ] ") + I18n.t("Fly to waypoint ALPHA"))
	lines.append("[ ] " + I18n.t("Return and land on runway {0}", [GameState.assigned_runway]))
	lines.append(I18n.t("Kilometers flown") + ": %.1f km" % GameState.air_distance_km)
	if GameState.crosswind_kt() >= 4.0:
		lines.append(I18n.t("Weather: crosswind {0} kt", [GameState.crosswind_kt()]))
	else:
		lines.append(I18n.t("Weather: calm winds"))
	if GameState.night_flight:
		lines.append(I18n.t("Night ops: runway lights on"))
	return lines


func _end_flight(rating: String, detail: String, ok: bool) -> void:
	if GameState.flow == GameState.Flow.ENDED:
		return
	GameState.set_flow(GameState.Flow.ENDED)
	GameState.mark_tutorial_done()
	if tutorial_panel != null:
		tutorial_panel.hide()
	plane.set_throttle(0.0)
	_throttle_target = 0.0
	var cross := GameState.crosswind_kt() >= 6.0
	var result := GameState.record_flight(rating, ok, GameState.night_flight, cross)
	hud.show_hud = true
	hud.mission_visible = false

	_result_title.text = I18n.t("Flight complete!") if ok else I18n.t("Flight {0} — pilot report", [GameState.callsign])
	match rating:
		"S":
			_result_rating.text = "S"
			_result_rating.add_theme_color_override("font_color", UiKit.C_GOLD)
		"A":
			_result_rating.text = "A"
			_result_rating.add_theme_color_override("font_color", Color(0.45, 0.9, 0.5))
		"B":
			_result_rating.text = "B"
			_result_rating.add_theme_color_override("font_color", UiKit.C_ACCENT2)
		"C":
			_result_rating.text = "C"
			_result_rating.add_theme_color_override("font_color", Color(0.9, 0.7, 0.35))
		"D":
			_result_rating.text = "D"
			_result_rating.add_theme_color_override("font_color", Color(1.0, 0.4, 0.3))
	var lines: Array[String] = []
	if detail != "":
		lines.append(detail)
	lines.append(I18n.t("Distance flown") + ": %.1f km" % GameState.air_distance_km)
	lines.append(I18n.t("Mission points") + ": %d" % GameState.mission_points)
	lines.append(I18n.t("Night flight complete") if GameState.night_flight else I18n.t("Day flight complete"))
	if cross and ok:
		lines.append(I18n.t("Crosswind landing complete"))
	_result_lines.text = "\n".join(lines)
	var extras: Array[String] = []
	for b in result.get("new_badges", []):
		extras.append(I18n.t("Badge earned: {0}", [str(b)]))
	for c in result.get("new_captains", []):
		extras.append(I18n.t("New captain unlocked: {0}", [str(c)]))
	_result_extra.text = "\n".join(extras)
	_result_card.show()
