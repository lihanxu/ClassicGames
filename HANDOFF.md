# 《功夫学家》开发交接

**2026-12-24 · 1.4.0（147）· 第一关「一苇渡江」试玩版**

147 支持从跳跃键滑到拳键，空中可用动作有弧光提示，强化了落地与命中反馈。146 将追舟分成碎岸、借风、冲舟，首次踩鼓推退墨潮，登船停表后演出交信和天灯。145 在断峡加入石桥和飞拳逐鸢两条路，完成空中接力可带护身进入镇水台。144 在镇水台加入双铃护身和迎拳截停。143 用急信和渡灯回信串起送信任务。暂停后从「行囊」回首页或查看跨局诗卷。已加入长短跳、命中停顿输入缓存、摇杆回中减速、镜头前视及攻防提示。灯窟上层可抢跳碎台取明灯，下层可直接推进。142 在云栈增加了伏击面具和可选的折返踏诗、乘鹤过峡。141 已加入灯窟面具与灯怪协同、半血地波、追舟距离提示及风珠定潮。下一步按发行核对表用 `--river` 收集首玩反馈，优先改操作手感和关卡节奏。暂缓第二关。当前可通关，尚未完成发行验收。

## 换电脑后的第一步

在 Codex 中将 **ClassicGames 仓库根目录**或对应分支的工作树根目录作为 Local 项目打开。下文命令都从这里运行。两台电脑使用同一个仓库和相同的项目层级。Git 同步已推送的文件，聊天记录、本机签名、存档和未提交改动需另行处理。

首次获取已合入主线的版本可运行以下命令。若上次交接的是未合并分支，在 `git clone` 后加 `--branch 分支名`。

```sh
git clone https://github.com/lihanxu/ClassicGames.git
cd ClassicGames
git status -sb
git log -1 --oneline
```

已有仓库先运行 `git status -sb` 和 `git fetch origin`，核对上次交接的分支与提交。仅在分支正确且工作区干净时执行 `git pull --ff-only`。有本机改动时先保留现场。开发分支沿用项目的 `.worktree/<branch-slug>` 约定，分支名中的 `/` 换成 `-`。

| 要做的事 | 从这里开始 |
| --- | --- |
| 了解操作和启动方式 | [游戏说明](Games/KungFuScholar/README.md) · [Godot 工程](Games/KungFuScholar/GodotProject/project.godot) |
| 看关卡设计 | [关卡规范](Games/KungFuScholar/Documents/GDD/level-design-standard.md) · [一苇渡江](Games/KungFuScholar/Documents/GDD/river.md) · [路线图，下载后打开](Games/KungFuScholar/Documents/GDD/river-map.html) |
| 调整操作和关卡 | [触控](Games/KungFuScholar/GodotProject/scripts/touch_controls.gd) · [移动与流程](Games/KungFuScholar/GodotProject/scripts/river.gd) · [地形](Games/KungFuScholar/GodotProject/scripts/river_map.gd) · [战斗](Games/KungFuScholar/GodotProject/scripts/river_fight.gd) |
| 查测试与发布缺口 | [测试 Skill](.agents/skills/godot-ios-test/SKILL.md) · [验证记录](Games/KungFuScholar/Documents/GDD/verification.md) · [发行核对表](Games/KungFuScholar/Documents/GDD/release-checks.md) |

游戏源码统一在 `Games/KungFuScholar/`。合集内的 `ClassicGames/KungFuXuezhe/Web/` 是独立的 HTML5 版本。维护 Godot 版时无需改动合集的 Xcode 工程，也无需复制一份游戏或 Skill。

## 在新环境验证

准备 Python 3.9+ 和 Godot 4.8。默认可执行文件为 `/Applications/Godot.app/Contents/MacOS/Godot`，其他位置请设置环境变量 `GODOT`。以下检查无需 iPhone、Xcode 或签名，不打开可见窗口。

```sh
RUN=.agents/skills/godot-ios-test/scripts/run.py
python3 Games/KungFuScholar/Tools/check_test_runner.py
python3 "$RUN" headless --suite river
python3 "$RUN" headless --suite river_wave
```

