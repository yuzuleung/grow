import SwiftUI

struct SkillGrowthBranch: View {
    let records: [GrowthRecord]
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            seed

            ForEach(Array(records.enumerated()), id: \.element.id) { index, record in
                BranchEvidenceRow(
                    record: record,
                    color: color,
                    isLast: index == records.count - 1,
                    bendsRight: index.isMultiple(of: 2)
                )
            }
        }
        .padding(.vertical, 8)
    }

    private var seed: some View {
        HStack(alignment: .center, spacing: 14) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.13))
                    .frame(width: 32, height: 32)
                Circle()
                    .fill(color.opacity(0.86))
                    .frame(width: 10, height: 10)
            }
            Text(L10n.key("skill.detail.seed"))
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(GrowColors.secondaryText)
        }
        .padding(.leading, 18)
        .padding(.bottom, 4)
    }
}

private struct BranchEvidenceRow: View {
    let record: GrowthRecord
    let color: Color
    let isLast: Bool
    let bendsRight: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(spacing: 0) {
                Rectangle()
                    .fill(color.opacity(0.24))
                    .frame(width: 1.5, height: 18)
                Circle()
                    .fill(color.opacity(0.82))
                    .frame(width: 11, height: 11)
                    .shadow(color: color.opacity(0.26), radius: 8)
                if !isLast {
                    Rectangle()
                        .fill(color.opacity(0.22))
                        .frame(width: 1.5, height: 78)
                }
            }
            .frame(width: 48)

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text(record.date.monthDayText)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(color)
                    SoftChip(titleKey: record.category.rawValue, isSelected: true, color: color)
                }

                Text(L10n.key(record.title))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(GrowColors.text)

                Text(L10n.key(record.note))
                    .font(.system(size: 14))
                    .foregroundStyle(GrowColors.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
            .growCard(radius: GrowMetrics.compactCardRadius, opacity: 0.70, stroke: color.opacity(0.14), shadowOpacity: 0.035)
            .padding(.leading, bendsRight ? 8 : 0)
            .padding(.trailing, bendsRight ? 0 : 8)
            .padding(.bottom, 18)
        }
    }
}
