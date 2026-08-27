import SwiftUI

struct GrowthOverTimeView: View {
    @EnvironmentObject private var appState: GrowAppState
    @State private var selectedMonth = 2

    private let monthTitles = ["June", "July", "August"]

    var body: some View {
        ZStack {
            GrowBackground()

            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Growth Over Time")
                        .font(.system(size: 31, weight: .bold))
                        .foregroundStyle(GrowColors.text)
                    Text("原来这几个月，我真的长了很多。")
                        .font(.system(size: 16))
                        .foregroundStyle(GrowColors.secondaryText)
                }

                Picker("Month", selection: $selectedMonth) {
                    ForEach(0..<monthTitles.count, id: \.self) { index in
                        Text(monthTitles[index]).tag(index)
                    }
                }
                .pickerStyle(.segmented)

                SkillMapView(
                    skills: skillsForSelectedMonth(),
                    highlightedIDs: selectedMonth == 2 ? ["swiftui", "ios-development", "ai-product-design", "llm-evaluation", "navigation", "state-management"] : [],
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
                "六月的地图还很安静，主要围绕 Product、UX 和 Frontend 生长。",
                "AI 只是一个很淡的萌芽，还没有长出明显分支。"
            ]
        case 1:
            return [
                "七月，AI Product Design 和 Prompt Design 开始长出来。",
                "Engineering 旁边出现了 iOS Development，SwiftUI 还是一片很小的叶子。"
            ]
        default:
            return [
                "这个月，你的地图又长出了 Navigation 和 State Management。",
                "SwiftUI 和 AI Product Design 开始从学习走向实践。",
                "一月前还很淡的 iOS，现在已经长成一条清晰的分支。"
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
            Text(text)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(GrowColors.text)
        }
    }
}
