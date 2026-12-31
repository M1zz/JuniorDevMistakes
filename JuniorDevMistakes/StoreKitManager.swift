import OSLog
import StoreKit
import LeeoKit

private let storeLog = Logger(subsystem: "com.leeo.JuniorDevMistakes", category: "store-kit")

@MainActor
final class StoreKitManager: ObservableObject {

    // MARK: - Product IDs
    static let monthlyId  = "com.leeo.JuniorDevMistakes.pro.1monthly"
    static let yearlyId   = "com.leeo.JuniorDevMistakes.pro.1yearly"
    static let lifetimeId = "com.leeo.JuniorDevMistakes.pro.1lifetime"
    static let allIds     = [monthlyId, yearlyId, lifetimeId]

    /// 첫 N개 카테고리(0-indexed)는 무료
    static let freeCategoryLimit = DailyMistake.freeCategoryCount

    // MARK: - Published State
    @Published var products: [Product] = []
    @Published var isPremium: Bool = false
    @Published var isLoading: Bool = false
    @Published var purchaseError: String?
    @Published var infoMessage: String?
    /// 상품 목록을 불러오지 못한 경우(네트워크/스토어 오류) — Paywall에서 재시도 UI 표시
    @Published var loadFailed: Bool = false

    private let premiumKey = "isPremiumUnlocked"
    private var updateTask: Task<Void, Never>?

    init() {
        isPremium = UserDefaults.standard.bool(forKey: premiumKey)
        updateTask = startListening()
        Task {
            await loadProducts()
            await refreshStatus()
        }
    }

    // MARK: - Load Products
    func loadProducts() async {
        loadFailed = false
        do {
            // 할인 배너가 첫 구독 할인을 받을 수 있는 사람인지 보려고 파는 상품을 알려 준다 (LeeoKit).
            LeeoSale.productIDs = Self.allIds
            let fetched = try await Product.products(for: Self.allIds)
            products = fetched.sorted {
                (Self.allIds.firstIndex(of: $0.id) ?? 0) < (Self.allIds.firstIndex(of: $1.id) ?? 0)
            }
            // 진단: 요청한 ID 중 실제로 돌아온 것과 누락된 것을 로그로 남김
            let returned = Set(fetched.map(\.id))
            let missing = Self.allIds.filter { !returned.contains($0) }
            storeLog.info("요청 \(Self.allIds.count)개, 응답 \(fetched.count)개 → \(returned.sorted(), privacy: .public)")
            if !missing.isEmpty {
                storeLog.error("누락된 상품 ID(ASC에서 조회 불가): \(missing, privacy: .public)")
            }
            loadFailed = products.isEmpty
        } catch {
            storeLog.error("loadProducts 오류: \(String(describing: error), privacy: .public)")
            loadFailed = true
        }
    }

