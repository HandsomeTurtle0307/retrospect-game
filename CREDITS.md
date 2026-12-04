# 素材来源与许可

本项目整体以 **GNU General Public License v3.0** 发布（见 `LICENSE`）。
下列第三方素材的许可与来源分别记录，互不影响。

## 素材准入规则

- 外部模型、纹理、音频必须来自可商用、免费/CC0、无需署名或简单署名的合规来源；禁止版权受限、禁止商用、来源不明的素材。
- 每个素材必须在 `CREDITS.md` 记录：名称、作者、来源 URL、许可、处理方式；需要时附下载日期并保留许可原文。
- 优先 CC0；其次为允许商用的简单署名许可，并严格满足其署名要求。
- 3D 材质优先使用完整 PBR 贴图组（albedo/base color、normal、roughness，必要时 metallic/AO），按 Godot PBR 规范导入；不要只用平面色冒充 PBR。缺少 PBR 的素材需说明原因或补齐后再用。

## Godot Engine 标志

- 文件：`assets/brand/godot_logo_mono_dark.svg`、`assets/brand/godot_icon_mono_dark.svg`
- 作者：Godot Engine contributors / Godot Foundation
- 来源：https://godotengine.org/press/
- 许可：CC BY 4.0（https://creativecommons.org/licenses/by/4.0/）
- 下载日期：2026-11-30
- 用途：启动页第 1 屏的"以 Godot 制作"标识，未作变形，不暗示官方背书。
- 详见 `assets/brand/LICENSE-godot-logo.txt`

## 项目图标

- `assets/brand/icon_candidate_b_window.png` —— 细节版（512×512，油画质感雨窗）
- `assets/brand/icon_flat.png` —— 平涂版（512×512，同一构图去细节，专供小尺寸与运行时图标）
- `assets/brand/icon.ico` —— Windows 多尺寸图标：256/128/64 用细节版，48/32/16 用平涂版
- `assets/brand/icon_candidate_a_bed.png` —— 备选（床头背影），留作封面素材
- 生成方式：AI 图像生成（2026-11-30），平涂版为原图图生图重绘
- 后期：裁掉右下角水印，居中裁切正方形并缩放
- 说明：不含第三方摄影或插画素材

## 字体

- 文件：`assets/fonts/NotoSansSC-Regular.otf`、`assets/fonts/NotoSansSC-Bold.otf`
- 字体：Noto Sans SC（思源黑体同源）
- 作者：Copyright 2014-2021 Adobe，Google / Noto 项目维护
- 许可：SIL Open Font License 1.1（见 `assets/fonts/OFL.txt`）
- 说明：可随作品嵌入与分发，不得单独售卖字体；衍生版本不得使用保留字体名 "Source"。

## 雨声

- 文件：`assets/audio/amb_rain_*.wav`
- 生成方式：`tools/gen_audio.py` 程序化合成（本项目原创，随项目同许可发布）

## 背景音乐（菜单）

- 文件：`assets/audio/music/menu_theme_velariomusic_relax.mp3`
- 名称：Relax
- 作者：VelarioMusic
- 来源：Pixabay
- 许可：Pixabay Content License（https://pixabay.com/service/license-summary/）；可免费商用、无需署名；不得把音乐文件单独再分发
- 备注：替换早期程序化生成的 `menu_theme.wav`

## 环境音（街道人声）

- 文件：`assets/audio/ambience/amb_voice_walla_amber2023.mp3`
- 名称：Walla-1
- 作者：Amber2023
- 来源：Pixabay
- 许可：Pixabay Content License（https://pixabay.com/service/license-summary/）；可免费商用、无需署名；不得把音频文件单独再分发
- 备注：原始街道嘈杂人声，替换之前的程序化合成人声；游戏内会经过 Outside 总线低通，后续再按距离/遮挡做更细的处理

## 环境音（教室人声，预留）

