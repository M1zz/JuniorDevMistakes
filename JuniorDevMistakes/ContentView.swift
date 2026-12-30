import SwiftUI
import StoreKit
import LeeoKit

// MARK: - Design System
enum AppTheme {
    // Primary palette
    static let brandIndigo = Color(red: 0.25, green: 0.22, blue: 0.52)    // Deep indigo (그라데이션·흰 배경용 고정색)
    /// 글자·강조색. 다크 모드에서는 어두운 배경에서 읽히도록 밝은 남색
    static let primary = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.55, green: 0.51, blue: 0.90, alpha: 1)
            : UIColor(red: 0.25, green: 0.22, blue: 0.52, alpha: 1)
    })
    static let primaryLight = Color(red: 0.38, green: 0.35, blue: 0.68)   // Light indigo
    static let accent = Color(red: 0.94, green: 0.42, blue: 0.42)         // Warm coral
    static let accentSoft = Color(red: 1.0, green: 0.62, blue: 0.48)      // Soft peach

    // Semantic colors
    static let situationRed = Color(red: 0.92, green: 0.34, blue: 0.34)
    static let actionGreen = Color(red: 0.22, green: 0.78, blue: 0.55)
    static let growthBlue = Color(red: 0.30, green: 0.55, blue: 0.92)
    static let retroAmber = Color(red: 0.95, green: 0.70, blue: 0.20)

    // 글자로 쓰는 색. 밝은 화면에서 호박색·산호색 글자는 흰 바탕과 1.9:1 · 3.0:1 이라
    // 같은 색조를 진하게 눌러 4.5:1 을 넘긴다(어두운 화면은 원래 색이 이미 7:1 이상).
    /// 산호색 면 위에 흰 글자를 얹을 때 — 화면 모드와 상관없이 흰 글자 5.4:1
    static let accentDeep = Color(red: 0.75, green: 0.23, blue: 0.23)
    /// 흰 글자를 얹는 호박색 면 (흰 글자 5.6:1)
    static let retroAmberDeep = Color(red: 0.56, green: 0.37, blue: 0.0)
    /// 산호색 글자 (밝은 화면 흰 바탕 5.4:1)
    static let accentText = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.94, green: 0.42, blue: 0.42, alpha: 1)
            : UIColor(red: 0.75, green: 0.23, blue: 0.23, alpha: 1)
    })
    /// 호박색 글자 (밝은 화면 흰 바탕 5.6:1)
    static let retroAmberText = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.95, green: 0.70, blue: 0.20, alpha: 1)
            : UIColor(red: 0.56, green: 0.37, blue: 0.0, alpha: 1)
    })

    // Category colors - more vibrant pastels
    static let categoryColors: [Color] = [
        Color(red: 0.94, green: 0.38, blue: 0.38),   // Coral Red
        Color(red: 0.96, green: 0.62, blue: 0.28),   // Warm Orange
        Color(red: 0.68, green: 0.52, blue: 0.88),   // Soft Purple
        Color(red: 0.34, green: 0.68, blue: 0.94),   // Sky Blue
        Color(red: 0.30, green: 0.82, blue: 0.62),   // Mint Green
        Color(red: 0.98, green: 0.74, blue: 0.22),   // Golden Yellow
        Color(red: 0.62, green: 0.48, blue: 0.84),   // Lavender
        Color(red: 0.40, green: 0.75, blue: 0.82),   // Teal
        Color(red: 0.90, green: 0.42, blue: 0.56),   // Rose Pink
        Color(red: 0.52, green: 0.78, blue: 0.48),   // Leaf Green
    ]

    // Gradient presets
    static let headerGradient = LinearGradient(
        colors: [brandIndigo, Color(red: 0.35, green: 0.28, blue: 0.62), Color(red: 0.50, green: 0.35, blue: 0.72)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let progressGradient = LinearGradient(
        colors: [accent, Color(red: 0.68, green: 0.38, blue: 0.88)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    // Shadows
    static func cardShadow(_ color: Color = .black) -> some View {
        EmptyView()
    }
}

extension Color {
    /// 글자로 쓸 때의 색: 같은 색조를 밝은 화면에서는 진하게, 어두운 화면에서는 밝게 옮겨 바탕과 4.5:1 을 넘긴다.
    /// 면 · 그림에는 원래 색을 그대로 쓴다.
    var readable: Color {
        let base = UIColor(self)
        return Color(uiColor: UIColor { traits in
            let dark = traits.userInterfaceStyle == .dark
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
            base.resolvedColor(with: traits).getRed(&r, green: &g, blue: &b, alpha: &a)
            func luminance(_ c: [CGFloat]) -> CGFloat {
                let l = c.map { $0 <= 0.04045 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
                return 0.2126 * l[0] + 0.7152 * l[1] + 0.0722 * l[2]
            }
            // 옅은 색을 깐 칸(알약 · 회색 바탕) 위에서도 넘도록 조금 넉넉히 잡는다.
            let target: CGFloat = dark ? 0.31 : 0.125
            let end: CGFloat = dark ? 1 : 0
            var c = [r, g, b]
            for _ in 0..<40 {
                let l = luminance(c)
                if dark ? l >= target : l <= target { break }
                c = c.map { $0 + (end - $0) * 0.05 }
            }
            return UIColor(red: c[0], green: c[1], blue: c[2], alpha: 1)
        })
    }

    /// 덧붙이는 글자의 회색. 시스템 `.secondary` 는 흰 바탕과 3.4:1 이라 작은 글자에 모자란다.
    static let subText = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.72, green: 0.72, blue: 0.75, alpha: 1)
            : UIColor(red: 0.35, green: 0.35, blue: 0.38, alpha: 1)
    })
}

struct ContentView: View {
    @EnvironmentObject var manager: ChecklistManager
    @EnvironmentObject var storeManager: StoreKitManager
    @Environment(\.requestReview) private var requestReview
    @State private var tab = ScreenshotScene.initialTab

    var body: some View {
        // 아이폰 듀오를 펴면 고르는 쪽(가로면 왼쪽, 세로면 아래)에 고른 탭, 결과 쪽(오른쪽, 위)에 진행률.
        // 접혀 있거나 보통 아이폰이면 `FoldTab` 은 그 탭만 그린다 — 지금 화면 그대로.
        TabView(selection: $tab) {
            Tab("실수 100", systemImage: "rectangle.grid.1x2.fill", value: 0) {
                FoldTab { CategoryListView() }
            }
            Tab("진행률", systemImage: "chart.bar.fill", value: 1) {
                OverallProgressView()
            }
            Tab("회고 일지", systemImage: "book.closed.fill", value: 2) {
                FoldTab { RetroJournalView() }
            }
            Tab("북마크", systemImage: "bookmark.fill", value: 3) {
                FoldTab { BookmarkListView() }
            }
            Tab("설정", systemImage: "gearshape.fill", value: 4) {
                FoldTab { SettingsView() }
            }
        }
        .tint(AppTheme.primary)
        // 펴면 시스템 탭바 대신 고르는 쪽 판 바닥에 막대가 선다. 진행률은 늘 결과 쪽 판에 있어 빠진다.
        .foldTabBar(items: FoldTab<EmptyView>.items, selected: tab == 1 ? 0 : tab) { tab = $0 }
        .modifier(FoldProgressTabRedirect(tab: $tab))
        // 인앱 심사 그림: 선물 화면을 바로 연다 (DEBUG 전용 `-screenshotScene gift`).
        // 시뮬레이터는 상품을 못 불러오므로 결제하지 않는 미리보기 입구에 App Store Connect 의 실제 가격(미국)을 넣는다.
        .fullScreenCover(isPresented: .constant(ScreenshotScene.current == .gift)) {
            NavigationStack { LeeoGiftView<JuniorDevMistakesSpec>(previewPrice: "$19.99", gift: JuniorDevMistakesSpec.gift) }
        }
#if targetEnvironment(macCatalyst)
        .tabViewStyle(.sidebarAdaptable)
#endif
        // Siri · Spotlight 에서 회고를 열면 실수 탭으로 (CategoryListView 가 그 화면을 연다).
        .onChange(of: MistakeRouter.shared.mistakeID) { _, id in
            if id != nil { tab = 0 }
        }
        .onChange(of: manager.totalChecked) { _, count in
            if count == 5 || count == 20 || count == 50 {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    requestReview()
                }
            }
        }
    }
}

