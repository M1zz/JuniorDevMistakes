import SwiftUI
import StoreKit
import LeeoKit

struct PaywallView: View {
    @EnvironmentObject var storeManager: StoreKitManager
    @Environment(\.dismiss) private var dismiss
    @State private var selectedId = StoreKitManager.yearlyId

    /// 어디서 열었는가: 분야 카드(`category_<번호>`) · 검색(`search`) · 무료 30개를 끝낸 진행 화면(`free_done`) ·
    /// 설정(`settings`) · 스토어 이벤트 링크(`link`). 허브에서 어느 자리에서 사려고 하는지 본다.
    private let reason: String

    /// 연 구독 첫 해 할인을 받을 수 있는가. 이미 한 번 받은 사람에게 할인가를 말하면 거짓말이다.
    @State private var introEligible = false

    /// 지금 보여 줄 연 구독 첫 해 할인. 스토어에 할인이 걸려 있지 않거나 자격이 없으면 nil 이라 아무것도 보이지 않는다.
    /// 값은 StoreKit 이 준 것을 그대로 쓴다. 한 번에 내는 한 해짜리 할인만 "첫 해" 로 말한다.
    private var yearlyIntro: Product.SubscriptionOffer? {
        guard introEligible,
              let offer = storeManager.products.first(where: { $0.id == StoreKitManager.yearlyId })?.subscription?.introductoryOffer,
              offer.paymentMode == .payUpFront, offer.period.unit == .year, offer.period.value == 1
        else { return nil }
        return offer
    }

    private func loadIntroEligibility() async {
        guard let subscription = storeManager.products.first(where: { $0.id == StoreKitManager.yearlyId })?.subscription else {
            introEligible = false
            return
        }
        introEligible = await subscription.isEligibleForIntroOffer
    }

    init(reason: String = "settings") {
        self.reason = reason
    }

    // App Review 3.1.2: 자동 갱신 구독 앱은 이용약관/개인정보처리방침 링크 필수
    private let termsURL = URL(string: "https://m1zz.github.io/JuniorDevMistakes/terms.html")!
    private let privacyURL = URL(string: "https://m1zz.github.io/JuniorDevMistakes/privacy.html")!

    private var selectedProduct: Product? {
        storeManager.products.first { $0.id == selectedId }
    }

    /// App Review 3.1.2: 선택된 상품의 제목·기간·가격·갱신 조건을 결제 버튼 근처에 명시
    private var selectedTermsLine: String? {
        guard let p = selectedProduct else { return nil }
        switch p.id {
        case StoreKitManager.monthlyId:
            return String(localized: "월간 구독 · \(p.displayPrice)/월 · 매월 자동 갱신")
        case StoreKitManager.yearlyId:
            if let intro = yearlyIntro {
                return String(localized: "연간 구독 · 첫 해 \(intro.displayPrice), 이후 \(p.displayPrice)/년 · 매년 자동 갱신")
            }
            return String(localized: "연간 구독 · \(p.displayPrice)/년 · 매년 자동 갱신")
        case StoreKitManager.lifetimeId:
            return String(localized: "평생 이용권 · \(p.displayPrice) · 1회 결제, 자동 갱신 없음")
        default:
            return "\(p.displayName) · \(p.displayPrice)"
        }
    }

