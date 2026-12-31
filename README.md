# SkyPilot

<p align="center">
  <img src="./hgspace-games-logo.png" alt="HGSpace Games" width="320">
</p>

SkyPilot 是一款使用 **Godot 4** 开发的轻量级飞行模拟游戏。你将从航司机坪出发，完成滑行、起飞、爬升、航路点飞行、返场进近与着陆的完整航班流程，并在飞行日志中解锁不同机长与徽章。

项目基于开源的 [Simplified Flight Simulation Library](./addons/simplified_flightsim)（MIT，fbcosentino），在纯 GDScript 飞行模块之上搭建了完整的游戏流程、ATC 对话、HUD 与界面。

## 特性

- **完整航班流程**：主菜单 → 机库 → 飞行手册 → 检查单 → ATC 放行 → 滑行 → 起飞 → 巡航 → 进近 → 着陆结算
- **三步 ATC 对话**：地面滑行申请、复诵、塔台放行与离地播报
- **多机型**：S100 Lark、N320 Albatross、T660 Heron，各有独立的性能参数与涂装
- **环境与天气**：白天 / 黄昏 / 夜间时段，微风 / 侧风 / 强风档位，程序化天空、云层与跑道灯光
- **机长与收集要素**：可解锁机长、徽章、航班日志与个人纪录
- **辅助与教学**：新手引导、检查单、高度 / 航向 HUD、小地图与大地图
- **三语支持**：简体中文 / English / 繁體中文
- **主题切换**：浅色 / 深色界面

## 操作说明

| 按键 | 功能 |
| --- | --- |
| `W` / `S` | 增加 / 减少油门 |
| `A` / `D` | 左 / 右转向 |
| `↑` / `↓` | 抬头 / 低头（俯仰） |
| `←` / `→` | 地面前轮转向 |
| `Q` | 收放起落架 |
| `F1` | 切换视角 |
| `E` | 打开 / 关闭大地图 |
| `R` | 复飞（空中） |
| `Tab` | 任务面板 |
| `Esc` | 暂停菜单 |

> 具体按键会显示在游戏内飞行手册中。

## 运行项目

1. 安装 [Godot Engine](https://godotengine.org/download) 4.7 或更新版本（Forward Plus 渲染，Jolt Physics）。
2. 在 Godot 项目管理器中导入本目录的 `project.godot`。
3. 按 `F5` 运行主场景（`res://scenes/main.tscn`）。

也可以直接命令行运行：

```bash
godot --path .
```

## 目录结构

```
├── scenes/                 主场景
├── scripts/
│   ├── autoload/           I18n 三语、FlightDB 数据、GameState 状态/存档、ATCSystem
│   ├── core/               GameFlow 流程总控、SkyAircraft 机体、GameCamera 相机
│   └── ui/                 主菜单、机库、手册、检查单、ATC、机长、日志、HUD、地图等
├── assets/                 机场与飞机模型、云层着色器
├── example/                飞行模拟插件自带示例（见 addons/simplified_flightsim）
├── addons/
│   ├── simplified_flightsim/  简化飞行模拟库（MIT）
│   └── godot-mcp/          开发者向的 Godot MCP 编辑器插件
├── docs/                   插件文档配图
└── tests/                  自动驾驶与探针测试脚本
```

## 测试脚本

`tests/` 目录包含用于自动化验证飞行逻辑的脚本，例如 `auto_pilot.gd`、`auto_drive_main.tscn`、`probe_pitch.gd`，可在 Godot 中直接运行对应场景或脚本进行调试。

## 许可证

- 本项目代码与游戏内容以 [MIT License](./LICENSE) 开源，Copyright (c) 2026 HGSpace-Studio。
- `addons/simplified_flightsim/` 来自 fbcosentino 的 Simplified Flight Simulation Library，遵循其自带的 [MIT License](./addons/simplified_flightsim/LICENSE)，原文文档见 [插件 README](./addons/simplified_flightsim/README.md)。
- `addons/godot-mcp/` 为第三方 Godot MCP 插件，遵循其文件内声明的 AGPL-3.0-or-later 许可证，仅用于本地开发调试，不参与游戏运行逻辑。
