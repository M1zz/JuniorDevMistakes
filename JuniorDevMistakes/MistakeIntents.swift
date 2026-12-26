//
//  MistakeIntents.swift
//  JuniorDevMistakes
//
//  "실수 100, 오늘의 실수 하나" — 출근길에 실수 하나와 대신 할 일을 Siri 가 읽어 준다.
//  무료로 열린 카테고리 안에서만 고른다(앱의 잠금과 같은 기준).
//
//  - Spotlight · Siri: 회고 일지에 쓴 답을 싣는다. 누르면 그 답을 쓴 실수 화면이 열린다.
//  - "실수100 회고 남겨 줘" — 앱을 열지 않고 받아쓰기로 실수 하나에 회고를 더한다(화면의 회고 답과 같은 자리).
//  - "실수100 겪은 실수 체크" — 그 실수를 겪어 본 실수로 체크한다.
//  - "실수100 이번 주 회고 몇 개" — 이번 주에 쓴 회고 수를 말하고 숫자로 돌려준다.
//  잠긴 카테고리(PRO)의 실수는 화면처럼 Siri 로도 쓰지 않는다.
//

import AppIntents
import CoreData
import CoreSpotlight
import CoreTransferable
import Foundation

struct DailyMistakeIntent: AppIntent {
    static let title = LocalizedStringResource("오늘의 실수", comment: "Siri: read one junior developer mistake")
    static let description = IntentDescription(
        LocalizedStringResource("실수 하나와 대신 해 볼 일을 읽어 줍니다.", comment: "Siri: daily mistake description")
    )

    func perform() async throws -> some IntentResult & ReturnsValue<MistakeEntity> & ProvidesDialog {
        // 하루 동안 여러 번 물어도, 홈 화면 위젯에서도 같은 실수다.
        let item = DailyMistake.item(on: .now)
        return .result(value: MistakeEntity(item),
                       dialog: IntentDialog(LocalizedStringResource("\(item.numberString) \(item.mistake)\n대신 이렇게: \(item.action)", comment: "Siri: a mistake and what to do instead. Arguments: number, mistake, action")))
    }
}

// MARK: - 실수 100가지

/// 실수 하나. Siri 가 번호(#012)나 내용으로 찾는다. 단축어로는 "#012 실수 — 대신 할 일" 글로 넘어간다.
struct MistakeEntity: AppEntity, Transferable {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(
        name: LocalizedStringResource("실수", comment: "Siri: one of the 100 junior developer mistakes")
    )
    static let defaultQuery = MistakeQuery()

    let id: Int
    let number: String
    let mistake: String
    let action: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(number) \(mistake)")
    }

    init(_ item: MistakeItem) {
        id = item.id
        number = item.numberString
        mistake = item.mistake
        action = item.action
    }

    static var transferRepresentation: some TransferRepresentation {
        ProxyRepresentation { "\($0.number) \($0.mistake)\n\($0.action)" }
    }

    /// 실수와 그 카테고리. 없는 번호면 nil.
    static func item(_ id: Int) -> (item: MistakeItem, category: MistakeCategory)? {
        for category in allCategories {
            if let item = category.items.first(where: { $0.id == id }) { return (item, category) }
        }
        return nil
    }
}

struct MistakeQuery: EntityStringQuery {
    func entities(for identifiers: [Int]) async throws -> [MistakeEntity] {
        identifiers.compactMap { MistakeEntity.item($0).map { MistakeEntity($0.item) } }
    }

    /// "12" · "#012" 처럼 번호로, 아니면 실수 내용으로 찾는다.
    func entities(matching string: String) async throws -> [MistakeEntity] {
        let items = allCategories.flatMap(\.items)
        if let number = Int(string.trimmingCharacters(in: CharacterSet(charactersIn: "# ").union(.whitespaces))) {
            return items.filter { $0.id == number }.map(MistakeEntity.init)
        }
        return items.filter { $0.mistake.localizedStandardContains(string) }.map(MistakeEntity.init)
    }

    /// 지금 열려 있는 카테고리의 실수만 고르기 목록에 둔다.
    func suggestedEntities() async throws -> [MistakeEntity] {
        let isPro = await StoreKitManager.hasActiveEntitlement()
        return allCategories
            .filter { isPro || $0.id < StoreKitManager.freeCategoryLimit }
            .flatMap(\.items)
            .map(MistakeEntity.init)
    }
}

/// 잠긴 카테고리의 실수인가 — 화면(StoreKitManager.isCategoryLocked)과 같은 기준.
private func isLocked(_ mistakeID: Int) async -> Bool {
    guard let category = MistakeEntity.item(mistakeID)?.category,
          category.id >= StoreKitManager.freeCategoryLimit else { return false }
    return !(await StoreKitManager.hasActiveEntitlement())
}

/// "회고 남겨 줘" — 실수 하나를 골라 받아쓴 회고를 더한다. 아직 답하지 않은 첫 회고 질문의 답으로 남는다.
struct LogRetroIntent: AppIntent {
    static let title = LocalizedStringResource("회고 남기기", comment: "Siri: write a retro answer for a mistake")
    static let description = IntentDescription(
        LocalizedStringResource("실수 하나를 골라 회고를 남깁니다. 아직 답하지 않은 회고 질문의 답으로 회고 일지에 쌓여요.", comment: "Siri: log retro description")
    )

