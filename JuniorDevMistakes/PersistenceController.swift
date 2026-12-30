import LeeoKit
import CoreData
import OSLog
import SwiftUI

private let log = Logger(subsystem: "com.leeo.JuniorDevMistakes", category: "store")

class PersistenceController {
    static let shared = PersistenceController()

    let container: NSPersistentCloudKitContainer
    init(inMemory: Bool = false) {
        container = NSPersistentCloudKitContainer(name: "JuniorDevMistakes")

        let description = container.persistentStoreDescriptions.first ?? NSPersistentStoreDescription()
        container.persistentStoreDescriptions = [description]
        if inMemory {
            description.url = URL(fileURLWithPath: "/dev/null")
        }

        // CloudKit 원격 변경 알림 활성화
        description.setOption(true as NSNumber, forKey: NSPersistentStoreRemoteChangeNotificationPostOptionKey)
        description.setOption(true as NSNumber, forKey: NSPersistentHistoryTrackingKey)

        var loadError: Error?
        container.loadPersistentStores { _, error in
            if let error { loadError = error }
        }
        if let loadError {
            // 예전에는 여기서 죽었다 — 그러면 켤 때마다 죽고 기기에 있는 기록도 못 본다.
            // 디스크의 기록은 그대로 두고 이번 실행만 메모리에서 열고, 사용자에게 알린다.
            log.error("저장소를 열지 못해 이번 실행은 메모리에서 엽니다: \(String(describing: loadError), privacy: .public)")
            container.persistentStoreDescriptions = [NSPersistentStoreDescription(url: URL(fileURLWithPath: "/dev/null"))]
            container.loadPersistentStores { _, error in
                // 메모리 저장소마저 안 되는 건 모델 자체가 잘못된 것 — 개발 중에 바로 드러난다
                if let error { fatalError("메모리 저장소도 열지 못함: \(error)") }
            }
            LeeoStoreFallback.markActive()
        }

        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }

    /// 매니저가 쓰는 그 맥락을 저장한다 (앱에서는 `container.viewContext`, 시험에서는 메모리 저장소).
    static func save(_ context: NSManagedObjectContext) {
        guard context.hasChanges else { return }
        do {
            try context.save()
        } catch {
            // 화면에는 이미 바뀐 값이 보인다. 다음 저장 때 다시 시도되도록 되돌리지 않고 남긴다.
            log.error("저장하지 못함: \(String(describing: error), privacy: .public)")
        }
    }
}

// MARK: - 저장소를 못 연 날의 안내
