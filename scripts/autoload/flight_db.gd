extends Node
## FlightDB — 静态数据:飞机、机长皮肤、机场布局、滑行路线、天气档位
## 飞机性能参数映射到 simplified_flightsim 的 Aircraft/Engine 导出变量。

# ---------------- 飞机 ----------------
# power_factor → Engine.PowerFactor(推力系数)
# lift_factor → Aircraft.LiftFactor(升力系数)
# drag_factor → Aircraft.DragFactor(阻力向量)
# mass_kg → Aircraft.mass;v_rotate 为目标抬轮速度(节)
const AIRCRAFT: Array[Dictionary] = [
	{
		"id": "lark",
		"reg": "B-1001",
		"type_key": "S100 Lark",
		"airline_key": "Southwind Air",
		"callsign_prefix": "CSN",
		"max_speed_kt": 180, "stall_speed_kt": 50,
		"v_rotate_kt": 78, "v_land_kt": 70,
		"flaps_dg": [0, 15, 30, 45],
		"gear_retract": true,
		"power_factor": 26.0,
		"lift_factor": 0.035, "lift_point": 0.0,
		"drag_factor": Vector3(1.0, 2.0, 0.018),
		"drag_point": 1.2,
		"mass_kg": 1.0,
		"fuel_rate": 0.9,
		"livery": Color("2d6cdf"),
	},
	{
		"id": "albatross",
		"reg": "B-2083",
		"type_key": "N320 Albatross",
		"airline_key": "Eaststar Air",
		"callsign_prefix": "CES",
		"max_speed_kt": 210, "stall_speed_kt": 58,
		"v_rotate_kt": 86, "v_land_kt": 76,
		"flaps_dg": [0, 10, 20, 35],
		"gear_retract": true,
		"power_factor": 30.0,
		"lift_factor": 0.040, "lift_point": 0.0,
		"drag_factor": Vector3(1.0, 2.0, 0.016),
		"drag_point": 1.2,
		"mass_kg": 1.2,
		"fuel_rate": 1.1,
		"livery": Color("d34d3d"),
	},
	{
		"id": "heron",
		"reg": "B-6610",
		"type_key": "T660 Heron",
		"airline_key": "Bluecargo",
		"callsign_prefix": "CSC",
		"max_speed_kt": 195, "stall_speed_kt": 64,
		"v_rotate_kt": 94, "v_land_kt": 82,
		"flaps_dg": [0, 12, 25, 40],
		"gear_retract": true,
		"power_factor": 34.0,
		"lift_factor": 0.046, "lift_point": 0.0,
		"drag_factor": Vector3(1.0, 2.0, 0.020),
		"drag_point": 1.2,
		"mass_kg": 1.5,
		"fuel_rate": 1.3,
		"livery": Color("3aa17e"),
	},
]

# ---------------- 机长皮肤 ----------------
const CAPTAINS: Array[Dictionary] = [
	{
		"id": "eagle", "name_key": "Eagle Captain",
		"color": Color("e8b23a"),
		"cond_key": "Default captain, a steady pair of hands.",
		"bonus": {"stability": 0.05, "points": 0.0, "fuel": 0.0, "atc_sec": 0.0},
		"unlock": {"kind": "none", "target": 0},
	},
	{
		"id": "rosy", "name_key": "Rosy Clouds",
		"color": Color("e06a9f"),
		"cond_key": "Complete 10 safe landings.",
		"bonus": {"stability": 0.0, "points": 0.03, "fuel": 0.0, "atc_sec": 0.0},
		"unlock": {"kind": "landings", "target": 10},
	},
	{
		"id": "owl", "name_key": "Night Owl",
		"color": Color("8e6fe0"),
		"cond_key": "Complete one night flight.",
		"bonus": {"stability": 0.0, "points": 0.0, "fuel": 0.0, "atc_sec": 3.0},
		"unlock": {"kind": "night", "target": 1},
	},
	{
		"id": "storm", "name_key": "Storm Hunter",
		"color": Color("37b3c9"),
		"cond_key": "Land successfully in crosswind.",
		"bonus": {"stability": 0.0, "points": 0.0, "fuel": 0.02, "atc_sec": 0.0},
		"unlock": {"kind": "crosswind", "target": 1},
	},
	{
		"id": "feather", "name_key": "Thousand-Mile Feather",
		"color": Color("57c06b"),
		"cond_key": "Fly 100 km in total.",
		"bonus": {"stability": 0.0, "points": 0.02, "fuel": 0.0, "atc_sec": 0.0},
		"unlock": {"kind": "distance_km", "target": 100},
	},
	{
		"id": "golden", "name_key": "Golden Wings Medal",
		"color": Color("f5d442"),
		"cond_key": "Complete 20 flights in total.",
		"bonus": {"stability": 0.03, "points": 0.03, "fuel": 0.03, "atc_sec": 1.0},
		"unlock": {"kind": "flights", "target": 20},
	},
]

# ---------------- 机场布局(世界坐标:X 东 / Z 南)----------------
# 跑道 18 号 = 从北入口 (z=-600) 朝 +Z(南,航向 180°) 转移
const RUNWAY := {
	"id": "18/36",
	"x": 0.0, "z_from": -600.0, "z_to": 600.0, "width": 30.0,
	"heading_deg": 180.0,
}
const START_POS := Vector3(-64.0, 1.1, 60.0)   # 停机坪(离地高度由起落架决定)
const START_HEADING_DEG := 0.0                  # 朝北
const TAXI_WAYPOINTS: Array[Vector3] = [
	Vector3(-64, 0, 60),
	Vector3(-64, 0, -40),
	Vector3(-46, 0, -300),
	Vector3(-46, 0, -540),
	Vector3(-20, 0, -584),
	Vector3(0, 0, -570),
]
const WAYPOINT_ALPHA := Vector3(0, 0, 1800)
const TOWER_POS := Vector3(-110, 0, -60)

const MAP_BUILDINGS: Array[Dictionary] = [
	{"x": -150, "z": -40, "w": 116, "d": 40, "kind": "terminal"},
	{"x": -150, "z": -140, "w": 46, "d": 38, "kind": "hangar"},
	{"x": -116, "z": -150, "w": 46, "d": 38, "kind": "hangar"},
	{"x": -110, "z": -75, "w": 12, "d": 12, "kind": "tower"},
]

const WEATHER_PRESETS: Array[Dictionary] = [
	{"dir_deg": 170, "kt": 8, "cross_kt": 3.0},
	{"dir_deg": 120, "kt": 12, "cross_kt": 10.0},
	{"dir_deg": 90, "kt": 6, "cross_kt": 6.0},
	{"dir_deg": 200, "kt": 18, "cross_kt": 14.0},
]

static func get_aircraft(id: String) -> Dictionary:
	for a in AIRCRAFT:
		if a.id == id:
			return a
	return AIRCRAFT[0]

static func get_captain(id: String) -> Dictionary:
	for c in CAPTAINS:
		if c.id == id:
			return c
	return CAPTAINS[0]
