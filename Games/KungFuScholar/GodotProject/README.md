# 《功夫学家》竹影三试

Godot 4.8 横屏 2D 试玩版，包含完整的第一关与自由练功场。

## 当前包含
- 主场景和玩家场景
- 基础左右移动、跳跃
- 键盘调试输入
- 双拇指触控（左侧圆盘摇杆，右侧跳跃、攻击、技能）
- 功夫小子逐帧动画和竹林练功场
- 练功木桩、命中反馈和连击计数
- 古诗补句和蓄力技能「竹影拳」
- iOS 兼容渲染器设置
- 首页和暂停菜单提供离线隐私说明、游戏介绍和完整许可文本。点信息按钮或按 I 打开。

## 打开项目
1. 用 Godot 4.8 导入本目录中的 `project.godot`。
2. 按 F5 进入首页。选「开始闯关」或「自由练功」。在 `scenes/player/player.tscn` 中按 F6 可单独预览待机动画。根目录的 `player.tscn` 引用同一个场景。
3. A/D 或左右键移动，空格或上键跳跃，J 出拳，K 打开诗诀卷轴。手机上左手向左或向右推圆盘摇杆开始跑，也可以直接按住圆盘两侧。滑过中心换向，回中或松开停下。右手点跃起的小人跳跃，点红色拳头出拳，点上方的卷轴答题。

## 第一关 · 竹影三试

1. 向右靠近木桩，连按五次红色拳头。也可用诗诀加快破桩。
2. 推远摇杆持续向右跑，在金色脚印处起跳。跳过滚轮时收集「风」「竹」「月」。第一轮静止，后两轮移动幅度逐步增加。漏印可回头补，集印中途重试会从最早漏印前的助跑位置开始。
3. 按住向右，在金色脚印处起跳，快落到矮台时再点一次跳跃就能登顶。也可以在矮台站稳后再跳。点「继续」读完对白或直接跳过。高台下有一张可选画笺。
4. 看到机关木偶举臂，等地面横扫提示快满时起跳，落地后趁它收招连点三拳。体力耗尽会从木偶前重试。
5. 点卷轴图标补全诗句，靠近熊猫师父按红色拳头击破灵盾。地波预警根据距离变化，提示「快跳」时起跳，落地继续出拳。战胜师父后向右走进山门。

按 Esc 或点右上角的双竖线暂停。体力耗尽可以从本段重试。通关后可以再来一局。自由练功场左上角可返回首页。

## 声音与静音反馈

[生成脚本](../Tools/make_atmosphere.py) 用 Python 标准库合成 24 秒的弹拨乐和 11 秒的风声，生成单声道 22050 Hz PCM。运行 `python3 Tools/make_atmosphere.py` 可重建两条音轨，保留对应的导入配置。动作、预警和山门铃声由 `scripts/trial_audio.gd` 运行时合成，未使用外部采样。

首页和暂停面板的喇叭分别开关两条音轨。闯关时的喇叭控制所有声音。设置保存在本机，切换总静音不重置音轨偏好。自动回归不会播放声音，仍核对音轨长度、循环采样点、设置和恢复。关闭声音后可以依靠红色预警、提示文字及山门下的摆铃完成试炼。

## 本地存档

`trial_progress.gd` 将版本、JSON 正文和完整性摘要保存在 `user://scholar.json`。先校验临时文件，再轮换一份备份。启动优先读主档，缺失或损坏时尝试备份。发现未知版本或两份都不可读时保留原件并提示本次不会覆盖。暂无云同步或跨版本迁移。

只保存安全段落，恢复时重置对手、攻击判定和飞行中的地波。应用退到后台时保存，正在操作的角色会暂停。自动化用独立文件。Skill 用两个进程跑 `Tools/check_restart.gd`，分别写入和读取守关检查点。

## 摇杆和出拳

轻推圆盘可微调站位。横向位移达到 22 逻辑像素时以 36% 速度起步，达到 48 时全速，回到 12 内或抬手立即停止。垂直偏移不改变横向速度，键盘仍按全速移动。受击最后 120 毫秒内可预按跳跃，暂停清空输入。

