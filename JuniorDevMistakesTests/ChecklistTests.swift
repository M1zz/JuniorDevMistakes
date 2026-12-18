import CoreData
import XCTest
@testable import JuniorDevMistakes

/// 겪은 실수 체크 · 북마크 · 회고가 저장되고, 앱을 다시 열어도(새 매니저) 그대로 보인다.
@MainActor
final class ChecklistTests: XCTestCase {
    private var container: NSPersistentContainer!

    override func setUp() async throws {
        // 앱과 같은 모델을 메모리 저장소로 연다. 시뮬레이터의 실제 기록은 건드리지 않는다.
        let model = PersistenceController.shared.container.managedObjectModel
        container = NSPersistentContainer(name: "JuniorDevMistakesTests", managedObjectModel: model)
        let description = NSPersistentStoreDescription()
        description.type = NSInMemoryStoreType
        container.persistentStoreDescriptions = [description]
        var loadError: Error?
        container.loadPersistentStores { _, error in loadError = error }
        if let loadError { throw loadError }
    }

    private func reopen() -> ChecklistManager {
        ChecklistManager(context: container.viewContext)
    }

    func testCheckedMistakeIsKept() {
        let manager = reopen()
        manager.toggle(7)
        manager.toggle(42)
        XCTAssertEqual(manager.totalChecked, 2)
        XCTAssertFalse(container.viewContext.hasChanges, "체크하자마자 저장된다")

        let reopened = reopen()
        XCTAssertTrue(reopened.isChecked(7))
        XCTAssertTrue(reopened.isChecked(42))
        XCTAssertEqual(reopened.progress, 0.02, accuracy: 0.0001)

        reopened.toggle(7)
        XCTAssertFalse(reopen().isChecked(7), "다시 누르면 풀린다")
    }

    func testRetroEntryIsKeptAndDeleted() throws {
        let manager = reopen()
        manager.addRetroEntry(mistakeId: 11, questionIndex: 1, answer: "브레이크포인트부터 건다")
        XCTAssertFalse(container.viewContext.hasChanges)

        let reopened = reopen()
        let entry = try XCTUnwrap(reopened.entries(for: 11).first)
        XCTAssertEqual(entry.questionIndex, 1)
        XCTAssertEqual(entry.answer, "브레이크포인트부터 건다")
        XCTAssertTrue(reopened.hasRetroEntries(for: 11))

        reopened.deleteRetroEntry(entry)
        XCTAssertTrue(reopen().entries(for: 11).isEmpty)
    }

    func testBookmarkIsKept() {
        let manager = reopen()
        manager.toggleBookmark(3)
        XCTAssertTrue(reopen().isBookmarked(3))
        manager.toggleBookmark(3)
        XCTAssertFalse(reopen().isBookmarked(3))
    }
}