- 文件：`assets/audio/ambience/amb_classroom_walla_ejah.mp3`
- 名称：Crowd walla - small busy room
- 作者：ejah_music
- 来源：Pixabay
- 许可：Pixabay Content License（https://pixabay.com/service/license-summary/）；可免费商用、无需署名；不得把音频文件单独再分发
- 备注：为学校/教室场景预留，当前尚未接入任何场景

## 环境音（夜晚，含虫鸣/风/远处狗叫）

- 文件：`assets/audio/ambience/amb_night_atmosphere_photos.mp3`
- 名称：Dog Barking in the Distance
- 作者：photos_
- 来源：Pixabay
- 许可：Pixabay Content License（https://pixabay.com/service/license-summary/）；可免费商用、无需署名；不得把音频文件单独再分发
- 备注：7 秒夜录；作为夜间环境底层循环使用，不单独当作狗吠事件

## 环境音（自行车铃）

- 文件：`assets/audio/ambience/sfx_bicycle_bell_arunangshubanerjee.mp3`
- 名称：Distant Bicycle Bell Ring - Realistic Ambient Sound for Storytelling
- 作者：arunangshubanerjee
- 来源：Pixabay
- 许可：Pixabay Content License（https://pixabay.com/service/license-summary/）；可免费商用、无需署名；不得把音频文件单独再分发
- 备注：1 秒单次音效，作为远处自行车经过的随机事件

## 环境音（大风）

- 文件：`assets/audio/ambience/amb_wind_dragon_studio.mp3`
- 名称：Wind Blowing
- 作者：DRAGON-STUDIO
- 来源：Pixabay
- 许可：Pixabay Content License（https://pixabay.com/service/license-summary/）；可免费商用、无需署名；不得把音频文件单独再分发
- 备注：30 秒环境循环，替换之前程序化合成的风吹树叶

## 环境音（清晨鸟鸣/微风）

- 文件：`assets/audio/ambience/amb_morning_freesound.mp3`
- 名称：Woods Ambience Summer UK Birds Light Wind Through Trees 4
- 作者：freesound_community
- 来源：Pixabay
- 许可：Pixabay Content License（https://pixabay.com/service/license-summary/）；可免费商用、无需署名；不得把音频文件单独再分发
- 备注：1 分 48 秒环境循环；只在清晨时段（约 5-11 点）播放，默认黄昏不触发

## 环境音（小雨，窗玻璃）

- 文件：`assets/audio/ambience/amb_rain_window_eryliaa.mp3`
- 名称：Soft Rain on Window Glass
- 作者：Eryliaa
- 来源：Pixabay
- 许可：Pixabay Content License（https://pixabay.com/service/license-summary/）；可免费商用、无需署名；不得把音频文件单独再分发
- 备注：4 分 14 秒；小雨 + 雨点打在玻璃上的声音；保留供后续场景接入

## 环境音（小雨，纯雨声）

- 文件：`assets/audio/ambience/amb_rain_light_dragon_studio.mp3`
- 名称：Relaxing Rain
- 作者：DRAGON-STUDIO
- 来源：Pixabay
- 许可：Pixabay Content License（https://pixabay.com/service/license-summary/）；可免费商用、无需署名；不得把音频文件单独再分发
- 备注：12 分 45 秒；纯雨声、没有风声；保留作街道/室外场景备用，当前未接入

## 环境音（中雨，真实雨声）

- 文件：`assets/audio/ambience/amb_rain_medium_feedthestraycats.mp3`
- 名称：Real Rain Sound
- 作者：FeedTheStrayCats
- 来源：Pixabay
- 许可：Pixabay Content License（https://pixabay.com/service/license-summary/）；可免费商用、无需署名；不得把音频文件单独再分发
- 备注：21 秒真实雨声循环，替换之前程序化合成的中雨

## 环境音（大雨，窗玻璃）

