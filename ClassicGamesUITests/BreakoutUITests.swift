import XCTest

/// 打砖块科幻 v0.2 联合验收截图：默认档与 AX5。写入隔离工程目录，不改真实用户存档。
final class BreakoutUITests: XCTestCase {
    private var app = XCUIApplication()
    private let output = URL(fileURLWithPath: "/Users/hansen/ClassicGames-Engineering/breakout-v1.1-acceptance", isDirectory: true)

    override func setUpWithError() throws {
        continueAfterFailure = false
        try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
    }

    func test01HomeInProgress() {
        launch(scenario: "midgame", open: nil)
        assertHomeCard()
        save("01-home-entry-in-progress.png")
    }

    func test02HomeIdle() {
        launch(scenario: "idle", open: nil)
        assertHomeCard()
        save("02-home-entry-idle.png")
    }

    func test03LevelSelect() {
        launch(scenario: "midgame", open: "levels")
        XCTAssertTrue(element("breakout.select").waitForExistence(timeout: 12))
        save("03-level-select.png")
    }

    func test04PlayL1ReadyDefault() {
        launch(scenario: "l1_ready", open: "play")
        assertPlay()
        save("04-play-l1-ready-default.png")
    }

    func test05PlayL1AX5() {
        launch(scenario: "l1_ready", open: "play", ax5: true)
        assertPlay()
        XCTAssertTrue(element("breakout.hud.ax5").waitForExistence(timeout: 4))
        save("05-play-l1-ax5.png")
    }

    func test06PlayL2InflightDefault() {
        launch(scenario: "midgame", open: "play")
        assertPlay()
        save("06-play-l2-inflight-default.png")
    }

    func test07PauseSheet() {
        launch(scenario: "midgame_paused", open: "play")
        waitAny([
            element("breakout.pause.resume"),
            app.buttons["继续"],
            app.staticTexts["暂停"]
        ], timeout: 8, name: "暂停弹层")
        save("07-pause-sheet.png")
    }

    func test08ResumeCountdown() {
        launch(scenario: "midgame_countdown", open: "play")
        waitAny([
            element("breakout.countdown"),
            app.staticTexts["即将继续"],
            app.staticTexts["3"]
        ], timeout: 8, name: "恢复倒计时")
        save("08-resume-countdown.png")
    }

    func test09ConfirmRestart() {
        launch(scenario: "midgame_restart", open: "play")
        waitAny([
            element("breakout.restart.confirm"),
            app.buttons["确认重开"],
            app.staticTexts["确认重开本关？"]
        ], timeout: 8, name: "确认重开")
        save("09-confirm-restart.png")
    }

    func test10LevelClear() {
        launch(scenario: "l1_clear", open: "play")
        waitAny([
            element("breakout.clear.next"),
            app.buttons["下一关"],
            element("breakout.sheet"),
            app.staticTexts["本关完成"]
        ], timeout: 8, name: "过关结算")
        save("10-level-clear.png")
    }

    func test11FailSettlement() {
        launch(scenario: "fail", open: "play")
        waitAny([
            element("breakout.fail.retry"),
            app.buttons["再试一次"],
            element("breakout.sheet"),
            app.staticTexts["游戏结束"]
        ], timeout: 8, name: "失败结算")
        save("11-fail-settlement.png")
    }

    func test12AllComplete() {
        launch(scenario: "all_complete", open: "play")
        waitAny([
            element("breakout.complete.levels"),
            app.buttons["返回选关"],
            element("breakout.sheet"),
            app.staticTexts["全部完成"]
        ], timeout: 8, name: "全部完成结算")
        XCTAssertFalse(app.buttons["下一关"].exists)
        save("12-all-complete.png")
    }

    func test13CorruptedSave() {
        launch(scenario: "corrupted", open: "play", skipHint: false)
        waitAny([
            element("breakout.corrupt.new"),
            app.buttons["开始新局"],
            element("breakout.sheet"),
            app.staticTexts["这局进度无法恢复"],
            app.staticTexts["存档恢复"]
        ], timeout: 8, name: "坏档提示")
        save("13-corrupted-save.png")
    }

