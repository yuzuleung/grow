import SwiftUI
import UIKit
import UserNotifications

/// Keeps the 8:00 reminder visible even when Grow happens to be open. The
/// content itself remains entirely local and is scheduled by GrowAppState.
final class GrowNotificationDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }
}

@main
struct GrowApp: App {
    @UIApplicationDelegateAdaptor(GrowNotificationDelegate.self) private var notificationDelegate
    @StateObject private var appState = GrowAppState()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .environment(\.locale, GrowLocale.presentation)
        }
    }
}

struct ContentView: View {
    @EnvironmentObject private var appState: GrowAppState
    @Environment(\.scenePhase) private var scenePhase
    @State private var path: [GrowRoute] = []
    @State private var didFinishStarterOnboarding = false
    @State private var confirmsDiscardForReload = false
    @AppStorage(WorldVisualStyle.storageKey) private var styleValue = WorldVisualStyle.island.rawValue

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if appState.shouldShowStarterOnboarding && !didFinishStarterOnboarding {
                    if appState.shouldShowFirstUsePersonalization {
                        FirstUsePersonalizationOnboardingView()
                    } else {
                        StarterIslandsOnboardingView {
                            didFinishStarterOnboarding = true
                            path.removeAll()
                        }
                    }
                } else {
                    WorldView(path: $path)
                        .toolbar(.hidden, for: .navigationBar)
                }
            }
            .growNavigationDestinations(path: $path)
        }
        .id(appState.dataContextRevision)
        .overlay(alignment: .topLeading) {
            if appState.isDemoMode {
                Text("DEMO").font(.caption2.weight(.bold)).foregroundStyle(.white)
                    .padding(.horizontal, 7).padding(.vertical, 3)
                    .background(Color.blue.opacity(0.8), in: Capsule())
                    .padding(.leading, 8).padding(.top, 4).allowsHitTesting(false)
            }
        }
        #if DEBUG
        .overlay(alignment: .bottomTrailing) {
            if Bundle.main.bundleIdentifier == "com.yuzu.Grow.uitest", ProcessInfo.processInfo.environment["GROW_UI_RECOVERY"] != nil {
                VStack {
                    Text(appState.recoveryTestSnapshot).accessibilityIdentifier("uitest.recovery.snapshot")
                    Button("fixture.retry") { appState.storageError = "再読み込みしてください。" }
                    Button("fixture.repair") { appState.repairRecoveryTestFixture() }
                    if ProcessInfo.processInfo.environment["GROW_UI_RECOVERY"] == "1" {
                        Button("fixture.save") { appState.updateProfile(name: "再保存した名前", bio: "") }
                    }
                    if ProcessInfo.processInfo.environment["GROW_UI_RECOVERY"] == "letter" {
                        Button("fixture.saveLetter") { appState.saveRecoveryTestLetter("再保存した手紙", day: 2) }
                    }
                    if ["letter", "chat"].contains(ProcessInfo.processInfo.environment["GROW_UI_RECOVERY"] ?? "") {
                        Button("fixture.demo") { appState.switchRecoveryTestContext(true) }
                        Button("fixture.normal") { appState.switchRecoveryTestContext(false) }
                    }
                }.font(.caption)
            }
        }
        .overlay(alignment: .bottomLeading) {
            if Bundle.main.bundleIdentifier == "com.yuzu.Grow.uitest", ProcessInfo.processInfo.environment["GROW_UI_AI"] != nil {
                let records = appState.world.evidence.filter { $0.id.hasPrefix("uitest.mock.") }.sorted { $0.id < $1.id }
                let identities = records.map { "\($0.id):\(appState.world.skill(id: $0.skillId)?.name ?? "missing"):\($0.title):photos=\($0.attachmentIDs?.count ?? 0)" }.joined(separator: "|")
                let newerMessages = ReflectionChatStore.all().flatMap(\.messages).filter { $0.text == "new message after exit" }.count
                let photoRefs = records.reduce(0) { $0 + ($1.attachmentIDs?.count ?? 0) }
                Text(verbatim: "count=\(appState.world.evidence.count);mock=\(records.count);chatNew=\(newerMessages);\(identities);photoRefs=\(photoRefs)")
                    .font(.system(size: 1)).opacity(0.01)
                    .accessibilityIdentifier("uitest.world.snapshot")
                    .allowsHitTesting(false)
            }
        }
        .overlay(alignment: .bottomLeading) {
            if Bundle.main.bundleIdentifier == "com.yuzu.Grow.uitest", ProcessInfo.processInfo.environment["GROW_UI_PHOTO"] == "1",
               let item = appState.world.evidence.first(where: { !($0.attachmentIDs ?? []).isEmpty }),
               let skill = appState.world.skill(id: item.skillId) {
                Text(verbatim: "\(item.id)|\(skill.name)").font(.system(size: 1)).opacity(0.01)
                    .accessibilityIdentifier("uitest.photo.identity").allowsHitTesting(false)
            }
        }
        #endif
        .tint(GrowTheme(style: WorldVisualStyle.resolve(styleValue)).primary)
        .environment(\.growTheme, GrowTheme(style: WorldVisualStyle.resolve(styleValue)))
        .preferredColorScheme(WorldVisualStyle.resolve(styleValue) == .constellation ? .dark : nil)
        .onChange(of: appState.dataContextRevision) { _, _ in
            path.removeAll()
            didFinishStarterOnboarding = false
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active || phase == .background {
                appState.refreshMorningReminder()
            }
        }
        .background { GrowSeaBackground() }
        .alert(L10n.string("phase1.error.title"), isPresented: Binding(
            get: { appState.storageError != nil },
            set: { if !$0 { appState.storageError = nil } }
        )) {
            if appState.canRetryProtectedData {
                Button("再読み込み") {
                    DispatchQueue.main.async {
                        if appState.hasProtectedUnsavedChanges { confirmsDiscardForReload = true }
                        else { appState.retryProtectedData() }
                    }
                }
            }
            Button(L10n.string("phase1.done"), role: .cancel) {}
        } message: {
            Text(appState.storageError ?? "")
        }
        .alert("未保存の変更を破棄しますか？", isPresented: $confirmsDiscardForReload) {
            Button("キャンセル", role: .cancel) {}
            Button("変更を破棄して再読み込み", role: .destructive) {
                appState.retryProtectedData(discardUnsavedChanges: true)
            }
        } message: {
            Text("再読み込みに成功すると、未保存の変更は失われます。元の保存データは変更されません。")
        }
    }
}