- 文件：`assets/audio/ambience/amb_rain_heavy_window_eryliaa.mp3`
- 名称：Heavy Rain Hitting Window
- 作者：Eryliaa
- 来源：Pixabay
- 许可：Pixabay Content License（https://pixabay.com/service/license-summary/）；可免费商用、无需署名；不得把音频文件单独再分发
- 备注：34 秒；大雨打在窗户上的声音；作为大雨循环，默认不启用

## 环境音（远处雷声）

- 文件：`assets/audio/ambience/sfx_distant_thunder_derrickmckinnon.mp3`
- 名称：Distant Thunder
- 作者：Derrickmckinnon
- 来源：Pixabay
- 许可：Pixabay Content License（https://pixabay.com/service/license-summary/）；可免费商用、无需署名；不得把音频文件单独再分发
- 备注：40 秒单次雷声；小雨时低概率，中雨/大雨时概率提高

## 环境音（暴雨，含少量雷声）

- 文件：`assets/audio/ambience/amb_rain_storm_audiopapkin.mp3`
- 名称：Rain and Little Storm
- 作者：AudioPapkin
- 来源：Pixabay
- 许可：Pixabay Content License（https://pixabay.com/service/license-summary/）；可免费商用、无需署名；不得把音频文件单独再分发
- 备注：4 分 03 秒；暴雨 + 少量雷声；作为 storm 档循环，默认不启用

## 环境音（狗吠）

- 文件：`assets/audio/ambience/sfx_dog_bark_dragon_studio.mp3`
- 名称：Distant Dog Barking
- 作者：DRAGON-STUDIO
- 来源：Pixabay
- 许可：Pixabay Content License（https://pixabay.com/service/license-summary/）；可免费商用、无需署名；不得把音频文件单独再分发
- 备注：2 秒单次狗吠；远距离版本由同一条音频经 `Distant` 总线低通 + 混响实时处理，不新增文件

## 环境音（老狗嚎叫）

- 文件：`assets/audio/ambience/sfx_dog_howl_dragon_studio.mp3`
- 名称：Old Dog Howling
- 作者：DRAGON-STUDIO
- 来源：Pixabay
- 许可：Pixabay Content License（https://pixabay.com/service/license-summary/）；可免费商用、无需署名；不得把音频文件单独再分发
- 备注：1 秒单次嚎叫；作为夜间偏多的随机事件

## 音效（室内脚步）

- 文件：`assets/audio/footsteps/sfx_footstep_indoor_eaglaxle.mp3`
- 名称：Generic Footstep 3
- 作者：EAGLAXLE
- 来源：Pixabay
- 许可：Pixabay Content License（https://pixabay.com/service/license-summary/）；可免费商用、无需署名；不得把音频文件单独再分发
- 备注：单步清脆脚步；保留供后续玩家移动系统接入

## 音效（室外 / 湿地脚步）

- 文件：`assets/audio/footsteps/sfx_footstep_outdoor_universfield_{1,2}.mp3`、`sfx_footstep_wet_universfield_{1,2}.mp3`
- 名称：Footsteps Walking
- 作者：Universfield
- 来源：Pixabay
- 许可：Pixabay Content License（https://pixabay.com/service/license-summary/）；可免费商用、无需署名；不得把音频文件单独再分发
- 备注：由一条四步录音按帧切成四段；前两段为干燥室外脚步，后两段为湿地/水声脚步；预留给室外场景

## 音效（草地脚步）

- 文件：`assets/audio/footsteps/sfx_footstep_grass_freesound.wav`
- 名称：Footsteps
- 作者：freesound_community
- 来源：Pixabay
- 许可：Pixabay Content License（https://pixabay.com/service/license-summary/）；可免费商用、无需署名；不得把音频文件单独再分发
- 备注：从 61 秒草地行走录音中截取单步（0.64 秒）并归一化；保留供后续玩家移动系统接入

## 音效（楼道 / 水泥地脚步）

