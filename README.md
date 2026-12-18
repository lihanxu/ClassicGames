# ClassicGames

这是一套练习用的经典小游戏合集。八款小游戏放在同一个 App 里，用来练界面、操作和纪录。不上架，没有上架页，也不提交到 App Store。

开发横屏动作游戏《功夫学家》请先读 [开发交接](HANDOFF.md)，再打开 [Godot 独立工程](Games/KungFuScholar/)。下面的 Xcode 步骤用于运行合集。

## 用 Xcode 打开和跑

1. 安装 Xcode，并打开一次，让它准备好 iOS 模拟器。
2. 双击本目录里的 `ClassicGames.xcodeproj`，或在 Xcode 里选 Open 打开它。
3. 窗口左上角的 scheme 选 `ClassicGames`。
4. 运行目标选一台 iPhone 模拟器。这个工程只做 iPhone，画面锁竖屏。
5. 按 Run（⌘R）。模拟器打开后是首页，点一行就进入那一款。

不需要 CocoaPods，也不需要再装 Swift Package。用到的都是系统框架。

## 功夫学家

首页「其他游戏」可进。当前竖切用 WKWebView 加载 `ClassicGames/KungFuXuezhe/Web` 里的 HTML5 包（与 `/workspace/功夫学家-霜月整关.zip` 走路版一致），进局默认横屏；外框负责返回和重新开始（重载页面）。不做原生重写。

### 功夫学家 · Godot 横屏版

独立工程、运行说明和关卡计划见 [Games/KungFuScholar](Games/KungFuScholar/)。使用 Godot 4.8 打开其中的 `GodotProject/project.godot`。现有 iOS 合集仍从上面的 Web 入口启动。