private struct FirstUsePersonalizationOnboardingView: View {
    @Environment(\.growTheme) private var theme
    private enum Step {
        case nickname
        case purpose
    }

    @EnvironmentObject private var appState: GrowAppState
    @FocusState private var nicknameFocused: Bool
    @State private var step: Step = .nickname
    @State private var nickname = ""
    @State private var selectedPurposes: Set<GrowPurpose> = []

    private var trimmedNickname: String {
        nickname.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        ZStack {
            GrowSeaBackground()

            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text(step == .nickname ? "1 / 3" : "2 / 3")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(theme.secondaryText)
                    Spacer()
                }
                .padding(.bottom, 28)

                switch step {
                case .nickname:
                    nicknameStep
                case .purpose:
                    purposeStep
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 34)
            .padding(.bottom, 28)
            .frame(maxWidth: 520, maxHeight: .infinity, alignment: .topLeading)
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            nicknameFocused = true
        }
    }

    private var nicknameStep: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("はじめまして")
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundStyle(theme.text)

            Text("なんと呼べばいい？")
                .font(.system(size: 20, weight: .semibold, design: .rounded))
                .foregroundStyle(theme.text.opacity(0.84))

            TextField("ニックネーム", text: $nickname)
                .font(.system(size: 18, weight: .medium, design: .rounded))
                .focused($nicknameFocused)
                .submitLabel(.next)
                .onSubmit(showPurposeStep)
                .padding(.horizontal, 17)
                .frame(height: 56)
                .background(Color.white.opacity(0.78), in: RoundedRectangle(cornerRadius: 19, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 19, style: .continuous).stroke(theme.lineBlue, lineWidth: 1))

            Text("この名前は、あなたの世界の中だけで使います。")
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(theme.secondaryText)

            Spacer(minLength: 0)

            Button(action: showPurposeStep) {
                Label("つぎへ", systemImage: "arrow.right")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(
                        trimmedNickname.isEmpty ? theme.primary.opacity(0.34) : theme.primary,
                        in: Capsule()
                    )
            }
            .buttonStyle(.plain)
            .disabled(trimmedNickname.isEmpty)
        }
    }

    private var purposeStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Growで、何を見つけたい？")
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundStyle(theme.text)

            Text("いくつでも選べます。あとから変えられます。")
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(theme.secondaryText)

            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 10) {
                    ForEach(GrowPurpose.allCases) { purpose in
                        Button {
                            toggle(purpose)
                        } label: {
                            HStack(spacing: 12) {
                                Text(purpose.title)
                                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                                    .multilineTextAlignment(.leading)
                                Spacer(minLength: 8)
                                Image(systemName: selectedPurposes.contains(purpose) ? "checkmark.circle.fill" : "circle")
                                    .font(.system(size: 21, weight: .semibold))
                            }
                            .foregroundStyle(selectedPurposes.contains(purpose) ? theme.primary : theme.text.opacity(0.80))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                selectedPurposes.contains(purpose) ? theme.primary.opacity(0.15) : Color.white.opacity(0.64),
                                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .stroke(selectedPurposes.contains(purpose) ? theme.primary.opacity(0.58) : theme.line, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(selectedPurposes.contains(purpose) ? .isSelected : [])
                    }
                }
                .padding(.vertical, 2)
            }

            Button(action: finishPersonalization) {
                Label("世界を選ぶ", systemImage: "arrow.right")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(theme.primary, in: Capsule())
            }
            .buttonStyle(.plain)
        }
    }

    private func showPurposeStep() {
        guard !trimmedNickname.isEmpty else { return }
        nicknameFocused = false
        withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
            step = .purpose
        }
    }

    private func toggle(_ purpose: GrowPurpose) {
        if selectedPurposes.contains(purpose) {
            selectedPurposes.remove(purpose)
        } else {
            selectedPurposes.insert(purpose)
        }
    }

    private func finishPersonalization() {
        appState.completeFirstUsePersonalization(
            nickname: trimmedNickname,
            purposes: GrowPurpose.allCases.filter(selectedPurposes.contains)
        )
    }
}