    // MARK: - Purchase
    func purchase(_ product: Product) async {
        isLoading = true
        purchaseError = nil
        defer { isLoading = false }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                switch verification {
                case .verified(let tx):
                    await refreshStatus()
                    await tx.finish()
                case .unverified(let tx, _):
                    // 검증 실패 트랜잭션도 정리해 결제 큐에 쌓이지 않도록 처리
                    await tx.finish()
                    purchaseError = String(localized: "구매를 확인하지 못했습니다. 잠시 후 다시 시도해 주세요.")
                }
            case .pending:
                // Ask to Buy / 결제 승인 대기 등
                infoMessage = String(localized: "구매 요청이 접수되었습니다. 승인이 완료되면 자동으로 잠금이 해제됩니다.")
            case .userCancelled:
                break // 사용자가 취소: 오류 아님
            @unknown default:
                break
            }
        } catch {
            purchaseError = String(localized: "구매 중 오류가 발생했습니다.")
        }
    }

    // MARK: - Restore
    func restorePurchases() async {
        isLoading = true
        defer { isLoading = false }
        do {
            try await AppStore.sync()
            await refreshStatus()
            if !isPremium {
                infoMessage = String(localized: "복원할 구매 내역이 없습니다.")
            }
        } catch {
            purchaseError = String(localized: "구매 복원에 실패했습니다.")
        }
    }

    // MARK: - Status Refresh
    func refreshStatus() async {
        let owned = await Self.hasActiveEntitlement()
        setPremium(owned)
        noteMembership(owned)
    }

    // MARK: - 축하 · 회원 카드 (LeeoKit)

    /// 이 실행에서 마지막으로 읽은 권한. nil 이면 아직 한 번도 안 읽었다.
    private var notedPremium: Bool?

    /// 권한을 읽은 뒤 LeeoKit 에 알린다 — PRO 면 축하 · 감사와 회원 카드(골드), 아니면 카드의 요금제를 지운다.
    /// 이 실행에서 막 PRO 가 됐을 때만 콘페티로 축하한다. 스크린샷 장면은 산 게 아니라서 건너뛴다.
    private func noteMembership(_ owned: Bool) {
        defer { notedPremium = owned }
        guard ScreenshotScene.current == nil else { return }
        if owned {
            LeeoCelebration.shared.noteOwned(tierID: "pro", tierName: "Pro", justNow: notedPremium == false)
        } else {
            LeeoMembership.shared.notePlan(id: nil, name: nil)
        }
    }

    /// 지금 PRO 인가 — 영수증에서 바로 읽는다. 화면과 Siri(MistakeIntents)가 같은 기준을 쓴다.
    static func hasActiveEntitlement() async -> Bool {
        for await result in Transaction.currentEntitlements {
            guard case .verified(let tx) = result,
                  allIds.contains(tx.productID),
                  tx.revocationDate == nil else { continue }
            if let exp = tx.expirationDate {
                if exp > Date() { return true }
            } else {
                return true // 평생 이용권
            }
        }
        return false
    }

    // MARK: - Category Access
    func isCategoryLocked(_ categoryId: Int) -> Bool {
        !isPremium && categoryId >= Self.freeCategoryLimit
    }

    // MARK: - Helpers
    private func setPremium(_ value: Bool) {
        if ScreenshotScene.current != nil { return }  // 스크린샷은 PRO 화면으로 고정
        isPremium = value
        UserDefaults.standard.set(value, forKey: premiumKey)
    }

    private func startListening() -> Task<Void, Never> {
        Task {
            for await result in Transaction.updates {
                // PRO 결제만 여기서 닫는다. 팁은 LeeoTipJar 가 세고 닫는다(기능을 열지 않는다).
                if case .verified(let tx) = result, Self.allIds.contains(tx.productID) {
                    await refreshStatus()
                    await tx.finish()
                }
            }
        }
    }
}

// MARK: - 팁 (LeeoKit)

/// LeeoKit 계약. PRO 결제는 위의 `StoreKitManager` 가 그대로 맡는다.
/// 켜는 것은 App.init 의 `LeeoKit.bootstrap` 한 줄: 백업 금고 · 크래시 진단 · 사용 통계.
enum JuniorDevMistakesSpec: LeeoAppSpec {
    static let appName = "실수100"
    static let developerEmail = "leeo@kakao.com"
    static let feedback = LeeoFeedbackConfig(
        containerIdentifier: "iCloud.com.Ysoup.FeedbackHub",
        appIdentifier: "com.leeo.JuniorDevMistakes"
    )
    static let legal = LeeoLegalConfig(
        privacyURL: URL(string: "https://m1zz.github.io/JuniorDevMistakes/privacy.html")!,
        supportURL: URL(string: "https://m1zz.github.io/JuniorDevMistakes/en/support.html")!
    )
    /// PRO 는 LeeoKit 밖(`StoreKitManager`)에 있다. LeeoKit 이 페이월을 그리지 않게 `.free` 로 둔다.
    static let monetization = LeeoMonetization.free
    /// 익명 사용 통계 — 하루 한 번 연 날 · 사용현황을 피드백 허브로 (→ LeeoKit.bootstrap)
    static let analytics: any LeeoAnalytics = LeeoUsageAnalytics(spec: JuniorDevMistakesSpec.self)
    /// 이미 PRO 인 사람이 조금 더 내고 싶을 때 내는 곳. 소모성 상품 셋, 작은 것부터.
    /// ⚠️ 기능을 여는 상품이 아니다 — `StoreKitManager.allIds` 에 넣지 않는다.
    @MainActor static let tipJar = LeeoTipJar(config: LeeoTipJarConfig(productIDs: [
        "com.leeo.JuniorDevMistakes.tip.small",
        "com.leeo.JuniorDevMistakes.tip.medium",
        "com.leeo.JuniorDevMistakes.tip.large",
    ]))

    /// 선물 코드 링크에 들어가는 App Store 앱 번호.
    static let appStoreID: String? = "6759643878"

