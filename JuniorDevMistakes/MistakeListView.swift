import SwiftUI
import LeeoKit

struct MistakeListView: View {
    let category: MistakeCategory
    @EnvironmentObject var manager: ChecklistManager
    /// 이 분야에서 하나를 더 끝낼 때마다 오른다 (체크를 풀 때는 그대로).
    @State private var finished = 0

    private var color: Color {
        AppTheme.categoryColors[category.id % AppTheme.categoryColors.count]
    }

    var body: some View {
        List {
            // Category intro
            Section {
                HStack(spacing: 12) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(color)
                        .frame(width: 3)
                        .accessibilityHidden(true)

                    Text(category.intro)
                        .font(.system(.body, design: .rounded))
                        .foregroundStyle(Color.subText)
                        .lineSpacing(3)
                        .padding(.vertical, 4)
                }
                .padding(.vertical, 4)
            }

            // Items
            Section {
                ForEach(category.items) { item in
                    NavigationLink(value: item) {
                        MistakeRow(item: item)
                    }
                }
            } header: {
                HStack {
                    Text("\(category.items.count)개 항목")
                        .font(.system(.body, design: .rounded, weight: .medium))
                        .foregroundStyle(Color.subText)
                    Spacer()
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(AppTheme.actionGreen)
                            .accessibilityHidden(true)
                        Text("\(manager.checkedCount(for: category))개 완료")
                            .leeoRolling(manager.checkedCount(for: category))
                            .font(.system(.body, design: .rounded, weight: .medium))
                            .foregroundStyle(AppTheme.actionGreen.readable)
                    }
                }
            }
        }
        // 물러나기: 하나를 끝내면 목록 전체가 한 걸음 물러나며 맺는다.
        .leeoPullOut(trigger: finished)
        .onChange(of: manager.checkedCount(for: category)) { old, new in
            if new > old { finished += 1 }
        }
        .navigationTitle(category.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct MistakeRow: View {
    let item: MistakeItem
    @EnvironmentObject var manager: ChecklistManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isChecked: Bool { manager.isChecked(item.id) }

    var body: some View {
        HStack(spacing: 6) {
            // Check circle with animation
            Button {
                withAnimation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.6)) {
                    manager.toggle(item.id)
                }
            } label: {
                ZStack {
                    Circle()
                        .stroke(isChecked ? AppTheme.actionGreen : Color(.systemGray4), lineWidth: 2)
                        .frame(width: 26, height: 26)
                    if isChecked {
                        Circle()
                            .fill(AppTheme.actionGreen)
                            .frame(width: 26, height: 26)
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white)
                    }
                }
                // 원은 26pt 지만 누르는 곳은 44pt — 손가락으로 행을 잘못 눌러 화면이 넘어가지 않게
                .frame(width: 44, height: 44)
                .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .sensoryFeedback(.success, trigger: isChecked) { _, checked in checked }

            // Content
            VStack(alignment: .leading, spacing: 5) {
                Text(item.numberString)
                    .font(.system(.body, design: .monospaced, weight: .bold))
                    .foregroundStyle(Color.subText)

                Text(item.mistake)
                    .font(.system(.body, design: .rounded, weight: .medium))
                    .foregroundStyle(isChecked ? Color.subText : .primary)
                    .strikethrough(isChecked, color: .secondary.opacity(0.5))

                // Status badges
                HStack(spacing: 6) {
                    if manager.hasRetroEntries(for: item.id) {
                        HStack(spacing: 3) {
                            Image(systemName: "text.badge.checkmark")
                                .font(.system(size: 9))
                            Text("회고 완료")
                                .font(.system(.body, design: .rounded, weight: .medium))
                        }
                        .foregroundStyle(AppTheme.retroAmberText)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(AppTheme.retroAmber.opacity(0.1))
                        .clipShape(Capsule())
                    }
                    if manager.isBookmarked(item.id) {
                        Image(systemName: "bookmark.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(AppTheme.growthBlue)
                            .accessibilityLabel(Text("북마크"))
                    }
                }
            }
        }
        .padding(.vertical, 4)
        // 행 하나로 읽고, 체크 원은 이름 붙은 동작으로 (VoiceOver 에선 행 안의 작은 단추에 닿기 어렵다)
        .accessibilityElement(children: .combine)
        .accessibilityValue(isChecked ? Text("경험 완료") : Text(verbatim: ""))
        .accessibilityAction(named: Text("경험 완료")) {
            manager.toggle(item.id)
        }
    }
}