三段拳的动作播放倍率为 1.45、1.55、1.25。按一次只出一拳，最多暂存下一次点击 200 毫秒。只有有效命中才可在判定结束后提前接招。攻击姿势按物理帧推进，触控验证按 60 Hz 的第 0、14、28 帧连续点击。

## 木偶战与三段拳

在上次命中后 0.86 秒内开始下一拳即可接续，三段改变出拳速度和拳风，基础伤害仍为 10。未命中或被格挡不会推进段数。受击会打断动作，角色短暂后仰并受击退。跳起躲避或离开危险范围均可免伤。

机关木偶在距离 300 以内抬臂，1.2 秒后横扫前方 195 的范围，每次只判定一次。扫过后有 2.5 秒反击窗口。30 点耐久可用三拳或一记竹影拳击破。配置值 `puppet_x = 0` 时省去此战。

## 跳跃容错

轻点起跳的速度和高度保持不变。落地前 120 毫秒内按下跳跃，落地后自动起跳一次。走出平台边缘后保留 90 毫秒起跳机会，主动起跳不会触发该宽限。按住不连跳。进入暂停、答题或应用失焦时丢弃待执行的跳跃与出拳。窗口按物理帧计算，实际边界有一帧以内的误差。

[玩家测试](../Tools/check_player.gd) 覆盖提前按键、长按、升空再点、暂停清理和离台窗口内外的差异。模拟器在练功场从木桩顶部走落并起跳，同时检查提前输入后只跳一次。

## 竹林练功场
`scenes/main/main.tscn` 管理玩家、地面和边界，引用 `scenes/levels/bamboo_court.tscn`。练功场宽 3200 像素，地面碰撞线在 y = 660。镜头只跟随水平移动。山谷和两层竹林以不同速度滚动，石台与旗帜固定在场地中。竹叶由 `scripts/bamboo_leaves.gd` 绘制。场景内的旗帜为装饰。

