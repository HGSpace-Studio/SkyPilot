extends Node
## I18n — 三语翻译(简中/英/繁中) + 格式化工具
## 启动时程序化注册 Translation 到 TranslationServer,让所有 tr() 直接可用。

signal language_changed(lang: String)

const LANGS: Array[String] = ["zh_CN", "en", "zh_TW"]
const DEFAULT_LANG := "zh_CN"

var current_lang: String = DEFAULT_LANG

# key = 英文短句(含 {0} {1} 占位),值 = 三语文案包
const MESSAGES: Dictionary = {
	# ---- 通用 ----
	"Start Flight": {"zh_CN": "开始航班", "en": "Start Flight", "zh_TW": "開始航班"},
	"Captains": {"zh_CN": "机长", "en": "Captains", "zh_TW": "機長"},
	"Flight Log": {"zh_CN": "飞行日志", "en": "Flight Log", "zh_TW": "飛行日誌"},
	"Settings": {"zh_CN": "设置", "en": "Settings", "zh_TW": "設定"},
	"Quit": {"zh_CN": "退出", "en": "Quit", "zh_TW": "退出"},
	"Back": {"zh_CN": "返回", "en": "Back", "zh_TW": "返回"},
	"Select": {"zh_CN": "选择", "en": "Select", "zh_TW": "選擇"},
	"Confirm": {"zh_CN": "确认", "en": "Confirm", "zh_TW": "確認"},
	"Cancel": {"zh_CN": "取消", "en": "Cancel", "zh_TW": "取消"},
	"Close": {"zh_CN": "关闭", "en": "Close", "zh_TW": "關閉"},
	"In use": {"zh_CN": "使用中", "en": "In use", "zh_TW": "使用中"},
	"Locked": {"zh_CN": "未解锁", "en": "Locked", "zh_TW": "未解鎖"},
	"Unlocked": {"zh_CN": "已解锁", "en": "Unlocked", "zh_TW": "已解鎖"},
	"Unlock condition: {0}": {"zh_CN": "解锁条件:{0}", "en": "Unlock condition: {0}", "zh_TW": "解鎖條件:{0}"},
	"A HGSpace Studio Game · 哈格蟹工作室": {"zh_CN": "哈格蟹工作室 · 游戏部", "en": "A HGSpace Studio Game · Games Division", "zh_TW": "哈格蟹工作室 · 遊戲部"},
	"v{0}": {"zh_CN": "v{0}", "en": "v{0}", "zh_TW": "v{0}"},

	# ---- 机库 ----
	"Hangar — choose your aircraft": {"zh_CN": "机库 — 选择你的飞机", "en": "Hangar — choose your aircraft", "zh_TW": "機庫 — 選擇你的飛機"},
	"Aircraft No.": {"zh_CN": "飞机编号", "en": "Aircraft No.", "zh_TW": "飛機編號"},
	"Type": {"zh_CN": "机型", "en": "Type", "zh_TW": "機型"},
	"Callsign Template": {"zh_CN": "呼号模板", "en": "Callsign Template", "zh_TW": "呼號模板"},
	"Max Speed": {"zh_CN": "最大速度", "en": "Max Speed", "zh_TW": "最大速度"},
	"Stall Speed": {"zh_CN": "失速速度", "en": "Stall Speed", "zh_TW": "失速速度"},
	"Rotate Speed": {"zh_CN": "推荐起飞速度", "en": "Rotate Speed", "zh_TW": "推薦起飛速度"},
	"Landing Speed": {"zh_CN": "推荐着陆速度", "en": "Landing Speed", "zh_TW": "推薦著陸速度"},
	"Flaps": {"zh_CN": "襟翼", "en": "Flaps", "zh_TW": "襟翼"},
	"Landing Gear": {"zh_CN": "起落架", "en": "Landing Gear", "zh_TW": "起落架"},
	"{0} kt": {"zh_CN": "{0} 节", "en": "{0} kt", "zh_TW": "{0} 節"},
	"Retractable": {"zh_CN": "可收放", "en": "Retractable", "zh_TW": "可收放"},

	# ---- 飞行手册 ----
	"Flight Manual": {"zh_CN": "飞行手册", "en": "Flight Manual", "zh_TW": "飛行手冊"},
	"Please enter a 1-4 digit flight number": {"zh_CN": "请输入 1-4 位数字航班号", "en": "Please enter a 1-4 digit flight number", "zh_TW": "請輸入 1-4 位數字航班號"},
	"Generated callsign": {"zh_CN": "生成呼号", "en": "Generated callsign", "zh_TW": "生成呼號"},
	"Callsign confirmed. Prepare to contact ground.": {"zh_CN": "呼号已确认。准备联系地面管制。", "en": "Callsign confirmed. Prepare to contact ground.", "zh_TW": "呼號已確認。準備聯繫地面管制。"},
	"Contact Tower": {"zh_CN": "联系塔台", "en": "Contact Tower", "zh_TW": "聯繫塔台"},
	"Favorite this callsign": {"zh_CN": "收藏此呼号", "en": "Favorite this callsign", "zh_TW": "收藏此呼號"},
	"Saved to callsign collection": {"zh_CN": "已加入呼号收藏", "en": "Saved to callsign collection", "zh_TW": "已加入呼號收藏"},
	"Already saved": {"zh_CN": "已在收藏中", "en": "Already saved", "zh_TW": "已在收藏中"},
	"Section 1 · Aircraft data": {"zh_CN": "第 1 节 · 飞机数据", "en": "Section 1 · Aircraft data", "zh_TW": "第 1 節 · 飛機數據"},
	"Section 2 · Performance limits": {"zh_CN": "第 2 节 · 性能极限", "en": "Section 2 · Performance limits", "zh_TW": "第 2 節 · 性能極限"},
	"Section 3 · Today's callsign": {"zh_CN": "第 3 节 · 今日呼号", "en": "Section 3 · Today's callsign", "zh_TW": "第 3 節 · 今日呼號"},
	"Fill in the flight number, the system will generate your callsign.": {"zh_CN": "填入航班号,系统将自动生成完整呼号。", "en": "Fill in the flight number, the system will generate your callsign.", "zh_TW": "填入航班號,系統將自動生成完整呼號。"},

	# ---- 起飞前检查 ----
	"Pre-flight Check": {"zh_CN": "起飞前检查", "en": "Pre-flight Check", "zh_TW": "起飛前檢查"},
	"Fuel quantity confirmed": {"zh_CN": "燃油加满,引擎就绪", "en": "Fuel filled, engines ready", "zh_TW": "燃油加滿,引擎就緒"},
	"Flaps set to {0} deg": {"zh_CN": "襟翼设定为 {0}°", "en": "Flaps set to {0} deg", "zh_TW": "襟翼設定為 {0}°"},
	"Runway {0} assigned": {"zh_CN": "跑道 {0} 已分配", "en": "Runway {0} assigned", "zh_TW": "跑道 {0} 已分配"},
	"Landing gear down and locked": {"zh_CN": "起落架已放下并锁定", "en": "Landing gear down and locked", "zh_TW": "起落架已放下並鎖定"},
	"Run check item by item": {"zh_CN": "逐项检查", "en": "Run check item by item", "zh_TW": "逐項檢查"},
	"Skip checklist": {"zh_CN": "跳过检查", "en": "Skip checklist", "zh_TW": "跳過檢查"},
	"All checks passed!": {"zh_CN": "检查全部通过!", "en": "All checks passed!", "zh_TW": "檢查全部通過!"},

	# ---- ATC ----
	"Request Taxi": {"zh_CN": "请求滑行", "en": "Request Taxi", "zh_TW": "請求滑行"},
	"Ground": {"zh_CN": "地面管制", "en": "Ground", "zh_TW": "地面管制"},
	"Tower": {"zh_CN": "塔台", "en": "Tower", "zh_TW": "塔台"},
	"Callsign": {"zh_CN": "呼号", "en": "Callsign", "zh_TW": "呼號"},
	"Readback and confirm": {"zh_CN": "复诵并确认", "en": "Readback and confirm", "zh_TW": "複誦並確認"},
	"Start taxiing": {"zh_CN": "开始滑行", "en": "Start taxiing", "zh_TW": "開始滑行"},
	"ATC line": {"zh_CN": "通话记录", "en": "ATC line", "zh_TW": "通話記錄"},
	"You": {"zh_CN": "机组", "en": "You", "zh_TW": "機組"},
	"Ground, {0}: request taxi.": {"zh_CN": "地面,{0},请求滑行。", "en": "Ground, {0}: request taxi.", "zh_TW": "地面,{0},請求滑行。"},
	"{0}, taxi via Alpha to runway {1}, wind {2} at {3} knots.": {"zh_CN": "{0},经滑行道 Alpha 滑行至 {1} 号跑道,风向 {2},风速 {3} 节。", "en": "{0}, taxi via Alpha to runway {1}, wind {2} at {3} knots.", "zh_TW": "{0},經滑行道 Alpha 滑行至 {1} 號跑道,風向 {2},風速 {3} 節。"},
	"Blue runway appears on your map. Follow the line.": {"zh_CN": "小地图目标跑道已亮起蓝闪标记,跟随浅蓝路线。", "en": "Blue runway appears on your map. Follow the line.", "zh_TW": "小地圖目標跑道已亮起藍閃標記,跟隨淺藍路線。"},
	"Taxi to runway {0} via Alpha, {1}, wilco.": {"zh_CN": "经 Alpha 滑行至 {0} 号跑道,{1},照办。", "en": "Taxi to runway {0} via Alpha, {1}, wilco.", "zh_TW": "經 Alpha 滑行至 {0} 號跑道,{1},照辦。"},
	"{0}, stand by runway {1}. Cleared for takeoff when ready.": {"zh_CN": "{0},{1} 号跑道外等待。就绪后许可起飞。", "en": "{0}, stand by runway {1}. Cleared for takeoff when ready.", "zh_TW": "{0},{1} 號跑道外等待。就緒後許可起飛。"},
	"Readback complete. Rolling.": {"zh_CN": "复诵完毕,开始滑行。", "en": "Readback complete. Rolling.", "zh_TW": "複誦完畢,開始滑行。"},
	"Ground confirms. Taxi lights on. Blue line armed.": {"zh_CN": "地面证实。滑行灯开启,蓝色引导线已激活。", "en": "Ground confirms. Taxi lights on. Blue line armed.", "zh_TW": "地面證實。滑行燈開啟,藍色引導線已激活。"},

	# ---- 飞行 HUD ----
	"Hold W at runway 18 hold-short to take off.": {"zh_CN": "在 18 号跑道入口对准并长按 W 起飞。", "en": "Hold W at runway 18 hold-short to take off.", "zh_TW": "在 18 號跑道入口對準並長按 W 起飛。"},
	"Reached runway {0} hold-short. Align and hold W to take off.": {"zh_CN": "已到达 {0} 号跑道入口。对准跑道后长按 W 起飞。", "en": "Reached runway {0} hold-short. Align and hold W to take off.", "zh_TW": "已到達 {0} 號跑道入口。對準跑道後長按 W 起飛。"},
	"Please align with the runway first!": {"zh_CN": "请对准跑道后再起飞。", "en": "Please align with the runway first!", "zh_TW": "請對準跑道後再起飛。"},
	"Takeoff roll — holding W": {"zh_CN": "起飞滑跑中 — 长按 W", "en": "Takeoff roll — holding W", "zh_TW": "起飛滑跑中 — 長按 W"},
	"Throttle released — progress kept, hold W to resume": {"zh_CN": "已松油门 — 进度保留,长按 W 继续", "en": "Throttle released — progress kept, hold W to resume", "zh_TW": "已鬆油門 — 進度保留,長按 W 繼續"},
	"Take off now or brake!": {"zh_CN": "尽快起飞或减速!", "en": "Take off now or brake!", "zh_TW": "盡快起飛或減速!"},
	"Rotate! Pull up!": {"zh_CN": "抬轮!拉升!", "en": "Rotate! Pull up!", "zh_TW": "抬輪!拉升!"},
	"{0}, airborne, contact departure. Good flight.": {"zh_CN": "{0},已离地,联系离场管制。一路顺风。", "en": "{0}, airborne, contact departure. Good flight.", "zh_TW": "{0},已離地,聯繫離場管制。一路順風。"},
	"STALL! Lower the nose, push thrust!": {"zh_CN": "失速!压低机头,推满油门!", "en": "STALL! Lower the nose, push thrust!", "zh_TW": "失速!壓低機頭,推滿油門!"},
	"Climb to {0} m": {"zh_CN": "爬升至 {0} 米", "en": "Climb to {0} m", "zh_TW": "爬升至 {0} 米"},
	"Fly to waypoint ALPHA": {"zh_CN": "飞往航点 ALPHA", "en": "Fly to waypoint ALPHA", "zh_TW": "飛往航點 ALPHA"},
	"Waypoint ALPHA reached": {"zh_CN": "已到达航点 ALPHA", "en": "Waypoint ALPHA reached", "zh_TW": "已到達航點 ALPHA"},
	"Waypoint ALPHA": {"zh_CN": "航点 ALPHA", "en": "Waypoint ALPHA", "zh_TW": "航點 ALPHA"},
	"Return and land on runway {0}": {"zh_CN": "返回本场,降落 {0} 号跑道", "en": "Return and land on runway {0}", "zh_TW": "返回本場,降落 {0} 號跑道"},
	"Final approach — watch your speed": {"zh_CN": "最后进近 — 注意速度", "en": "Final approach — watch your speed", "zh_TW": "最後進近 — 注意速度"},
	"GO-AROUND! Full thrust, climb!": {"zh_CN": "复飞!推满油门,拉升!", "en": "GO-AROUND! Full thrust, climb!", "zh_TW": "復飛!推滿油門,拉升!"},
	"Crashed — reset to approach": {"zh_CN": "坠毁 — 已重置进近", "en": "Crashed — reset to approach", "zh_TW": "墜毀 — 已重置進近"},
	"Cruise hit: mission points +{0}": {"zh_CN": "巡航加分:任务积分 +{0}", "en": "Cruise hit: mission points +{0}", "zh_TW": "巡航加分:任務積分 +{0}"},
	"Mission points": {"zh_CN": "任务积分", "en": "Mission points", "zh_TW": "任務積分"},
	"Mission Panel (Tab)": {"zh_CN": "任务面板 (Tab)", "en": "Mission Panel (Tab)", "zh_TW": "任務面板 (Tab)"},
	"Map (M)": {"zh_CN": "地图 (M)", "en": "Map (M)", "zh_TW": "地圖 (M)"},
	"View (Space)": {"zh_CN": "视角 (Space)", "en": "View (Space)", "zh_TW": "視角 (Space)"},
	"Engines started. Ready for taxi.": {"zh_CN": "引擎已启动,准备滑行。", "en": "Engines started. Ready for taxi.", "zh_TW": "引擎已啟動,準備滑行。"},

	# ---- 仪表 ----
	"Speed": {"zh_CN": "速度", "en": "Speed", "zh_TW": "速度"},
	"Altitude": {"zh_CN": "高度", "en": "Altitude", "zh_TW": "高度"},
	"Heading": {"zh_CN": "航向", "en": "Heading", "zh_TW": "航向"},
	"V/S": {"zh_CN": "垂直速度", "en": "V/S", "zh_TW": "垂直速度"},
	"m/s": {"zh_CN": "米/秒", "en": "m/s", "zh_TW": "米/秒"},
	"m": {"zh_CN": "米", "en": "m", "zh_TW": "米"},
	"Gear Down": {"zh_CN": "起落架已放下", "en": "Gear Down", "zh_TW": "起落架已放下"},
	"Gear Up": {"zh_CN": "起落架已收上", "en": "Gear Up", "zh_TW": "起落架已收上"},
	"Wind": {"zh_CN": "风", "en": "Wind", "zh_TW": "風"},
	"at {0} kt": {"zh_CN": "风速 {0} 节", "en": "at {0} kt", "zh_TW": "風速 {0} 節"},
	"Crosswind": {"zh_CN": "侧风分量", "en": "Crosswind", "zh_TW": "側風分量"},
	"Runway left": {"zh_CN": "跑道剩余", "en": "Runway left", "zh_TW": "跑道剩餘"},
	"Required": {"zh_CN": "所需", "en": "Required", "zh_TW": "所需"},
	"Fuel": {"zh_CN": "燃油", "en": "Fuel", "zh_TW": "燃油"},

	# ---- 降落结算 ----
	"Flight complete!": {"zh_CN": "航班完成!", "en": "Flight complete!", "zh_TW": "航班完成!"},
	"Touchdown rate": {"zh_CN": "接地垂直速度", "en": "Touchdown rate", "zh_TW": "接地垂直速度"},
	"Centerline offset": {"zh_CN": "中心线偏差", "en": "Centerline offset", "zh_TW": "中心線偏差"},
	"Rating": {"zh_CN": "评分", "en": "Rating", "zh_TW": "評分"},
	"Distance flown": {"zh_CN": "飞行距离", "en": "Distance flown", "zh_TW": "飛行距離"},
	"km": {"zh_CN": "公里", "en": "km", "zh_TW": "公里"},
	"Safe landings +1": {"zh_CN": "安全降落 +1", "en": "Safe landings +1", "zh_TW": "安全降落 +1"},
	"Badge earned: {0}": {"zh_CN": "获得徽章:{0}", "en": "Badge earned: {0}", "zh_TW": "獲得徽章:{0}"},
	"Captain progress updated": {"zh_CN": "机长解锁进度已更新", "en": "Captain progress updated", "zh_TW": "機長解鎖進度已更新"},
	"New captain unlocked: {0}": {"zh_CN": "新机长解锁:{0}", "en": "New captain unlocked: {0}", "zh_TW": "新機長解鎖:{0}"},
	"Return to hangar": {"zh_CN": "返回机库", "en": "Return to hangar", "zh_TW": "返回機庫"},
	"Fly again": {"zh_CN": "再来一次", "en": "Fly again", "zh_TW": "再來一次"},
	"Runway excursion — rating capped at C": {"zh_CN": "偏离跑道 — 评分最高 C", "en": "Runway excursion — rating capped at C", "zh_TW": "偏離跑道 — 評分最高 C"},
	"HARD LANDING — rating capped at B": {"zh_CN": "重着陆 — 评分最高 B", "en": "HARD LANDING — rating capped at B", "zh_TW": "重著陸 — 評分最高 B"},
	"Great landing! Butter!": {"zh_CN": "超平稳着陆!如同黄油般丝滑", "en": "Great landing! Butter!", "zh_TW": "超平穩著陸!如同黃油般絲滑"},
	"Night flight complete": {"zh_CN": "夜间飞行完成", "en": "Night flight complete", "zh_TW": "夜間飛行完成"},
	"Crosswind landing complete": {"zh_CN": "侧风降落完成", "en": "Crosswind landing complete", "zh_TW": "側風降落完成"},

	# ---- 任务面板 ----
	"Mission Briefing": {"zh_CN": "任务简报", "en": "Mission Briefing", "zh_TW": "任務簡報"},
	"Objectives": {"zh_CN": "目标", "en": "Objectives", "zh_TW": "目標"},
	"Takeoff": {"zh_CN": "起飞", "en": "Takeoff", "zh_TW": "起飛"},
	"Kilometers flown": {"zh_CN": "已飞里程", "en": "Kilometers flown", "zh_TW": "已飛里程"},
	"Weather: crosswind {0} kt": {"zh_CN": "天气:侧风 {0} 节", "en": "Weather: crosswind {0} kt", "zh_TW": "天氣:側風 {0} 節"},
	"Weather: calm winds": {"zh_CN": "天气:微风", "en": "Weather: calm winds", "zh_TW": "天氣:微風"},
	"Night ops: runway lights on": {"zh_CN": "夜间任务:跑道灯光开启", "en": "Night ops: runway lights on", "zh_TW": "夜間任務:跑道燈光開啟"},

	# ---- 机长系统 ----
	"Captain System": {"zh_CN": "机长系统", "en": "Captain System", "zh_TW": "機長系統"},
	"Choose your captain. Each brings a small, balanced bonus.": {"zh_CN": "选择你的机长。每位机长提供小幅且平衡的加成。", "en": "Choose your captain. Each brings a small, balanced bonus.", "zh_TW": "選擇你的機長。每位機長提供小幅且平衡的加成。"},
	"Eagle Captain": {"zh_CN": "老鹰队长", "en": "Eagle Captain", "zh_TW": "老鷹隊長"},
	"Rosy Clouds": {"zh_CN": "云端玫瑰", "en": "Rosy Clouds", "zh_TW": "雲端玫瑰"},
	"Night Owl": {"zh_CN": "夜航者", "en": "Night Owl", "zh_TW": "夜航者"},
	"Storm Hunter": {"zh_CN": "风暴猎手", "en": "Storm Hunter", "zh_TW": "風暴獵手"},
	"Thousand-Mile Feather": {"zh_CN": "千里羽", "en": "Thousand-Mile Feather", "zh_TW": "千里羽"},
	"Golden Wings Medal": {"zh_CN": "金翼勋章", "en": "Golden Wings Medal", "zh_TW": "金翼勳章"},
	"Southwind Air": {"zh_CN": "南风航空", "en": "Southwind Air", "zh_TW": "南風航空"},
	"Eaststar Air": {"zh_CN": "东星航空", "en": "Eaststar Air", "zh_TW": "東星航空"},
	"Bluecargo": {"zh_CN": "蓝天货运", "en": "Bluecargo", "zh_TW": "藍天貨運"},
	"S100 Lark": {"zh_CN": "S100 云雀", "en": "S100 Lark", "zh_TW": "S100 雲雀"},
	"N320 Albatross": {"zh_CN": "N320 信天翁", "en": "N320 Albatross", "zh_TW": "N320 信天翁"},
	"T660 Heron": {"zh_CN": "T660 苍鹭", "en": "T660 Heron", "zh_TW": "T660 蒼鷺"},
	"Takeoff/landing stability": {"zh_CN": "起降稳定性", "en": "Takeoff/landing stability", "zh_TW": "起降穩定性"},
	"Fuel efficiency": {"zh_CN": "燃油效率", "en": "Fuel efficiency", "zh_TW": "燃油效率"},
	"ATC tolerance": {"zh_CN": "ATC 容错", "en": "ATC tolerance", "zh_TW": "ATC 容錯"},
	"+{0}%": {"zh_CN": "+{0}%", "en": "+{0}%", "zh_TW": "+{0}%"},
	"+{0} s": {"zh_CN": "+{0} 秒", "en": "+{0} s", "zh_TW": "+{0} 秒"},
	"Default captain, a steady pair of hands.": {"zh_CN": "默认机长,一双稳如老狗的手。", "en": "Default captain, a steady pair of hands.", "zh_TW": "默認機長,一雙穩如老狗的手。"},
	"Complete 10 safe landings.": {"zh_CN": "完成 10 次安全降落。", "en": "Complete 10 safe landings.", "zh_TW": "完成 10 次安全降落。"},
	"Complete one night flight.": {"zh_CN": "完成一次夜间飞行。", "en": "Complete one night flight.", "zh_TW": "完成一次夜間飛行。"},
	"Land successfully in crosswind.": {"zh_CN": "在侧风条件下成功降落。", "en": "Land successfully in crosswind.", "zh_TW": "在側風條件下成功降落。"},
	"Fly 100 km in total.": {"zh_CN": "累计飞行 100 公里。", "en": "Fly 100 km in total.", "zh_TW": "累計飛行 100 公里。"},
	"Complete 20 flights in total.": {"zh_CN": "累计完成 20 个航班。", "en": "Complete 20 flights in total.", "zh_TW": "累計完成 20 個航班。"},
	"Progress: {0}/{1}": {"zh_CN": "进度:{0}/{1}", "en": "Progress: {0}/{1}", "zh_TW": "進度:{0}/{1}"},
	"Use": {"zh_CN": "使用", "en": "Use", "zh_TW": "使用"},

	# ---- 设置 ----
	"Assist Level": {"zh_CN": "辅助等级", "en": "Assist Level", "zh_TW": "輔助等級"},
	"Novice assist": {"zh_CN": "新手辅助", "en": "Novice assist", "zh_TW": "新手輔助"},
	"Moderate assist": {"zh_CN": "中度辅助", "en": "Moderate assist", "zh_TW": "中度輔助"},
	"Realistic": {"zh_CN": "真实模式", "en": "Realistic", "zh_TW": "真實模式"},
	"Weather": {"zh_CN": "天气", "en": "Weather", "zh_TW": "天氣"},
	"Day": {"zh_CN": "白天", "en": "Day", "zh_TW": "白天"},
	"Night": {"zh_CN": "夜间", "en": "Night", "zh_TW": "夜間"},
	"Random": {"zh_CN": "随机", "en": "Random", "zh_TW": "隨機"},
	"Language": {"zh_CN": "语言", "en": "Language", "zh_TW": "語言"},
	"Language: {0}": {"zh_CN": "语言:{0}", "en": "Language: {0}", "zh_TW": "語言:{0}"},

	# ---- 日志 ----
	"No records yet. Fly a flight!": {"zh_CN": "暂无记录。快去飞一班吧!", "en": "No records yet. Fly a flight!", "zh_TW": "暫無記錄。快去飛一班吧!"},
	"Airport badges": {"zh_CN": "机场徽章", "en": "Airport badges", "zh_TW": "機場徽章"},
	"Callsign collection": {"zh_CN": "呼号收藏", "en": "Callsign collection", "zh_TW": "呼號收藏"},
	"Clear log": {"zh_CN": "清空日志", "en": "Clear log", "zh_TW": "清空日誌"},
	"Log cleared": {"zh_CN": "已清空", "en": "Log cleared", "zh_TW": "已清空"},

	# ---- 世界提示 ----
	"Welcome to ILIN — tower ready.": {"zh_CN": "欢迎来到 ILIN — 塔台就绪。", "en": "Welcome to ILIN — tower ready.", "zh_TW": "歡迎來到 ILIN — 塔台就緒。"},
	"Follow the light-blue line": {"zh_CN": "跟随浅蓝引导线滑行", "en": "Follow the light-blue line", "zh_TW": "跟隨淺藍引導線滑行"},
	"Taxi: W / A / D   ·   Brakes: S": {"zh_CN": "滑行:W / A / D   ·   刹车:S", "en": "Taxi: W / A / D   ·   Brakes: S", "zh_TW": "滑行:W / A / D   ·   剎車:S"},

	# ---- HUD 补充 ----
	"Power": {"zh_CN": "油门", "en": "Power", "zh_TW": "油門"},
	"Go-around (R)": {"zh_CN": "复飞 (R)", "en": "Go-around (R)", "zh_TW": "復飛 (R)"},
	"Taxi to runway {0}": {"zh_CN": "滑行至 {0} 号跑道入口", "en": "Taxi to runway {0}", "zh_TW": "滑行至 {0} 號跑道入口"},
	"Climb to waypoint ALPHA": {"zh_CN": "爬升并飞往航点 ALPHA", "en": "Climb to waypoint ALPHA", "zh_TW": "爬升並飛往航點 ALPHA"},
	"Turn back and land on runway {0}": {"zh_CN": "右盘旋返回,降落 {0} 号跑道", "en": "Turn back and land on runway {0}", "zh_TW": "右盤旋返回,降落 {0} 號跑道"},
	"Flight {0} — pilot report": {"zh_CN": "航班 {0} — 机长报告", "en": "Flight {0} — pilot report", "zh_TW": "航班 {0} — 機長報告"},
	"Ground speed": {"zh_CN": "地速", "en": "Ground speed", "zh_TW": "地速"},
	"Bounciest touchdown": {"zh_CN": "接地率", "en": "Touchdown rate", "zh_TW": "接地率"},
	"Off-centerline": {"zh_CN": "偏离中心线", "en": "Off-centerline", "zh_TW": "偏離中心線"},
	"Too fast at touchdown": {"zh_CN": "接地速度过大", "en": "Too fast at touchdown", "zh_TW": "接地速度過大"},
	"Prototype crashed": {"zh_CN": "坠毁 — 航班终止", "en": "Crashed — flight aborted", "zh_TW": "墜毀 — 航班終止"},
	"Day flight complete": {"zh_CN": "白天航班完成", "en": "Day flight complete", "zh_TW": "白天航班完成"},

	# ---- MSFS 风格菜单 ----
	"Gear": {"zh_CN": "起落架", "en": "Gear", "zh_TW": "起落架"},
	"Date": {"zh_CN": "日期", "en": "Date", "zh_TW": "日期"},
	"Home": {"zh_CN": "首页", "en": "Home", "zh_TW": "首頁"},
	"Aircraft": {"zh_CN": "飞机", "en": "Aircraft", "zh_TW": "飛機"},
	"Pilots": {"zh_CN": "机长", "en": "Pilots", "zh_TW": "機長"},
	"Log": {"zh_CN": "日志", "en": "Log", "zh_TW": "日誌"},
	"Options": {"zh_CN": "选项", "en": "Options", "zh_TW": "選項"},
	"World Map": {"zh_CN": "世界地图", "en": "World Map", "zh_TW": "世界地圖"},
	"FLY": {"zh_CN": "开始飞行", "en": "FLY", "zh_TW": "開始飛行"},
	"Flight Simulation": {"zh_CN": "飞行模拟", "en": "Flight Simulation", "zh_TW": "飛行模擬"},
	"Flight planner": {"zh_CN": "飞行计划", "en": "Flight planner", "zh_TW": "飛行計劃"},
	"Flight plan": {"zh_CN": "航班计划", "en": "Flight plan", "zh_TW": "航班計劃"},
	"Departure": {"zh_CN": "出发机场", "en": "Departure", "zh_TW": "出發機場"},
	"Arrival": {"zh_CN": "到达机场", "en": "Arrival", "zh_TW": "到達機場"},
	"Route": {"zh_CN": "航线", "en": "Route", "zh_TW": "航線"},
	"Runway 18": {"zh_CN": "18 号跑道", "en": "Runway 18", "zh_TW": "18 號跑道"},
	"Local circuit": {"zh_CN": "本场起落航线", "en": "Local circuit", "zh_TW": "本場起落航線"},
	"Training route": {"zh_CN": "训练航线", "en": "Training route", "zh_TW": "訓練航線"},
	"Flight conditions": {"zh_CN": "飞行条件", "en": "Flight conditions", "zh_TW": "飛行條件"},
	"Time": {"zh_CN": "时段", "en": "Time", "zh_TW": "時段"},
	"Dusk": {"zh_CN": "黄昏", "en": "Dusk", "zh_TW": "黃昏"},
	"Light wind": {"zh_CN": "微风", "en": "Light wind", "zh_TW": "微風"},
	"Strong wind": {"zh_CN": "强风", "en": "Strong wind", "zh_TW": "強風"},
	"Dark": {"zh_CN": "深色", "en": "Dark", "zh_TW": "深色"},
	"Light": {"zh_CN": "浅色", "en": "Light", "zh_TW": "淺色"},
	"Theme": {"zh_CN": "主题", "en": "Theme", "zh_TW": "主題"},
	"General": {"zh_CN": "通用", "en": "General", "zh_TW": "通用"},
	"Assistance": {"zh_CN": "飞行辅助", "en": "Assistance", "zh_TW": "飛行輔助"},
	"Appearance": {"zh_CN": "外观", "en": "Appearance", "zh_TW": "外觀"},
	"Applies to every menu and panel.": {"zh_CN": "应用于所有菜单与面板。", "en": "Applies to every menu and panel.", "zh_TW": "應用於所有選單與面板。"},
	"Switch between the night chart and the daylight chart.": {"zh_CN": "在夜航图与白昼航图之间切换。", "en": "Switch between the night chart and the daylight chart.", "zh_TW": "在夜航圖與白晝航圖之間切換。"},
	"Default flight conditions": {"zh_CN": "默认飞行条件", "en": "Default flight conditions", "zh_TW": "默認飛行條件"},
	"Used when you open the world map.": {"zh_CN": "打开世界地图时使用。", "en": "Used when you open the world map.", "zh_TW": "打開世界地圖時使用。"},
	"How much the aircraft helps you hold the attitude.": {"zh_CN": "飞机在姿态保持上提供的辅助程度。", "en": "How much the aircraft helps you hold the attitude.", "zh_TW": "飛機在姿態保持上提供的輔助程度。"},
	"Novice auto-levels the wings; realistic leaves everything to you.": {"zh_CN": "新手辅助会自动改平机翼;真实模式全部交给玩家。", "en": "Novice auto-levels the wings; realistic leaves everything to you.", "zh_TW": "新手輔助會自動改平機翼;真實模式全部交給玩家。"},
	"Assist affects pitch and roll authority during flight, never the scoring rules.": {"zh_CN": "辅助只影响飞行中的俯仰与滚转权限,不影响评分规则。", "en": "Assist affects pitch and roll authority during flight, never the scoring rules.", "zh_TW": "輔助只影響飛行中的俯仰與滾轉權限,不影響評分規則。"},
	"Interface language": {"zh_CN": "界面语言", "en": "Interface language", "zh_TW": "介面語言"},
	"The interface reloads immediately.": {"zh_CN": "界面会立即重新载入。", "en": "The interface reloads immediately.", "zh_TW": "介面會立即重新載入。"},
	"About": {"zh_CN": "关于", "en": "About", "zh_TW": "關於"},
	"Controls": {"zh_CN": "操作", "en": "Controls", "zh_TW": "操作"},
	"International Airport": {"zh_CN": "国际机场", "en": "International Airport", "zh_TW": "國際機場"},
	"VFR": {"zh_CN": "目视飞行", "en": "VFR", "zh_TW": "目視飛行"},
	"waypoint": {"zh_CN": "航点", "en": "waypoint", "zh_TW": "航點"},
	"Current aircraft": {"zh_CN": "当前机型", "en": "Current aircraft", "zh_TW": "當前機型"},
	"Current captain": {"zh_CN": "当前机长", "en": "Current captain", "zh_TW": "當前機長"},
	"Total flights": {"zh_CN": "总航班数", "en": "Total flights", "zh_TW": "總航班數"},
	"Safe landings": {"zh_CN": "安全降落", "en": "Safe landings", "zh_TW": "安全降落"},
	"Total distance": {"zh_CN": "总里程", "en": "Total distance", "zh_TW": "總里程"},
	"Available aircraft": {"zh_CN": "可选机型", "en": "Available aircraft", "zh_TW": "可選機型"},
	"Aircraft data": {"zh_CN": "飞机数据", "en": "Aircraft data", "zh_TW": "飛機數據"},
	"Airline": {"zh_CN": "所属航空", "en": "Airline", "zh_TW": "所屬航空"},
	"Notes": {"zh_CN": "备注", "en": "Notes", "zh_TW": "備註"},
	"Change": {"zh_CN": "更改", "en": "Change", "zh_TW": "更改"},
	"Select this aircraft": {"zh_CN": "选择此机型", "en": "Select this aircraft", "zh_TW": "選擇此機型"},
	"Hangar": {"zh_CN": "机库", "en": "Hangar", "zh_TW": "機庫"},
	"Choose your aircraft": {"zh_CN": "选择你的飞机", "en": "Choose your aircraft", "zh_TW": "選擇你的飛機"},
	"Pick an aircraft to inspect its performance, then confirm below.": {"zh_CN": "选择机型查看性能参数,然后在下方确认。", "en": "Pick an aircraft to inspect its performance, then confirm below.", "zh_TW": "選擇機型查看性能參數,然後在下方確認。"},
	"Flight manual": {"zh_CN": "飞行手册", "en": "Flight manual", "zh_TW": "飛行手冊"},
	"Pre-flight": {"zh_CN": "起飞前", "en": "Pre-flight", "zh_TW": "起飛前"},
	"Run the four items or skip them. The engines start when the checklist is complete.": {"zh_CN": "逐项完成四项检查,或直接跳过。检查完成后启动引擎。", "en": "Run the four items or skip them. The engines start when the checklist is complete.", "zh_TW": "逐項完成四項檢查,或直接跳過。檢查完成後啟動引擎。"},
	"Recent flights": {"zh_CN": "最近航班", "en": "Recent flights", "zh_TW": "最近航班"},
	"Clearance": {"zh_CN": "放行许可", "en": "Clearance", "zh_TW": "放行許可"},
	"LIVE": {"zh_CN": "实时", "en": "LIVE", "zh_TW": "即時"},
	"Next: flight manual and pre-flight checklist.": {"zh_CN": "下一步:飞行手册与起飞前检查。", "en": "Next: flight manual and pre-flight checklist.", "zh_TW": "下一步:飛行手冊與起飛前檢查。"},
	"Flight paused": {"zh_CN": "航班暂停", "en": "Flight paused", "zh_TW": "航班暫停"},
	"Paused": {"zh_CN": "已暂停", "en": "Paused", "zh_TW": "已暫停"},
	"Resume flight": {"zh_CN": "继续飞行", "en": "Resume flight", "zh_TW": "繼續飛行"},
	"Restart flight": {"zh_CN": "重新开始航班", "en": "Restart flight", "zh_TW": "重新開始航班"},
	"Return to world map": {"zh_CN": "返回世界地图", "en": "Return to world map", "zh_TW": "返回世界地圖"},
	"Quit game": {"zh_CN": "退出游戏", "en": "Quit game", "zh_TW": "退出遊戲"},
	"Press ESC to resume": {"zh_CN": "按 ESC 继续", "en": "Press ESC to resume", "zh_TW": "按 ESC 繼續"},
	"Pending": {"zh_CN": "待定", "en": "Pending", "zh_TW": "待定"},
	"Flight Report": {"zh_CN": "航班报告", "en": "Flight Report", "zh_TW": "航班報告"},
	"Back to main menu": {"zh_CN": "返回主菜单", "en": "Back to main menu", "zh_TW": "返回主選單"},
	"Start from the apron": {"zh_CN": "从停机坪开始", "en": "Start from the apron", "zh_TW": "從停機坪開始"},
	"Free flight from ILIN International. Taxi via Alpha to runway 18, climb to 260 m, fly to waypoint ALPHA and return to land.": {"zh_CN": "从 ILIN 国际机场出发,经 Alpha 滑行道进入 18 号跑道,爬升至 260 米,飞往 ALPHA 航点后返场着陆。", "en": "Free flight from ILIN International. Taxi via Alpha to runway 18, climb to 260 m, fly to waypoint ALPHA and return to land.", "zh_TW": "從 ILIN 國際機場出發,經 Alpha 滑行道進入 18 號跑道,爬升至 260 米,飛往 ALPHA 航點後返場著陸。"},
	"A light single-engine trainer. Gentle handling, ideal for learning the local route.": {"zh_CN": "单发轻型教练机。操控轻盈,适合熟悉本场航线。", "en": "A light single-engine trainer. Gentle handling, ideal for learning the local route.", "zh_TW": "單發輕型教練機。操控輕盈,適合熟悉本場航線。"},
	"A twin-engine light transport. Faster cruise and a longer range, still forgiving.": {"zh_CN": "双发轻型运输机。巡航更快、航程更远,依然容易上手。", "en": "A twin-engine light transport. Faster cruise and a longer range, still forgiving.", "zh_TW": "雙發輕型運輸機。巡航更快、航程更遠,依然容易上手。"},
	"A twin turboprop freighter. Heavy, stable, and it demands higher takeoff and landing speeds.": {"zh_CN": "双发涡桨货机。机身更重更稳,但起降速度更高。", "en": "A twin turboprop freighter. Heavy, stable, and it demands higher takeoff and landing speeds.", "zh_TW": "雙發渦槳貨機。機身更重更穩,但起降速度更高。"},
	"Controls help": {"zh_CN": "W / S  加速 / 反推      A / D  大角度转向      左 / 右方向键  轻微转向\n方向键上 / 下  俯仰      空格  切换视角\nE  地图      Q  起落架      F1  切换视角      R  复飞      ESC  暂停", "en": "W / S  throttle      A / D  steer\nArrow Up / Down  pitch      Space  cycle view\nM  map      Tab  mission panel      R  go-around      ESC  pause", "zh_TW": "W / S  加速 / 反推      A / D  大角度轉向      左 / 右方向鍵  輕微轉向\n方向鍵上 / 下  俯仰      空格  切換視角\nE  地圖      Q  起落架      F1  切換視角      R  復飛      ESC  暫停"},

	# ---- 教程 ----
	"Tutorial": {"zh_CN": "教程", "en": "Tutorial", "zh_TW": "教程"},
	"Skip tutorial": {"zh_CN": "跳过教程", "en": "Skip tutorial", "zh_TW": "跳過教程"},
	"Tutorial · Taxi": {"zh_CN": "滑行到跑道", "en": "Tutorial · Taxi", "zh_TW": "滑行到跑道"},
	"Hold W to taxi, use A / D to steer and S to brake. Follow the light-blue line to runway 18.": {"zh_CN": "按住 W 加油门滑行,用 A / D 转向,S 刹车。跟着地面浅蓝色引导线滑到 18 号跑道入口。", "en": "Hold W to taxi, use A / D to steer and S to brake. Follow the light-blue line to runway 18.", "zh_TW": "按住 W 加油門滑行,用 A / D 轉向,S 剎車。跟著地面淺藍色引導線滑到 18 號跑道入口。"},
	"Tutorial · Takeoff": {"zh_CN": "对准跑道起飞", "en": "Tutorial · Takeoff", "zh_TW": "對準跑道起飛"},
	"Line up on the centerline and hold W. At rotate speed, hold Up to lift off, then keep climbing.": {"zh_CN": "把机头对正跑道中线,长按 W 加速。达到抬轮速度后按住方向键上抬轮,离地后保持爬升。", "en": "Line up on the centerline and hold W. At rotate speed, hold Up to lift off, then keep climbing.", "zh_TW": "把機頭對正跑道中線,長按 W 加速。達到抬輪速度後按住方向鍵上抬輪,離地後保持爬升。"},
	"Tutorial · Climb": {"zh_CN": "爬升到 260 米", "en": "Tutorial · Climb", "zh_TW": "爬升到 260 米"},
	"Hold W for full power and use the Up / Down keys to hold a steady climb to 260 m.": {"zh_CN": "按住 W 保持满推力,用方向键上 / 下控制俯仰,稳定爬升到 260 米。", "en": "Hold W for full power and use the Up / Down keys to hold a steady climb to 260 m.", "zh_TW": "按住 W 保持滿推力,用方向键上 / 下控制俯仰,穩定爬升到 260 米。"},
	"Tutorial · Waypoint": {"zh_CN": "飞往航点 ALPHA", "en": "Tutorial · Waypoint", "zh_TW": "飛往航點 ALPHA"},
	"Bank with A / D and follow the waypoint marker. A gentle turn is enough at this speed.": {"zh_CN": "用 A / D 压坡度转向,跟着航点标记飞。这个速度下轻压坡度就够了。", "en": "Bank with A / D and follow the waypoint marker. A gentle turn is enough at this speed.", "zh_TW": "用 A / D 壓坡度轉向,跟著航點標記飛。這個速度下輕壓坡度就夠了。"},
	"Tutorial · Return": {"zh_CN": "返场着陆", "en": "Tutorial · Return", "zh_TW": "返場著陸"},
	"Return to runway 18, slow to landing speed and flare just before touchdown.": {"zh_CN": "返回 18 号跑道,减速到着陆速度,接地前轻轻拉平。", "en": "Return to runway 18, slow to landing speed and flare just before touchdown.", "zh_TW": "返回 18 號跑道,減速到著陸速度,接地前輕輕拉平。"},
	"Map": {"zh_CN": "地图", "en": "Map", "zh_TW": "地圖"},
	"View": {"zh_CN": "视角", "en": "View", "zh_TW": "視角"},
}