// MARK: - 아이폰 듀오

/// 펼친 화면의 탭 한 장: 고르는 쪽에 그 탭 | 결과 쪽에 진행률. 접혀 있으면 그 탭만.
/// 왼쪽에서 실수를 체크하면 오른쪽 진행률이 바로 차오른다.
struct FoldTab<Choose: View>: View {
    @ViewBuilder let choose: () -> Choose

    var body: some View {
        FoldSplitView {
            choose()
        } result: {
            OverallProgressView()
                // 결과 쪽 판 안에서는 접히지 않은 화면처럼 선다.
                .environment(\.foldLayout, .single)
        }
        .foldTabBarRoom()
    }

    /// 펼쳤을 때 고르는 쪽 판 바닥에 서는 칸. 진행률(1)은 늘 결과 쪽 판에 있으므로 빠진다.
    static var items: [FoldTabBar<Int>.Item] {
        [
            .init(value: 0, title: String(localized: "실수 100"), symbol: "rectangle.grid.1x2.fill"),
            .init(value: 2, title: String(localized: "회고 일지"), symbol: "book.closed.fill"),
            .init(value: 3, title: String(localized: "북마크"), symbol: "bookmark.fill"),
            .init(value: 4, title: String(localized: "설정"), symbol: "gearshape.fill"),
        ]
    }
}

