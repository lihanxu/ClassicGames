# 竹影三试 · 试玩验证

使用 Godot 4.8、iPhone 17 模拟器和 iOS 27.2。游戏视口为 1565 × 720，截图为 2622 × 1206。下表的检查数包含自动截图保存和尺寸检查，各轮测试有重叠。

| 场景 | 结果 | 观察 |
| --- | --- | --- |
| 无窗口 | 五组通过 | 玩家、训练、六种屏幕比例、古诗技能和关卡状态 |
| 后台模拟器全回归 | 108 项通过，18 张图 | 闯关、诗诀、五连击、跨桩、反向命中和左右边界。目检发现结算时人物脚部压住金印 |
| 调整结算布局后复验 | 63 项通过，9 张图 | 从首页开始，暂停再继续，破桩、故意失败、本段重试、集齐三印、普通拳被灵盾挡住、答题破盾、跳过地波、打败师父、进门、结算、重玩。人物和金印已分开 |
| 自动化脚本自身 | 3 组通过 | 显性操作授权、模拟器占用、拒收残缺或过期结果 |

[守关灵盾](screens/guardian.jpg) · [地波预警](screens/warning.jpg) · [通关结算](screens/victory.jpg)

## 双拇指操作与图标复验

六种尺寸的无窗口检查覆盖了从圆心起滑、斜推、滑出圆盘后反向、松手回中、空中换向、动作键边缘触控和失焦。圆盘外的触点滑入时不会接管方向，垂直推杆不会触发跳跃。闯关测试还会检查滚轮经过时技能键的位置和透明度。图标检查覆盖跳跃、拳头、卷轴、音效开关和暂停。答对诗句后卷轴切换为拳头，命中后恢复卷轴。

iPhone 17 后台模拟器最终通过 119 项检查，保存 19 张截图。左手向左推摇杆，再滑向右侧即可换向。右指可同时跳跃或出拳。滚轮经过卷轴图标后，按钮原位恢复清晰。复验覆盖失败重试、通关重玩、诗诀、五连击及练功场两端。模拟输入无法衡量真人握持手感。

[操作图标](screens/lesson.jpg) · [竹影拳蓄力](screens/ready.jpg) · [圆盘跑跳](screens/seals.jpg) · [角色靠近左侧时摇杆变淡](screens/edge_left.jpg) · [技能键避让滚轮](screens/wheel.jpg)

## 关卡配置 · 2026-12-17

P1 从两个场景加载各自的试炼资源。iPhone 17 后台模拟器通过 131 项检查，保存 22 张截图。除原第一关、重试、重玩、练功场和技能回归外，还连续验证「听雨渡」原型的两枚字印、指定首诗、50 点守关体力、结算和成绩隔离。没有在玩家菜单开放第二关。脚本通关用时只反映模拟输入，不能用来判断新玩家时长。

[关卡配置说明](authoring.md) · [雨声字印](screens/ferry.jpg) · [春晓](screens/spring.jpg) · [独立结算](screens/ferry_won.jpg)

## 复现

在 ClassicGames 根目录执行。先从设备清单选择一台空闲、已关机的 iPhone 模拟器，将 UDID 赋给 SIM。后台验证时退出 Simulator 图形应用。这里的脚本只会启动指定的模拟器，自动测试结束后恢复由脚本启动的设备。

```sh
RUN=.agents/skills/godot-ios-test/scripts/run.py
python3 "$RUN" headless
python3 "$RUN" targets
python3 "$RUN" simulator --target "$SIM" --suite all
python3 "$RUN" simulator --target "$SIM" --suite trial
python3 Games/KungFuScholar/Tools/check_test_runner.py
```

验证机器的 Godot 4.8 iOS 模拟器库只有 x86_64。上述模拟器验证均另加 `--compat-48`，在临时工程内对校验过的 ARM64 副本调整目标平台并补齐两个 Metal 常量。使用 Apple Software Renderer。已具备原生 ARM64 模拟器库时无需该开关。

仅临时调试包加载自动脚本。测试输入由 Godot 注入，自动测试静音。真机手感、实际扬声器表现与长时间性能尚未验证。试玩包可通过 `simulator --build-only --play --save-app` 生成，按模板需要添加兼容开关。报告位于游戏目录下的 `Documents/TestReports`，本机日志和签名信息不提交。
