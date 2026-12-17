# 功夫学家 · 竹影三试

一个独立的 Godot 4.8 横屏动作闯关游戏。第一关中，送信的小砚要登高寻找渡口，收齐风、竹、月三枚字印，用古诗破开熊猫师父的灵盾，从山门出师。

![竹影三试](Documents/GDD/screens/title.jpg)

## 开始试玩

- **Mac** 安装 Godot 4.8 后，双击 [Play.command](Play.command)。也可以在本目录运行 `zsh Play.command`。
- **Godot 编辑器** 导入 [project.godot](GodotProject/project.godot)，按 F5。选择「开始闯关」进入第一关，或「自由练功」练习动作。
- **iPhone 模拟器** 在 Xcode 安装对应的 iOS 运行时。将匹配架构的模拟器体验包解压后，把 `KungFuScholar.app` 拖到已启动的模拟器中并点开。模拟器包不能安装到真机。

| 动作 | 键盘 | 横屏触控 |
|---|---|---|
| 左右移动 | A、D 或方向键 | 向左或向右推圆盘摇杆，滑过中心换向，回中或松手停下 |
| 跑跳 | 移动时按空格 | 左手保持方向，右手点跃起的小人，空中也能换向 |
| 出拳 | J | 连点右下角的红色拳头可连击 |
| 竹影拳 | K，数字键 1 至 3 选答案 | 点上方的卷轴答题，靠近后点任一金圈拳头 |
| 暂停、继续 | Esc | 点右上角的双竖线暂停，在菜单中继续 |
| 声音 | 首页或暂停按 S，数字键 3 返回 | 首页或暂停时点喇叭分别开关配乐和风声。闯关时点喇叭可全部静音 |
| 游戏说明 | 首页或暂停按 I | 点信息按钮查看隐私说明、操作介绍和许可声明，长文可上下滑动 |

## 第一关攻略

首次闯关会读到小砚的残信。追随金色竹叶，向右跳过树根，落地后可直接续玩破桩段。点「跳过」可略过读信。拿到金印后，重玩直接从木桩开始。

1. **破桩**　轻推摇杆慢走，推远全速跑。贴近木桩后连续点拳头，命中就能衔接下一招。普通拳每次扣 10 点，打空不计。想更快可以先答一道诗题。
2. **集印**　推远摇杆跑到金色脚印处起跳，可以连续跳过三个滚轮。漏掉就按提示折返。受伤后有短暂保护，体力耗尽可从本段继续。
3. **登高**　按住向右，在金色脚印处起跳，快落到矮台时再点一次跳跃就能登顶。也可以在矮台站稳后再跳。点「继续」读完对白或直接跳过。高台下有一张可选画笺。
4. **破阵**　木偶抬手时不要急着出拳。看到「现在跳」再跳，或退到红线外。木偶收招后，靠近连打三拳。
5. **问武**　师父有灵盾。补对诗句后靠近出拳破盾，看到「快跳」时跳过地波，落地再打。战胜师父后继续向右走进山门。

无伤通关得三枚金印，受伤但未重试得两枚，重试后通关得一枚。最快时间和最高金印分别保留。答题和暂停期间不计时。首页和结算可点按钮，也可用 Enter 选择首项、数字键 2 或 3 选择其他选项。

### 续玩与拳谱

过段、集印、拾画笺和暂停时自动保存。首页「继续闯关」会回到最近一段的起点，保留体力和用时，当前对手恢复完整状态。战败后恢复满体力并计一次重试。要从头挑战，点「重新开始」并确认。重开会保留最佳成绩和收藏。练功场不改变闯关存档。

暂停或结算时可翻「我的拳谱」。答错过的诗会移到诗页前面。观景台下的画笺和通关获得的竹影拳谱各收藏一次。通关后还可以重读残信和师父的赠言。进度只保存在本机。

![越过滚轮](Documents/GDD/screens/seals.jpg)
![师父发出预警](Documents/GDD/screens/warning.jpg)
![山门](Documents/GDD/screens/gate.jpg)
![通关](Documents/GDD/screens/victory.jpg)

## 工程

- [运行、素材与测试说明](GodotProject/README.md)
- [关卡设计规范 1.0](Documents/GDD/level-design-standard.md)
- [正式游戏设计书与制作路线](Documents/GDD/game-design.md)
- [关卡配置与听雨渡复用样例](Documents/GDD/authoring.md)
- [关卡计划和验收](Documents/GDD/bamboo-trial.md)
- [验证记录](Documents/GDD/verification.md)
- [发行前核对表与首玩观察记录](Documents/GDD/release-checks.md)
- [商店文案与送审准备](Documents/GDD/submission.md) · [隐私政策草稿](Documents/GDD/privacy-policy.md)

ClassicGames 仓库里的 Swift 合集与 HTML5 版保持原入口。独立 Godot 工程位于 `Games/KungFuScholar`。在仓库根目录查看 `.agents/skills/godot-ios-test/SKILL.md`，执行 `python3 .agents/skills/godot-ios-test/scripts/run.py headless` 即可无窗口验证。iOS 需要与 Godot 版本匹配的模板和 Xcode。真机签名从本机 `KFS_TEAM_ID` 读取，避免提交签名、设备日志和构建产物。
