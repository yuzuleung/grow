import PhotosUI
import SwiftUI
import UIKit

struct MeView: View {
    @Environment(\.growTheme) private var theme
    @EnvironmentObject private var appState: GrowAppState
    @Binding var path: [GrowRoute]
    @State private var avatarPickerItem: PhotosPickerItem?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                profileCard
                settingsSection
            }
            .padding(.horizontal, GrowMetrics.pagePadding)
            .padding(.top, 18)
            .padding(.bottom, 110)
        }
        .foregroundStyle(theme.text)
        .background { GrowSeaBackground() }
        .toolbar(.visible, for: .navigationBar)
        .navigationTitle(L10n.string("phase1.me.settings"))
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: avatarPickerItem) { _, item in
            loadAvatar(from: item)
        }
    }

    private var profileCard: some View {
        // Capture the value before entering PhotosPicker's Sendable label
        // closure; the app state itself remains main-actor isolated.
        let avatarData = appState.profile.avatarData
        return VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 14) {
                PhotosPicker(selection: $avatarPickerItem, matching: .images) {
                    ProfileAvatarImage(data: avatarData, size: 62)
                        .overlay(alignment: .bottomTrailing) {
                            Image(systemName: "pencil.circle.fill")
                                .font(.system(size: 19, weight: .semibold))
                                .foregroundStyle(theme.seaBlue)
                                .background(theme.adaptiveWhite, in: Circle())
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("プロフィール写真を変更")

                VStack(alignment: .leading, spacing: 5) {
                    Text(verbatim: appState.profile.name)
                        .font(.system(size: 29, weight: .semibold, design: .rounded))
                }

                Spacer(minLength: 0)
            }

            if !appState.profile.bio.isEmpty {
                Text(verbatim: appState.profile.bio)
                    .font(.system(size: 14))
                    .foregroundStyle(theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button {
                path.append(.profile)
            } label: {
                Label(L10n.string("phase1.me.editProfile"), systemImage: "pencil")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(theme.text)
                    .frame(maxWidth: .infinity, minHeight: 42)
                    .background(theme.adaptiveWhite.opacity(0.68), in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.adaptiveWhite.opacity(0.58), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(Color.white.opacity(0.76)))
    }

    private var settingsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L10n.key("phase1.me.settings"))
                .font(.system(size: 19, weight: .semibold, design: .rounded))
                .foregroundStyle(theme.text.opacity(0.82))

            VStack(spacing: 0) {
                settingRow("phase1.me.world", "globe.asia.australia") {
                    path.removeAll()
                }
                divider
                settingRow("phase1.me.personalization", "paintpalette") {
                    path.append(.meSetting("personalization"))
                }
                divider
                settingRowText("世界のスタイル", "globe") {
                    path.append(.meSetting("worldStyle"))
                }
                divider
                settingRowText("島を管理", "square.grid.2x2") {
                    path.append(.meSetting("islands"))
                }
                divider
                settingRow("phase1.me.notifications", "bell") {
                    path.append(.meSetting("notifications"))
                }
                divider
                settingRow("phase1.me.language", "globe") {
                    path.append(.meSetting("language"))
                }
                divider
                settingRow("phase1.me.about", "info.circle") {
                    path.append(.meSetting("about"))
                }
                #if EXHIBITION
                divider
                NavigationLink { List { DemoControlsView() }.navigationTitle("展示用設定") } label: {
                    Label("展示用設定", systemImage: "sparkles")
                        .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                        .padding(.horizontal, 18)
                }
                #elseif DEBUG
                divider
                NavigationLink {
                    AIDiagnosticsView()
                } label: {
                    Label("AI Debug", systemImage: "stethoscope")
                        .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
                        .padding(.horizontal, 18)
                }
                #endif
            }
            .padding(.vertical, 4)
            .background(theme.adaptiveWhite.opacity(0.48), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(theme.line))
        }
    }

    private func settingRow(_ key: String, _ icon: String, action: @escaping () -> Void) -> some View {
        settingRowText(L10n.string(key), icon, action: action)
    }

    private func settingRowText(_ title: String, _ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(theme.text.opacity(0.66))
                    .frame(width: 32, height: 32)
                    .background(theme.softBlue.opacity(0.34), in: Circle())
                Text(verbatim: title)
                    .font(.system(size: 15, weight: .semibold))
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(theme.secondaryText.opacity(0.64))
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var divider: some View {
        Rectangle()
            .fill(theme.line.opacity(0.7))
            .frame(height: 1)
            .padding(.leading, 59)
    }

    private func loadAvatar(from item: PhotosPickerItem?) {
        guard let item else { return }
        Task {
            guard let data = try? await item.loadTransferable(type: Data.self) else { return }
            await MainActor.run {
                appState.updateAvatar(data: data)
                avatarPickerItem = nil
            }
        }
    }
}

#if DEBUG
private struct AIDiagnosticsView: View {
    @ObservedObject private var diagnostics = AIDiagnostics.shared
    @EnvironmentObject private var appState: GrowAppState
    @State private var runningComparison = false
    var body: some View {
        List {
            DemoControlsView()
            Section("AIタスク隔離（Debugのみ）") {
                Toggle("World・Home・Morning・手紙のAI生成を停止", isOn: $diagnostics.disableBackgroundGeneration)
                Text("MimoとQuick Recordの検証用です。手紙のAI生成も停止します。起動中のみ有効です。")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("Foundation Models 対照テスト") {
                Text("同じテスト文を最小構成、旧Mimo、新Mimoで比較します。旧・新Mimoには現在の会話やプロフィールなどが含まれます。結果はメモリのみで、アプリ終了時に消えます。")
                    .font(.caption).foregroundStyle(.secondary)
                Button(runningComparison ? "比較中…" : "対照テストを実行") {
                    runningComparison = true
                    Task {
                        await GrowthOrganizer.runMimoComparison(profile: appState.profile, world: appState.world)
                        runningComparison = false
                    }
                }
                .disabled(runningComparison)
                Button("指定された5ターンの会話テスト") {
                    runningComparison = true
                    Task {
                        await GrowthOrganizer.runMimoMultiTurnTest(profile: appState.profile)
                        runningComparison = false
                    }
                }
                .disabled(runningComparison)
                ForEach(diagnostics.mimoComparison) { result in
                    DisclosureGroup(result.label) {
                        Text("原始出力").font(.caption.weight(.bold))
                        Text(verbatim: result.rawOutput ?? "生成できませんでした: \(result.error?.rawValue ?? "unknown")").textSelection(.enabled)
                        if let cleaned = result.cleanedOutput {
                            Text("清理・校验後").font(.caption.weight(.bold))
                            Text(verbatim: cleaned).textSelection(.enabled)
                        }
                        DisclosureGroup("Instructions・Prompt・会話構造") {
                            Text("Instructions").font(.caption.weight(.bold))
                            Text(verbatim: result.instructions).textSelection(.enabled)
                            Text("Prompt").font(.caption.weight(.bold))
                            Text(verbatim: result.prompt).textSelection(.enabled)
                            if !result.history.isEmpty { Text("過去の会話（ロール別）").font(.caption.weight(.bold)); Text(verbatim: result.history).textSelection(.enabled) }
                        }
                    }
                }
                if !diagnostics.mimoComparison.isEmpty { Button("対照結果を消去") { diagnostics.clearMimoComparison() } }
            }
            Section("Mimoの出力（Debugのみ）") {
                Toggle("次の応答を1回だけ表示", isOn: Binding(
                    get: { diagnostics.captureNextMimoOutput },
                    set: { diagnostics.setCaptureNextMimoOutput($0) }
                ))
                Text("会話に関する個人情報が含まれる場合があります。出力は端末のメモリにのみ保持され、アプリを終了すると消えます。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let output = diagnostics.capturedMimoOutput {
                    Text(verbatim: output.isEmpty ? "（空の応答）" : output)
                        .font(.caption)
                        .textSelection(.enabled)
                    Button("表示した出力を消去") { diagnostics.clearCapturedMimoOutput() }
                }
            }
            if diagnostics.entries.isEmpty {
                Text("AIの実行履歴はまだありません。")
            }
            ForEach(diagnostics.entries) { entry in
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(entry.feature.rawValue) · \(entry.outcome.rawValue)").font(.headline)
                    Text("availability: \(entry.availability.rawValue) · fallback: \(entry.usedFallback ? "yes" : "no")")
                    Text("reason: \(entry.reason.rawValue) · validation: \(entry.validation.rawValue)")
                    if entry.validationDetail != .none { Text("validation detail: \(entry.validationDetail.rawValue)") }
                    Text("\(entry.latencyMilliseconds) ms · \(entry.date.formatted(date: .omitted, time: .standard))")
                    Text("queue: \(entry.queueMilliseconds) ms · inference: \(entry.inferenceMilliseconds) ms · validation: \(entry.validationMilliseconds) ms")
                    if let context = entry.context {
                        Text("stage: \(context.stage) · attempt: \(context.attempt) · part: \(context.chunk)/\(context.chunks)")
                        Text("tokens (\(context.measured ? "SDK" : "estimate")): instructions \(context.instructionTokens), prompt \(context.promptTokens), schema \(context.schemaTokens), reserve \(context.outputReserve)")
                        Text("previous input estimate: \(context.legacyTokens) · islands: \(context.islandCount), skills: \(context.skillCount), session history: \(context.historyEntries)")
                    }
                }
                .font(.caption)
                .textSelection(.enabled)
            }
        }
        .navigationTitle("AI Debug")

    }
}
#endif
#if DEBUG || EXHIBITION
private struct DemoControlsView: View {
    @EnvironmentObject private var appState: GrowAppState
    @State private var demoChoice = DemoScenario.growingWorld
    @State private var demoBusy = false
    @State private var demoError: String?
    @State private var demoConfirmation: DemoAction?

    private enum DemoAction: String, Identifiable {
        case reset, resetAll, exit
        var id: String { rawValue }
    }

    private var demoMilestoneCount: Int {
        appState.world.domains.reduce(0) { total, domain in
            let energy = max(appState.world.energyState(for: domain.id).lifetimeEnergy, appState.world.rewardFloors?[domain.id] ?? 0)
            return total + IslandReward.all.filter { $0.threshold <= energy }.count
        }
    }

    private func performDemo(_ action: @escaping () throws -> Void) {
        demoBusy = true
        Task { @MainActor in
            await Task.yield()
            do { try action() } catch { demoError = error.localizedDescription }
            demoBusy = false
        }
    }

    var body: some View {
            Section("デモモード") {
                #if !EXHIBITION
                Toggle("デモモード", isOn: Binding(
                    get: { appState.isDemoMode },
                    set: { enabled in
                        if enabled { performDemo { try appState.switchDataContext(to: demoChoice) } }
                        else { demoConfirmation = .exit }
                    }
                ))
                #endif
                Text("現在のモード：\(appState.demoScenario?.title ?? "通常")")
                Picker("デモシナリオ", selection: $demoChoice) {
                    ForEach(DemoScenario.allCases) { scenario in Text(scenario.title).tag(scenario) }
                }
                .accessibilityIdentifier("demo.scenario")
                Text(demoChoice.description).font(.caption).foregroundStyle(.secondary)
                if let input = demoChoice.suggestedInput {
                    Text("おすすめの操作：\(input)").font(.caption).textSelection(.enabled)
                }
                Button("このシナリオを読み込む") {
                    performDemo { try appState.switchDataContext(to: demoChoice) }
                }
                if appState.isDemoMode {
                    Button("現在のシナリオをリセット") { demoConfirmation = .reset }
                    #if !EXHIBITION
                    Button("通常モードに戻る") { demoConfirmation = .exit }
                    Text("島：\(appState.world.domains.count)")
                    ForEach(appState.world.orderedDomains) { domain in
                        Text("\(domain.name)  Lv.\(appState.world.energyState(for: domain.id).level)")
                    }
                    Text("足跡：\(appState.world.evidence.count)　Skill：\(appState.world.skills.count)")
                        .accessibilityIdentifier("demo.counts")
                    Text("Milestone：\(demoMilestoneCount)")
                    Text("Mimo：\(ReflectionChatStore.all().count)　手紙：\(appState.savedLetters.count)")
                    if let first = appState.world.evidence.map(\.date).min(), let last = appState.world.evidence.map(\.date).max() {
                        Text("期間：\(first.formatted(date: .abbreviated, time: .omitted)) 〜 \(last.formatted(date: .abbreviated, time: .omitted))")
                    }
                #endif
                }
                #if !EXHIBITION
                Button("すべてのデモデータを初期化", role: .destructive) { demoConfirmation = .resetAll }
                #endif
                if demoBusy { ProgressView("データを準備中…") }
            }
            .disabled(demoBusy)
        .confirmationDialog("デモデータの操作", isPresented: Binding(get: { demoConfirmation != nil }, set: { if !$0 { demoConfirmation = nil } }), titleVisibility: .visible, presenting: demoConfirmation) { action in
            switch action {
            case .reset:
                Button("このシナリオを初期状態に戻す", role: .destructive) {
                    if let current = appState.demoScenario { performDemo { try appState.switchDataContext(to: current, reset: true) } }
                }
            case .resetAll:
                Button("すべてのデモデータを削除", role: .destructive) { performDemo { try appState.resetAllDemoData() } }
            case .exit:
                Button("通常モードに戻る") { performDemo { try appState.switchDataContext(to: nil) } }
            }
        } message: { _ in Text("通常モードのデータは変更されません。") }
        .alert("デモデータを読み込めませんでした", isPresented: Binding(get: { demoError != nil }, set: { if !$0 { demoError = nil } })) {
            Button("閉じる", role: .cancel) { demoError = nil }
        } message: { Text(demoError ?? "") }
        .onAppear { if let active = appState.demoScenario { demoChoice = active } }
    }
}

#endif

struct ProfileAvatarImage: View {
    @Environment(\.growTheme) private var theme
    let data: Data?
    var size: CGFloat

    var body: some View {
        Group {
            if let data, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "person.fill")
                    .font(.system(size: size * 0.42, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.92))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(theme.primary)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(Circle().stroke(Color.white.opacity(0.86), lineWidth: 2))
        .shadow(color: theme.seaBlue.opacity(0.14), radius: 7, y: 3)
    }
}

struct ProfileEditorView: View {
    @Environment(\.growTheme) private var theme
    @EnvironmentObject private var appState: GrowAppState
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var bio = ""
    @State private var age = ""
    @State private var gender = ""
    @State private var interests = ""
    @State private var occupation = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(L10n.key("phase1.profile.title"))
                    .font(.system(size: 28, weight: .semibold, design: .rounded))
                Text(L10n.key("phase1.profile.subtitle"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                labeledField("phase1.profile.name", text: $name)
                labeledField("phase1.profile.bio", text: $bio)
                labeledField(title: "年齢", placeholder: "例：28", text: $age, keyboardType: .numberPad)
                labeledField(title: "性別", placeholder: "答えたくない場合は空欄のままで大丈夫です", text: $gender)
                labeledField(title: "興味・関心", placeholder: "例：写真、ランニング、読書", text: $interests)
                labeledField(title: "いまの仕事", placeholder: "例：デザイナー", text: $occupation)
                GrowButton(titleKey: "phase1.save", icon: "checkmark") {
                    appState.updateProfile(
                        name: name,
                        bio: bio,
                        age: age,
                        gender: gender,
                        interests: interests,
                        occupation: occupation
                    )
                    dismiss()
                }
            }
            .padding(22)
        }
        .foregroundStyle(theme.text)
        .background { GrowSeaBackground() }
        .toolbar(.visible, for: .navigationBar)
        .navigationTitle(L10n.string("phase1.profile.title"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            name = appState.profile.name
            bio = appState.profile.bio
            age = appState.profile.age.map { String($0) } ?? ""
            gender = appState.profile.gender ?? ""
            interests = appState.profile.interests ?? ""
            occupation = appState.profile.occupation ?? ""
        }
    }

    private func labeledField(_ key: String, text: Binding<String>) -> some View {
        labeledField(title: L10n.string(key), placeholder: L10n.string(key), text: text)
    }

    private func labeledField(
        title: String,
        placeholder: String,
        text: Binding<String>,
        keyboardType: UIKeyboardType = .default
    ) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(verbatim: title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            TextField(placeholder, text: text, axis: .vertical)
                .lineLimit(1...5)
                .keyboardType(keyboardType)
                .padding(14)
                .background(theme.adaptiveWhite.opacity(0.82), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
    }
}

struct MeSettingDetailView: View {
    @EnvironmentObject private var appState: GrowAppState
    let kind: String

    @ViewBuilder
    var body: some View {
        switch kind {
        case "personalization":
            PersonalizationSettingsView()
        case "notifications":
            NotificationSettingsView()
        case "language":
            LanguageSettingsView()
        case "islands":
            IslandManagementSettingsView()
        case "worldStyle":
            WorldVisualStyleSettingsView()
        default:
            AboutGrowView()
        }
    }
}

private struct WorldVisualStyleSettingsView: View {
    @EnvironmentObject private var appState: GrowAppState
    @Environment(\.growTheme) private var theme
    @AppStorage(WorldVisualStyle.storageKey) private var styleValue = WorldVisualStyle.island.rawValue

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ForEach(WorldVisualStyle.allCases) { style in
                    Button {
                        // Xcode launch arguments are a volatile defaults domain and otherwise
                        // mask later user choices until the app is restarted.
                        WorldVisualStyle.clearLaunchOverride()
                        styleValue = style.rawValue
                    } label: {
                        VStack(alignment: .leading, spacing: 9) {
                            WorldStylePreview(style: style, world: appState.world)
                                .frame(height: 146).clipShape(RoundedRectangle(cornerRadius: 14))
                            HStack {
                                Text(verbatim: style.title).font(.system(size: 16, weight: .semibold, design: .rounded))
                                Spacer()
                                if WorldVisualStyle.resolve(styleValue) == style {
                                    Image(systemName: "checkmark.circle.fill").foregroundStyle(theme.accent)
                                }
                            }
                        }
                        .padding(12)
                        .background(theme.surface.opacity(theme.isConstellation ? 1 : 0.7), in: RoundedRectangle(cornerRadius: 20))
                        .overlay(RoundedRectangle(cornerRadius: 20).stroke(WorldVisualStyle.resolve(styleValue) == style ? theme.accent.opacity(0.7) : theme.border, lineWidth: 1))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("world.style.\(style.rawValue)")
                    .accessibilityAddTraits(WorldVisualStyle.resolve(styleValue) == style ? .isSelected : [])
                }
                Text("スタイルを変えても、記録や成長、会話、手紙はそのまま引き継がれます。")
                    .font(.system(size: 12)).foregroundStyle(theme.secondaryText).fixedSize(horizontal: false, vertical: true)
            }
            .padding(GrowMetrics.pagePadding)
        }
        .background { GrowSeaBackground() }
        .foregroundStyle(theme.text)
        .navigationTitle("世界のスタイル")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct WorldStylePreview: View {
    let style: WorldVisualStyle
    let world: GrowthWorld
    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            ZStack {
                if style == .constellation {
                    ConstellationBackground()
                    ConstellationWorldView(world: world, greeting: "", active: false, entering: false, onMimo: {}, onIsland: { _ in })
                } else {
                    BundlePNGImage(name: "growth_home_sea_bg").scaledToFill().frame(width: size.width, height: size.height).clipped()
                    ForEach(Array(world.orderedDomains.prefix(6).enumerated()), id: \.element.id) { index, domain in
                        let spots: [(CGFloat, CGFloat)] = [(0.5,0.18),(0.80,0.32),(0.80,0.68),(0.5,0.83),(0.20,0.68),(0.20,0.32)]
                        BundlePNGImage(name: world.energyState(for: domain.id).islandImageName)
                            .scaledToFit().frame(width: 40, height: 34).position(x: size.width * spots[index].0, y: size.height * spots[index].1)
                    }
                    Image(systemName: "sparkles").foregroundStyle(Color(red: 0.33, green: 0.62, blue: 0.78)).font(.system(size: 22))
                }
            }.frame(width: size.width, height: size.height).clipped().allowsHitTesting(false)
        }.environment(\.growTheme, GrowTheme(style: style)).accessibilityHidden(true)
    }
}

