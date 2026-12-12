import XCTest

final class GrowRecoveryUITests: XCTestCase {
    func testInitiallyUnreadableChatDoesNotDiscardInput() {
        continueAfterFailure = false
        let app = XCUIApplication(bundleIdentifier: "com.yuzu.Grow.uitest")
        app.launchArguments = ["--ui-demo-fixture"]
        app.launchEnvironment["GROW_UI_RECOVERY"] = "chat"
        app.launchEnvironment["GROW_UI_AI"] = "single"
        app.launch()
        XCTAssertTrue(app.alerts.buttons["完了"].waitForExistence(timeout: 30))
        app.alerts.buttons["完了"].tap()
        XCTAssertTrue(app.buttons["Mimoと話す"].waitForExistence(timeout: 10))
        app.buttons["Mimoと話す"].tap()
        XCTAssertTrue(app.alerts.buttons["キャンセル"].waitForExistence(timeout: 15))
        app.alerts.buttons["キャンセル"].tap()
        let field = app.textFields["mimo.composer"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("initially unreadable draft")
        app.buttons["送信"].tap()
        XCTAssertTrue(app.alerts.buttons["再読み込み"].waitForExistence(timeout: 5))
        app.alerts.buttons["再読み込み"].tap()
        XCTAssertTrue(app.alerts.staticTexts["再読み込みできませんでした。元のデータと入力内容は保持されています。"].waitForExistence(timeout: 10))
        app.alerts.buttons["キャンセル"].tap()
        XCTAssertEqual(field.value as? String, "initially unreadable draft")
    }

    func testChatWriteFailurePreservesComposerAndRawData() {
        continueAfterFailure = false
        let app = XCUIApplication(bundleIdentifier: "com.yuzu.Grow.uitest")
        app.launchArguments = ["--ui-demo-fixture"]
        app.launchEnvironment["GROW_UI_RECOVERY"] = "chat-live"
        app.launchEnvironment["GROW_UI_AI"] = "single"
        app.launch()
        XCTAssertTrue(app.buttons["Mimoと話す"].waitForExistence(timeout: 30))
        app.buttons["Mimoと話す"].tap()
        let field = app.textFields["mimo.composer"]
        XCTAssertTrue(field.waitForExistence(timeout: 15))
        field.tap()
        field.typeText("unsaved chat draft")
        app.buttons["fixture.breakChat"].tap()
        XCTAssertEqual(app.buttons["fixture.breakChat"].value as? String, "broken")
        app.buttons["送信"].tap()
        XCTAssertTrue(app.alerts.buttons["キャンセル"].waitForExistence(timeout: 10))
        app.alerts.buttons["キャンセル"].tap()
        XCTAssertEqual(field.value as? String, "unsaved chat draft", "A draft must not disappear when its chat cannot be saved")
        XCTAssertEqual(app.buttons["fixture.breakChat"].value as? String, "broken")
        app.buttons["送信"].tap()
        XCTAssertTrue(app.alerts.buttons["再読み込み"].waitForExistence(timeout: 5))
        app.alerts.buttons["再読み込み"].tap()
        XCTAssertTrue(app.alerts.staticTexts["再読み込みできませんでした。元のデータと入力内容は保持されています。"].waitForExistence(timeout: 10))
        app.alerts.buttons["キャンセル"].tap()
        XCTAssertEqual(field.value as? String, "unsaved chat draft")
        XCTAssertEqual(app.buttons["fixture.breakChat"].value as? String, "broken")
        app.buttons["fixture.breakChat"].tap()
        XCTAssertEqual(app.buttons["fixture.breakChat"].value as? String, "valid")
        app.buttons["送信"].tap()
        XCTAssertTrue(app.alerts.buttons["再読み込み"].waitForExistence(timeout: 5))
        app.alerts.buttons["再読み込み"].tap()
        XCTAssertEqual(field.value as? String, "unsaved chat draft")
        app.buttons["送信"].tap()
        XCTAssertTrue(app.staticTexts["unsaved chat draft"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["テスト用の返事です。どんなことを学びましたか？"].waitForExistence(timeout: 15))
        app.buttons["閉じる"].tap()
        app.terminate()
        app.launchArguments = []
        app.launch()
        XCTAssertTrue(app.buttons["Mimoと話す"].waitForExistence(timeout: 20))
        app.buttons["Mimoと話す"].tap()
        XCTAssertTrue(app.staticTexts["unsaved chat draft"].waitForExistence(timeout: 15))
    }

    private func waitForText(_ value: String, in element: XCUIElement, timeout: TimeInterval = 10) {
        let predicate = NSPredicate(format: "label CONTAINS %@", value)
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: element)], timeout: timeout), .completed, value)
    }

    func testLetterRecoveryAndModeIsolation() {
        let app = XCUIApplication(bundleIdentifier: "com.yuzu.Grow.uitest")
        app.launchArguments = ["--ui-demo-fixture"]
        app.launchEnvironment["GROW_UI_RECOVERY"] = "letter"
        app.launch()
        let retry = app.alerts.buttons["再読み込み"]
        XCTAssertTrue(retry.waitForExistence(timeout: 30))
        retry.tap()
        let cancel = app.alerts.buttons["キャンセル"]
        XCTAssertTrue(cancel.waitForExistence(timeout: 10))
        cancel.tap()
        let snapshot = app.staticTexts["uitest.recovery.snapshot"]
        XCTAssertTrue(snapshot.waitForExistence(timeout: 10))
        waitForText("dirty=true", in: snapshot)
        waitForText("mode=normal;letterRaw=broken;letters=未保存の手紙", in: snapshot)
        app.buttons["fixture.demo"].tap()
        XCTAssertTrue(app.alerts.staticTexts["未保存の変更を保持しています。変更が失われるため、データの切り替えはできません。"].waitForExistence(timeout: 5))
        retry.tap()
        XCTAssertTrue(cancel.waitForExistence(timeout: 5))
        cancel.tap()
        waitForText("mode=normal;letterRaw=broken;letters=未保存の手紙", in: snapshot)
        app.buttons["fixture.retry"].tap()
        XCTAssertTrue(retry.waitForExistence(timeout: 5))
        retry.tap()
        let confirm = app.alerts.buttons["変更を破棄して再読み込み"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        XCTAssertTrue(app.alerts.staticTexts["再読み込みできませんでした。元のデータと未保存の変更は保持されています。"].waitForExistence(timeout: 5))
        retry.tap()
        XCTAssertTrue(cancel.waitForExistence(timeout: 5))
        cancel.tap()
        waitForText("mode=normal;letterRaw=broken;letters=未保存の手紙", in: snapshot)
        app.buttons["fixture.repair"].tap()
        app.buttons["fixture.retry"].tap()
        XCTAssertTrue(retry.waitForExistence(timeout: 5))
        retry.tap()
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        waitForText("mode=normal;letterRaw=other;letters=復旧した手紙", in: snapshot)
        waitForText("dirty=false", in: snapshot)
        app.buttons["fixture.saveLetter"].tap()
        waitForText("再保存した手紙", in: snapshot)
        app.buttons["fixture.demo"].tap()
        waitForText("mode=demo", in: snapshot, timeout: 15)
        XCTAssertFalse(snapshot.label.contains("再保存した手紙"))
        XCTAssertFalse(snapshot.label.contains("復旧した手紙"))
        waitForText("dirty=false", in: snapshot)
        app.buttons["fixture.normal"].tap()
        waitForText("mode=normal", in: snapshot, timeout: 15)
        waitForText("再保存した手紙", in: snapshot)
        waitForText("復旧した手紙", in: snapshot)
        app.terminate()
        app.launchArguments = []
        app.launch()
        XCTAssertTrue(snapshot.waitForExistence(timeout: 20))
        waitForText("mode=normal", in: snapshot)
        waitForText("再保存した手紙", in: snapshot)
        waitForText("復旧した手紙", in: snapshot)
    }

    func testChatRecoveryAndRestart() {
        let app = XCUIApplication(bundleIdentifier: "com.yuzu.Grow.uitest")
        app.launchArguments = ["--ui-demo-fixture"]
        app.launchEnvironment["GROW_UI_RECOVERY"] = "chat"
        app.launchEnvironment["GROW_UI_AI"] = "single"
        app.launch()
        let retry = app.alerts.buttons["再読み込み"]
        XCTAssertTrue(retry.waitForExistence(timeout: 30))
        retry.tap()
        XCTAssertTrue(app.alerts.staticTexts["再読み込みできませんでした。元のデータと未保存の変更は保持されています。"].waitForExistence(timeout: 5))
        app.alerts.buttons["完了"].tap()
        let snapshot = app.staticTexts["uitest.recovery.snapshot"]
        XCTAssertTrue(snapshot.waitForExistence(timeout: 10))
        waitForText("mode=normal", in: snapshot)
        waitForText("chatRaw=broken", in: snapshot)
        app.buttons["fixture.repair"].tap()
        app.buttons["fixture.retry"].tap()
        XCTAssertTrue(retry.waitForExistence(timeout: 5))
        retry.tap()
        XCTAssertTrue(app.buttons["Mimoと話す"].waitForExistence(timeout: 10))
        app.buttons["Mimoと話す"].tap()
        XCTAssertTrue(app.staticTexts["recovered chat history"].waitForExistence(timeout: 15))
        let field = app.textFields["Mimoに話しかける…"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("recovery chat saved")
        app.buttons["送信"].tap()
        XCTAssertTrue(app.staticTexts["recovery chat saved"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["テスト用の返事です。どんなことを学びましたか？"].waitForExistence(timeout: 15))
        app.buttons["閉じる"].tap()
        app.terminate()
        app.launchArguments = []
        app.launch()
        XCTAssertTrue(app.buttons["Mimoと話す"].waitForExistence(timeout: 20))
        app.buttons["Mimoと話す"].tap()
        XCTAssertTrue(app.staticTexts["recovered chat history"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["recovery chat saved"].waitForExistence(timeout: 10))
        app.buttons["閉じる"].tap()
        XCTAssertTrue(snapshot.waitForExistence(timeout: 10))
        app.buttons["fixture.demo"].tap()
        waitForText("mode=demo", in: snapshot, timeout: 15)
        waitForText("chatSaved=0", in: snapshot)
        app.buttons["fixture.normal"].tap()
        waitForText("mode=normal", in: snapshot, timeout: 15)
        waitForText("chatSaved=1", in: snapshot)
        app.buttons["Mimoと話す"].tap()
        XCTAssertTrue(app.staticTexts["recovered chat history"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["recovery chat saved"].waitForExistence(timeout: 10))
    }

    func testConfirmedReloadPreservesEditsOnFailureAndRestoresOnSuccess() {
        let app = XCUIApplication(bundleIdentifier: "com.yuzu.Grow.uitest")
        app.launchArguments = ["--ui-demo-fixture"]
        app.launchEnvironment["GROW_UI_RECOVERY"] = "1"
        app.launch()
        let retry = app.alerts.buttons["再読み込み"]
        XCTAssertTrue(retry.waitForExistence(timeout: 30))
        retry.tap()
        let cancel = app.alerts.buttons["キャンセル"]
        XCTAssertTrue(cancel.waitForExistence(timeout: 10))
        cancel.tap()
        let snapshot = app.staticTexts["uitest.recovery.snapshot"]
        XCTAssertTrue(snapshot.waitForExistence(timeout: 10))
        XCTAssertTrue(snapshot.label.contains("name=未保存の名前;dirty=true;raw=broken"))
        app.buttons["fixture.retry"].tap()
        XCTAssertTrue(retry.waitForExistence(timeout: 5))
        retry.tap()
        let confirm = app.alerts.buttons["変更を破棄して再読み込み"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        XCTAssertTrue(app.alerts.staticTexts["再読み込みできませんでした。元のデータと未保存の変更は保持されています。"].waitForExistence(timeout: 5))
        retry.tap()
        XCTAssertTrue(cancel.waitForExistence(timeout: 5))
        cancel.tap()
        XCTAssertTrue(snapshot.label.contains("name=未保存の名前;dirty=true;raw=broken"))
        app.buttons["fixture.repair"].tap()
        app.buttons["fixture.retry"].tap()
        XCTAssertTrue(retry.waitForExistence(timeout: 5))
        retry.tap()
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        let restored = NSPredicate(format: "label CONTAINS %@", "name=復旧した名前;dirty=false;raw=other")
        expectation(for: restored, evaluatedWith: snapshot)
        waitForExpectations(timeout: 10)
        app.buttons["fixture.save"].tap()
        XCTAssertTrue(snapshot.label.contains("name=再保存した名前;dirty=false;raw=other"))
        app.terminate()
        app.launchArguments = [] // preserve the same isolated storage; do not reseed
        app.launch()
        XCTAssertTrue(snapshot.waitForExistence(timeout: 20))
        XCTAssertTrue(snapshot.label.contains("name=再保存した名前;dirty=false;raw=other"))
    }
}

/// Runs only against the isolated UIAutomation bundle and deterministic demo data.
final class GrowSmokeTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication(bundleIdentifier: "com.yuzu.Grow.uitest")
        app.launchArguments = ["--ui-demo-fixture"]
        app.launch()
        XCTAssertTrue(app.buttons["Home"].waitForExistence(timeout: 30), "World must display Home")
    }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: 15), "Missing: \(element)", file: file, line: line)
        element.tap()
    }

    private func back() { tap(app.navigationBars.buttons.element(boundBy: 0)) }
    private func home() { tap(app.buttons["Home"]); XCTAssertTrue(app.buttons["自分と設定"].waitForExistence(timeout: 10)) }
    private func settings() { home(); tap(app.buttons["自分と設定"]); XCTAssertTrue(app.buttons["世界のスタイル"].waitForExistence(timeout: 10)) }
    private func style() { settings(); tap(app.buttons["世界のスタイル"]); XCTAssertTrue(app.buttons["world.style.island"].waitForExistence(timeout: 10)) }

    func testWorldAndIslandCalendar() {
        XCTAssertTrue(app.buttons["学び"].exists)
        XCTAssertTrue(app.buttons["AIからの手紙"].exists)
        XCTAssertTrue(app.textFields["記録の内容"].exists || app.textViews["記録の内容"].exists)
        tap(app.buttons["学び"])
        XCTAssertTrue(app.buttons["記録を追加"].waitForExistence(timeout: 10))
        tap(app.buttons["記録のカレンダー"])
        XCTAssertTrue(app.buttons["カレンダーを閉じる"].waitForExistence(timeout: 10))
        tap(app.buttons["カレンダーを閉じる"])
        XCTAssertTrue(app.buttons["記録を追加"].exists)
        back()
        XCTAssertTrue(app.buttons["Home"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["学び"].exists)
    }

    func testSkillAndEvidenceDisclosure() {
        tap(app.buttons["学び"])
        let skill = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'skill.'")).firstMatch
        for _ in 0..<5 where !skill.isHittable { app.swipeUp() }
        XCTAssertTrue(skill.waitForExistence(timeout: 10))
        tap(skill)
        XCTAssertEqual(skill.value as? String, "expanded")
        let record = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'evidence.toggle.'")).firstMatch
        for _ in 0..<5 where !record.isHittable { app.swipeUp() }
        tap(record)
        XCTAssertEqual(record.value as? String, "expanded")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "identifier BEGINSWITH 'evidence.detail.'")).firstMatch.waitForExistence(timeout: 5))
        tap(record)
        XCTAssertEqual(record.value as? String, "collapsed")
        tap(skill)
        XCTAssertEqual(skill.value as? String, "collapsed")
    }

    func testHomeDestinationsAndReturns() {
        home()
        tap(app.buttons["記録の履歴"])
        XCTAssertTrue(app.segmentedControls.firstMatch.waitForExistence(timeout: 10))
        back(); XCTAssertTrue(app.buttons["自分と設定"].waitForExistence(timeout: 10))
        tap(app.buttons["AIからの手紙"])
        XCTAssertTrue(app.buttons["戻る"].waitForExistence(timeout: 10))
        // A seeded unread letter opens automatically; dismiss each outside the card.
        for _ in 0..<8 {
            if app.buttons["次の手紙"].exists { app.buttons["次の手紙"].tap() }
            else { app.coordinate(withNormalizedOffset: CGVector(dx: 0.01, dy: 0.50)).tap(); break }
        }
        tap(app.buttons["戻る"]); XCTAssertTrue(app.buttons["自分と設定"].waitForExistence(timeout: 10))
        tap(app.buttons["AIと話す"])
        XCTAssertTrue(app.navigationBars["Mimoと話す"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["送信"].exists)
        tap(app.buttons["閉じる"]); XCTAssertTrue(app.buttons["自分と設定"].waitForExistence(timeout: 10))
        tap(app.buttons["自分と設定"])
        XCTAssertTrue(app.buttons["世界のスタイル"].waitForExistence(timeout: 10))
        back(); XCTAssertTrue(app.buttons["自分と設定"].waitForExistence(timeout: 10))
    }

    func testThemeRoundTripAndRestart() {
        tap(app.buttons["学び"])
        let initialSkill = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'skill.'")).firstMatch
        for _ in 0..<5 where !initialSkill.isHittable { app.swipeUp() }
        XCTAssertTrue(initialSkill.waitForExistence(timeout: 10))
        let baselineIdentifier = initialSkill.identifier
        let baselineLabel = initialSkill.label
        back()
        XCTAssertTrue(app.buttons["Home"].waitForExistence(timeout: 10))
        style()
        let island = app.buttons["world.style.island"]
        let stars = app.buttons["world.style.constellation"]
        XCTAssertTrue(island.isSelected)
        tap(stars); XCTAssertTrue(stars.isSelected)
        back(); back(); back()
        let starIsland = app.buttons["学び、レベル7"]
        tap(starIsland)
        let starSkill = app.buttons[baselineIdentifier]
        for _ in 0..<7 where !starSkill.isHittable { app.swipeUp() }
        XCTAssertTrue(starSkill.waitForExistence(timeout: 10))
        XCTAssertEqual(starSkill.label, baselineLabel, "Constellation must use the same Skill data")
        back()
        XCTAssertTrue(app.buttons["Home"].waitForExistence(timeout: 10))
        app.terminate()
        app.launchArguments = []
        app.launch()
        XCTAssertTrue(app.buttons["Home"].waitForExistence(timeout: 20))
        style()
        XCTAssertTrue(stars.isSelected, "Constellation selection must survive restart")
        tap(island); XCTAssertTrue(island.isSelected)
        back(); back(); back()
        XCTAssertTrue(app.buttons["学び"].waitForExistence(timeout: 10))
        tap(app.buttons["学び"])
        XCTAssertTrue(app.buttons["記録を追加"].waitForExistence(timeout: 10))
        let skill = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'skill.'")).firstMatch
        for _ in 0..<5 where !skill.isHittable { app.swipeUp() }
        XCTAssertTrue(skill.exists, "The seeded growth data must remain visible")
        let sameSkill = app.buttons[baselineIdentifier]
        XCTAssertTrue(sameSkill.exists)
        XCTAssertEqual(sameSkill.label, baselineLabel, "Skill name and totals must survive style changes")
    }
    private func debugControls() {
        settings()
        let debug = app.buttons["AI Debug"]
        for _ in 0..<5 where !debug.isHittable { app.swipeUp() }
        tap(debug)
        XCTAssertTrue(app.staticTexts["デモモード"].waitForExistence(timeout: 10))
    }

    func testDemoSwitchAndReset() {
        debugControls()
        let counts = app.staticTexts["demo.counts"]
        for _ in 0..<5 where !counts.isHittable { app.swipeUp() }
        XCTAssertTrue(counts.waitForExistence(timeout: 10))
        let baseline = counts.label
        XCTAssertFalse(baseline.contains("足跡：0"))
        app.swipeDown()
        let picker = app.descendants(matching: .any)["demo.scenario"]
        tap(picker)
        tap(app.buttons["はじまりの世界"])
        tap(app.buttons["このシナリオを読み込む"])
        XCTAssertTrue(app.buttons["Home"].waitForExistence(timeout: 15))
        // Mutate only the empty demo scenario, then verify Reset restores it.
        settings()
        tap(app.buttons["島を管理"])
        tap(app.buttons["学びを削除"])
        tap(app.sheets.buttons["島を削除"])
        let removed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: app.buttons["学びを削除"])
        XCTAssertEqual(XCTWaiter.wait(for: [removed], timeout: 10), .completed, "The demo island must be deleted before Reset")
        back(); back(); back()
        XCTAssertTrue(app.buttons["Home"].waitForExistence(timeout: 10))
        debugControls()
        for _ in 0..<5 where !counts.isHittable { app.swipeUp() }
        XCTAssertTrue(counts.label.contains("足跡：0"))
        app.swipeDown()
        tap(app.buttons["現在のシナリオをリセット"])
        tap(app.buttons["このシナリオを初期状態に戻す"])
        XCTAssertTrue(app.buttons["Home"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["学び"].waitForExistence(timeout: 10), "Reset must restore the removed demo island")
        debugControls()
        for _ in 0..<5 where !counts.isHittable { app.swipeUp() }
        XCTAssertTrue(counts.label.contains("足跡：0"))
        app.swipeDown()
        tap(app.buttons["通常モードに戻る"])
        tap(app.sheets.buttons["通常モードに戻る"])
        XCTAssertTrue(app.buttons["隔離テスト"].waitForExistence(timeout: 15), "Normal data in the isolated bundle must be preserved")
    }

}

