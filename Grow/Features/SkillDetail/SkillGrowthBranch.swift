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
                    .fill(color.opacity(0.16))
                    .frame(width: 34, height: 34)
                Circle()
                    .fill(color.opacity(0.86))
                    .frame(width: 12, height: 12)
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
                    .fill(color.opacity(0.32))
                    .frame(width: 2, height: 18)
                Circle()
                    .fill(color.opacity(0.92))
                    .frame(width: 13, height: 13)
                    .shadow(color: color.opacity(0.42), radius: 10)
                if !isLast {
                    Rectangle()
                        .fill(color.opacity(0.32))
                        .frame(width: 2, height: 82)
                }
            }
            .frame(width: 48)

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text(record.date.monthDayText)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(color)
                    SoftChip(titleKey: record.category.rawValue, isSelected: true, color: color)
                }

                Text(L10n.key(record.title))
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(GrowColors.text)

                Text(L10n.key(record.note))
                    .font(.system(size: 14))
                    .foregroundStyle(GrowColors.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.white.opacity(0.065))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(color.opacity(0.18), lineWidth: 1))
            )
            .padding(.leading, bendsRight ? 8 : 0)
            .padding(.trailing, bendsRight ? 0 : 8)
            .padding(.bottom, 18)
        }
    }
}