    func test15FirstRunHint() {
        launch(scenario: "hint", open: "play", skipHint: false)
        XCTAssertTrue(element("breakout.hint").waitForExistence(timeout: 8))
        save("15-first-run-hint.png")
    }

    func test16HomeHighScore() {
        launch(scenario: "highscore", open: nil)
        assertHomeCard()
        save("16-home-entry-high-score.png")
    }

    func test17PlayL2ReadyFunctions() {
        launch(scenario: "l2_ready", open: "play")
        assertPlay()
        save("17-play-l2-ready-functions.png")
    }

    func test18PlayL2EffectsTray() {
        launch(scenario: "midgame_tray", open: "play")
        assertPlay()
        save("18-play-l2-effects-tray.png")
    }

    func test19PlayL2AX5Effects() {
        launch(scenario: "midgame_tray", open: "play", ax5: true)
        assertPlay()
        XCTAssertTrue(element("breakout.hud.ax5").waitForExistence(timeout: 4))
        save("19-play-l2-ax5-effects.png")
    }

    private func launch(scenario: String, open: String?, ax5: Bool = false, freeze: Bool = true, skipHint: Bool = true) {
        app = XCUIApplication()
        app.launchArguments = ["-ui-testing"]
        if ax5 {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        }
        let ns = "breakout-accept-\(name)-\(Int(Date().timeIntervalSince1970))"
        app.launchEnvironment["CLASSICGAMES_BREAKOUT_NS"] = ns
        app.launchEnvironment["CLASSICGAMES_BREAKOUT_SCENARIO"] = scenario
        if let open {
            app.launchEnvironment["CLASSICGAMES_BREAKOUT_OPEN"] = open
        }
        if freeze {
            app.launchEnvironment["CLASSICGAMES_BREAKOUT_FREEZE"] = "1"
        }
        if skipHint {
            app.launchEnvironment["CLASSICGAMES_BREAKOUT_SKIP_HINT"] = "1"
        }
        app.launch()
    }

    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any)[id].firstMatch
    }

    private func firstExisting(_ items: [XCUIElement], timeout: TimeInterval) -> XCUIElement? {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if let hit = items.first(where: { $0.exists }) { return hit }
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        }
        return items.first(where: { $0.exists })
    }

    private func tapPause() {
        let target = firstExisting([
            element("breakout.pause"),
            app.buttons["breakout.pause"],
            app.buttons["暂停"]
        ], timeout: 4)
        guard let target else {
            XCTFail("找不到暂停按钮\n\(app.debugDescription)")
            return
        }
        target.tap()
    }

    private func waitAny(_ items: [XCUIElement], timeout: TimeInterval, name: String) {
        if firstExisting(items, timeout: timeout) == nil {
            XCTFail("找不到\(name)\n\(app.debugDescription)")
        }
    }

    private func assertHomeCard() {
        XCTAssertTrue(app.staticTexts["home.title"].waitForExistence(timeout: 8))
        let start = app.buttons["home.breakout.start"]
        let cont = app.buttons["home.breakout.continue"]
        let startLabel = app.buttons["开始游戏"]
        let contLabel = app.buttons["继续行程"]
        if ![start, cont, startLabel, contLabel].contains(where: { $0.exists }) {
            app.swipeUp()
        }
        XCTAssertTrue(
            start.waitForExistence(timeout: 3)
                || cont.waitForExistence(timeout: 3)
                || startLabel.waitForExistence(timeout: 3)
                || contLabel.waitForExistence(timeout: 3),
            "首页打砖块入口未出现"
        )
    }

    private func assertPlay() {
        XCTAssertTrue(element("breakout.screen").waitForExistence(timeout: 8))
    }

    private func save(_ name: String, file: StaticString = #filePath, line: UInt = #line) {
        let data = XCUIScreen.main.screenshot().pngRepresentation
        do {
            try data.write(to: output.appendingPathComponent(name))
        } catch {
            XCTFail("截图写入失败 \(name)：\(error)", file: file, line: line)
        }
    }
}
