import SwiftUI

struct MeView: View {
    @Binding var path: [GrowRoute]

    var body: some View {
        ZStack {
            GrowBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 26) {
                    profileHeader
                    growthSection
                    settingsSection
                }
                .padding(.horizontal, GrowMetrics.pagePadding)
                .padding(.top, 18)
                .padding(.bottom, 118)
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var profileHeader: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: "person.crop.circle.fill")
                    .font(.system(size: 42, weight: .regular))
                    .foregroundStyle(GrowColors.primary)
                    .frame(width: 58, height: 58)
                    .background(Circle().fill(Color.white.opacity(0.82)))
                    .shadow(color: GrowColors.shadow.opacity(0.22), radius: 12, x: 0, y: 7)

                VStack(alignment: .leading, spacing: 7) {
                    Text("Hi, Yuzu")
                        .font(.system(size: 31, weight: .semibold, design: .serif))
                        .foregroundStyle(GrowColors.text)
                    Text("这是属于你的成长地图。")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(GrowColors.text.opacity(0.82))
                    Text("最近，你主要在摄影、项目和健康这些方向继续积累。")
                        .font(.system(size: 14))
                        .foregroundStyle(GrowColors.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            HStack(spacing: 8) {
                summaryChip("6 个成长领域")
                summaryChip("24 个技能")
                summaryChip("本月 5 条新记录")
            }
            .padding(.leading, 2)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.88),
                            GrowColors.softBlue.opacity(0.48),
                            GrowColors.surface.opacity(0.78)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .shadow(color: GrowColors.shadow.opacity(0.14), radius: 18, x: 0, y: 10)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(Color.white.opacity(0.72), lineWidth: 1)
        )
    }

    private func summaryChip(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(GrowColors.text.opacity(0.74))
            .lineLimit(1)
            .minimumScaleFactor(0.72)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(Capsule().fill(Color.white.opacity(0.68)))
    }

    private var growthSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("我的成长")
                .font(.system(size: 22, weight: .semibold, design: .serif))
                .foregroundStyle(GrowColors.text)

            VStack(spacing: 12) {
                primaryGrowthRow(
                    title: "编辑成长地图",
                    subtitle: "管理领域、技能和地图的显示方式。",
                    icon: "slider.horizontal.3",
                    tint: GrowColors.seaBlue
                ) {
                    path.append(.editGrowthMap)
                }

                primaryGrowthRow(
                    title: "我的目标",
                    subtitle: "把不同目标连接到你的成长地图。",
                    icon: "scope",
                    tint: GrowColors.primary
                ) {
                    path.append(.goals)
                }

                primaryGrowthRow(
                    title: "重点关注",
                    subtitle: "选择最近最想继续成长的方向。",
                    icon: "pin.circle",
                    tint: Color(red: 0.55, green: 0.70, blue: 0.50)
                ) {
                    path.append(.focusAreas)
                }
            }
        }
    }

    private func primaryGrowthRow(
        title: String,
        subtitle: String,
        icon: String,
        tint: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(tint.opacity(0.14)))

                VStack(alignment: .leading, spacing: 5) {
                    Text(title)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(GrowColors.text)
                    Text(subtitle)
                        .font(.system(size: 13))
                        .foregroundStyle(GrowColors.secondaryText)
                        .lineLimit(2)
                }

                Spacer(minLength: 8)

                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(GrowColors.secondaryText.opacity(0.72))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 15)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Color.white.opacity(0.84))
                    .shadow(color: GrowColors.shadow.opacity(0.10), radius: 14, x: 0, y: 8)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(Color.white.opacity(0.76), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private var settingsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Grow 设置")
                .font(.system(size: 18, weight: .semibold, design: .serif))
                .foregroundStyle(GrowColors.text.opacity(0.78))

            VStack(spacing: 0) {
                settingRow("成长伙伴", "选择陪你一起成长的伙伴。", "cat") {
                    path.append(.meSetting("companion"))
                }
                settingDivider
                settingRow("语言", "中文 / 日本語 / English", "globe") {
                    path.append(.meSetting("language"))
                }
                settingDivider
                settingRow("通知", "调整成长提醒。", "bell") {
                    path.append(.meSetting("notifications"))
                }
                settingDivider
                settingRow("数据与隐私", "管理你的成长记录。", "lock.shield") {
                    path.append(.meSetting("privacy"))
                }
                settingDivider
                settingRow("关于 Grow", "Personal Growth World prototype", "info.circle") {
                    path.append(.meSetting("about"))
                }
            }
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Color.white.opacity(0.56))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(GrowColors.line.opacity(0.7), lineWidth: 1)
            )
        }
    }

    private func settingRow(_ title: String, _ subtitle: String, _ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(GrowColors.text.opacity(0.62))
                    .frame(width: 30, height: 30)
                    .background(Circle().fill(GrowColors.softBlue.opacity(0.34)))

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(GrowColors.text.opacity(0.86))
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(GrowColors.secondaryText.opacity(0.82))
                        .lineLimit(1)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(GrowColors.secondaryText.opacity(0.58))
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 11)
        }
        .buttonStyle(.plain)
    }

    private var settingDivider: some View {
        Rectangle()
            .fill(GrowColors.line.opacity(0.62))
            .frame(height: 1)
            .padding(.leading, 57)
    }
}