    @Parameter(title: LocalizedStringResource("실수", comment: "Siri: one of the 100 junior developer mistakes"),
               requestValueDialog: IntentDialog(LocalizedStringResource("어떤 실수의 회고인가요? 번호로 말해도 돼요.", comment: "Siri: asks which mistake the retro is for")))
    var mistake: MistakeEntity

    @Parameter(title: LocalizedStringResource("회고", comment: "Siri: retro parameter"),
               requestValueDialog: IntentDialog(LocalizedStringResource("무엇을 남길까요?", comment: "Siri: asks for the retro text")))
    var answer: String

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$mistake)에 \(\.$answer) 회고 남기기")
    }

    @Dependency private var checklist: ChecklistManager

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog {
        let text = answer.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let item = MistakeEntity.item(mistake.id)?.item, !text.isEmpty else {
            return .result(value: "", dialog: IntentDialog(LocalizedStringResource("남길 회고가 비어 있어요.", comment: "Siri: retro text was empty")))
        }
        guard !(await isLocked(item.id)) else {
            return .result(value: "", dialog: IntentDialog(LocalizedStringResource("이 실수는 PRO 에서 열려요. 앱에서 PRO 를 살펴봐 주세요.", comment: "Siri: mistake is in a locked (PRO) category")))
        }
        let answered = Set(checklist.entries(for: item.id).map(\.questionIndex))
        let question = item.retroQuestions.indices.first { !answered.contains($0) } ?? 0
        checklist.addRetroEntry(mistakeId: item.id, questionIndex: question, answer: text)
        return .result(value: text, dialog: IntentDialog(LocalizedStringResource("\(item.numberString) 회고를 남겼어요.", comment: "Siri: retro saved. Argument is the mistake number")))
    }
}

/// "겪은 실수 체크" — 그 실수를 겪어 본 실수로 체크한다. 이미 체크돼 있으면 그대로 둔다.
struct CheckMistakeIntent: AppIntent {
    static let title = LocalizedStringResource("겪은 실수 체크", comment: "Siri: mark a mistake as experienced")
    static let description = IntentDescription(
        LocalizedStringResource("겪어 본 실수를 체크해 진행률에 더합니다.", comment: "Siri: check mistake description")
    )

    @Parameter(title: LocalizedStringResource("실수", comment: "Siri: one of the 100 junior developer mistakes"),
               requestValueDialog: IntentDialog(LocalizedStringResource("어떤 실수를 겪었나요? 번호로 말해도 돼요.", comment: "Siri: asks which mistake to check")))
    var mistake: MistakeEntity

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$mistake) 체크")
    }

    @Dependency private var checklist: ChecklistManager

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<Int> & ProvidesDialog {
        guard !(await isLocked(mistake.id)) else {
            return .result(value: checklist.totalChecked, dialog: IntentDialog(LocalizedStringResource("이 실수는 PRO 에서 열려요. 앱에서 PRO 를 살펴봐 주세요.", comment: "Siri: mistake is in a locked (PRO) category")))
        }
        if !checklist.isChecked(mistake.id) { checklist.toggle(mistake.id) }
        let count = checklist.totalChecked
        return .result(value: count, dialog: IntentDialog(LocalizedStringResource("\(mistake.number)을 체크했어요. 100개 중 \(count)개째예요.", comment: "Siri: mistake checked. Arguments: number, checked count")))
    }
}

/// "이번 주 회고 몇 개" — 이번 주(기기 달력의 한 주)에 쓴 회고 수.
struct WeeklyRetroCountIntent: AppIntent {
    static let title = LocalizedStringResource("이번 주 회고", comment: "Siri: how many retros this week")
    static let description = IntentDescription(
        LocalizedStringResource("이번 주에 남긴 회고 수를 알려 줍니다.", comment: "Siri: weekly retro count description")
    )

    func perform() async throws -> some IntentResult & ReturnsValue<Int> & ProvidesDialog {
        let count = RetroLibrary.count(inWeekOf: .now)
        return .result(value: count, dialog: IntentDialog(LocalizedStringResource("이번 주에 회고를 \(count)개 남겼어요.", comment: "Siri: retros written this week. Argument is the count")))
    }
}

// MARK: - 회고 일지

/// Siri · Spotlight 가 연 회고를 앱 화면으로 넘긴다. CategoryListView 가 그 실수 화면을 열고 비운다.
@MainActor @Observable
final class MistakeRouter {
    static let shared = MistakeRouter()
    var mistakeID: Int?
}

