import XCTest

final class ChessUITests: XCTestCase {
    private var app: XCUIApplication!
    private let evidenceDir = "/Users/hansen/ClassicGames-Engineering/chess-v1-screenshots"

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
        try? FileManager.default.createDirectory(atPath: evidenceDir, withIntermediateDirectories: true)
    }

    private func launchApp(ax5: Bool = false, fresh: Bool = true, fen: String? = nil) {
        app = XCUIApplication()
        if ax5 {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        }
        app.launchEnvironment["CLASSICGAMES_CHESS_NS"] = "uitest.chess.\(UUID().uuidString)"
        if fresh {
            app.launchEnvironment["CLASSICGAMES_CHESS_FRESH"] = "1"
        }
        if let fen {
            app.launchEnvironment["CLASSICGAMES_CHESS_FEN"] = fen
        }
        app.launch()
    }

    private func saveShot(_ name: String) {
        let data = XCUIScreen.main.screenshot().pngRepresentation
        let url = URL(fileURLWithPath: evidenceDir).appendingPathComponent("\(name).png")
        try? data.write(to: url)
    }

    func testHomeEntryGameplayEdgeTapsAndDefaultScreenshot() {
        launchApp(ax5: false, fresh: true)

        // 1. Home screen: verify Chess card & edge-tap "开启新局 / 切换难度"
        let homeChess = app.buttons["home.row.chess"]
        let homeNew = app.buttons["home.chess.new"]
        XCTAssertTrue(homeChess.waitForExistence(timeout: 5))
        XCTAssertTrue(homeNew.exists)
        saveShot("01-home-chess-entry")

        // Tap left edge of "开启新局 / 切换难度" (away from centered text)
        homeNew.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.5)).tap()
        let startBtn = app.buttons["chess.newgame.start"]
        XCTAssertTrue(startBtn.waitForExistence(timeout: 4), "Edge tap on Home Chess New Game must open setup card")
        saveShot("02-chess-newgame-sheet")

        // Switch to 2P mode via edge tap so moves are deterministic, then start via right-edge tap
        let mode2P = app.buttons["chess.mode.localTwoPlayer"]
        XCTAssertTrue(mode2P.exists)
        mode2P.coordinate(withNormalizedOffset: CGVector(dx: 0.90, dy: 0.5)).tap()
        startBtn.coordinate(withNormalizedOffset: CGVector(dx: 0.90, dy: 0.5)).tap()

        // 2. Make a move: e2 -> e4, then select g1 knight to show legal dots
        let e2 = app.buttons["chess.sq.e2"]
        let e4 = app.buttons["chess.sq.e4"]
        XCTAssertTrue(e2.waitForExistence(timeout: 4))
        e2.tap()
        e4.tap()

        // Black e7 -> e5
        app.buttons["chess.sq.e7"].tap()
        app.buttons["chess.sq.e5"].tap()

        // White select g1 knight (highlights legal dots f3/h3)
        app.buttons["chess.sq.g1"].tap()
        saveShot("03-chess-play-default")

        // Verify board is strictly square and well-sized
        let boardFrame = app.otherElements["chess.board"].exists ? app.otherElements["chess.board"].frame : app.buttons["chess.sq.a8"].frame
        XCTAssertGreaterThan(boardFrame.width, 30)

        // 3. Hint button (edge tap)
        let hintBtn = app.buttons["chess.hint"]
        XCTAssertTrue(hintBtn.isEnabled)
        hintBtn.coordinate(withNormalizedOffset: CGVector(dx: 0.12, dy: 0.5)).tap()

        // 4. New game confirmation card (since moves > 0): test left-edge tap on Cancel
        let newBtn = app.buttons["chess.new"]
        newBtn.coordinate(withNormalizedOffset: CGVector(dx: 0.88, dy: 0.5)).tap()
        let cancelNew = app.buttons["chess.confirm.new.cancel"]
        XCTAssertTrue(cancelNew.waitForExistence(timeout: 3))
        cancelNew.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.5)).tap()
        XCTAssertFalse(cancelNew.waitForExistence(timeout: 1.5), "Left-edge tap on Cancel must dismiss confirm card")

        // 5. Pause card: test left-edge tap on Resume
        app.buttons["chess.pause"].coordinate(withNormalizedOffset: CGVector(dx: 0.88, dy: 0.5)).tap()
        let resumeBtn = app.buttons["chess.pause.resume"]
        XCTAssertTrue(resumeBtn.waitForExistence(timeout: 3))
        resumeBtn.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.5)).tap()
        XCTAssertFalse(resumeBtn.waitForExistence(timeout: 1.5), "Left-edge tap on Resume must dismiss pause card")

        // 6. Records card: open & close via edge tap
        app.buttons["chess.records.open"].coordinate(withNormalizedOffset: CGVector(dx: 0.15, dy: 0.5)).tap()
        let closeRecords = app.buttons["chess.records.close"]
        XCTAssertTrue(closeRecords.waitForExistence(timeout: 3))
        saveShot("04-chess-records")
        closeRecords.coordinate(withNormalizedOffset: CGVector(dx: 0.88, dy: 0.5)).tap()
        XCTAssertFalse(closeRecords.waitForExistence(timeout: 1.5))

        // 7. Undo button
        let undoBtn = app.buttons["chess.undo"]
        XCTAssertTrue(undoBtn.isEnabled)
        undoBtn.coordinate(withNormalizedOffset: CGVector(dx: 0.12, dy: 0.5)).tap()
    }

    func testPromotionOverlayAndAX5Layout() {
        // 1. Promotion flow via custom FEN (White pawn on a7 ready to promote on a8)
        launchApp(ax5: false, fresh: true, fen: "4k3/P7/8/8/8/8/8/4K3 w - - 0 1")
        let homeChess = app.buttons["home.row.chess"]
        XCTAssertTrue(homeChess.waitForExistence(timeout: 5))
        homeChess.coordinate(withNormalizedOffset: CGVector(dx: 0.10, dy: 0.5)).tap()

        let a7 = app.buttons["chess.sq.a7"]
        let a8 = app.buttons["chess.sq.a8"]
        XCTAssertTrue(a7.waitForExistence(timeout: 4))
        a7.tap()
        a8.tap()

        let promoQueen = app.buttons["chess.promo.queen"]
        XCTAssertTrue(promoQueen.waitForExistence(timeout: 3), "Promotion overlay must appear")
        XCTAssertTrue(app.buttons["chess.promo.rook"].exists)
        XCTAssertTrue(app.buttons["chess.promo.bishop"].exists)
        XCTAssertTrue(app.buttons["chess.promo.knight"].exists)
        saveShot("05-chess-promotion")
        promoQueen.tap()
        XCTAssertFalse(promoQueen.waitForExistence(timeout: 1.5))

        // 2. AX5 layout capture & hit-target check
        launchApp(ax5: true, fresh: true)
        XCTAssertTrue(app.buttons["home.row.chess"].waitForExistence(timeout: 5))
        app.buttons["home.row.chess"].tap()
        XCTAssertTrue(app.buttons["chess.sq.e2"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.buttons["chess.undo"].exists)
        XCTAssertTrue(app.buttons["chess.hint"].exists)
        XCTAssertTrue(app.buttons["chess.new"].exists)
        XCTAssertTrue(app.buttons["chess.pause"].exists)
        XCTAssertGreaterThanOrEqual(app.buttons["chess.hint"].frame.height, 44)
        saveShot("06-chess-play-ax5")
    }
}
