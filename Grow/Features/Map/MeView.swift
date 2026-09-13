import SwiftUI

struct MeView: View {
    @EnvironmentObject private var appState: GrowAppState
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
                        .font(.system(size: 31, weight: .semibold, design: .rounded))
                        .foregroundStyle(GrowColors.text)
                    Text("これはあなたの成長マップです。")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(GrowColors.text.opacity(0.82))
                    Text("最近は、写真・プロジェクト・健康を中心に積み重ねています。")
                        .font(.system(size: 14))
                        .foregroundStyle(GrowColors.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            HStack(spacing: 8) {
                summaryChip("6つの成長領域")
                summaryChip("24個のスキル")
                summaryChip("今月の新記録 5件")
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
            Text("私の成長")
                .font(.system(size: 22, weight: .semibold, design: .rounded))
                .foregroundStyle(GrowColors.text)

            VStack(spacing: 12) {
                primaryGrowthRow(
                    title: "成長マップを編集",
                    subtitle: "領域、スキル、マップの表示方法を管理します。",
                    icon: "slider.horizontal.3",
                    tint: GrowColors.seaBlue
                ) {
                    path.append(.editGrowthMap)
                }

                primaryGrowthRow(
                    title: "私の目標",
                    subtitle: "さまざまな目標を成長マップにつなげます。",
                    icon: "scope",
                    tint: GrowColors.primary
                ) {
                    path.append(.goals)
                }

                primaryGrowthRow(
                    title: "重点フォーカス",
                    subtitle: "最近いちばん伸ばしたい方向を選びます。",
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
            Text("Grow設定")
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .foregroundStyle(GrowColors.text.opacity(0.78))

            VStack(spacing: 0) {
                settingRow("成長パートナー", "一緒に成長を見守るパートナーを選びます。", "cat") {
                    path.append(.meSetting("companion"))
                }
                settingDivider
                settingRow("言語", "現在の表示：日本語", "globe") {
                    path.append(.meSetting("language"))
                }
                settingDivider
                settingRow("通知", "成長リマインダーを調整します。", "bell") {
                    path.append(.meSetting("notifications"))
                }
                settingDivider
                settingRow("データとプライバシー", "成長記録を管理します。", "lock.shield") {
                    path.append(.meSetting("privacy"))
                }
                settingDivider
                settingRow("Growについて", "Personal Growth World prototype", "info.circle") {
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
            title: "私の目標",
            subtitle: "目標は成長マップを見るためのレンズです。他の成長方向を削除したり隠したりはしません。",
            icon: "scope",
            items: [
                ProfileMockItem(title: "卒業制作を完成させる", detail: "接続：デザイン、写真、プロジェクト"),
                ProfileMockItem(title: "写真スキルを伸ばす", detail: "接続：写真、ライティング、構図"),
                ProfileMockItem(title: "10kmを走りきる", detail: "接続：健康、ランニング、回復"),
                ProfileMockItem(title: "英語表現を伸ばす", detail: "接続：英語、表現、発表"),
                ProfileMockItem(title: "AIプロダクトマネージャー", detail: "接続：Product、AI、UX、Data、Engineering")
            ]
        )
    }
}

struct FocusAreasView: View {
    @EnvironmentObject private var appState: GrowAppState

    private let areas: [(title: String, id: String)] = [
        ("写真", "domain-photography"),
        ("健康", "domain-health"),
        ("プロジェクト", "domain-projects"),
        ("英語", "domain-english"),
        ("AI", "domain-ai"),
        ("デザイン", "domain-design"),
        ("内面", "domain-mind"),
        ("創作", "domain-design")
    ]

    var body: some View {
        ZStack {
            GrowBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    ProfilePageHeader(
                        title: "重点フォーカス",
                        subtitle: "最近いちばん伸ばしたい方向を選びます。ホーム、サマリー、AI整理の優先度だけを調整し、他の領域は隠しません。",
                        icon: "pin.circle"
                    )

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 132), spacing: 12)], spacing: 12) {
                        ForEach(areas, id: \.title) { area in
                            let isSelected = appState.focusDomainIDs.contains(area.id)
                            Button {
                                if isSelected {
                                    appState.focusDomainIDs.remove(area.id)
                                } else {
                                    appState.focusDomainIDs.insert(area.id)
                                }
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                        .font(.system(size: 15, weight: .semibold))
                                    Text(area.title)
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

    @ViewBuilder
    var body: some View {
        if kind == "language" {
            LanguageSettingsView()
        } else {
            let content = settingContent
            ProfileMockPage(
                title: content.title,
                subtitle: content.subtitle,
                icon: content.icon,
                items: content.items
            )
        }
    }

    private var settingContent: (title: String, subtitle: String, icon: String, items: [ProfileMockItem]) {
        switch kind {
        case "companion":
            return (
                "成長パートナー",
                "一緒に成長を見守るパートナーを選びます。",
                "cat",
                [
                    ProfileMockItem(title: "現在のパートナー", detail: "やさしくリマインドするタイプ"),
                    ProfileMockItem(title: "Coming soon", detail: "今後、別の寄り添い方も選べます")
                ]
            )
        case "language":
            return (
                "言語",
                "三言語構成を保持：中国語、日本語、英語。",
                "globe",
                [
                    ProfileMockItem(title: "現在の表示", detail: "日本語"),
                    ProfileMockItem(title: "中国語", detail: "準備中"),
                    ProfileMockItem(title: "英語", detail: "準備中")
                ]
            )
        case "notifications":
            return (
                "通知",
                "軽い成長リマインダーを設定します。",
                "bell",
                [
                    ProfileMockItem(title: "毎日の軽いリマインダー", detail: "Coming soon"),
                    ProfileMockItem(title: "毎月の成長振り返り", detail: "Coming soon")
                ]
            )
        case "privacy":
            return (
                "データとプライバシー",
                "成長記録とエクスポート方法を管理します。",
                "lock.shield",
                [
                    ProfileMockItem(title: "ローカルのプロトタイプデータ", detail: "現在はモックデータを使用中"),
                    ProfileMockItem(title: "成長記録を書き出す", detail: "Coming soon")
                ]
            )
        default:
            return (
                "Growについて",
                "個人の成長を記録し、整理し、見えるようにする成長マップのプロトタイプです。",
                "info.circle",
                [
                    ProfileMockItem(title: "Grow", detail: "Personal Growth World"),
                    ProfileMockItem(title: "現在の段階", detail: "iOSプロトタイプ")
                ]
            )
        }
    }
}

private struct LanguageSettingsView: View {
    var body: some View {
        ZStack {
            GrowBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    ProfilePageHeader(
                        title: "言語",
                        subtitle: "デモの現在の表示言語を選びます。日本語、英語、中国語はすべて保持されます。",
                        icon: "globe"
                    )

                    VStack(spacing: 12) {
                        ForEach(GrowLanguage.allCases) { language in
                            languageRow(language)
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

    private func languageRow(_ language: GrowLanguage) -> some View {
        let isSelected = language == .japanese

        return HStack(spacing: 14) {
            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(isSelected ? GrowColors.primary : GrowColors.secondaryText.opacity(0.58))
                .frame(width: 34, height: 34)
                .background(Circle().fill((isSelected ? GrowColors.primary : GrowColors.softBlue).opacity(0.12)))

            VStack(alignment: .leading, spacing: 4) {
                Text(language.displayName)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(GrowColors.text)
                Text(isSelected ? "現在の表示" : "準備中")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(GrowColors.secondaryText)
            }

            Spacer()
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(isSelected ? Color.white.opacity(0.86) : Color.white.opacity(0.64))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(isSelected ? GrowColors.primary.opacity(0.24) : GrowColors.line, lineWidth: 1)
        )
        .shadow(color: GrowColors.shadow.opacity(isSelected ? 0.12 : 0.06), radius: 14, x: 0, y: 8)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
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
                .font(.system(size: 30, weight: .semibold, design: .rounded))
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