struct RetroEntity: AppEntity, IndexedEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(
        name: LocalizedStringResource("회고", comment: "Siri/Spotlight: one answer written in the retro journal")
    )
    static let defaultQuery = RetroQuery()

    let id: String
    let mistakeID: Int
    let answer: String
    let mistakeTitle: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(String(answer.prefix(80)))", subtitle: "\(mistakeTitle)")
    }

    var attributeSet: CSSearchableItemAttributeSet {
        let set = defaultAttributeSet
        set.textContent = answer
        set.keywords = [mistakeTitle]
        return set
    }

    init?(_ entry: CDRetroEntry) {
        guard let id = entry.id, let answer = entry.answer, !answer.isEmpty else { return nil }
        let mistake = allCategories.lazy.flatMap(\.items).first { $0.id == Int(entry.mistakeId) }
        self.id = id.uuidString
        mistakeID = Int(entry.mistakeId)
        self.answer = answer
        mistakeTitle = mistake.map { "\($0.numberString) \($0.mistake)" } ?? ""
    }
}

struct RetroQuery: EntityStringQuery {
    func entities(for identifiers: [String]) async throws -> [RetroEntity] {
        let wanted = Set(identifiers)
        return RetroLibrary.entries().filter { wanted.contains($0.id) }
    }

    func entities(matching string: String) async throws -> [RetroEntity] {
        RetroLibrary.entries().filter {
            $0.answer.localizedStandardContains(string) || $0.mistakeTitle.localizedStandardContains(string)
        }
    }

    func suggestedEntities() async throws -> [RetroEntity] {
        Array(RetroLibrary.entries().prefix(20))
    }
}

/// 회고를 연다. Spotlight · Siri 결과를 누르면 여기로 온다.
struct OpenRetroIntent: OpenIntent {
    static let title = LocalizedStringResource("회고 열기", comment: "Siri/Spotlight: open a retro journal answer")
    static let description = IntentDescription(
        LocalizedStringResource("회고 일지에 쓴 답과 그 실수 화면을 엽니다.", comment: "Siri: open retro description")
    )

    @Parameter(title: LocalizedStringResource("회고", comment: "Siri: retro parameter"),
               description: LocalizedStringResource("열어 볼 회고 일지의 답", comment: "Siri: retro parameter description"))
    var target: RetroEntity

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult {
        MistakeRouter.shared.mistakeID = target.mistakeID
        return .result()
    }
}

enum RetroLibrary {
    /// 최근에 쓴 회고부터.
    static func entries() -> [RetroEntity] {
        let context = PersistenceController.shared.container.newBackgroundContext()
        return context.performAndWait {
            let request = NSFetchRequest<CDRetroEntry>(entityName: "CDRetroEntry")
            request.sortDescriptors = [NSSortDescriptor(key: "date", ascending: false)]
            return ((try? context.fetch(request)) ?? []).compactMap(RetroEntity.init)
        }
    }

    /// 그 날이 든 주(기기 달력 기준)에 쓴 회고 수.
    static func count(inWeekOf day: Date, calendar: Calendar = .current) -> Int {
        guard let week = calendar.dateInterval(of: .weekOfYear, for: day) else { return 0 }
        let context = PersistenceController.shared.container.newBackgroundContext()
        return context.performAndWait {
            let request = NSFetchRequest<CDRetroEntry>(entityName: "CDRetroEntry")
            request.predicate = NSPredicate(format: "date >= %@ AND date < %@", week.start as NSDate, week.end as NSDate)
            return (try? context.count(for: request)) ?? 0
        }
    }

    /// Spotlight 에 싣는 회고를 지금 것에 맞춘다. 앱을 열 때와 뒤로 보낼 때 부른다.
    static func reindex() async {
        let index = CSSearchableIndex.default()
        try? await index.deleteAppEntities(ofType: RetroEntity.self)
        try? await index.indexAppEntities(entries())
    }
}

// MARK: - Siri 문구

struct JuniorDevMistakesShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: DailyMistakeIntent(),
            phrases: ["Tell me today’s mistake from \(.applicationName)", "Today’s mistake in \(.applicationName)", "Read me a mistake from \(.applicationName)"],
            shortTitle: "Today’s Mistake",
            systemImageName: "lightbulb"
        )
        AppShortcut(
            intent: LogRetroIntent(),
            phrases: [
                "Write a new reflection in \(.applicationName)",
                "Write a reflection in \(.applicationName)",
                "Add a reflection for \(\.$mistake) in \(.applicationName)"
            ],
            shortTitle: LocalizedStringResource("회고 남기기", comment: "Siri: write a retro answer for a mistake"),
            systemImageName: "square.and.pencil"
        )
        AppShortcut(
            intent: CheckMistakeIntent(),
            phrases: [
                "Check off a mistake I’ve made in \(.applicationName)",
                "Check off a mistake in \(.applicationName)",
                "I made \(\.$mistake) in \(.applicationName)"
            ],
            shortTitle: LocalizedStringResource("겪은 실수 체크", comment: "Siri: mark a mistake as experienced"),
            systemImageName: "checkmark.circle"
        )
        AppShortcut(
            intent: WeeklyRetroCountIntent(),
            phrases: [
                "How many reflections have I written this week in \(.applicationName)",
                "How many reflections this week in \(.applicationName)",
                "\(.applicationName) reflections this week"
            ],
            shortTitle: LocalizedStringResource("이번 주 회고", comment: "Siri: how many retros this week"),
            systemImageName: "calendar"
        )
    }
}