    fileprivate static let featureItems: [(String, String)] = [
        ("number.circle.fill",      String(localized: "실수 #031-100 전체 학습")),
        ("questionmark.bubble.fill",String(localized: "280개 추가 회고 질문")),
        ("sparkles",                String(localized: "향후 모든 콘텐츠 업데이트")),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    headerView
                    featuresView
                    if !storeManager.isPremium { plansView }   // 회원 카드에서 다시 열었으면 더 팔 것이 없다
                    footerView
                }
                .padding(.bottom, 48)
            }
            .background(Color(.systemGroupedBackground))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 24))
                            .foregroundStyle(Color(.systemGray3))
                            .symbolRenderingMode(.hierarchical)
                    }
                    .accessibilityLabel(Text("닫기"))
                }
            }
        }
        .task {
            // 이미 PRO 인 사람이 회원 카드에서 다시 연 것은 사려는 것이 아니다.
            if !storeManager.isPremium { LeeoAnalyticsCenter.track(.paywallShown(reason: reason)) }
            if storeManager.products.isEmpty {
                await storeManager.loadProducts()
            }
            await loadIntroEligibility()
        }
        .onChange(of: storeManager.products.map(\.id)) { _, _ in
            Task { await loadIntroEligibility() }
        }
        .onChange(of: storeManager.isPremium) { _, newValue in
            if newValue { dismiss() }
        }
        .alert("오류", isPresented: Binding(
            get: { storeManager.purchaseError != nil },
            set: { if !$0 { storeManager.purchaseError = nil } }
        )) {
            Button("확인") { storeManager.purchaseError = nil }
        } message: {
            Text(storeManager.purchaseError ?? "")
        }
        .alert("안내", isPresented: Binding(
            get: { storeManager.infoMessage != nil },
            set: { if !$0 { storeManager.infoMessage = nil } }
        )) {
            Button("확인") { storeManager.infoMessage = nil }
        } message: {
            Text(storeManager.infoMessage ?? "")
        }
    }

    // MARK: - Header

    private var headerView: some View {
        ZStack {
            AppTheme.headerGradient
            Circle().fill(.white.opacity(0.06)).frame(width: 200, height: 200).offset(x: 100, y: -60)
            Circle().fill(.white.opacity(0.04)).frame(width: 140, height: 140).offset(x: -80, y: 50)

            VStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(.white.opacity(0.15))
                        .frame(width: 80, height: 80)
                    Image(systemName: "crown.fill")
                        .font(.system(size: 36))
                        .foregroundStyle(AppTheme.retroAmber)
                }

                VStack(spacing: 8) {
                    Text("PRO로 업그레이드")
                        .font(.system(.title, design: .rounded, weight: .bold))
                        .foregroundStyle(.white)
                    Text("실수 70개가 더 기다리고 있어요\n지금 잠금을 해제하세요")
                        .font(.system(.body, design: .rounded))
                        .foregroundStyle(.white.opacity(0.85))
                        .multilineTextAlignment(.center)
                        .lineSpacing(3)
                }
            }
            .padding(.top, 60)
            .padding(.bottom, 40)
        }
    }

    // MARK: - Features

    private var featuresView: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("PRO 플랜 포함 내용")
                .font(.system(.body, design: .rounded, weight: .semibold))
                .foregroundStyle(Color.subText)
                .padding(.horizontal, 20)
                .padding(.top, 28)
                .padding(.bottom, 12)

            VStack(spacing: 0) {
                ForEach(Array(Self.featureItems.enumerated()), id: \.offset) { index, item in
                    HStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(AppTheme.primary.opacity(0.1))
                                .frame(width: 34, height: 34)
                            Image(systemName: item.0)
                                .font(.system(size: 15))
                                .foregroundStyle(AppTheme.primary)
                        }
                        Text(item.1)
                            .font(.system(.body, design: .rounded))
                            .foregroundStyle(.primary)
                        Spacer()
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 13)

                    if index < Self.featureItems.count - 1 {
                        Divider().padding(.leading, 64)
                    }
                }
            }
            .background(.background)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .padding(.horizontal, 16)
        }
    }

    // MARK: - Plans

    private var plansView: some View {
        VStack(spacing: 12) {
            Text("플랜 선택")
                .font(.system(.body, design: .rounded, weight: .semibold))
                .foregroundStyle(Color.subText)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.top, 24)
                .padding(.bottom, 4)

            if storeManager.products.isEmpty {
                if storeManager.loadFailed {
                    VStack(spacing: 12) {
                        Text("상품 정보를 불러오지 못했습니다.\n네트워크 연결을 확인해 주세요.")
                            .font(.system(.body, design: .rounded))
                            .foregroundStyle(Color.subText)
                            .multilineTextAlignment(.center)
                            .lineSpacing(3)
                        Button {
                            Task { await storeManager.loadProducts() }
                        } label: {
                            Text("다시 시도")
                                .font(.system(.body, design: .rounded, weight: .semibold))
                                .foregroundStyle(AppTheme.primary)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 32)
                } else {
                    VStack(spacing: 12) {
                        ProgressView()
                        Text("상품 정보를 불러오는 중...")
                            .font(.system(.body, design: .rounded))
                            .foregroundStyle(Color.subText)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 32)
                    .transition(.leeoBlur)
                }
            } else {
                VStack(spacing: 10) {
                    ForEach(storeManager.products, id: \.id) { product in
                        ProductOptionCard(
                            product: product,
                            isSelected: selectedId == product.id,
                            isBestValue: product.id == StoreKitManager.yearlyId,
                            introPrice: product.id == StoreKitManager.yearlyId ? yearlyIntro?.displayPrice : nil
                        ) {
                            withAnimation(.spring(response: 0.2)) {
                                selectedId = product.id
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .transition(.leeoBlur)
            }

            Button {
                guard let p = selectedProduct else { return }
                Task { await storeManager.purchase(p) }
            } label: {
                ZStack {
                    if storeManager.isLoading {
                        ProgressView().tint(.white)
                    } else {
                        Text("지금 시작하기")
                            .font(.system(.body, design: .rounded, weight: .bold))
                            .foregroundStyle(.white)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(
                    storeManager.products.isEmpty
                        ? AnyShapeStyle(Color(.systemGray4))
                        : AnyShapeStyle(AppTheme.headerGradient)
                )
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .disabled(storeManager.isLoading || storeManager.products.isEmpty)
            .padding(.horizontal, 16)
            .padding(.top, 4)

            if let terms = selectedTermsLine {
                Text(terms)
                    .font(.system(.body, design: .rounded, weight: .medium))
                    .foregroundStyle(Color.subText)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                    .padding(.top, 2)
            }
        }
        .animation(.easeOut(duration: 0.35), value: storeManager.products.isEmpty)
    }

    // MARK: - Footer

    private var footerView: some View {
        VStack(spacing: 10) {
            Button {
                Task { await storeManager.restorePurchases() }
            } label: {
                HStack(spacing: 6) {
                    if storeManager.isLoading {
                        ProgressView().scaleEffect(0.8)
                    }
                    Text("구매 복원하기")
                        .font(.system(.body, design: .rounded))
                }
                .foregroundStyle(AppTheme.primary)
            }

            Text("월간·연간 구독은 자동으로 갱신되며, 현재 기간 종료 24시간 전까지 취소하지 않으면 결제됩니다. 구독은 Apple ID 설정에서 언제든지 관리·취소할 수 있습니다.")
                .font(.system(.body, design: .rounded))
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .padding(.horizontal, 24)

            HStack(spacing: 8) {
                Link(destination: termsURL) {
                    Text("이용약관(EULA)").underline()
                }
                Text("·").foregroundStyle(.tertiary)
                Link(destination: privacyURL) {
                    Text("개인정보처리방침").underline()
                }
            }
            .font(.system(.body, design: .rounded, weight: .semibold))
            .tint(AppTheme.primary)
            .padding(.top, 6)
        }
        .padding(.top, 20)
    }
}

// MARK: - Product Option Card

struct ProductOptionCard: View {
    let product: Product
    let isSelected: Bool
    let isBestValue: Bool
    /// 연 구독 첫 해 할인가. 받을 수 있을 때만 값이 온다.
    var introPrice: String? = nil
    let onTap: () -> Void

    private var periodLabel: String {
        guard let sub = product.subscription else { return "" }
        switch sub.subscriptionPeriod.unit {
        case .month: return String(localized: "/월")
        case .year:  return String(localized: "/년")
        case .week:  return String(localized: "/주")
        case .day:   return String(localized: "/일")
        @unknown default: return ""
        }
    }

    private var titleLabel: String {
        switch product.id {
        case StoreKitManager.monthlyId:  return String(localized: "월간 구독")
        case StoreKitManager.yearlyId:   return String(localized: "연간 구독")
        case StoreKitManager.lifetimeId: return String(localized: "평생 이용권")
        default: return product.displayName
        }
    }

    private var subtitleLabel: String? {
        switch product.id {
        case StoreKitManager.yearlyId:
            // 첫 해 할인을 받을 수 있으면 그 값을 먼저 말한다 (문구는 LeeoKit 카탈로그).
            if let introPrice { return String(format: LeeoLadderText.introFormat, introPrice) }
            return String(localized: "월간 대비 최대 50% 절약")
        case StoreKitManager.lifetimeId: return String(localized: "한 번 결제로 영구 이용")
        default: return nil
        }
    }

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .stroke(isSelected ? AppTheme.primary : Color(.systemGray4), lineWidth: 2)
                        .frame(width: 22, height: 22)
                    if isSelected {
                        Circle()
                            .fill(AppTheme.primary)
                            .frame(width: 12, height: 12)
                    }
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(titleLabel)
                            .font(.system(.body, design: .rounded, weight: .semibold))
                            .foregroundStyle(.primary)
                        if isBestValue {
                            Text("인기")
                                .font(.system(.body, design: .rounded, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(AppTheme.accentDeep)
                                .clipShape(Capsule())
                        }
                    }
                    if let subtitle = subtitleLabel {
                        Text(subtitle)
                            .font(.system(.body, design: .rounded))
                            .foregroundStyle(product.id == StoreKitManager.yearlyId ? AppTheme.actionGreen : .secondary)
                    }
                }

                Spacer()

                HStack(alignment: .lastTextBaseline, spacing: 1) {
                    Text(product.displayPrice)
                        .font(.system(.body, design: .rounded, weight: .bold))
                        .foregroundStyle(isSelected ? AppTheme.primary : .primary)
                    Text(periodLabel)
                        .font(.system(.body, design: .rounded))
                        .foregroundStyle(Color.subText)
                }
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(isSelected ? AppTheme.primary.opacity(0.04) : Color(.systemBackground))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .strokeBorder(
                                isSelected ? AppTheme.primary : Color(.systemGray5),
                                lineWidth: isSelected ? 2 : 1
                            )
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 회원 카드 화면에 넘길 지금 요금제 (→ LeeoPlanLink)

extension LeeoPlan {
    static var juniorDevPro: LeeoPlan {
        LeeoPlan(id: "pro", name: "PRO", features: PaywallView.featureItems.map { .init(icon: $0.0, title: $0.1) })
    }
}