工程默认使用 [Ma Shan Zheng](https://github.com/google/fonts/tree/main/ofl/mashanzheng) 显示中文。原始 TTF 和 [OFL 授权文本](assets/fonts/OFL.txt) 保存在 `assets/fonts/` 下。新增导出预设时，请将 `assets/fonts/OFL.txt` 加入非资源文件的导出列表。

## 横屏全屏适配
以 1280 × 720 为基准，使用 `canvas_items` 和 `expand`。宽屏会显示更多左右景物，角色、木桩与碰撞区域保持原比例。较窄的横屏由镜头等比缩放，保持地面高度。场地两端的镜头范围包含安全边距，远山按视差行程延伸，石台分段镜像铺设。

`scripts/main.gd` 将系统安全区从屏幕像素换算到视口坐标，标题、连击和触控按键随安全区定位。新增屏幕操作请放在 `HUD/Controls` 下，使用对应角落的锚点。修改适配后运行下方测试，并在模拟器中检查左右边界的实际画面，几何范围检查无法发现所有渲染缺口。

`scripts/touch_controls.gd` 按触点编号跟踪摇杆与动作键。圆盘中心在安全区左下角向右 170、向上 150 个逻辑像素处，半径 110。摇杆跟随斜推方向，角色移动只取水平位移。起步阈值为 22 个逻辑像素，回中阈值为 12，避免拇指轻微抖动时反复启停。手指滑出圆盘仍可控制方向。圆盘或技能键靠近角色或滚轮时会变淡，触摸区域保持不动。动作键的触摸半径比外圈多 9 个逻辑像素。滑过其他动作键时不会触发它们。暂停、打开诗卷、失焦或调整尺寸时会释放触控输入。

使用项目的 godot-ios-test Skill 生成当前版本的全屏截图和验证报告。

## V0.4 木桩练习
向右走到木桩前，面向木桩点按 J 或红色拳头。每次按下出一拳，持续按住不会重复出拳。可提前输入下一拳，最多保留 0.20 秒。按住方向跳过木桩，可以从另一侧练习。

- 出拳动画第 3、4 帧检测前方碰撞层 2，每拳最多命中一次。落空不扣耐久。
- 木桩有 50 点耐久，每拳默认扣 10 点。打空耐久后显示「练习完成」，1.6 秒后自动恢复。
- 每次命中刷新 1.25 秒连击计时。超时只清零连击，木桩已扣的耐久保留。
- 玩家逻辑位于 `scripts/player.gd`，木桩场景位于 `scenes/objects/training_dummy.tscn`，命中闪光由 `scripts/hit_effect.gd` 绘制。

## V0.5 诗诀与竹影拳
1. 点卷轴图标或按 K 打开卷轴。答题时，角色动作、木桩恢复和连击计时一起暂停。
2. 点选下一句，或按数字键 1、2、3。答错会给提示，可继续作答。点「返回」或按 Esc 放弃本次答题，题目保留。
3. 答对后，卷轴展示完整诗句并自动收起。卷轴图标变成拳头。靠近木桩，点任一带金圈的拳头或按 J、K 均可出招。
4. 竹影拳造成普通拳三倍的伤害，默认扣 30 点耐久，最多扣至零。落空或木桩正在恢复时保留蓄力。有效命中后恢复普通拳。

`scripts/poetry_scroll.gd` 中的 `VERSES` 包含六道五言诗题，按顺序循环。每题从其他诗句中取两个干扰项，三个选项随机排列。关卡在本地记录下一首诗和读过的诗句。自由练功不写入闯关存档。

## 角色动画
`assets/characters/kung_fu_boy/animations.tres` 将 26 张透明 PNG 绑定到 AnimatedSprite2D。原图为 384 × 336，脚底基准点为 (192, 320)，场景按 0.5 倍展示。待机为 6 帧 6 FPS，跑步为 8 帧 12 FPS，起跳和下落各 3 帧 7 FPS，出拳为 6 帧 12 FPS。

可查看[动作预览](../Documents/DevelopmentNotes/kung-fu-boy.gif)。预览背景仅用于展示动作。修改角色造型后，可在安装了 Node.js 和 sharp 0.35 的环境中，从 KungFuScholar 目录运行 `node Tools/kung_fu_boy.cjs` 重新生成帧。运行游戏无需 Node.js。

从 KungFuScholar 目录执行以下命令可在 macOS 上重新导入资源并验证中文显示所需字形、场景边界、镜头、动画、键盘和模拟双指操作。

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --path GodotProject --import
/Applications/Godot.app/Contents/MacOS/Godot --headless --path GodotProject --fixed-fps 60 --script ../Tools/check_player.gd
/Applications/Godot.app/Contents/MacOS/Godot --headless --path GodotProject --fixed-fps 60 --script ../Tools/check_training.gd
/Applications/Godot.app/Contents/MacOS/Godot --headless --path GodotProject --fixed-fps 60 --script ../Tools/check_fullscreen.gd
/Applications/Godot.app/Contents/MacOS/Godot --headless --path GodotProject --fixed-fps 60 --script ../Tools/check_skill.gd
/Applications/Godot.app/Contents/MacOS/Godot --headless --path GodotProject --fixed-fps 60 --script ../Tools/check_adventure.gd
```

## iOS 导出准备
1. 在 Godot 中打开 Editor > Manage Export Templates，安装与 Godot 编辑器版本匹配的导出模板。
2. Project > Export，添加 iOS 预设。
3. 填写唯一 Bundle Identifier，例如 `com.yourstudio.kungfuscholar`。
4. 填写 Apple Team ID（需要 Apple Developer 签名配置时使用）。
5. 导出 Xcode 项目到单独的空目录。
6. 打开导出的 `.xcodeproj`，在 Signing & Capabilities 中选择你的 Team。
7. 连接 iPhone，信任设备并选择它作为运行目标，然后 Build & Run。

具体步骤请以 Godot 官方 iOS 导出文档和当前 Xcode 界面为准。不要把个人 Team ID 或签名证书提交到 Git。