    /// PRO 선물하기. 보내는 사람은 소모성 선물 상품을 사고, App Store 오퍼 코드 링크를 받아 건넨다.
    /// 받는 사람은 링크를 누르거나 설정의 "선물 코드 입력" 에서 코드를 넣으면 평생 이용권이 열린다
    /// (오퍼 코드 결제는 `StoreKitManager` 의 결제 갱신으로 들어와 PRO 가 된다).
    /// ⚠️ 선물 상품은 `StoreKitManager.allIds` 에 넣지 않는다. 넣으면 선물을 산 사람이 PRO 가 된다.
    /// ⚠️ App Store Connect 에 선물 상품이 없으면 보내기 줄은 숨는다(`isAvailable`).
    ///    오퍼 코드 묶음은 FeedbackHub 의 "선물 코드 묶음" 에서 채운다.
    @MainActor static let gift = LeeoGiftStore(config: LeeoGiftConfig(
        productID: "com.leeo.JuniorDevMistakes.gift.pro",
        grantsProductID: StoreKitManager.lifetimeId,
        containerIdentifier: "iCloud.com.Ysoup.FeedbackHub",
        sellsGifts: true,
        tierName: "Pro"   // 선물 화면의 요금제 이름은 Plus · Pro 로만 (2026-12-15)
    ))

    /// PRO 1개월 · 1년 구독 선물. 받는 사람에게 그 구독의 무료 기간이 App Store 오퍼 코드로 간다.
    /// 값은 같은 구독보다 20% 싸다(2026-12-15 결정). 묶음 열쇠는 저절로 "<번들>#<구독 상품 ID>" 다.
    /// ⚠️ 이것도 `StoreKitManager.allIds` 에 넣지 않는다.
    @MainActor static let subscriptionGifts: [LeeoGiftStore] = [
        ("com.leeo.JuniorDevMistakes.gift.pro.1monthly", StoreKitManager.monthlyId, LeeoGiftTerm.month),
        ("com.leeo.JuniorDevMistakes.gift.pro.1yearly", StoreKitManager.yearlyId, .year),
    ].map { productID, grants, term in
        LeeoGiftStore(config: LeeoGiftConfig(productID: productID, grantsProductID: grants,
                                             containerIdentifier: "iCloud.com.Ysoup.FeedbackHub",
                                             sellsGifts: true, tierName: "Pro", term: term))
    }

    /// 선물 전부: 평생 · 1개월 · 1년.
    @MainActor static var gifts: [LeeoGiftStore] { [gift] + subscriptionGifts }
}

/// 팁을 부탁할 만한 순간 — 돌아본(경험했다고 체크한) 실수 수. 실수 하나를 체크할 때마다 는다.
enum JuniorDevMistakesTipMoments {
    /// 체크한 실수 수. 큰 것부터.
    static let checked = [100, 50, 20]

    /// 넘어선 순간, 인상적인 것부터.
    static func reached(checkedCount count: Int) -> [LeeoTipMoment] {
        checked.filter { count >= $0 }.map { threshold in
            LeeoTipMoment(id: "checked.\(threshold)",
                          message: String(localized: "지금까지 실수 \(count)개를 돌아봤어요",
                                          locale: AppLocale.display,
                                          comment: "Tip ask card: how many of the 100 mistakes the person has checked off"))
        }
    }
}

// MARK: - 앞으로 만들 것
//
// 설정 ▸ 앞으로 만들 기능(`LeeoRoadmapView`)이 이 목록을 그대로 보여 준다.
// 개발하다 "이건 다음에" 가 생기면 여기에 한 줄을 더한다. 새 항목은 `.planned`, 손대기 시작하면 `.building`,
// 내보내면 `.shipped("버전")`. id 는 한 번 정하면 바꾸지 않는다. 문구는 사용자 말로, 앱의 모든 언어로 채운다.
extension JuniorDevMistakesSpec {
    static var roadmap: [LeeoRoadmapItem] {[
        .init(id: "notify.daily", status: .building,
              title: String(localized: "오늘의 실수 알림", comment: "Roadmap item: notify.daily"),
              detail: String(localized: "하루에 하나씩, 정한 시간에 실수를 알려 줘요.", comment: "Roadmap item detail: notify.daily")),
        .init(id: "widget.home", status: .shipped("2026.52.1"),
              title: String(localized: "홈 화면 위젯", comment: "Roadmap item: widget.home"),
              detail: String(localized: "실수 하나와 대신 할 일을 날마다 홈 화면에서 봐요.", comment: "Roadmap item detail: widget.home")),
        .init(id: "mistake.custom", status: .planned,
              title: String(localized: "내 실수 직접 적기", comment: "Roadmap item: mistake.custom"),
              detail: String(localized: "목록에 없는 내 실수를 적고 회고해요.", comment: "Roadmap item detail: mistake.custom")),
    ]}
}