final class GrowMockE2ETests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication(bundleIdentifier: "com.yuzu.Grow.uitest")
    }

    private func launch(_ mode: String, style: String = "island") {
        app.launchArguments = ["--ui-demo-fixture"]
        app.launchEnvironment["GROW_UI_AI"] = mode
        app.launchEnvironment["GROW_UI_STYLE"] = style
        app.launch()
        XCTAssertTrue(app.buttons["Home"].waitForExistence(timeout: 30))
    }

    private func tap(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: 15), "Missing \(element)", file: file, line: line)
        element.tap()
    }

    private func snapshot() -> String {
        let state = app.descendants(matching: .any)["uitest.world.snapshot"]
        XCTAssertTrue(state.waitForExistence(timeout: 10))
        return state.label
    }

    private func evidenceCount(_ state: String) -> Int {
        guard let segment = state.split(separator: ";").first,
              let value = segment.split(separator: "=").last,
              let count = Int(value) else { XCTFail("Invalid snapshot: \(state)"); return -1 }
        return count
    }

    private func quickInput() {
        let field = app.textFields["記録の内容"]
        tap(field)
        field.typeText("test record")
        tap(app.buttons["AIに整理"])
    }

    private func finishMoments(_ number: Int) {
        for _ in 0..<number { tap(app.buttons["よく頑張ったね！"]) }
        XCTAssertTrue(app.buttons["Home"].waitForExistence(timeout: 10))
    }

    func testQuickSingleAndSameIDDedupIsland() {
        launch("single")
        let baseline = snapshot()
        XCTAssertTrue(baseline.contains("mock=0"))
        quickInput()
        XCTAssertTrue(app.staticTexts["テスト経験1"].waitForExistence(timeout: 15))
        let save = app.buttons["この足跡を残す"]
        XCTAssertTrue(save.waitForExistence(timeout: 10))
        save.doubleTap()
        finishMoments(1)
        let saved = snapshot()
        XCTAssertTrue(saved.contains("mock=1"))
        XCTAssertEqual(evidenceCount(saved), evidenceCount(baseline) + 1)
        XCTAssertTrue(saved.contains("uitest.mock.quickRecord.1:サービスデザイン"))
        quickInput()
        tap(app.buttons["この足跡を残す"])
        if app.buttons["閉じる"].waitForExistence(timeout: 3) { app.buttons["閉じる"].tap() }
        XCTAssertEqual(snapshot(), saved, "Replaying the same draft ID must not add an Evidence")
    }

    func testQuickMultiCandidatesConstellation() {
        launch("multi", style: "constellation")
        let baseline = snapshot()
        quickInput()
        XCTAssertTrue(app.staticTexts["1 / 2"].waitForExistence(timeout: 15))
        let next = app.buttons["次の候補"]
        XCTAssertTrue(next.isEnabled, "The next-candidate control must be enabled")
        tap(next)
        let advanced = app.staticTexts["2 / 2"].waitForExistence(timeout: 10)
        if !advanced { print("MULTI_CANDIDATE_EVENT: \(String(describing: next.value)); HIERARCHY: \(app.debugDescription)") }
        XCTAssertTrue(advanced, "The next control must advance to the second candidate")
        XCTAssertTrue(app.staticTexts["テスト経験2"].waitForExistence(timeout: 10))
        tap(app.buttons["経験を編集"])
        let title = app.descendants(matching: .any)["candidate.experience.editor"]
        tap(title)
        title.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 8) + "edited")
        tap(app.buttons["経験を編集"])
        tap(app.buttons["前の候補"])
        XCTAssertTrue(app.staticTexts["テスト経験1"].waitForExistence(timeout: 10))
        let save = app.buttons["この足跡を残す"]
        tap(save)
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'edited'")).firstMatch.waitForExistence(timeout: 10))
        XCTAssertEqual(Int(app.staticTexts["candidate.world.count"].label), evidenceCount(baseline) + 1, "The first confirmation must save exactly one record")
        tap(save)
        finishMoments(1)
        let state = snapshot()
        XCTAssertTrue(state.contains("mock=2"))
        XCTAssertEqual(evidenceCount(state), evidenceCount(baseline) + 2)
        XCTAssertTrue(state.contains("uitest.mock.quickRecord.1:サービスデザイン"))
        XCTAssertTrue(state.contains("uitest.mock.quickRecord.2:サービスデザイン"))
        XCTAssertTrue(state.contains("edited"), "The edited candidate title must be persisted")
    }

    func testQuickMultiSelectionSavesOnlyChosenCandidate() {
        launch("multi")
        let baseline = snapshot()
        quickInput()
        XCTAssertTrue(app.staticTexts["1 / 2"].waitForExistence(timeout: 15))
        tap(app.buttons["この候補をスキップ"])
        tap(app.buttons["この足跡を残す"])
        finishMoments(1)
        let state = snapshot()
        XCTAssertEqual(evidenceCount(state), evidenceCount(baseline) + 1)
        XCTAssertFalse(state.contains("uitest.mock.quickRecord.1:"))
        XCTAssertTrue(state.contains("uitest.mock.quickRecord.2:"))
    }

    func testCandidateCoreFieldsAreVisibleAndPhotoCanBeRemoved() {
        app.launchEnvironment["GROW_UI_RECORD_PHOTO"] = "1"
        launch("single")
        quickInput()
        XCTAssertTrue(app.staticTexts["テスト経験1"].waitForExistence(timeout: 15))
        for label in ["経験を編集", "詳細を編集", "島を編集", "Skillを編集", "この足跡を残す", "候補を追加", "元の入力に戻る"] {
            XCTAssertTrue(app.buttons[label].isHittable, "Core field must be visible without internal scrolling: \(label)")
        }
        XCTAssertTrue(app.staticTexts["実施日"].isHittable)
        XCTAssertTrue(app.staticTexts["行動時間"].isHittable)
        let photo = app.buttons["photo.remove.0"]
        XCTAssertTrue(photo.isHittable)
        tap(photo)
        XCTAssertFalse(photo.exists)
        tap(app.buttons["この足跡を残す"])
        finishMoments(1)
        XCTAssertTrue(snapshot().contains("photoRefs=0"))
    }

    func testManualCandidateCanBeSkipped() {
        launch("single")
        let baseline = snapshot()
        quickInput()
        XCTAssertTrue(app.staticTexts["テスト経験1"].waitForExistence(timeout: 15))
        tap(app.buttons["候補を追加"])
        XCTAssertTrue(app.staticTexts["2 / 2"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["この足跡を残す"].exists)
        tap(app.buttons["この候補をスキップ"])
        tap(app.buttons["この足跡を残す"])
        finishMoments(1)
        XCTAssertEqual(evidenceCount(snapshot()), evidenceCount(baseline) + 1)
    }

    func testManualCandidateCanBeCompletedAndSaved() {
        launch("single")
        let baseline = snapshot()
        quickInput()
        tap(app.buttons["候補を追加"])
        let title = app.textFields["candidate.experience.editor"]
        tap(title); title.typeText("manual title")
        tap(app.buttons["経験を編集"])
        tap(app.buttons["詳細を編集"])
        let detail = app.textViews["candidate.detail.editor"]
        tap(detail); detail.typeText("manual detail")
        tap(app.buttons["詳細を編集"])
        tap(app.buttons["島を編集"])
        tap(app.buttons["candidate.island.picker"])
        tap(app.collectionViews.buttons["学び"])
        tap(app.buttons["島を編集"])
        tap(app.buttons["Skillを編集"])
        let skill = app.textFields["Skill"]
        tap(skill); skill.typeText("manual skill")
        tap(app.buttons["Skillを編集"])
        tap(app.buttons["前の候補"])
        tap(app.buttons["この候補をスキップ"])
        tap(app.buttons["この足跡を残す"])
        finishMoments(1)
        XCTAssertEqual(evidenceCount(snapshot()), evidenceCount(baseline) + 1)
        tap(app.buttons["Home"])
        tap(app.buttons["記録の履歴"])
        XCTAssertTrue(app.staticTexts["manual title"].waitForExistence(timeout: 15))
    }

    func testCurrentCandidateSaveFailurePreservesEditsAndPhotoForRetry() {
        app.launchEnvironment["GROW_UI_RECORD_PHOTO"] = "1"
        app.launchEnvironment["GROW_UI_FAIL_WORLD_ONCE"] = "1"
        launch("multi")
        let baseline = snapshot()
        quickInput()
        tap(app.buttons["経験を編集"])
        let title = app.textFields["candidate.experience.editor"]
        tap(title); title.typeText("edited")
        tap(app.buttons["経験を編集"])
        XCTAssertTrue(app.buttons["photo.remove.0"].exists)
        tap(app.buttons["この足跡を残す"])
        XCTAssertTrue(app.buttons["この足跡を残す"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'edited'")).firstMatch.exists)
        XCTAssertTrue(app.buttons["photo.remove.0"].exists)
        tap(app.buttons["この足跡を残す"])
        XCTAssertEqual(evidenceCount(snapshot()), evidenceCount(baseline) + 1)
        tap(app.buttons["この足跡を残す"])
        finishMoments(1)
        let state = snapshot()
        XCTAssertEqual(evidenceCount(state), evidenceCount(baseline) + 2)
        XCTAssertTrue(state.contains("photoRefs=1"))
        XCTAssertTrue(state.contains("edited"))
    }

    func testMimoChatSaveFailureAfterEvidenceIsRetryableWithoutDuplicates() {
        app.launchEnvironment["GROW_UI_FAIL_CHAT_RECORD_ONCE"] = "1"
        launch("single")
        let baseline = snapshot()
        openMimoAndSend()
        tap(app.buttons["振り返りをまとめる"])
        XCTAssertTrue(app.navigationBars["振り返りの下書き"].waitForExistence(timeout: 15))
        let save = app.buttons["この足跡を残す"]
        for _ in 0..<5 where !save.isHittable { app.swipeUp() }
        tap(save)
        XCTAssertTrue(app.staticTexts["足跡は保存されましたが、会話を保存できませんでした。もう一度お試しください。"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["経験を編集"].isEnabled, "Committed records must not be edited while the conversation link is pending")
        tap(save)
        tap(app.buttons["よく頑張ったね！"])
        tap(app.buttons["閉じる"])
        let state = snapshot()
        XCTAssertEqual(evidenceCount(state), evidenceCount(baseline) + 1)
        XCTAssertTrue(state.contains("uitest.mock.mimoOrganize.1:"))
        app.terminate(); app.launchArguments = []; app.launch()
        tap(app.buttons["Mimoと話す"])
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'テスト経験1'")).firstMatch.waitForExistence(timeout: 15))
    }

    func testMimoPendingSavedCandidateReopensAtCommittedSelection() {
        app.launchEnvironment["GROW_UI_FAIL_CHAT_RECORD_ONCE"] = "1"
        launch("multi")
        let baseline = snapshot()
        openMimoAndSend()
        tap(app.buttons["振り返りをまとめる"])
        XCTAssertTrue(app.staticTexts["1 / 2"].waitForExistence(timeout: 15))
        tap(app.buttons["次の候補"])
        let save = app.buttons["この足跡を残す"]
        for _ in 0..<5 where !save.isHittable { app.swipeUp() }
        tap(save)
        XCTAssertTrue(app.staticTexts["足跡は保存されましたが、会話を保存できませんでした。もう一度お試しください。"].waitForExistence(timeout: 10))
        tap(app.navigationBars["振り返りの下書き"].buttons["閉じる"])
        tap(app.navigationBars["Mimoと話す"].buttons["閉じる"])
        tap(app.buttons["Mimoと話す"])
        XCTAssertTrue(app.staticTexts["2 / 2"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["テスト経験2"].exists)
        XCTAssertFalse(app.buttons["経験を編集"].isEnabled)
        let retry = app.buttons["この足跡を残す"]
        for _ in 0..<5 where !retry.isHittable { app.swipeUp() }
        tap(retry)
        tap(app.buttons["この候補をスキップ"])
        tap(app.navigationBars["Mimoと話す"].buttons["閉じる"])
        let state = snapshot()
        XCTAssertEqual(evidenceCount(state), evidenceCount(baseline) + 1)
        XCTAssertFalse(state.contains("uitest.mock.mimoOrganize.1:"))
        XCTAssertTrue(state.contains("uitest.mock.mimoOrganize.2:"))
    }

    func testHistoryEvidenceCanBeEditedAndDeleted() {
        launch("single")
        let baseline = snapshot()
        quickInput(); tap(app.buttons["この足跡を残す"]); finishMoments(1)
        tap(app.buttons["Home"]); tap(app.buttons["記録の履歴"])
        let row = app.buttons["history.evidence.uitest.mock.quickRecord.1"]
        tap(row); tap(app.buttons["記録の操作"]); tap(app.buttons["編集する"])
        let title = app.textFields["経験"]
        tap(title); title.typeText("historyedit")
        tap(app.buttons["保存"])
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'historyedit'")).firstMatch.waitForExistence(timeout: 10))
        tap(app.buttons["記録の操作"]); tap(app.buttons["削除する"]); tap(app.sheets.buttons["削除する"])
        XCTAssertFalse(row.waitForExistence(timeout: 2) && row.exists)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertEqual(evidenceCount(snapshot()), evidenceCount(baseline))
    }

    func testMimoCanSkipCurrentCandidateAndSaveNext() {
        launch("multi", style: "constellation")
        let baseline = snapshot()
        openMimoAndSend()
        XCTAssertTrue(app.staticTexts["テスト用の返事です。どんなことを学びましたか？"].waitForExistence(timeout: 15))
        tap(app.buttons["振り返りをまとめる"])
        XCTAssertTrue(app.navigationBars["振り返りの下書き"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.staticTexts["1 / 2"].waitForExistence(timeout: 10))
        tap(app.buttons["この候補をスキップ"])
        let save = app.buttons["この足跡を残す"]
        for _ in 0..<5 where !save.isHittable { app.swipeUp() }
        tap(save)
        tap(app.buttons["よく頑張ったね！"])
        tap(app.buttons["閉じる"])
        let state = snapshot()
        XCTAssertEqual(evidenceCount(state), evidenceCount(baseline) + 1)
        XCTAssertFalse(state.contains("uitest.mock.mimoOrganize.1:"))
        XCTAssertTrue(state.contains("uitest.mock.mimoOrganize.2:"))
    }

    func testMimoSavesCandidatesOneAtATime() {
        launch("multi")
        let baseline = snapshot()
        openMimoAndSend()
        tap(app.buttons["振り返りをまとめる"])
        XCTAssertTrue(app.staticTexts["1 / 2"].waitForExistence(timeout: 15))
        let save = app.buttons["この足跡を残す"]
        for _ in 0..<5 where !save.isHittable { app.swipeUp() }
        tap(save)
        XCTAssertTrue(app.staticTexts["テスト経験2"].waitForExistence(timeout: 10))
        XCTAssertEqual(Int(app.staticTexts["candidate.world.count"].label), evidenceCount(baseline) + 1)
        tap(save)
        tap(app.buttons["よく頑張ったね！"])
        tap(app.buttons["閉じる"])
        XCTAssertEqual(evidenceCount(snapshot()), evidenceCount(baseline) + 2)
    }

    func testMimoCandidateCoreFieldsAreVisible() {
        app.launchEnvironment["GROW_UI_CHAT_PHOTO"] = "1"
        launch("single")
        openMimoAndSend()
        tap(app.buttons["振り返りをまとめる"])
        XCTAssertTrue(app.navigationBars["振り返りの下書き"].waitForExistence(timeout: 15))
        for label in ["経験を編集", "詳細を編集", "島を編集", "Skillを編集", "この足跡を残す", "候補を追加", "元の入力に戻る"] {
            XCTAssertTrue(app.buttons[label].isHittable, "Mimo core field must be visible: \(label)")
        }
        XCTAssertTrue(app.staticTexts["実施日"].isHittable)
        XCTAssertTrue(app.staticTexts["行動時間"].isHittable)
        XCTAssertTrue(app.buttons["写真を削除"].isHittable)
    }

    func testEvidenceAttachmentEditAndDelete() {
        app.launchEnvironment["GROW_UI_PHOTO"] = "1"
        launch("single")
        let baseline = snapshot()
        let fixture = app.staticTexts["uitest.photo.identity"]
        XCTAssertTrue(fixture.waitForExistence(timeout: 10))
        let parts = fixture.label.split(separator: "|", maxSplits: 1).map(String.init)
        XCTAssertEqual(parts.count, 2)
        guard parts.count == 2 else { return }
        tap(app.buttons["学び"])
        let skill = app.buttons["skill.\(parts[1])"]
        for _ in 0..<6 where !skill.isHittable { app.swipeUp() }
        if !skill.exists {
            let allSkills = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'すべてのSkillを見る'")).firstMatch
            tap(allSkills)
            for _ in 0..<6 where !skill.isHittable { app.swipeUp() }
        }
        tap(skill)
        let record = app.buttons["evidence.toggle.\(parts[0])"]
        for _ in 0..<6 where !record.isHittable { app.swipeUp() }
        tap(record)
        let photo = app.buttons["写真 1"]
        XCTAssertTrue(photo.waitForExistence(timeout: 10))
        tap(photo)
        XCTAssertTrue(app.images.matching(NSPredicate(format: "identifier BEGINSWITH 'evidence.gallery.image.'")).firstMatch.waitForExistence(timeout: 10))
        tap(app.buttons["evidence.gallery.close"])
        let menu = app.buttons["記録の操作"]
        tap(menu)
        tap(app.buttons["編集する"])
        XCTAssertTrue(app.navigationBars["足跡を編集"].waitForExistence(timeout: 10))
        let title = app.textFields["経験"]
        tap(title)
        title.typeText("追加")
        let removePhoto = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'photo.remove.'")).firstMatch
        tap(removePhoto)
        let save = app.buttons["保存"]
        for _ in 0..<4 where !save.isHittable { app.swipeUp() }
        tap(save)
        XCTAssertTrue(record.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["写真 1"].exists, "The removed attachment must no longer appear in the expanded record")
        tap(menu)
        tap(app.buttons["削除する"])
        tap(app.sheets.buttons["削除する"])
        let removed = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: record)
        XCTAssertEqual(XCTWaiter.wait(for: [removed], timeout: 10), .completed)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertEqual(evidenceCount(snapshot()), evidenceCount(baseline) - 1)
    }

    func testMimoPhotoPersistsAndAttachesToEvidence() {
        app.launchEnvironment["GROW_UI_CHAT_PHOTO"] = "1"
        launch("single")
        openMimoAndSend()
        XCTAssertTrue(app.staticTexts["テスト用の返事です。どんなことを学びましたか？"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["写真 1"].waitForExistence(timeout: 10))
        tap(app.buttons["振り返りをまとめる"])
        XCTAssertTrue(app.navigationBars["振り返りの下書き"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["写真を削除"].waitForExistence(timeout: 10))
        let save = app.buttons["この足跡を残す"]
        for _ in 0..<5 where !save.isHittable { app.swipeUp() }
        tap(save)
        tap(app.buttons["よく頑張ったね！"])
        tap(app.buttons["閉じる"])
        XCTAssertTrue(snapshot().contains("photoRefs=1"))
        app.terminate()
        app.launchArguments = []
        app.launch()
        tap(app.buttons["Mimoと話す"])
        XCTAssertTrue(app.buttons["写真 1"].waitForExistence(timeout: 15), "Chat attachment must survive restart")
    }

    func testConstellationEvidenceEdit() {
        app.launchEnvironment["GROW_UI_PHOTO"] = "1"
        launch("single", style: "constellation")
        let baseline = snapshot()
        let fixture = app.staticTexts["uitest.photo.identity"]
        XCTAssertTrue(fixture.waitForExistence(timeout: 10))
        let parts = fixture.label.split(separator: "|", maxSplits: 1).map(String.init)
        XCTAssertEqual(parts.count, 2)
        guard parts.count == 2 else { return }
        tap(app.buttons["学び、レベル7"])
        let skill = app.buttons["skill.\(parts[1])"]
        for _ in 0..<6 where !skill.isHittable { app.swipeUp() }
        if !skill.exists {
            let allSkills = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'すべてのSkillを見る'")).firstMatch
            tap(allSkills)
            for _ in 0..<6 where !skill.isHittable { app.swipeUp() }
        }
        tap(skill)
        let record = app.buttons["evidence.toggle.\(parts[0])"]
        for _ in 0..<6 where !record.isHittable { app.swipeUp() }
        tap(record)
        tap(app.buttons["記録の操作"])
        tap(app.buttons["編集する"])
        XCTAssertTrue(app.navigationBars["足跡を編集"].waitForExistence(timeout: 10))
        let title = app.textFields["経験"]
        tap(title); title.typeText("星")
        tap(app.buttons["保存"])
        XCTAssertTrue(record.waitForExistence(timeout: 10))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertEqual(evidenceCount(snapshot()), evidenceCount(baseline))
    }

    func testQuickPhotosCanBeAssignedPerCandidate() {
        app.launchEnvironment["GROW_UI_RECORD_PHOTO"] = "1"
        launch("multi")
        quickInput()
        XCTAssertTrue(app.staticTexts["1 / 2"].waitForExistence(timeout: 15))
        tap(app.buttons["photo.remove.0"])
        tap(app.buttons["次の候補"])
        tap(app.buttons["candidate.photo.add"])
        tap(app.buttons["写真 1"])
        let save = app.buttons["この足跡を残す"]
        for _ in 0..<5 where !save.isHittable { app.swipeUp() }
        tap(save)
        tap(save)
        finishMoments(1)
        let state = snapshot()
        XCTAssertTrue(state.contains("uitest.mock.quickRecord.1:サービスデザイン:テスト経験1:photos=0"))
        XCTAssertTrue(state.contains("uitest.mock.quickRecord.2:サービスデザイン:テスト経験2:photos=1"))
        XCTAssertTrue(state.contains("photoRefs=1"))
    }

    func testQuickUnavailableAndInvalid() {
        for mode in ["unavailable", "invalid"] {
            launch(mode)
            quickInput()
            XCTAssertTrue(app.staticTexts["AIで整理できませんでした。入力内容は残っています。"].waitForExistence(timeout: 15))
            XCTAssertTrue(snapshot().contains("mock=0"))
            tap(app.buttons["もう一度試す"])
            XCTAssertTrue(app.staticTexts["AIで整理できませんでした。入力内容は残っています。"].waitForExistence(timeout: 10))
            XCTAssertTrue(snapshot().contains("mock=0"))
            app.terminate()
        }
    }

    func testQuickFailureAndTimeoutRetry() {
        for mode in ["throwOnce", "timeoutOnce"] {
            launch(mode)
            quickInput()
            XCTAssertTrue(app.staticTexts["AIで整理できませんでした。入力内容は残っています。"].waitForExistence(timeout: 15))
            tap(app.buttons["もう一度試す"])
            XCTAssertTrue(app.staticTexts["テスト経験1"].waitForExistence(timeout: 15))
            tap(app.buttons["この足跡を残す"])
            finishMoments(1)
            XCTAssertTrue(snapshot().contains("mock=1"))
            app.terminate()
        }
    }

    private func openMimoAndSend() {
        tap(app.buttons["Mimoと話す"])
        XCTAssertTrue(app.navigationBars["Mimoと話す"].waitForExistence(timeout: 15))
        let field = app.textFields["Mimoに話しかける…"]
        tap(field); field.typeText("I studied today")
        tap(app.buttons["送信"])
    }

    func testMimoReplyHistoryAndSummaryConstellation() {
        launch("single", style: "constellation")
        let baseline = snapshot()
        openMimoAndSend()
        let reply = app.staticTexts["テスト用の返事です。どんなことを学びましたか？"]
        XCTAssertTrue(reply.waitForExistence(timeout: 15))
        tap(app.buttons["閉じる"])
        tap(app.buttons["Mimoと話す"])
        XCTAssertTrue(app.staticTexts["I studied today"].waitForExistence(timeout: 15))
        XCTAssertTrue(reply.exists)
        tap(app.buttons["振り返りをまとめる"])
        XCTAssertTrue(app.navigationBars["振り返りの下書き"].waitForExistence(timeout: 15))
        let save = app.buttons["この足跡を残す"]
        for _ in 0..<5 where !save.isHittable { app.swipeUp() }
        tap(save)
        tap(app.buttons["よく頑張ったね！"])
        tap(app.buttons["閉じる"])
        let state = snapshot()
        XCTAssertTrue(state.contains("mock=1"))
        XCTAssertTrue(state.contains("uitest.mock.mimoOrganize.1:サービスデザイン"))
        XCTAssertEqual(evidenceCount(state), evidenceCount(baseline) + 1)
    }

    func testMimoFailureAndTimeoutRetry() {
        for mode in ["throwOnce", "timeoutOnce"] {
            launch(mode)
            openMimoAndSend()
            XCTAssertTrue(app.staticTexts["今はお返事を作れませんでした。メッセージは残っています。"].waitForExistence(timeout: 15))
            tap(app.buttons["もう一度試す"])
            XCTAssertTrue(app.staticTexts["テスト用の返事です。どんなことを学びましたか？"].waitForExistence(timeout: 15))
            XCTAssertEqual(app.staticTexts.matching(identifier: "I studied today").count, 1)
            tap(app.buttons["振り返りをまとめる"])
            XCTAssertTrue(app.staticTexts["AIで振り返りを整理できませんでした。会話は残っています。"].waitForExistence(timeout: 15))
            tap(app.buttons["もう一度試す"])
            XCTAssertTrue(app.navigationBars["振り返りの下書き"].waitForExistence(timeout: 15))
            app.terminate()
        }
    }
    func testMimoExitReenterWhileReplyPending() {
        launch("delay")
        openMimoAndSend()
        XCTAssertTrue(app.staticTexts["Mimoが考えています…"].waitForExistence(timeout: 10))
        tap(app.buttons["閉じる"])
        tap(app.buttons["Mimoと話す"])
        XCTAssertTrue(app.staticTexts["I studied today"].waitForExistence(timeout: 10))
        let field = app.textFields["Mimoに話しかける…"]
        tap(field); field.typeText("I read a book")
        tap(app.buttons["送信"])
        XCTAssertTrue(app.staticTexts["テスト用の返事です。どんなことを学びましたか？"].waitForExistence(timeout: 30))
        tap(app.buttons["閉じる"])
        tap(app.buttons["Mimoと話す"])
        XCTAssertTrue(app.staticTexts["I studied today"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["I read a book"].exists, "A stale task must not overwrite the newer message")
        XCTAssertEqual(app.staticTexts.matching(identifier: "I read a book").count, 1)
    }

    func testMimoUnavailableAndInvalid() {
        for mode in ["unavailable", "invalid"] {
            launch(mode)
            openMimoAndSend()
            XCTAssertTrue(app.staticTexts["今はお返事を作れませんでした。メッセージは残っています。"].waitForExistence(timeout: 15))
            tap(app.buttons["もう一度試す"])
            XCTAssertTrue(app.staticTexts["今はお返事を作れませんでした。メッセージは残っています。"].waitForExistence(timeout: 15))
            XCTAssertEqual(app.staticTexts.matching(identifier: "I studied today").count, 1)
            app.terminate()
        }
    }

    func testMimoPendingReplyDoesNotCrossDemoSwitch() {
        launch("delaySwitch")
        openMimoAndSend()
        XCTAssertTrue(app.staticTexts["Mimoが考えています…"].waitForExistence(timeout: 10))
        tap(app.buttons["閉じる"])
        tap(app.buttons["Home"])
        tap(app.buttons["自分と設定"])
        let debug = app.buttons["AI Debug"]
        for _ in 0..<5 where !debug.isHittable { app.swipeUp() }
        tap(debug)
        let picker = app.descendants(matching: .any)["demo.scenario"]
        tap(picker); tap(app.buttons["はじまりの世界"])
        tap(app.buttons["このシナリオを読み込む"])
        XCTAssertTrue(app.buttons["Home"].waitForExistence(timeout: 15))
        // Wait beyond the injected response delay, then read the new scenario's real chat.
        sleep(32)
        tap(app.buttons["Mimoと話す"])
        XCTAssertTrue(app.navigationBars["Mimoと話す"].waitForExistence(timeout: 15))
        XCTAssertFalse(app.staticTexts["I studied today"].exists)
        XCTAssertFalse(app.staticTexts["テスト用の返事です。どんなことを学びましたか？"].exists)
    }

    func testMimoPendingSummaryDoesNotOverwriteReenteredChat() {
        launch("summaryDelay")
        openMimoAndSend()
        XCTAssertTrue(app.staticTexts["テスト用の返事です。どんなことを学びましたか？"].waitForExistence(timeout: 15))
        tap(app.buttons["振り返りをまとめる"])
        tap(app.buttons["閉じる"])
        tap(app.buttons["Mimoと話す"])
        let field = app.textFields["Mimoに話しかける…"]
        tap(field); field.typeText("new message after exit")
        tap(app.buttons["送信"])
        XCTAssertTrue(app.staticTexts["new message after exit"].waitForExistence(timeout: 10))
        sleep(17)
        app.terminate()
        app.launchArguments = []
        app.launch()
        XCTAssertTrue(app.buttons["Home"].waitForExistence(timeout: 20))
        XCTAssertTrue(snapshot().contains("chatNew=1"), "Persisted chat must keep the newer message")
        tap(app.buttons["Mimoと話す"])
        let draft = app.navigationBars["振り返りの下書き"]
        if draft.waitForExistence(timeout: 3) { tap(draft.buttons["閉じる"]) }
        XCTAssertTrue(app.staticTexts["new message after exit"].waitForExistence(timeout: 10), "A stale summary must not overwrite the newer message")
    }

    func testQuickMultiNavigationIsland() {
        launch("multi")
        quickInput()
        XCTAssertTrue(app.staticTexts["1 / 2"].waitForExistence(timeout: 15))
        let next = app.buttons["次の候補"]
        XCTAssertTrue(next.isEnabled)
        tap(next)
        XCTAssertTrue(app.staticTexts["2 / 2"].waitForExistence(timeout: 10), "The second candidate must be reachable")
    }

    func testPendingSummaryDoesNotApplyAfterChangingDay() {
        launch("summaryDelay")
        openMimoAndSend()
        XCTAssertTrue(app.staticTexts["テスト用の返事です。どんなことを学びましたか？"].waitForExistence(timeout: 15))
        tap(app.buttons["振り返りをまとめる"])
        tap(app.buttons["過去の振り返り"])
        let days = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'chat.history.'"))
        XCTAssertGreaterThan(days.count, 1)
        tap(days.element(boundBy: 1))
        XCTAssertFalse(app.buttons["送信"].exists, "An earlier day should be read-only")
        sleep(17)
        XCTAssertFalse(app.navigationBars["振り返りの下書き"].exists, "A request from today must not open a draft on another day")
        tap(app.buttons["閉じる"])
        tap(app.buttons["Mimoと話す"])
        XCTAssertTrue(app.staticTexts["I studied today"].waitForExistence(timeout: 10))
    }

    func testPendingReplyCannotWriteAfterDemoReset() {
        launch("delaySwitch")
        openMimoAndSend()
        XCTAssertTrue(app.staticTexts["Mimoが考えています…"].waitForExistence(timeout: 10))
        tap(app.buttons["閉じる"])
        tap(app.buttons["Home"])
        tap(app.buttons["自分と設定"])
        let debug = app.buttons["AI Debug"]
        for _ in 0..<5 where !debug.isHittable { app.swipeUp() }
        tap(debug)
        tap(app.buttons["現在のシナリオをリセット"])
        tap(app.buttons["このシナリオを初期状態に戻す"])
        XCTAssertTrue(app.buttons["Home"].waitForExistence(timeout: 15))
        sleep(32)
        tap(app.buttons["Mimoと話す"])
        XCTAssertTrue(app.navigationBars["Mimoと話す"].waitForExistence(timeout: 15))
        XCTAssertFalse(app.staticTexts["I studied today"].exists)
        XCTAssertFalse(app.staticTexts["テスト用の返事です。どんなことを学びましたか？"].exists)
    }

}
