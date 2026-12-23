import XCTest

final class WidgetTest: XCTestCase {
    let sb = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    override func setUp() { continueAfterFailure = true; try? FileManager.default.createDirectory(atPath: "/tmp/wshots", withIntermediateDirectories: true) }
    func shot(_ name: String) { try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "/tmp/wshots/\(name).png")) }
    func at(_ app: XCUIApplication, _ x: Double, _ y: Double) -> XCUICoordinate { app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: y)) }
    @discardableResult func open(_ args: [String], _ wait: UInt32 = 3) -> XCUIApplication {
        let app = XCUIApplication(); app.launchArguments = args; app.launch(); sleep(wait); return app
    }
    func press(_ app: XCUIApplication, _ text: String, scroll: Int = 0) {
        let b = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
        for _ in 0..<scroll where !b.exists || !b.isHittable { app.swipeUp() }
        if b.waitForExistence(timeout: 3) { b.tap() } else { XCTFail("no button \(text)") }
        sleep(2)
    }
    func exact(_ app: XCUIApplication, _ text: String) {
        let b = app.buttons.matching(NSPredicate(format: "label == %@", text)); let n = b.count
        if n > 0 { b.element(boundBy: 0).tap() } else { XCTFail("no exact \(text)") }
        sleep(2)
    }
    func gone(_ app: XCUIApplication, _ name: String) { sleep(1); shot(name); XCTAssertEqual(app.keyboards.count, 0, "keyboard still open \(name)") }
    func testC_Keyboard() {
        let z = open(["-shot", "dailyzakat"], 5); z.textFields.element(boundBy: 0).tap(); sleep(1); z.typeText("500"); z.textFields.element(boundBy: 1).tap(); sleep(1); z.typeText("7"); at(z, 0.75, 0.19).tap(); gone(z, "s4-zakat")
        let r = open(["-shot", "dailymiras"], 5); r.textFields.element(boundBy: 0).tap(); sleep(1); r.typeText("900"); XCTAssertEqual(r.keyboards.count, 1); r.staticTexts.element(boundBy: 0).tap(); gone(r, "s5-miras")
    }
}
final class PadTest: XCTestCase {
    func shot(_ name: String) { try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "/tmp/wshots/\(name).png")) }
    func testPad() {
        XCUIDevice.shared.orientation = .landscapeLeft
        let app = XCUIApplication(); app.launchArguments = ["-shot", "page106"]; app.launch(); sleep(8); shot("p1")
        app.swipeRight(); sleep(3); shot("p2"); app.swipeRight(); sleep(3); shot("p3"); app.swipeLeft(); sleep(3); shot("p4")
        XCUIDevice.shared.orientation = .portrait; sleep(4); shot("p5")
        app.terminate(); app.launchArguments = ["-shot", "tab2"]; app.launch(); sleep(5); shot("p6")
    }
}