struct StarterIslandSeed: Identifiable, Equatable {
    let id: String
    let name: String
    let style: IslandStyle
    let icon: String

    static let recommended: [StarterIslandSeed] = [
        StarterIslandSeed(id: "learning", name: "学び", style: .learning, icon: "book.closed"),
        StarterIslandSeed(id: "work", name: "仕事", style: .work, icon: "briefcase"),
        StarterIslandSeed(id: "health", name: "健康", style: .health, icon: "figure.run"),
        StarterIslandSeed(id: "mind", name: "こころ", style: .nature, icon: "heart.fill"),
        StarterIslandSeed(id: "hobby", name: "趣味", style: .studio, icon: "sparkles"),
        StarterIslandSeed(id: "creative", name: "創作", style: .creative, icon: "paintpalette"),
        StarterIslandSeed(id: "connection", name: "人とのつながり", style: .home, icon: "person.2.fill")
    ]

    static let defaultIDs: Set<String> = ["learning", "work", "health", "mind"]

    static func recommendedIDs(for purposes: [GrowPurpose]) -> Set<String> {
        guard !purposes.isEmpty else { return defaultIDs }

        var ids: [String] = []
        func include(_ id: String) {
            guard !ids.contains(id), ids.count < 4 else { return }
            ids.append(id)
        }

        for purpose in purposes {
            switch purpose {
            case .noticeGrowth:
                include("health")
                include("mind")
            case .regainConfidence:
                include("mind")
            case .preserveLearning:
                include("learning")
            case .reflectCareer:
                include("work")
            case .growHobbies:
                include("hobby")
                include("creative")
            case .keepGoing:
                include("health")
                include("learning")
            case .other:
                break
            }
        }

        // Keep the first World welcoming rather than sparse, while still
        // letting the selected purposes decide which islands come first.
        for fallback in ["learning", "health", "mind", "hobby", "work"] {
            include(fallback)
        }
        return Set(ids)
    }
}

struct StarterIslandsOnboardingView: View {
    @Environment(\.growTheme) private var theme
    @EnvironmentObject private var appState: GrowAppState
    @FocusState private var customFieldFocused: Bool

    let onComplete: () -> Void
    @State private var selectedIDs: Set<String>
    @State private var customName = ""
    @State private var showsCustomInput = false
    @State private var errorMessage: String?
    @State private var appliedPurposeRecommendations = false