private struct IslandManagementSettingsView: View {
    @Environment(\.growTheme) private var theme
    @EnvironmentObject private var appState: GrowAppState
    @State private var editingDomain: GrowthDomain?
    @State private var showsNewIsland = false
    @State private var deletingDomain: GrowthDomain?
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("島を管理")
                    .font(.system(size: 27, weight: .semibold, design: .rounded))
                Text("名前や風景を整えたり、不要になった島をここで管理できます。")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.secondaryText)

                Button { showsNewIsland = true } label: {
                    Label("島を追加", systemImage: "plus.circle.fill")
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .frame(maxWidth: .infinity, minHeight: 46)
                        .background(theme.adaptiveWhite.opacity(0.68), in: Capsule())
                }
                .buttonStyle(.plain)
                .disabled(appState.world.domains.count >= GrowthWorld.islandLimit)
                if appState.world.domains.count >= GrowthWorld.islandLimit {
                    Text("島は最大\(GrowthWorld.islandLimit)個まで作成できます。")
                        .font(.caption).foregroundStyle(theme.secondaryText)
                }
                VStack(spacing: 10) {
                    ForEach(appState.world.orderedDomains) { domain in
                        HStack(spacing: 12) {
                            Image(systemName: domain.islandStyle.icon)
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(theme.primary)
                                .frame(width: 40, height: 40)
                                .background(theme.adaptiveWhite.opacity(0.66), in: Circle())

                            Text(verbatim: domain.name)
                                .font(.system(size: 16, weight: .semibold, design: .rounded))
                            Spacer(minLength: 0)

                            Button {
                                editingDomain = domain
                            } label: {
                                Image(systemName: "pencil")
                                    .font(.system(size: 14, weight: .semibold))
                                    .frame(width: 36, height: 36)
                                    .background(theme.adaptiveWhite.opacity(0.62), in: Circle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(domain.name)を編集")

                            Button(role: .destructive) {
                                deletingDomain = domain
                            } label: {
                                Image(systemName: "trash")
                                    .font(.system(size: 13, weight: .semibold))
                                    .frame(width: 36, height: 36)
                                    .background(theme.adaptiveWhite.opacity(0.62), in: Circle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("\(domain.name)を削除")
                        }
                        .padding(13)
                        .background(theme.adaptiveWhite.opacity(0.48), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                }
            }
            .padding(22)
            .padding(.bottom, 80)
        }
        .foregroundStyle(theme.text)
        .background { GrowSeaBackground() }
        .navigationTitle("島を管理")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $editingDomain) { domain in
            IslandEditor(domain: domain)
        }
        .sheet(isPresented: $showsNewIsland) { IslandEditor() }
        .confirmationDialog(
            L10n.string("phase1.island.deleteQuestion"),
            isPresented: Binding(
                get: { deletingDomain != nil },
                set: { if !$0 { deletingDomain = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button(L10n.string("phase1.island.delete"), role: .destructive) {
                guard let domain = deletingDomain else { return }
                do {
                    try appState.deleteDomain(id: domain.id)
                } catch {
                    errorMessage = growthErrorMessage(error)
                }
                deletingDomain = nil
            }
        } message: {
            Text(L10n.key("phase1.island.deleteWarning"))
        }
        .alert(L10n.string("phase1.error.title"), isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button(L10n.string("phase1.done"), role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }
}

private struct PersonalizationSettingsView: View {
    @Environment(\.growTheme) private var theme
    @EnvironmentObject private var appState: GrowAppState
    @State private var style: IslandStyle = .generic

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(L10n.key("phase1.personalization.title"))
                    .font(.system(size: 28, weight: .semibold, design: .rounded))
                Text(L10n.key("phase1.personalization.subtitle"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Picker(L10n.string("phase1.personalization.defaultStyle"), selection: $style) {
                    ForEach(IslandStyle.allCases) { candidate in
                        Text(L10n.key(candidate.titleKey)).tag(candidate)
                    }
                }
                .pickerStyle(.inline)
                .padding(14)
                .background(theme.adaptiveWhite.opacity(0.64), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            .padding(22)
        }
        .foregroundStyle(theme.text)
        .background { GrowSeaBackground() }
        .navigationTitle(L10n.string("phase1.personalization.title"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { style = appState.profile.defaultIslandStyle }
        .onChange(of: style) { _, value in appState.updatePersonalization(defaultIslandStyle: value) }
    }
}

private struct NotificationSettingsView: View {
    @Environment(\.growTheme) private var theme
    @EnvironmentObject private var appState: GrowAppState
    @State private var todayOneGoal = ""

    var body: some View {
        Form {
            Toggle(L10n.string("phase1.notifications.daily"), isOn: Binding(
                get: { appState.profile.dailyPromptEnabled },
                set: { appState.setDailyPromptEnabled($0) }
            ))

            Section("今日のひとつ") {
                TextField("例：web designを1時間勉強", text: $todayOneGoal)
                    .textInputAutocapitalization(.never)
                    .onSubmit { appState.setTodayOneGoal(todayOneGoal) }
                Text("設定すると、毎朝8:00ごろの通知と最初の声かけに表示されます。")
                    .font(.footnote)
                    .foregroundStyle(theme.secondaryText)
            }
        }
        .scrollContentBackground(.hidden)
        .background { GrowSeaBackground() }
        .foregroundStyle(theme.text)
        .navigationTitle(L10n.string("phase1.me.notifications"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { todayOneGoal = appState.profile.todayOneGoal ?? "" }
        .onChange(of: todayOneGoal) { _, value in
            appState.setTodayOneGoal(value)
        }
    }
}

private struct LanguageSettingsView: View {
    @Environment(\.growTheme) private var theme
    @EnvironmentObject private var appState: GrowAppState

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("AIの出力言語")
                    .font(.system(size: 28, weight: .semibold, design: .rounded))
                Text("「入力に合わせる」を選ぶと、記録や会話の言語を見て、AIも同じ言語で整理・返信します。短すぎる入力など、言語を判断しにくいときは日本語を使います。")
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(spacing: 9) {
                    ForEach(AIOutputLanguage.allCases) { language in
                        Button {
                            appState.setAIOutputLanguage(language)
                        } label: {
                            HStack(spacing: 13) {
                                Image(systemName: appState.profile.aiOutputLanguage == language ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 20, weight: .semibold))
                                    .foregroundStyle(appState.profile.aiOutputLanguage == language ? theme.seaBlue : theme.secondaryText.opacity(0.56))
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(verbatim: language.title)
                                        .font(.system(size: 16, weight: .bold, design: .rounded))
                                        .foregroundStyle(theme.text)
                                    Text(verbatim: language.detail)
                                        .font(.system(size: 12, weight: .medium, design: .rounded))
                                        .foregroundStyle(theme.secondaryText)
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(16)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                appState.profile.aiOutputLanguage == language
                                    ? theme.softBlue.opacity(0.52)
                                    : Color.white.opacity(0.52),
                                in: RoundedRectangle(cornerRadius: 19, style: .continuous)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 19, style: .continuous)
                                    .stroke(
                                        appState.profile.aiOutputLanguage == language
                                            ? theme.seaBlue.opacity(0.38)
                                            : theme.line
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(appState.profile.aiOutputLanguage == language ? .isSelected : [])
                    }
                }
            }
            .padding(22)
            .padding(.bottom, 70)
        }
        .background { GrowSeaBackground() }
        .foregroundStyle(theme.text)
        .navigationTitle("AIの出力言語")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct AboutGrowView: View {
    @Environment(\.growTheme) private var theme
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Image(systemName: "leaf")
                .font(.system(size: 26))
                .foregroundStyle(theme.primary)
            Text(L10n.key("phase1.about.title"))
                .font(.title2.weight(.semibold))
            Text(L10n.key("phase1.about.body"))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
        }
        .padding(22)
        .foregroundStyle(theme.text)
        .background { GrowSeaBackground() }
        .navigationTitle(L10n.string("phase1.me.about"))
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview("Settings") {
    GrowPreviewHost { path in
        MeView(path: path)
    }
}

#Preview("Edit profile") {
    GrowPreviewHost { _ in
        ProfileEditorView()
    }
}

#Preview("AI output language") {
    GrowPreviewHost { _ in
        MeSettingDetailView(kind: "language")
    }
}
