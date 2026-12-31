extends Node
## tests/auto_drive_main.gd — 作为可运行场景包装 headless 端到端测试。
## 用 run_project(scene=res://tests/auto_drive_main.tscn, headless=true) 运行。
## 输出走 print -> user://logs/godot.log;成功 quit(0),失败 quit(1)。

var _done := false


func _ready() -> void:
	# 看门狗:防止 pilot 卡死导致进程永不退出
	get_tree().create_timer(600.0).timeout.connect(func() -> void:
		if not _done:
			print("[AUTO][FAIL] watchdog timeout (600s)")
			get_tree().quit(2)
	)
	# Main 直接挂到 /root(auto_pilot.gd 以 /root/Main 查找),先于 pilot 加入
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	var pilot := Node.new()
	pilot.name = "AutoPilot"
	pilot.set_script(load("res://tests/auto_pilot.gd"))
	add_child.call_deferred(pilot)