预期自检输出 `OK`，两次无窗口运行各输出 `PASS`。在 `Games/KungFuScholar/Documents/TestReports/` 下查看本次的 `report.md` 和 `dry/report.txt`。`river` 路线在芦岸滑动飞拳，先取云铃、经灯窟下层和断峡石桥、高跳越珠到结算（0/3），`river_wave` 分开点跳和拳，先取水铃、取上层明灯、走完三处诗境、云栈踏诗、断峡逐鸢和碰珠定潮（3/3）。两次均应有 `DONE failures=0`。改动共用输入或存档后再跑 `python3 "$RUN" headless --suite all` 回归竹影三试与练功场。

iOS 构建另需 Xcode、匹配的 Godot 导出模板和目标运行时。真机开发签名由各台 Mac 单独配置，用本机环境变量 `KFS_TEAM_ID` 提供团队编号。原始报告、导出包、签名和设备标识留在本机。

**操作权限**  无干扰的后台检查可直接执行。每次打开可见窗口、切换焦点、控制鼠标键盘、安装或启动真机游戏前单独确认。旧授权不沿用。后台模拟器只用空闲且已关机的目标，具体约束见测试 Skill。

## 已完成与下一轮

- 1.2.0 游戏基线为 [PR #3](https://github.com/lihanxu/ClassicGames/pull/3)。首页第一项进入「一苇渡江」，保留「竹影三试」和自由练功。左右分路分别解锁二段跳与气刃，两种顺序都应能通过断峡、镇水狮和追舟。三张诗笺可选。
- 147 在 iPhone 17 模拟器普通路线 127 项、全收集 158 项通过。首玩重点看滑动是否误触、按键提示与脚下弧光能否看清、落地和重击是否易读。
- 146 在 iPhone 17 模拟器普通路线 114 项、全收集 145 项通过。首玩观察是否会在起点规划跳跃、是否看懂鼓风和定潮、登船前是否能看清落脚点。
- 145 在 iPhone 17 模拟器普通路线 103 项、全收集 134 项通过。首玩观察第三盏渡灯后的分路选择、连续击中几只纸鸢、落桥后的恢复，以及是否理解镇水台护身。
- 144 在 iPhone 17 模拟器普通路线 96 项、全收集 125 项通过。首玩优先观察是否发现两座铃台、是否看清迎拳青弧，以及玩家选择登台的时机。
- 143 在 iPhone 17 模拟器普通路线 91 项、全收集 120 项通过。首玩记录是否理解送信目的、能否从行囊发现缺句线索、送达后是否愿意再渡。
- 142 在 iPhone 17 模拟器上普通路线 79 项、全收集路线 110 项通过，均零重试。首玩重点看第二面鼓后能否发现回跳支路、理解末台出拳。
- 141 在 iPhone 17 模拟器上普通路线 78 项、全收集 103 项通过，均零重试。普通路线高跳越过风珠，全收集路线下落时碰珠定潮。模拟器建议逐台运行。1.4.0（140）的 iPhone 17 模拟器两条路线分别通过 72 和 97 项检查，开发签名归档已核验。本轮仅用模拟器验证，未安装到真机。1.2.0 已安装到 iPhone 供体验，尚待首玩反馈。旧版耐久数据不代替本版真机验证。
- 首玩时记录首次送信的实际用时（设计目标 8～12 分钟）、双铃渡迷路次数、误触飞拳、风珠断连、镇水狮扑击和追舟重试位置。优先复现影响通关的问题，再调整提示、输入判定和检查点。用同一路线复测，保留修改前后的结果。
- 上线前仍需核对真机性能与中断恢复、音频、素材授权和分发签名。发行核对表含旧版本记录，逐项按当前构建复验。

## 交给下一台电脑

结束前更新本页的版本、已验证范围、遗留问题和下一步，提交并推送。用 `git status -sb` 确认没有遗漏本轮文件，在交接消息里附分支名、`git rev-parse --short HEAD` 的输出及 PR 链接。不要在两台电脑同时修改同一分支。

新会话可直接发送下面这段话。

> 先读仓库根目录 HANDOFF.md 和 godot-ios-test 的 SKILL.md，核对分支与版本，从 Games/KungFuScholar 继续完善「一苇渡江」。先跑两条无窗口路线，再按最新试玩反馈处理。每次显性操作或真机安装、启动前单独确认。
