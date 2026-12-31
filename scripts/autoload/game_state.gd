extends Node
## GameState — 全局流程状态 + 存档 + 加成计算

signal flow_changed(new_flow: int)

enum Flow { MENU, HANGAR, MANUAL, CHECKLIST, ATC, TAXI, TAKEOFF, AIRBORNE, ENDED }

const SAVE_PATH := "user://skypilot_save.json"

var save_data: Dictionary = {
	"captain": "eagle",
	"captains_unlocked": ["eagle"],
	"badges": [],
	"callsign_favs": [],
	"log": [],
	"flights": 0,
	"landings": 0,
	"distance_km": 0.0,
	"night_done": false,
	"crosswind_done": false,
	"assist": 0,
	"theme": 0,
	"time_mode": 0,
	"wind_mode": 0,
	"tutorial_done": false,
}

var flow: int = Flow.MENU

# ---- 本局航班数据 ----
var selected_aircraft: Dictionary = {}
var flight_number := ""
var callsign := ""
var assigned_runway := "18"
var night_flight := false
var weather: Dictionary = FlightDB.WEATHER_PRESETS[0]
var time_mode := 0            # 0 随机 / 1 白天 / 2 黄昏 / 3 夜间
var wind_mode := 0            # 0 随机 / 1 微风 / 2 侧风 / 3 强风
var resolved_time := 1        # 本次航班实际时段(1..3)
var resolved_wind := 0        # 本次航班实际风况档位
var mission_points := 0
var air_distance_km := 0.0

func _ready() -> void:
	load_save()
	time_mode = clampi(int(save_data.get("time_mode", 0)), 0, 3)
	wind_mode = clampi(int(save_data.get("wind_mode", 0)), 0, 3)
	if selected_aircraft.is_empty():
		selected_aircraft = FlightDB.get_aircraft("lark")

# ================= 流程 =================
func set_flow(f: int) -> void:
	flow = f
	flow_changed.emit(f)

func is_flight_active() -> bool:
	return flow in [Flow.TAXI, Flow.TAKEOFF, Flow.AIRBORNE]

# ================= 教程 =================
func tutorial_done() -> bool:
	return bool(save_data.get("tutorial_done", false))

func mark_tutorial_done() -> void:
	if tutorial_done():
		return
	save_data["tutorial_done"] = true
	save_save()

# ================= 主题 =================
func theme_mode() -> int:
	return clampi(int(save_data.get("theme", 0)), 0, 1)

func set_theme_mode(v: int) -> void:
	save_data["theme"] = clampi(v, 0, 1)
	save_save()

# ================= 天气 / 时段 =================
func set_time_mode(v: int) -> void:
	time_mode = clampi(v, 0, 3)
	save_data["time_mode"] = time_mode
	save_save()

func set_wind_mode(v: int) -> void:
	wind_mode = clampi(v, 0, 3)
	save_data["wind_mode"] = wind_mode
	save_save()

## 按偏好解析本次航班的时段与风况(随机档位在此处落地)
func roll_conditions() -> void:
	var t := clampi(time_mode, 0, 3)
	if t == 0:
		t = 1 + randi() % 3
	resolved_time = t
	night_flight = t == 3
	var idx := 0
	match clampi(wind_mode, 0, 3):
		0:
			idx = randi() % FlightDB.WEATHER_PRESETS.size()
		1:
			idx = 0
		2:
			idx = 1
		3:
			idx = 3
	resolved_wind = idx
	weather = FlightDB.WEATHER_PRESETS[idx]

func roll_weather(night: bool) -> void:
	night_flight = night
	resolved_time = 3 if night else 1
	weather = FlightDB.WEATHER_PRESETS[randi() % FlightDB.WEATHER_PRESETS.size()]

func crosswind_kt() -> float:
	return float(weather.get("cross_kt", 0.0))

# ================= 机长加成 =================
func current_captain() -> Dictionary:
	return FlightDB.get_captain(str(save_data.get("captain", "eagle")))

func bonus_stability() -> float:
	return float(current_captain()["bonus"]["stability"])

func bonus_points() -> float:
	return float(current_captain()["bonus"]["points"])

func bonus_fuel() -> float:
	return float(current_captain()["bonus"]["fuel"])

func bonus_atc_sec() -> float:
	return float(current_captain()["bonus"]["atc_sec"])

func progress_of(kind: String) -> int:
	match kind:
		"landings": return int(save_data.get("landings", 0))
		"night": return 1 if bool(save_data.get("night_done", false)) else 0
		"crosswind": return 1 if bool(save_data.get("crosswind_done", false)) else 0
		"distance_km": return int(save_data.get("distance_km", 0.0))
		"flights": return int(save_data.get("flights", 0))
	return 0

func is_captain_unlocked(id: String) -> bool:
	return id in save_data.get("captains_unlocked", [])

func unlock_check() -> Array[String]:
	var newly: Array[String] = []
	for c in FlightDB.CAPTAINS:
		var id := str(c["id"])
		if is_captain_unlocked(id):
			continue
		var u: Dictionary = c["unlock"]
		if u["kind"] == "none":
			continue
		if progress_of(str(u["kind"])) >= int(u["target"]):
			save_data["captains_unlocked"].append(id)
			newly.append(str(c["name_key"]))
	if not is_captain_unlocked(str(save_data.get("captain", "eagle"))):
		save_data["captain"] = "eagle"
	save_save()
	return newly

# ================= 结算 =================
func record_flight(rating: String, ok: bool, night: bool, crosswind: bool) -> Dictionary:
	var result := {"new_captains": [], "new_badges": []}
	save_data["flights"] = int(save_data.get("flights", 0)) + 1
	save_data["distance_km"] = float(save_data.get("distance_km", 0.0)) + air_distance_km
	if ok:
		save_data["landings"] = int(save_data.get("landings", 0)) + 1
		if not "ILIN" in save_data.get("badges", []):
			save_data["badges"].append("ILIN")
			result["new_badges"].append("ILIN")
	if night:
		save_data["night_done"] = true
	if crosswind and ok:
		save_data["crosswind_done"] = true
	var log_entry := {
		"callsign": callsign,
		"aircraft": str(selected_aircraft.get("reg", "")),
		"rating": rating,
		"distance_km": snappedf(air_distance_km, 0.1),
		"night": night,
		"date": Time.get_date_string_from_system(),
	}
	var log: Array = save_data.get("log", [])
	log.append(log_entry)
	if log.size() > 50:
		log = log.slice(log.size() - 50)
	save_data["log"] = log
	save_save()
	result["new_captains"] = unlock_check()
	return result

func add_flight_log_favorite(cs: String) -> bool:
	var favs: Array = save_data.get("callsign_favs", [])
	if cs in favs:
		return false
	favs.append(cs)
	save_data["callsign_favs"] = favs
	save_save()
	return true

# ================= 存档 IO =================
func save_save() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(save_data, "  ", false))

# ================= 辅助等级 =================
func set_assist(v: int) -> void:
	save_data["assist"] = clampi(v, 0, 2)
	save_save()

func use_assist() -> int:
	return clampi(int(save_data.get("assist", 0)), 0, 2)

func load_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if file:
			var data = JSON.parse_string(file.get_as_text())
			if data is Dictionary:
				for key in save_data:
					if not data.has(key):
						data[key] = save_data[key]
				save_data = data
