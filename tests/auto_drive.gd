extends SceneTree
## tests/auto_drive.gd — headless 端到端流程验证入口
## 运行:godot --headless --script tests/auto_drive.gd

func _initialize() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var pilot := Node.new()
	pilot.name = "AutoPilot"
	pilot.set_script(load("res://tests/auto_pilot.gd"))
	root.add_child.call_deferred(pilot)