func _enter_tree() -> void:
	current_lang = _load_saved_lang()
	_rebuild_and_apply(current_lang)

func set_language(lang: String) -> void:
	if lang in LANGS and lang != current_lang:
		_rebuild_and_apply(lang)
		language_changed.emit(lang)
		_save_lang(lang)

func _rebuild_and_apply(lang: String) -> void:
	TranslationServer.clear()
	for entry in LANGS:
		var t := Translation.new()
		t.locale = entry
		for key in MESSAGES:
			var pack: Dictionary = MESSAGES[key]
			if pack.has(entry):
				t.add_message(key, pack[entry])
		TranslationServer.add_translation(t)
	current_lang = lang
	TranslationServer.set_locale(lang)

func t(key: String, args: Array = []) -> String:
	return f(tr(key), args)

func f(pattern: String, args: Array) -> String:
	var out: String = pattern
	for i in args.size():
		out = out.replace("{%d}" % i, str(args[i]))
	return out

func _load_saved_lang() -> String:
	var path := "user://skypilot_settings.json"
	if FileAccess.file_exists(path):
		var file := FileAccess.open(path, FileAccess.READ)
		if file:
			var data = JSON.parse_string(file.get_as_text())
			if data is Dictionary and data.has("lang"):
				return str(data["lang"])
	return DEFAULT_LANG

func _save_lang(lang: String) -> void:
	var file := FileAccess.open("user://skypilot_settings.json", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"lang": lang}))
