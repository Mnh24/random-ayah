import XCTest

final class WidgetTest: XCTestCase {
    func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = name; a.lifetime = .keepAlways; add(a)
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "/tmp/wshots/\(name).png"))
    }
    func testAddWidget() {
        try? FileManager.default.createDirectory(atPath: "/tmp/wshots", withIntermediateDirectories: true)
        let app = XCUIApplication(); app.launch(); sleep(6)
        XCUIDevice.shared.press(.home); sleep(2)
        XCUIDevice.shared.press(.home); sleep(2)
        let sb = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        sb.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7)).press(forDuration: 3); sleep(2); shot("w1")
        let edit = sb.buttons["Edit"]
        if edit.waitForExistence(timeout: 5) { edit.tap(); sleep(1); shot("w2") }
        let addw = sb.buttons["Add Widget"]
        if addw.waitForExistence(timeout: 5) { addw.tap() }
        sleep(4); shot("w3")
        let search = sb.searchFields.firstMatch
        if search.waitForExistence(timeout: 5) { search.tap(); search.typeText("القرآن"); sleep(3) }
        shot("w4")
        let cell = sb.staticTexts["القرآن الكريم"].firstMatch
        _ = cell; sb.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.275)).tap()
        sleep(12); shot("w5")
        try? sb.debugDescription.write(toFile: "/tmp/wshots/tree.txt", atomically: true, encoding: .utf8)
        let ok = sb.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget'")).firstMatch
        if ok.waitForExistence(timeout: 5) { ok.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap() }
        sleep(3); XCUIDevice.shared.press(.home); sleep(25); shot("w6")
    }
}