- 文件：`assets/audio/ambience/sfx_concrete_footsteps_freesound.mp3`
- 名称：Concrete Footsteps 1
- 作者：freesound_community
- 来源：Pixabay
- 许可：Pixabay Content License（https://pixabay.com/service/license-summary/）；可免费商用、无需署名；不得把音频文件单独再分发
- 备注：7 秒水泥地脚步；作为楼道里有人经过的环境事件，走 `Corridor` 总线

## 环境音（空旷回音脚步）

- 文件：`assets/audio/ambience/sfx_footsteps_cellar_freesound.mp3`
- 名称：Footsteps Cellar
- 作者：freesound_community
- 来源：Pixabay
- 许可：Pixabay Content License（https://pixabay.com/service/license-summary/）；可免费商用、无需署名；不得把音频文件单独再分发
- 备注：36 秒；空旷空间里有回音的脚步声；作为环境事件，走 `Echo` 总线，不用于玩家走路

## 环境音（汽车喇叭）

- 文件：`assets/audio/ambience/sfx_car_horn_freesound.mp3`
- 名称：Car Horn Beep Beep Two Beeps Honk Honk
- 作者：freesound_community
- 来源：Pixabay
- 许可：Pixabay Content License（https://pixabay.com/service/license-summary/）；可免费商用、无需署名；不得把音频文件单独再分发
- 备注：两声短促的汽车喇叭；替换之前程序化合成的双音喇叭

## 环境音（汽车长鸣）

- 文件：`assets/audio/ambience/sfx_car_horn_long_universfield.mp3`
- 名称：Car Horn 02
- 作者：Universfield
- 来源：Pixabay
- 许可：Pixabay Content License（https://pixabay.com/service/license-summary/）；可免费商用、无需署名；不得把音频文件单独再分发
- 备注：1 秒一声长鸣；和两声短哔的喇叭分开，作为较低概率的随机事件

## 界面音效

- 文件：`assets/audio/ui/{hover,click,confirm,back}.wav`
- 生成方式：`tools/gen_ui_sfx.py` 程序化合成（本项目原创，随项目同许可发布）

## 客餐厅木地板

- 文件：`assets/textures/wood/living_oak_ambientcg.png`（由原始 albedo 调色派生）
- 名称：WoodFloor051
- 作者：ambientCG
- 来源：https://ambientcg.com/view?id=WoodFloor051
- 许可：CC0 1.0 Universal（https://creativecommons.org/publicdomain/zero/1.0/）
- 辅助贴图：`assets/textures/pbr/WoodFloor051/{normal,rough,ao}.jpg`（同源、同许可）
- 处理：调亮、降饱和为浅橡木；贴图旋转 90°、UV 平铺，单板宽约 0.09m；未重绘木纹与拼缝

## 墙面（乳胶漆）

- 文件：`assets/textures/pbr/PaintedPlaster004/`
  - `albedo_warm_offwhite.png`、`normal.jpg`、`roughness.png`、`ao.png`
- 名称：PaintedPlaster004
- 素材 ID：PaintedPlaster004
- 作者：ambientCG
- 来源：https://ambientcg.com/view?id=PaintedPlaster004
- 许可：CC0 1.0 Universal（https://creativecommons.org/publicdomain/zero/1.0/）
- 下载日期：2026-12-04
- 处理：使用 ambientCG 1K-JPG 原始贴图；原黄色漆面调为暖米白，roughness 重映射到 0.72–0.82 后再乘 0.9（有效约 0.65–0.74），AO 由高度图轻微派生；NormalGL 直接使用；另用轻微 SSAO 增强墙角接触阴影

## 黄昏天空环境

- 文件：`assets/hdri/dusk_retrospect_2k.hdr`（2K HDR 全景）
- 生成方式：`tools/gen_dusk_sky.py` 程序化生成（本项目原创）
- 内容：冷蓝灰高空、暖橙灰地平线、低角度太阳与薄云
- 用途：Godot PanoramaSkyMaterial，同时作为背景、环境光和反射来源
- 无外部 HDRI 或天空贴图
- 生成日期：2026-12-04

