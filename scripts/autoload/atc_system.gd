extends Node
## ATCSystem — 塔台/地面管制对话生成(三步起飞核对 + 离地播报)

signal message_added(speaker: String, text: String)

var messages: Array[Dictionary] = []

func reset() -> void:
	messages.clear()

func say(speaker: String, key: String, args: Array = []) -> void:
	var text := I18n.t(key, args)
	messages.append({"speaker": speaker, "text": text})
	if messages.size() > 40:
		messages.pop_front()
	message_added.emit(speaker, text)

# ---- 三步起飞核对 ----
func step1_request_taxi() -> void:
	var cs := GameState.callsign
	say("you", "Ground, {0}: request taxi.", [cs])
	get_tree().create_timer(1.2).timeout.connect(func() -> void:
		say("ground", "{0}, taxi via Alpha to runway {1}, wind {2} at {3} knots.",
			[cs, GameState.assigned_runway, GameState.weather["dir_deg"], GameState.weather["kt"]])
		say("tower", "Blue runway appears on your map. Follow the line.", [])
	)

func step2_readback() -> void:
	var cs := GameState.callsign
	say("you", "Taxi to runway {0} via Alpha, {1}, wilco.", [GameState.assigned_runway, cs])
	get_tree().create_timer(1.0).timeout.connect(func() -> void:
		say("tower", "{0}, stand by runway {1}. Cleared for takeoff when ready.",
			[cs, GameState.assigned_runway])
	)

func step3_start_taxi() -> void:
	say("you", "Readback complete. Rolling.", [])
	get_tree().create_timer(0.8).timeout.connect(func() -> void:
		say("tower", "Ground confirms. Taxi lights on. Blue line armed.", [])
		get_tree().create_timer(2.0).timeout.connect(func() -> void:
			say("tower", "Engines started. Ready for taxi.", [])
		)
	)

# ---- 飞行中的播报 ----
func announce_holdshort() -> void:
	say("tower", "Reached runway {0} hold-short. Align and hold W to take off.",
		[GameState.assigned_runway])

func announce_not_aligned() -> void:
	say("tower", "Please align with the runway first!", [])

func announce_airborne() -> void:
	say("tower", "{0}, airborne, contact departure. Good flight.", [GameState.callsign])

func announce_goaround() -> void:
	say("tower", "GO-AROUND! Full thrust, climb!", [])

func announce_stall() -> void:
	say("tower", "STALL! Lower the nose, push thrust!", [])