struct GoalsView: View {
    var body: some View {
        ProfileMockPage(
            title: "我的目标",
            subtitle: "Goal 是观察成长地图的一层 Lens，不会删除或隐藏其他成长方向。",
            icon: "scope",
            items: [
                ProfileMockItem(title: "完成毕业制作", detail: "连接：设计、摄影、项目"),
                ProfileMockItem(title: "提升摄影能力", detail: "连接：摄影、布光、构图"),
                ProfileMockItem(title: "跑完 10km", detail: "连接：健康、跑步、恢复"),
                ProfileMockItem(title: "提升英语表达", detail: "连接：英语、表达、展示"),
                ProfileMockItem(title: "AI Product Manager", detail: "连接：Product、AI、UX、Data、Engineering")
            ]
        )
    }
}

struct FocusAreasView: View {
    @State private var selected = Set(["摄影", "健康", "项目"])

    private let areas = ["摄影", "健康", "项目", "英语", "AI", "设计", "内心", "创作"]

    var body: some View {
        ZStack {
            GrowBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    ProfilePageHeader(
                        title: "重点关注",
                        subtitle: "选择最近最想继续成长的方向。它只会调整首页、摘要和 AI 整理的优先级，不会隐藏其他领域。",
                        icon: "pin.circle"
                    )

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 132), spacing: 12)], spacing: 12) {
                        ForEach(areas, id: \.self) { area in
                            let isSelected = selected.contains(area)
                            Button {
                                if isSelected {
                                    selected.remove(area)
                                } else {
                                    selected.insert(area)
                                }
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                        .font(.system(size: 15, weight: .semibold))
                                    Text(area)
                                        .font(.system(size: 15, weight: .semibold))
                                }
                                .foregroundStyle(isSelected ? GrowColors.primary : GrowColors.text.opacity(0.72))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(
                                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                                        .fill(isSelected ? GrowColors.primary.opacity(0.13) : Color.white.opacity(0.62))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                                        .stroke(isSelected ? GrowColors.primary.opacity(0.24) : GrowColors.line, lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(GrowMetrics.pagePadding)
                .padding(.bottom, 44)
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct MeSettingDetailView: View {
    let kind: String

    var body: some View {
        let content = settingContent
        ProfileMockPage(
            title: content.title,
            subtitle: content.subtitle,
            icon: content.icon,
            items: content.items
        )
    }

    private var settingContent: (title: String, subtitle: String, icon: String, items: [ProfileMockItem]) {
        switch kind {
        case "companion":
            return (
                "成长伙伴",
                "选择陪你一起成长的伙伴。",
                "cat",
                [
                    ProfileMockItem(title: "当前伙伴", detail: "温柔提醒型"),
                    ProfileMockItem(title: "Coming soon", detail: "之后可以选择不同陪伴风格")
                ]
            )
        case "language":
            return (
                "语言",
                "三语结构保留：中文、日本語、English。",
                "globe",
                [
                    ProfileMockItem(title: "当前显示", detail: "中文"),
                    ProfileMockItem(title: "日本語", detail: "保留中"),
                    ProfileMockItem(title: "English", detail: "保留中")
                ]
            )
        case "notifications":
            return (
                "通知",
                "设置轻量成长提醒。",
                "bell",
                [
                    ProfileMockItem(title: "每日轻提醒", detail: "Coming soon"),
                    ProfileMockItem(title: "每月成长回看", detail: "Coming soon")
                ]
            )
        case "privacy":
            return (
                "数据与隐私",
                "管理你的成长记录和导出方式。",
                "lock.shield",
                [
                    ProfileMockItem(title: "本地 prototype 数据", detail: "当前使用 mock data"),
                    ProfileMockItem(title: "导出成长记录", detail: "Coming soon")
                ]
            )
        default:
            return (
                "关于 Grow",
                "一个用于记录、整理和看见个人成长的 Growth Map prototype。",
                "info.circle",
                [
                    ProfileMockItem(title: "Grow", detail: "Personal Growth World"),
                    ProfileMockItem(title: "当前阶段", detail: "iOS prototype")
                ]
            )
        }
    }
}

private struct ProfileMockPage: View {
    let title: String
    let subtitle: String
    let icon: String
    let items: [ProfileMockItem]

    var body: some View {
        ZStack {
            GrowBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    ProfilePageHeader(title: title, subtitle: subtitle, icon: icon)

                    VStack(spacing: 12) {
                        ForEach(items) { item in
                            HStack(spacing: 14) {
                                Image(systemName: "leaf")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(GrowColors.primary)
                                    .frame(width: 34, height: 34)
                                    .background(Circle().fill(GrowColors.primary.opacity(0.12)))
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.title)
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundStyle(GrowColors.text)
                                    Text(item.detail)
                                        .font(.system(size: 13))
                                        .foregroundStyle(GrowColors.secondaryText)
                                }
                                Spacer()
                            }
                            .padding(15)
                            .background(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .fill(Color.white.opacity(0.76))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .stroke(GrowColors.line, lineWidth: 1)
                            )
                        }
                    }
                }
                .padding(GrowMetrics.pagePadding)
                .padding(.bottom, 44)
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct ProfilePageHeader: View {
    let title: String
    let subtitle: String
    let icon: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(GrowColors.primary)
                .frame(width: 48, height: 48)
                .background(Circle().fill(GrowColors.primary.opacity(0.13)))

            Text(title)
                .font(.system(size: 30, weight: .semibold, design: .serif))
                .foregroundStyle(GrowColors.text)
            Text(subtitle)
                .font(.system(size: 15))
                .foregroundStyle(GrowColors.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(Color.white.opacity(0.78))
                .shadow(color: GrowColors.shadow.opacity(0.10), radius: 14, x: 0, y: 8)
        )
    }
}

private struct ProfileMockItem: Identifiable {
    let id = UUID()
    let title: String
    let detail: String
}

private struct MeView_Previews: PreviewProvider {
    static var previews: some View {
        GrowPreviewHost { path in
            MeView(path: path)
        }
        .previewDisplayName("Me")
    }
}