/// 펼쳤을 때 진행률 탭에 있었다면 실수 100 으로 옮긴다. 진행률은 결과 쪽 판에 그대로 서 있다.
private struct FoldProgressTabRedirect: ViewModifier {
    @Environment(\.foldLayout) private var fold
    @Binding var tab: Int

    func body(content: Content) -> some View {
        content.onChange(of: fold.isUnfolded, initial: true) { _, unfolded in
            if unfolded, tab == 1 { tab = 0 }
        }
    }
}

// MARK: - Bookmark List
struct BookmarkListView: View {
    @EnvironmentObject var manager: ChecklistManager

    var bookmarkedMistakes: [MistakeItem] {
        allCategories.flatMap { $0.items }.filter { manager.isBookmarked($0.id) }
    }

    var body: some View {
        NavigationStack {
            Group {
                if bookmarkedMistakes.isEmpty {
                    VStack(spacing: 20) {
                        ZStack {
                            Circle()
                                .fill(AppTheme.primary.opacity(0.06))
                                .frame(width: 120, height: 120)
                            Circle()
                                .fill(AppTheme.primary.opacity(0.1))
                                .frame(width: 80, height: 80)
                            Image(systemName: "bookmark")
                                .font(.system(size: 36, weight: .light))
                                .foregroundStyle(AppTheme.primary.opacity(0.4))
                        }
                        .accessibilityHidden(true)

                        VStack(spacing: 8) {
                            Text("북마크한 항목이 없습니다")
                                .font(.system(.body, design: .rounded, weight: .semibold))
                                .foregroundStyle(.primary)
                            Text("상세 화면에서 북마크 버튼을 눌러\n나중에 볼 항목을 저장하세요")
                                .font(.system(.body, design: .rounded))
                                .foregroundStyle(Color.subText)
                                .multilineTextAlignment(.center)
                                .lineSpacing(2)
                        }
                    }
                    .padding()
                } else {
                    List(bookmarkedMistakes) { item in
                        NavigationLink(value: item) {
                            MistakeRow(item: item)
                        }
                    }
                    .navigationDestination(for: MistakeItem.self) { item in
                        MistakeDetailView(item: item)
                    }
                }
            }
            .navigationTitle("북마크")
        }
    }
}

// MARK: - Settings
struct SettingsView: View {
    @EnvironmentObject var manager: ChecklistManager
    @EnvironmentObject var storeManager: StoreKitManager
    @State private var showPaywall = false
    @State private var showResetAlert = false

