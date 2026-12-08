import XCTest

/// 功夫学家：首页能进、页面能开、能返回。
final class KungFuXuezheUITests: XCTestCase {
    private var app = XCUIApplication()

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-ui-testing"]
        app.launch()
    }

    func testOpenAndReturn() {
        let row = app.buttons["home.row.kungfuXuezhe"]
        XCTAssertTrue(row.waitForExistence(timeout: 8), "首页没有功夫学家入口")
        row.tap()
        XCTAssertTrue(app.staticTexts["chrome.title"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["chrome.title"].label, "功夫学家")
        let web = app.descendants(matching: .any)["kungfu.webview"]
        XCTAssertTrue(web.waitForExistence(timeout: 8), "Web 页面没有出现")
        app.buttons["chrome.back"].tap()
        XCTAssertTrue(app.staticTexts["home.title"].waitForExistence(timeout: 5))
    }
}
