import SwiftUI

struct GrowthOverTimeView: View {
    @EnvironmentObject private var appState: GrowAppState
    @State private var selectedMonth = 2

    private let monthTitleKeys = ["month.june", "month.july", "month.august"]

    var body: some View {
        ZStack {
            GrowBackground()

            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(L10n.key("growthHistory.title"))
                        .font(.system(size: 31, weight: .bold))
                        .foregroundStyle(GrowColors.text)
                    Text(L10n.key("growthHistory.subtitle"))
                        .font(.system(size: 16))
                        .foregroundStyle(GrowColors.secondaryText)
                }

                Picker(L10n.string("growthHistory.monthPicker"), selection: $selectedMonth) {
                    ForEach(0..<monthTitleKeys.count, id: \.self) { index in
                        Text(L10n.key(monthTitleKeys[index])).tag(index)
                    }
                }
                .pickerStyle(.segmented)

                SkillMapView(
                    skills: skillsForSelectedMonth(),
                    highlightedIDs: selectedMonth == 2 ? ["domain-photography", "film-photography", "night-photography", "metering", "speaking", "running"] : [],
                    animated: true
                )
                .frame(height: 430)
                .id(selectedMonth)

                summary

                Spacer(minLength: 0)
            }
            .padding(22)
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(summaryRows, id: \.self) { text in
                SummaryRow(icon: "leaf", text: text)
            }
        }
        .padding(18)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.07)))
    }

    private var summaryRows: [String] {
        switch selectedMonth {
        case 0:
            return [
                "growthHistory.summary.june.primary",
                "growthHistory.summary.june.secondary"
            ]
        case 1:
            return [
                "growthHistory.summary.july.primary",
                "growthHistory.summary.july.secondary"
            ]
        default:
            return [
                "growthHistory.summary.august.primary",
                "growthHistory.summary.august.secondary",
                "growthHistory.summary.august.tertiary"
            ]
        }
    }

    private func skillsForSelectedMonth() -> [SkillNode] {
        switch selectedMonth {
        case 0:
            return MockGrowthData.juneSkills
        case 1:
            return MockGrowthData.julySkills
        default:
            return appState.didApplyTodayGrowth ? MockGrowthData.augustSkillsAfterToday : MockGrowthData.augustSkillsBeforeToday
        }
    }
}

#Preview("Growth Over Time") {
    NavigationStack {
        GrowthOverTimeView()
            .environmentObject(GrowAppState())
    }
    .tint(GrowColors.primary)
}

private struct SummaryRow: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(GrowColors.primary)
                .frame(width: 22)
            Text(L10n.key(text))
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(GrowColors.text)
        }
    }
}
