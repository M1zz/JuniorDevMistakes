import SwiftUI
import LeeoKit

struct OverallProgressView: View {
    @EnvironmentObject var manager: ChecklistManager
    @EnvironmentObject var storeManager: StoreKitManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    /// 무료 30개를 다 돌아본 순간의 PRO 제안은 평생 한 번만. 열어 보거나 닫으면 다시 서지 않는다.
    @AppStorage("freeDoneOfferSeen") private var freeDoneOfferSeen = false
    @State private var showFreeDonePaywall = false

    /// 무료로 열린 분야의 실수를 모두 경험 체크했는가.
    private var finishedFreeMistakes: Bool {
        allCategories.prefix(DailyMistake.freeCategoryCount).flatMap(\.items).allSatisfy { manager.isChecked($0.id) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    // Main progress ring
                    mainProgressCard
                        .padding(.top, 4)

                    // 돌아본 실수가 쌓였을 때, 이미 PRO 인 사람에게만 드물게 응원을 부탁한다.
                    // 아직 PRO 가 아닌 사람에게는 페이월이 맞는 길이다.
                    if storeManager.isPremium {
                        LeeoTipAskSlot<JuniorDevMistakesSpec>(tipJar: JuniorDevMistakesSpec.tipJar,
                                                              reached: JuniorDevMistakesTipMoments.reached(checkedCount: manager.totalChecked))
                    } else if finishedFreeMistakes && !freeDoneOfferSeen {
                        freeDoneOfferCard
                    }

                    // Stats grid
                    statsGrid

                    // 100-cell progress map
                    progressGrid
                        .padding(.bottom, 40)
                }
                .padding(.horizontal)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("진행률")
            .sheet(isPresented: $showFreeDonePaywall, onDismiss: { freeDoneOfferSeen = true }) {
                PaywallView(reason: "free_done")
            }
        }
    }

    // MARK: - Main Progress
    private var mainProgressCard: some View {
        VStack(spacing: 24) {
            ZStack {
                // Background track
                Circle()
                    .stroke(AppTheme.primary.opacity(0.08), lineWidth: 14)
                    .frame(width: 170, height: 170)

                // Progress arc
                Circle()
                    .trim(from: 0, to: manager.progress)
                    .stroke(
                        AngularGradient(
                            colors: [AppTheme.accent, AppTheme.primaryLight, AppTheme.primary, AppTheme.accent],
                            center: .center,
                            startAngle: .degrees(-90),
                            endAngle: .degrees(270)
                        ),
                        style: StrokeStyle(lineWidth: 14, lineCap: .round)
                    )
                    .frame(width: 170, height: 170)
                    .rotationEffect(.degrees(-90))
                    // 슬로 모션: 100 에 닿는 마지막 한 칸만 느리게 채운다.
                    .animation(reduceMotion ? nil : (manager.progress >= 1 ? .leeoSlowFinish : .spring(response: 1.0, dampingFraction: 0.7)), value: manager.progress)

                // Center content
                VStack(spacing: 4) {
                    Text("\(manager.totalChecked)")
                        .font(.system(size: 52, weight: .bold, design: .rounded))
                        .foregroundStyle(AppTheme.primary)
                        .contentTransition(.numericText(value: Double(manager.totalChecked)))
                        .animation(reduceMotion ? nil : .default, value: manager.totalChecked)
                    // 숫자 분수는 아랍어 문장 방향에서도 "/ 100" 그대로 (왼쪽→오른쪽 고립)
                    Text(verbatim: "\u{2066}/ 100\u{2069}")
                        .font(.system(.body, design: .rounded, weight: .medium))
                        .foregroundStyle(Color.subText)
                }
            }
            // 큰 숫자는 고리 안 장식이라 고정 크기. VoiceOver 는 "N / 100" 으로 읽는다
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("\(manager.totalChecked) / 100"))
            // 고리는 아랍어에서도 12시에서 시계 방향으로 차고, "/ 100" 도 그대로 읽힌다.
            .environment(\.layoutDirection, .leftToRight)

            Text(progressMessage)
                .font(.system(.body, design: .rounded, weight: .medium))
                .foregroundStyle(Color.subText)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
        }
        .padding(.vertical, 28)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(.background)
                .shadow(color: .black.opacity(0.05), radius: 10, y: 4)
        )
    }

    /// 무료 30개를 끝낸 사람에게 한 번 서는 카드. 막힌 자리가 아니라 해낸 자리에서 권한다.
    private var freeDoneOfferCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            // 닫기 단추가 글 옆 자리를 차지하면 제목과 설명이 두 줄로 갈린다. 딱지와 닫기를 한 줄에 두고 글은 온 너비로 쓴다.
            HStack(alignment: .top) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(.title, design: .rounded))
                    .foregroundStyle(AppTheme.retroAmber)
                    .accessibilityHidden(true)
                Spacer(minLength: 0)
                Button {
                    freeDoneOfferSeen = true
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(.body, design: .rounded, weight: .semibold))
                        .foregroundStyle(Color.subText)
                        .frame(minWidth: 44, minHeight: 44, alignment: .topTrailing)
                }
                .accessibilityLabel(Text("닫기"))
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("무료 실수 30개를 모두 돌아봤어요")
                    .font(.system(.headline, design: .rounded))
                    .fixedSize(horizontal: false, vertical: true)
                Text("같은 방식으로 나머지 70개도 미리 만나 보세요")
                    .font(.system(.body, design: .rounded))
                    .foregroundStyle(Color.subText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Button {
                showFreeDonePaywall = true
            } label: {
                Text("PRO로 100개 모두 보기")
                    .font(.system(.headline, design: .rounded))
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.borderedProminent)
            .tint(AppTheme.primary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(.background)
                .shadow(color: .black.opacity(0.05), radius: 10, y: 4)
        )
    }

    private var progressMessage: String {
        switch manager.totalChecked {
        case 0: return String(localized: "아직 시작하지 않았습니다.\n첫 번째 실수를 경험해보세요!")
        case 1...10: return String(localized: "여정을 시작했습니다!\n모든 시니어도 여기서 시작했어요")
        case 11...30: return String(localized: "꾸준히 성장하고 있습니다!\n실수가 쌓일수록 실력도 쌓입니다")
        case 31...50: return String(localized: "절반에 가까워지고 있습니다!\n이 속도면 금방 시니어가 되겠네요")
        case 51...70: return String(localized: "절반을 넘었습니다!\n이제 중급 개발자의 시야가 보이기 시작합니다")
        case 71...90: return String(localized: "거의 다 왔습니다!\n이 정도면 이미 많은 것을 배웠을 거예요")
        case 91...99: return String(localized: "마지막 몇 개만 남았습니다!\n완주가 코앞입니다")
        case 100: return String(localized: "축하합니다! 모든 실수를 경험했습니다!\n이제 시니어의 길이 열렸습니다!")
        default: return ""
        }
    }

    // MARK: - Stats Grid
    private var statsGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
            StatCard(
                icon: "text.book.closed.fill",
                color: AppTheme.retroAmber,
                value: "\(manager.totalRetroEntries)",
                label: String(localized: "회고 기록")
            )
            StatCard(
                icon: "brain.head.profile",
                color: AppTheme.primaryLight,
                value: "\(manager.mistakesWithRetro)",
                label: String(localized: "회고한 항목")
            )
            StatCard(
                icon: "bookmark.fill",
                color: AppTheme.growthBlue,
                value: "\(manager.bookmarkedItems.count)",
                label: String(localized: "북마크")
            )
        }
    }

    // MARK: - 100-Cell Progress Grid
    private var progressGrid: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("나의 실수 100")
                .font(.system(.body, design: .rounded, weight: .bold))
                .accessibilityAddTraits(.isHeader)
                .padding(.top, 4)

            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 10),
                spacing: 6
            ) {
                ForEach(1...100, id: \.self) { id in
                    let checked = manager.isChecked(id)
                    let color = AppTheme.categoryColors[((id - 1) / 10) % AppTheme.categoryColors.count]
                    RoundedRectangle(cornerRadius: 4)
                        .fill(checked ? AnyShapeStyle(color) : AnyShapeStyle(color.opacity(0.1)))
                        .aspectRatio(1, contentMode: .fit)
                        .overlay(
                            RoundedRectangle(cornerRadius: 4)
                                .strokeBorder(color.opacity(checked ? 0 : 0.15), lineWidth: 1)
                        )
                        // 찬 칸과 빈 칸이 색의 진하기로만 갈리므로, 색 없이 구별을 켜면 찬 칸에 체크를 얹는다
                        .overlay {
                            if checked && differentiateWithoutColor {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 8, weight: .heavy))
                                    .foregroundStyle(.white)
                            }
                        }
                        .animation(reduceMotion ? nil : .spring(response: 0.4), value: checked)
                }
            }
            .accessibilityHidden(true)  // 칸 100개 대신 맨 위 고리의 "N / 100" 을 읽는다
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(.background)
                .shadow(color: .black.opacity(0.05), radius: 10, y: 4)
        )
    }
}

struct StatCard: View {
    let icon: String
    let color: Color
    let value: String
    let label: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.12))
                    .frame(width: 44, height: 44)
                Image(systemName: icon)
                    .font(.system(size: 20))
                    .foregroundStyle(color)
            }
            .accessibilityHidden(true)
            Text(value)
                .font(.system(.title, design: .rounded, weight: .bold))
                .foregroundStyle(.primary)
                .contentTransition(.numericText())
                .animation(reduceMotion ? nil : .default, value: value)
            Text(label)
                .font(.system(.body, design: .rounded, weight: .medium))
                .foregroundStyle(Color.subText)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
        .accessibilityElement(children: .combine)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.background)
                .shadow(color: .black.opacity(0.05), radius: 8, y: 3)
        )
    }
}