    init(onComplete: @escaping () -> Void) {
        self.onComplete = onComplete
        _selectedIDs = State(initialValue: StarterIslandSeed.defaultIDs)
    }

    private var trimmedCustomName: String {
        customName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var selectedSeeds: [StarterIslandSeed] {
        var seeds = StarterIslandSeed.recommended.filter { selectedIDs.contains($0.id) }
        guard selectedIDs.contains("custom"), !trimmedCustomName.isEmpty else { return seeds }
        seeds.append(StarterIslandSeed(
            id: "custom",
            name: trimmedCustomName,
            style: IslandStyle.suggested(for: trimmedCustomName),
            icon: "plus"
        ))
        return seeds
    }

    private var hasDuplicateNames: Bool {
        var names: [String] = []
        for seed in selectedSeeds {
            guard !names.contains(where: { GrowthWorld.matches($0, seed.name) }) else { return true }
            names.append(seed.name)
        }
        return false
    }

    private var canStart: Bool {
        !selectedSeeds.isEmpty && !hasDuplicateNames
    }

    var body: some View {
        ZStack {
            GrowSeaBackground()

            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 9) {
                        HStack(spacing: 8) {
                            Image(systemName: "sparkles")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(theme.primary)
                            Text("はじめの一歩")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(theme.secondaryText)
                        }

                        Text("あなたの世界に、まず何を置きたい？")
                            .font(.system(size: 29, weight: .bold, design: .rounded))
                            .foregroundStyle(theme.text)
                            .fixedSize(horizontal: false, vertical: true)

                        Text("気になる島を選ぶと、すぐにあなたの World が始まります。")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(theme.text.opacity(0.72))
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    LazyVGrid(columns: [
                        GridItem(.flexible(), spacing: 12),
                        GridItem(.flexible(), spacing: 12)
                    ], spacing: 12) {
                        ForEach(StarterIslandSeed.recommended) { seed in
                            StarterIslandChoiceTile(
                                seed: seed,
                                isSelected: selectedIDs.contains(seed.id)
                            ) {
                                toggle(seed.id)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Button {
                            showsCustomInput.toggle()
                            if showsCustomInput {
                                selectedIDs.insert("custom")
                                DispatchQueue.main.async {
                                    customFieldFocused = true
                                }
                            } else {
                                selectedIDs.remove("custom")
                                customFieldFocused = false
                            }
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "plus.circle.fill")
                                    .font(.system(size: 21, weight: .semibold))
                                Text("自分でつくる")
                                    .font(.system(size: 16, weight: .semibold))
                                Spacer()
                                Image(systemName: showsCustomInput ? "chevron.up" : "chevron.down")
                                    .font(.system(size: 12, weight: .bold))
                            }
                            .foregroundStyle(theme.text)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 15)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.white.opacity(0.66), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .stroke(showsCustomInput ? theme.primary.opacity(0.7) : theme.line, lineWidth: 1.2)
                            }
                        }
                        .buttonStyle(.plain)

                        if showsCustomInput {
                            HStack(spacing: 10) {
                                Image(systemName: "pencil.line")
                                    .foregroundStyle(theme.secondaryText)
                                TextField("島の名前", text: $customName)
                                    .focused($customFieldFocused)
                                    .textInputAutocapitalization(.never)
                                    .submitLabel(.done)
                                    .onChange(of: customName) { _, value in
                                        if value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                            selectedIDs.remove("custom")
                                        } else {
                                            selectedIDs.insert("custom")
                                        }
                                    }
                            }
                            .font(.system(size: 16, weight: .medium))
                            .foregroundStyle(theme.text)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 13)
                            .background(Color.white.opacity(0.78), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                    }

                    if !selectedSeeds.isEmpty {
                        Text("\(selectedSeeds.count)つの島からはじめます")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(theme.secondaryText)
                    } else {
                        Text("島を1つ以上選んでください")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(theme.secondaryText)
                    }

                    if hasDuplicateNames {
                        Text("同じ名前の島は選べません")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Color.red.opacity(0.78))
                    }

                    Button(action: startWorld) {
                        HStack(spacing: 8) {
                            Text("この世界ではじめる")
                            Image(systemName: "arrow.right")
                                .font(.system(size: 14, weight: .bold))
                        }
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .background(canStart ? theme.primary : theme.primary.opacity(0.35), in: Capsule())
                    }
                    .disabled(!canStart)
                    .buttonStyle(.plain)

