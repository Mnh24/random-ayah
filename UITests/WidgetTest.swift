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
    func testA_Study() {
        let h = open(["-shot", "page6"], 6); at(h, 0.5, 0.5).press(forDuration: 1); sleep(3); h.swipeUp(); sleep(1)
        let more = h.buttons.matching(NSPredicate(format: "label == %@", "زیاتر")); more.element(boundBy: more.count - 1).tap(); sleep(2); h.swipeUp(); shot("e1-more")
        for (i, t) in ["لێکچووەکان", "خوێندنەوەکان", "بابەتەکان", "هۆی دابەزین", "الناسخ"].enumerated() {
            let b = h.buttons.matching(NSPredicate(format: "label CONTAINS %@", t)).firstMatch
            if b.exists && b.isHittable { b.tap(); sleep(2); shot("e2-\(i)"); h.navigationBars.buttons.firstMatch.tap(); sleep(1) }
        }
        exact(h, "إعراب"); h.swipeUp(); shot("e3-irab"); press(h, "زیاتر بخوێنەوە", scroll: 3); sleep(1); shot("e4-book")
    }
    func testB_Reader() {
        let h = open(["-shot", "page3"], 6); at(h, 0.5, 0.4).tap(); sleep(2)
        press(h, "تێبینی"); shot("a3-note"); at(h, 0.747, 0.615).tap(); sleep(1); shot("a4-color")
        let saves = h.buttons.matching(NSPredicate(format: "label == %@", "پاشەکەوت")); saves.element(boundBy: max(0, saves.count - 1)).tap(); sleep(2); shot("a5-marked")
        at(h, 0.5, 0.25).tap(); sleep(2)
        press(h, "ناردن"); shot("a6-menu"); press(h, "وەک وێنە"); sleep(3); shot("a7-picture")
        let q = open(["-shot", "page3"], 6); press(q, "بێدەنگ"); shot("a8-quiet")
        let t = open(["-shot", "page3", "-tajweed", "1"], 6); press(t, "قەبارە"); shot("a9-text")
        let f = open(["-shot", "root524"], 5); press(f, "لە قورئاندا"); press(f, "رَحْمَة"); f.swipeUp(); shot("f1-form")
        let m = open(["-shot", "tab0"], 3); press(m, "لەبەرکردن"); shot("b2-memorize")
    }
}
