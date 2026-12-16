# 竹影三试 · 试玩验证

使用 Godot 4.8、iPhone 17 模拟器和 iOS 27.2。游戏视口为 1565 × 720，截图为 2622 × 1206。下表的检查数包含自动截图保存和尺寸检查，两轮测试有重叠。

| 场景 | 结果 | 观察 |
| --- | --- | --- |
| 无窗口 | 五组通过 | 玩家、训练、六种屏幕比例、古诗技能和关卡状态 |
| 后台模拟器全回归 | 108 项通过，18 张图 | 闯关、诗诀、五连击、跨桩、反向命中和左右边界。目检发现结算时人物脚部压住金印 |
| 调整结算布局后复验 | 63 项通过，9 张图 | 从首页开始，暂停再继续，破桩、故意失败、本段重试、集齐三印、普通拳被灵盾挡住、答题破盾、跳过地波、打败师父、进门、结算、重玩。人物和金印已分开 |
| 自动化脚本自身 | 3 组通过 | 显性操作授权、模拟器占用、拒收残缺或过期结果 |

[守关灵盾](screens/guardian.jpg) · [地波预警](screens/warning.jpg) · [通关结算](screens/victory.jpg)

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

验证机器的 Godot 4.8 iOS 模拟器库只有 x86_64。上述两次模拟器验证均另加 `--compat-48`，在临时工程内对校验过的 ARM64 副本调整目标平台并补齐两个 Metal 常量。使用 Apple Software Renderer。已具备原生 ARM64 模拟器库时无需该开关。

仅临时调试包加载自动脚本。测试输入由 Godot 注入，自动测试静音。真机手感、实际扬声器表现与长时间性能尚未验证。试玩包可通过 `simulator --build-only --play --save-app` 生成，按模板需要添加兼容开关。报告位于游戏目录下的 `Documents/TestReports`，本机日志和签名信息不提交。