                    Text("島はあとから「＋ Island」でいつでも増やせます。")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(theme.text.opacity(0.60))
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.bottom, 12)
                }
                .padding(.horizontal, 20)
                .padding(.top, 24)
                .padding(.bottom, 24)
            }
            .scrollIndicators(.hidden)
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            guard !appliedPurposeRecommendations else { return }
            selectedIDs = StarterIslandSeed.recommendedIDs(for: appState.profile.purposes)
            appliedPurposeRecommendations = true
        }
        .alert("島を作成できませんでした", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("閉じる", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "もう一度お試しください。")
        }
    }

    private func toggle(_ id: String) {
        if selectedIDs.contains(id) {
            guard selectedSeeds.count > 1 else { return }
            selectedIDs.remove(id)
        } else {
            selectedIDs.insert(id)
        }
    }

    private func startWorld() {
        do {
            try appState.completeStarterOnboarding(with: selectedSeeds)
            onComplete()
        } catch let error as WorldError {
            errorMessage = L10n.string(error.messageKey)
        } catch {
            errorMessage = "もう一度お試しください。"
        }
    }
}

private struct StarterIslandChoiceTile: View {
    @Environment(\.growTheme) private var theme
    let seed: StarterIslandSeed
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: seed.icon)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(isSelected ? theme.primary : theme.text.opacity(0.72))
                    .frame(width: 31, height: 31)
                    .background(Color.white.opacity(0.72), in: Circle())

                Text(seed.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(theme.text)
                    .lineLimit(2)
                    .minimumScaleFactor(0.82)

                Spacer(minLength: 0)

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(isSelected ? theme.primary : theme.text.opacity(0.24))
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 13)
            .frame(maxWidth: .infinity, minHeight: 62, alignment: .leading)
            .background(
                isSelected ? theme.primary.opacity(0.15) : Color.white.opacity(0.64),
                in: RoundedRectangle(cornerRadius: 19, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 19, style: .continuous)
                    .stroke(isSelected ? theme.primary.opacity(0.68) : theme.line, lineWidth: isSelected ? 1.4 : 1)
            }
        }
        .buttonStyle(.plain)
    }
}

private extension View {
    func growNavigationDestinations(path: Binding<[GrowRoute]>) -> some View {
        navigationDestination(for: GrowRoute.self) { route in
            switch route {
            case let .island(domainID):
                IslandOverviewView(domainID: domainID, path: path)
            case .home:
                HomeIslandDetailView(path: path)
            case let .aiLetters(domainID):
                AILettersView(domainID: domainID)
            case .history:
                RecordHistoryView(path: path)
            case .reflection:
                GrowthOverTimeView(path: path)
            case .me:
                MeView(path: path)
            case .profile:
                ProfileEditorView()
            case let .meSetting(kind):
                MeSettingDetailView(kind: kind)
            }
        }
    }
}

enum GrowRoute: Hashable {
    case home
    case aiLetters(domainID: String? = nil)
    case island(String)
    case history
    case reflection
    case me
    case profile
    case meSetting(String)
}

struct GrowPreviewHost<Content: View>: View {
    @Environment(\.growTheme) private var theme
    @State private var path: [GrowRoute] = []
    @StateObject private var appState: GrowAppState
    let content: (Binding<[GrowRoute]>) -> Content

    init(@ViewBuilder content: @escaping (Binding<[GrowRoute]>) -> Content) {
        _appState = StateObject(
            wrappedValue: GrowAppState(
                previewWorld: .canvas,
                previewProfile: .canvas
            )
        )
        self.content = content
    }

    var body: some View {
        NavigationStack(path: $path) {
            content($path)
                .growNavigationDestinations(path: $path)
        }
        .environmentObject(appState)
        .environment(\.locale, GrowLocale.presentation)
        .tint(theme.primary)
    }
}

#Preview("World") {
    GrowPreviewHost { _ in
        ContentView()
    }
}

#Preview("First use — nickname") {
    GrowPreviewHost { _ in
        FirstUsePersonalizationOnboardingView()
    }
}

#Preview("Starter Islands") {
    GrowPreviewHost { _ in
        StarterIslandsOnboardingView {}
    }
}
