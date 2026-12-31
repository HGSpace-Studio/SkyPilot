extends SceneTree
## tests/probe_pitch.gd — 直接测量 Steering 升降舵符号与强度,以及俯仰自然稳定性。

func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var probe := Node.new()
	probe.name = "Probe"
	probe.set_script(load("res://tests/probe_pitch_body.gd"))
	root.add_child.call_deferred(probe)