## 外立面与小区地坪

- 外立面水泥抹灰 / 混凝土：ambientCG **Plaster003**
  - 来源：https://ambientcg.com/view?id=Plaster003
  - 作者：ambientCG
  - 许可：CC0 1.0 Universal
- 人行道地砖：ambientCG **Tiles141**
  - 来源：https://ambientcg.com/view?id=Tiles141
  - 作者：ambientCG
  - 许可：CC0 1.0 Universal
- 草地、金属、玻璃、路缘石、花坛等：项目内程序化材质，无外部贴图
- 使用日期：2026-12-04

## 楼梯间公共窗

- 窗框：ambientCG **Metal049A**
  - 来源：https://ambientcg.com/view?id=Metal049A
  - 作者：ambientCG
  - 许可：CC0 1.0 Universal
- 水泥窗台 / 窗楣：ambientCG **Plaster003**
  - 来源：https://ambientcg.com/view?id=Plaster003
  - 作者：ambientCG
  - 许可：CC0 1.0 Universal
- 老化灰尘玻璃：`assets/textures/stair/glass_dust_{albedo,normal,roughness}.png`
  - 生成方式：`tools/gen_stair_glass.py` 程序化生成（本项目原创），无第三方版权限制
- 窗台水渍：项目内程序化透明材质
- 使用日期：2026-12-04

## 室内木门

- 门扇：ambientCG **Wood098**
  - 来源：https://ambientcg.com/view?id=Wood098
  - 作者：ambientCG
  - 许可：CC0 1.0 Universal
- 门框：沿用当前房间已有深色门框材质
- 门把手、门板压条：项目内程序化材质，无外部贴图
- 使用日期：2026-12-04

## 室内门音效

- 音效：**Door open close**
  - 来源：https://pixabay.com/sound-effects/household-door-open-close-45475/
  - Pixabay 上传者：freesound_community
  - 原始作者：j-tap（Freesound）
  - 许可：Pixabay Content License（可免费商用，无需署名）
  - 使用方式：按前半段/后半段裁切为开门 `door_open.mp3` 与关门 `door_close.mp3`
- 使用日期：2026-12-04

## 楼梯间木扶手

- 扶手：ambientCG **Wood098**
  - 来源：https://ambientcg.com/view?id=Wood098
  - 作者：ambientCG
  - 许可：CC0 1.0 Universal
  - 使用方式：PBR 木纹用于楼梯间斜扶手与半平台扶手
- 固定支架：项目内程序化深色金属材质
- 使用日期：2026-12-04

## 材质

- 文件：`assets/textures/wall_plaster_*.png`（占位）
- 生成方式：`tools/gen_textures.py` 程序化生成（本项目原创）
- 室内 PBR 贴图：`assets/textures/pbr/{Plaster003,WoodFloor051,Tiles141,Fabric081C,Wood098,Metal049A}/`
- 外景 PBR 贴图：`assets/textures/pbr/{PaintedPlaster016,Tiles138,Tiles141,Metal049A,Wood098,Fabric061,Fabric081C}/`
- 来源：ambientCG（https://ambientcg.com/），各材质按名称对应 `https://ambientcg.com/view?id=<材质名>`
- 许可：CC0 1.0 Universal（https://creativecommons.org/publicdomain/zero/1.0/）
- 下载日期：现有素材记录未包含下载日期

---

## AI 生成内容与权利主张

本作部分视觉与音频素材由 AI 生成或程序合成，均登记于本文件。
如你认为其中内容侵犯了你的权益，请在项目 GitHub Issues 中提出，作者会及时处理：

https://github.com/HandsomeTurtle0307/retrospect-game/issues

---

后续引入任何外部素材，必须在此登记：来源 URL、作者、许可、下载日期，并在对应目录保留许可原文。
