# 回视 / Retrospect

一个用 **Godot 4** 制作的第一人称叙事游戏：回到老房子里，回望一段与心理疾病共处的家庭记忆。

> 项目仍在早期开发中——目前完成的部分是**界面流程**与**家场景的土建结构**（墙体、门窗、走廊），家具与剧情内容尚未进场。

## 现状

- **主流程**：启动页（四段：徽标 → 引擎/托管 → 光敏警告 → 内容提示，任意键逐页跳过）→ 主菜单 → 家场景
- **家场景**：程序化生成的户型（`scripts/game/apartment.gd` 数据驱动），第一人称行走（WASD + 鼠标），Esc 呼出暂停菜单
- **设置**：显示（分辨率 / 显示模式 / 垂直同步 / 视场角，窗口相关改动按「应用」提交）、画质（含渲染比例）、音频（滑杆实时生效）、内容（血腥表现开关）、操作（占位）
- **音频**：菜单环境曲与界面音效，音量独立可调，进游玩场景自动淡出

## 运行

1. 安装 [Godot 4.x](https://godotengine.org/download)
2. 用 Godot 打开本项目根目录的 `project.godot`
3. 按 `F5` 运行

开发辅助脚本（可选）：

```bash
# 生成程序化贴图（需要 Python + numpy + pillow）
python tools/gen_textures.py
python tools/prep_textures.py

# 截图工具：渲染场景指定机位，用于检查土建与界面
godot --path . --script tools/shot_room.gd
godot --path . --script tools/shot.gd -- res://scenes/ui/main_menu.tscn ui_menu 1.0
```

## 目录结构

```
scenes/    ui/（启动页、主菜单、设置、暂停菜单） game/（玩家） world/（家场景）
scripts/   core/（全局服务：设置、音乐、音效、场景切换） game/ ui/
assets/    brand/（标志与图标） fonts/ textures/ models/
shaders/   菜单背景（近黑渐变 + 漂移暖光斑 + 颗粒）
tools/     贴图生成 / 截图 / 设置自检等开发脚本
themes/    UI 主题
```

## 内容提示

本作包含与心理疾病相关的暗黑情节，可能涉及自伤、病情发作和血腥元素以及暴力思想的标签。这些内容用来呈现患者的真实生活状态，契合游戏目标，而不是过度渲染、夸大或宣扬、倡导。本作无意冒犯任何正在受困于心理疾病的人，作者本人也是其中之一。请在游玩之前仔细斟酌考虑，而不要逞强。如果你对这类内容感到不适，请谨慎游玩，或是直接退出。

## 许可

- 本项目整体以 **GNU GPL v3.0** 发布（见 [LICENSE](LICENSE)）
- 第三方素材（Godot 标志、GitHub 标志、Poly Haven 贴图等）的来源与许可逐项记录在 [CREDITS.md](CREDITS.md)
