---
name: godot-ios-test
description: "用于《功夫学家》Godot 工程的回归测试、桌面窗口检查、iPhone 模拟器和真机验证、安装体验、游戏截图与测试报告。适用于“跑一下游戏”“真机试试”“我要自己玩”“测全屏、木桩、诗诀”等请求。"
---

# 功夫学家测试

在 ClassicGames 仓库从根目录运行，脚本自动定位 `Games/KungFuScholar`。真机版可从本机环境变量 `KFS_TEAM_ID` 读取开发团队编号，勿提交个人签名信息。只要求后台无设备检查时仅执行 headless，查看报告目录内的 `dry/report.txt`。

从包含 `GodotProject` 和 `Tools` 的项目根目录运行。下面用 `$RUN` 表示本 Skill 的入口路径，可先执行
`RUN=.agents/skills/godot-ios-test/scripts/run.py`。使用 Python 3.9+，默认 Godot 路径为 `/Applications/Godot.app/Contents/MacOS/Godot`，可通过 `GODOT` 指定其他可执行文件。iOS 需要匹配的导出模板与 Xcode，真机还需要现有开发签名。

## 选择执行范围

- 只要求检查游戏时先用 `python3 "$RUN" headless`。五组测试检查玩家、训练、六种屏幕布局、技能与闯关，随后无窗口预跑自动场景。无渲染证据时不要声称看过画面。
- `python3 "$RUN" targets` 只读列举目标。按本次请求核对名称、系统、连接状态，传入确切 UDID。多个同名设备且无法从上下文确定时先问。不要在回复里暴露完整 UDID。
- 后台模拟器用 `python3 "$RUN" simulator --target "$SIM"`。独立标识 `com.kungfuscholar.game.simtest`。仅在 Simulator 应用未运行且选中设备已关机时可静默运行，结束后关闭由脚本启动的模拟器。若状态不符，不抢占用户使用中的设备。
- 本机 Godot 4.8 模板若缺 ARM64 模拟器库，可在模拟器命令中加 `--compat-48`。只对已核对散列的临时调试库副本调整平台标记，补两个 Metal 常量。说明使用了兼容构建，保留原模板。其他版本优先使用原生匹配的模板。
- 仅检查 iOS 构建时加 `--build-only`，可不传目标。不会安装，临时构建产物随任务释放。要保留无自动操作的模拟器包可用 `simulator --play --build-only --save-app`，按模板需要加 `--compat-48`。ZIP 保存在报告目录，不含真机签名。
- 自动场景默认 `--suite all`。用 `--suite trial` 从首页自动验证音轨开关和设置保存、失败重试、返回首页续玩、观景台登高、诗句对白、拳谱回看、木偶横扫、三段拳、破盾、通关与重玩，随后跑通仅供开发的「听雨渡」原型，核对两枚字印、《春晓》和独立成绩，用 `--suite skill` 测补句、蓄力、命中，用 `--suite training` 测五连击、跳跃、反打、场地两端，以及落地前按跳和离开木桩后的起跳容错。该选项不缩减五组前置检查和两个独立 Godot 进程的存档读写。无窗口和注入自动操作时使用隔离测试档，手动试玩使用正式本地存档。

## 前台与真机

用户允许不影响工作的后台操作免确认。每次打开可见窗口、切换焦点、安装或启动真机游戏前按其偏好单独确认。明确目标、旧版更新、自动操作、截图及结束状态。只有本次已获授权才加 `--confirmed`。授权不覆盖下一次启动，失败后先诊断。不要用模拟鼠标或切换其他应用完成游戏内操作。

- 桌面窗口验证用 `python3 "$RUN" window --size 1280x720 --confirmed`。每次启动一个窗口，自动保存游戏画面并退出。
- 真机自动验证用 `python3 "$RUN" device --target "$PHONE" --confirmed`。更新同标识 `com.kungfuscholar.game`，不卸载、不清数据。只在本次临时包第一次运行时模拟触控，复位后留在练功场。测试期间提醒用户保持解锁，复位后立即交还。未经授权不要操作正在使用的手机。
- 想自己体验时，为对应的 window、device 或 simulator 命令加 `--play --confirmed`，省略 `--suite`。打开游戏留给用户，不注入脚本、不截图。若要求先试再交还，真机使用上面的自动验证。模拟器自动验证与桌面窗口验证会退出，另开体验需另获确认。

## 证据与扩展

读取本次打印的 `Documents/TestReports/<运行编号>_<模式>/report.md`，核对状态与 `capture/report.txt`。只将 PASS 视为自动检查完成。BUILD_ONLY、LAUNCHED 和 LAUNCH_REQUESTED 分别表示仅构建、已启动及已请求启动。截图来自游戏视口，不含系统叠层。检查本次原图中的文字、按钮遮挡、左右边界石台、跳跃标牌和命中反馈。说明未验证的设备、手感和性能，给出绝对路径链接。

失败先看对应日志，不拿旧截图补结果。已启动真机但取回失败时，用 `xcrun devicectl device copy from` 限定本次应用容器的 `Documents/<运行编号>`，复制到新的空目录，避免重复启动。原始日志可能包含本机路径或签名信息，留在本机。

新增自动场景时，在 [court.gd](scripts/court.gd) 中复用触控、等待命中、截图和复位方法，在 [run.py](scripts/run.py) 同步场景名称及预期图片。普通逻辑检查放入项目 `Tools/check_*.gd` 并加入 CHECKS。先用无窗口模式验证。始终在临时副本注入自动脚本，勿将测试自动加载项写入正式工程。