    var body: some View {
        NavigationStack {
            List {
                // 요금제와 응원: 지금 상태 · 업그레이드 · 회원 카드 · 응원 · 선물 · 구매 복원
                Section {
                    if storeManager.isPremium {
                        LeeoPlanLink<JuniorDevMistakesSpec>(.juniorDevPro) {
                            HStack(spacing: 14) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(AppTheme.retroAmber.opacity(0.15))
                                        .frame(width: 40, height: 40)
                                    Image(systemName: "crown.fill")
                                        .font(.system(size: 18))
                                        .foregroundStyle(AppTheme.retroAmber)
                                }
                                .accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("PRO 이용 중")
                                        .font(.system(.body, design: .rounded, weight: .bold))
                                    Text("100개 실수 전체 이용 가능")
                                        .font(.system(.body, design: .rounded))
                                        .foregroundStyle(Color.subText)
                                }
                            }
                            .padding(.vertical, 4)
                        } plans: {
                            PaywallView()
                        }
                    } else {
                        Button {
                            showPaywall = true
                        } label: {
                            HStack(spacing: 14) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(AppTheme.primary.opacity(0.1))
                                        .frame(width: 40, height: 40)
                                    Image(systemName: "crown.fill")
                                        .font(.system(size: 18))
                                        .foregroundStyle(AppTheme.primary)
                                }
                                .accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("PRO로 업그레이드")
                                        .font(.system(.body, design: .rounded, weight: .bold))
                                        .foregroundStyle(.primary)
                                    Text("나머지 70개 실수를 잠금 해제하세요")
                                        .font(.system(.body, design: .rounded))
                                        .foregroundStyle(Color.subText)
                                }
                                Spacer()
                                Image(systemName: "chevron.forward")
                                    .font(.body)
                                    .foregroundStyle(.tertiary)
                                    .accessibilityHidden(true)
                            }
                            .padding(.vertical, 4)
                        }
                        .buttonStyle(.plain)
                    }

                    // 개발자 응원하기 - 판매 중인 팁이 있어야 선다.
                    LeeoTipJarLink<JuniorDevMistakesSpec>(tipJar: JuniorDevMistakesSpec.tipJar)

                    // PRO 선물하기 · 받은 선물 코드 넣기
                    GiftRows(gift: JuniorDevMistakesSpec.gift, last: JuniorDevMistakesSpec.subscriptionGifts.last ?? JuniorDevMistakesSpec.gift,
                             gifts: JuniorDevMistakesSpec.gifts, isPro: storeManager.isPremium)

                    if !storeManager.isPremium {
                        Button {
                            Task { await storeManager.restorePurchases() }
                        } label: {
                            HStack {
                                Label("구매 복원하기", systemImage: "arrow.clockwise")
                                    .font(.system(.body, design: .rounded))
                                    .foregroundStyle(.primary)
                                Spacer()
                                LeeoPhaseIcon(storeManager.isLoading ? .loading : .idle)
                            }
                        }
                        .buttonStyle(.plain)
                        .disabled(storeManager.isLoading)
                    }
                } header: {
                    Text(LeeoTipText.planSection)
                }

                // 평일 아침 실수 하나 — 무료 (→ ComebackReminder.swift)
                Section {
                    ComebackReminderRows(title: "평일 아침 실수 알림")
                }

                // 데이터 섹션 (백업 및 복원은 아래 지원 칸이 단다)
                Section {
                    Button(role: .destructive) {
                        showResetAlert = true
                    } label: {
                        Label("모든 데이터 초기화", systemImage: "trash")
                            .font(.system(.body, design: .rounded))
                    }
                } header: {
                    Text("데이터")
                }

                // 정보 섹션
                Section {
                    // 앞으로 만들 기능 — 원본은 StoreKitManager.swift 의 roadmap
                    NavigationLink { LeeoRoadmapView<JuniorDevMistakesSpec>() } label: {
                        Label(LeeoRoadmapText.entry, systemImage: "calendar")
                            .font(.system(.body, design: .rounded))
                    }
                    LeeoShareAppLink<JuniorDevMistakesSpec>()
                    // 피드백 보내기 · 보낸 의견과 답장 · 리뷰 남기기 · Siri와 단축어 · 함께 쓰는 앱 ·
                    // 내 데이터는 어디에 · 개인정보 · 지원 링크 · 백업 및 복원 · 버전 (LeeoKit)
                    LeeoSupportSection<JuniorDevMistakesSpec>()
                } header: {
                    Text("정보")
                }
            }
            // 피사계 심도: PRO 안내가 뜬 동안 설정이 뒤로 물러난다.
            .leeoDepth(showPaywall)
            .navigationTitle("설정")
            .sheet(isPresented: $showPaywall) {
                PaywallView()
            }
            .alert("초기화 확인", isPresented: $showResetAlert) {
                Button("취소", role: .cancel) {}
                Button("초기화", role: .destructive) { manager.resetAll() }
            } message: {
                Text("모든 진행 데이터가 삭제됩니다. 이 작업은 되돌릴 수 없습니다.")
            }
        }
    }
}

// MARK: - 선물

/// 요금제 칸 안의 **선물** 줄(응원 아래). 보내는 사람은 소모성 선물 상품을 사고 App Store 오퍼 코드 링크를 건넨다.
/// 받는 사람은 링크를 누르거나 여기서 코드를 넣는다.
///
/// ⚠️ 보내기 줄은 선물 상품이 App Store 에서 와야 선다(`isAvailable`). 이미 결제했거나 보낸 선물이 있는 사람에게는
///    늘 보인다 — 상품을 못 불러온 날에도 코드를 다시 보거나 문의까지 갈 길이 있어야 한다.
/// ⚠️ 문구는 LeeoKit 카탈로그(`LeeoGiftText`)에 24개 언어로 들어 있다.
/// ⚠️ 보내는 선물은 평생과 1개월 · 1년 구독을 한 화면에서 고른다(`LeeoGiftPickerView`). 첫 선물과 마지막 선물을 지켜본다.
private struct GiftRows: View {
    @ObservedObject var gift: LeeoGiftStore
    @ObservedObject var last: LeeoGiftStore
    let gifts: [LeeoGiftStore]
    let isPro: Bool
    @State private var showSupport = false

    /// 보낼 수 있는 선물, 짧은 것부터: 1개월 · 1년 · 평생. 처음 골라 둔 줄은 맨 끝이다.
    private var senders: [LeeoGiftStore] {
        let terms: [LeeoGiftTerm] = [.month, .year, .lifetime]
        return gifts
            .filter { $0.isAvailable || $0.pendingCount > 0 || !$0.sentGifts.isEmpty }
            .sorted { (terms.firstIndex(of: $0.config.term) ?? 0) < (terms.firstIndex(of: $1.config.term) ?? 0) }
    }
    private var showsSend: Bool { !senders.isEmpty }
    /// 이미 PRO 인 사람은 받을 것이 없다.
    private var showsRedeem: Bool { gift.canRedeem && !isPro }

    var body: some View {
        if showsSend {
            NavigationLink {
                LeeoGiftPickerView<JuniorDevMistakesSpec>(gifts: senders, showsRedeemLink: false,
                                                          onContactSupport: { showSupport = true })
                    .sheet(isPresented: $showSupport) { supportSheet }
            } label: {
                Label(LeeoGiftText.sendEntry(tier: gift.config.tierName), systemImage: "gift.fill")
                    .font(.system(.body, design: .rounded))
            }
        }
        if showsRedeem {
            NavigationLink {
                LeeoGiftRedeemView<JuniorDevMistakesSpec>(gift: gift,
                                                          onContactSupport: { showSupport = true })
                    .sheet(isPresented: $showSupport) { supportSheet }
            } label: {
                Label(LeeoGiftText.redeemEntry, systemImage: "giftcard")
                    .font(.system(.body, design: .rounded))
            }
        }
    }

    /// 선물 문의. 요금제 칸 안의 줄들이라 시트는 들어간 화면(보내기 · 받기)에 단다.
    private var supportSheet: some View {
        NavigationStack {
            LeeoFeedbackView<JuniorDevMistakesSpec>(initialType: .bug, extraInfo: gifts.flatMap(\.supportLines),
                                                    initialCategory: .purchase)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("닫기", systemImage: "xmark") { showSupport = false }
                    }
                }
        }
    }
}
