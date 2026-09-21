import AVFoundation
import PhotosUI
import Speech
import SwiftUI

struct AddGrowthView: View {
    @EnvironmentObject private var appState: GrowAppState
    @Binding var path: [GrowRoute]
    var domainID: String?

    @StateObject private var speechController = AddGrowthSpeechController()
    @State private var note = ""
    @State private var selectedDirectionID: String?
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var hasSelectedPhoto = false
    @FocusState private var isTextInputFocused: Bool

    var body: some View {
        GeometryReader { proxy in
            let horizontalPadding = min(GrowMetrics.pagePadding, max(18, proxy.size.width * 0.06))
            let contentWidth = max(0, proxy.size.width - horizontalPadding * 2)
            let voiceButtonSize = min(126, max(104, proxy.size.width * 0.30))

            ZStack {
                addSeaBackground

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        header
                            .frame(width: contentWidth, alignment: .leading)

                        AddDirectionChipRow(
                            directions: appState.recommendedRecordDirections,
                            selectedID: $selectedDirectionID
                        )
                        .frame(width: contentWidth, alignment: .leading)

                        voiceRecordArea(buttonSize: voiceButtonSize)
                            .frame(width: contentWidth)
                            .padding(.top, 28)
                            .padding(.bottom, 18)

                        lowerInputArea
                            .frame(width: contentWidth)

                        aiOrganizeButton
                            .frame(width: contentWidth)
                    }
                    .frame(width: contentWidth, alignment: .leading)
                    .padding(.horizontal, horizontalPadding)
                    .padding(.top, max(84, proxy.safeAreaInsets.top + 28))
                    .padding(.bottom, max(116, proxy.safeAreaInsets.bottom + 104))
                }
                .frame(width: proxy.size.width, height: proxy.size.height)
                .scrollDismissesKeyboard(.interactively)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .clipped()
        }
        .ignoresSafeArea(.all)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .navigationBar)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("完了") {
                    isTextInputFocused = false
                }
            }
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .onTapGesture {
            isTextInputFocused = false
        }
        .onChange(of: speechController.transcript) { _, newValue in
            note = newValue
        }
        .onDisappear {
            speechController.cancelRecording()
        }
    }

    private var addSeaBackground: some View {
        GrowSeaBackground()
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("今日はどうだった？")
                .font(.system(size: 31, weight: .semibold, design: .rounded))
                .foregroundStyle(GrowColors.text)
                .lineLimit(2)
                .minimumScaleFactor(0.82)

            Text("今日あったこと、できたこと、気づいたことを自由に話してください。")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(GrowColors.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 34)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func voiceRecordArea(buttonSize: CGFloat) -> some View {
        VStack(spacing: 13) {
            Button {
                speechController.toggleRecording()
            } label: {
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.86))
                        .frame(width: buttonSize, height: buttonSize)
                        .shadow(color: GrowColors.primary.opacity(speechController.isRecording ? 0.22 : 0.12), radius: speechController.isRecording ? 24 : 16, x: 0, y: 10)

                    Circle()
                        .stroke(speechController.isRecording ? GrowColors.primary : GrowColors.lineBlue, lineWidth: speechController.isRecording ? 4 : 1.5)
                        .frame(width: buttonSize, height: buttonSize)

                    Image(systemName: speechController.isRecording ? "stop.fill" : "mic.fill")
                        .font(.system(size: buttonSize * 0.30, weight: .semibold))
                        .foregroundStyle(speechController.isRecording ? GrowColors.primary : GrowColors.text.opacity(0.78))
                }
            }
            .buttonStyle(.plain)

            Text(speechController.isRecording ? "録音中…" : "話して記録")
                .font(.system(size: 20, weight: .semibold, design: .rounded))
                .foregroundStyle(GrowColors.text)

            if let message = speechController.statusMessage {
                Text(message)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(GrowColors.secondaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var lowerInputArea: some View {
        VStack(alignment: .leading, spacing: 12) {
            ZStack(alignment: .leading) {
                if note.isEmpty {
                    Text("文字でも少し残せます")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(GrowColors.secondaryText.opacity(0.62))
                        .padding(.leading, 14)
                }
                TextField("", text: $note, axis: .vertical)
                    .lineLimit(2...4)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(GrowColors.text)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 13)
                    .focused($isTextInputFocused)
                    .submitLabel(.done)
                    .onSubmit {
                        isTextInputFocused = false
                    }
            }
            .background(
                RoundedRectangle(cornerRadius: 17, style: .continuous)
                    .fill(Color.white.opacity(0.78))
                    .overlay(RoundedRectangle(cornerRadius: 17, style: .continuous).stroke(GrowColors.line))
            )

            HStack(spacing: 10) {
                PhotosPicker(selection: $selectedPhoto, matching: .images) {
                    Label(hasSelectedPhoto ? "画像を選択済み" : "画像を追加", systemImage: "photo")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(GrowColors.text.opacity(0.72))
                        .padding(.horizontal, 13)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(Color.white.opacity(0.72)))
                }
                .onChange(of: selectedPhoto) { _, newValue in
                    hasSelectedPhoto = newValue != nil
                }

                Spacer()
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.white.opacity(0.52))
                .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Color.white.opacity(0.58), lineWidth: 1))
        )
    }

    private var aiOrganizeButton: some View {
        Button {
            isTextInputFocused = false
            submitForAI()
        } label: {
            Text("AIに整理してもらう")
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(GrowColors.text.opacity(0.78))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Capsule().fill(GrowColors.softBlue.opacity(0.72)))
        }
        .buttonStyle(.plain)
        .disabled(speechController.isRecording || speechController.isTranscribing)
        .opacity(speechController.isRecording || speechController.isTranscribing ? 0.56 : 1)
    }

    private func submitForAI() {
        guard !speechController.isRecording && !speechController.isTranscribing else { return }
        let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        let direction = appState.recommendedRecordDirections.first(where: { $0.id == selectedDirectionID })?.title
        var parts: [String] = []

        if let direction {
            parts.append("方向: \(direction)")
        }
        if !trimmed.isEmpty {
            parts.append(trimmed)
        } else if hasSelectedPhoto {
            parts.append("画像を含む記録")
        } else {
            parts.append(L10n.string("add.mock.defaultGrowth"))
        }

        path.append(.extraction(parts.joined(separator: "\n"), .other, domainID))
    }
}

private struct AddDirectionChipRow: View {
    let directions: [RecordDirectionSuggestion]
    @Binding var selectedID: String?

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(directions) { direction in
                    Button {
                        selectedID = selectedID == direction.id ? nil : direction.id
                    } label: {
                        Label(direction.title, systemImage: direction.icon)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(selectedID == direction.id ? GrowColors.text : GrowColors.secondaryText)
                            .lineLimit(1)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 9)
                            .background(
                                Capsule()
                                    .fill(selectedID == direction.id ? GrowColors.primary.opacity(0.18) : Color.white.opacity(0.66))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

@MainActor
private final class AddGrowthSpeechController: NSObject, ObservableObject {
    @Published var isRecording = false
    @Published var isTranscribing = false
    @Published var transcript = ""
    @Published var statusMessage: String?

    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "ja-JP"))
    private var audioRecorder: AVAudioRecorder?
    private var recordingURL: URL?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var activeSessionID = UUID()

    func toggleRecording() {
        if isRecording {
            stopRecording()
        } else {
            Task {
                await startRecording()
            }
        }
    }

    func stopRecording() {
        guard isRecording else { return }
        audioRecorder?.stop()
        audioRecorder = nil
        isRecording = false
        isTranscribing = true
        statusMessage = "文字起こし中…"

        guard let recordingURL else {
            finishTranscription(message: "音声を保存できませんでした。文字で少し残せます。")
            return
        }

        transcribeAudio(at: recordingURL)
    }

    func cancelRecording() {
        activeSessionID = UUID()
        audioRecorder?.stop()
        audioRecorder = nil
        recognitionTask?.cancel()
        cleanupRecognition()
    }

    private func cleanupRecognition() {
        recognitionTask = nil
        isRecording = false
        isTranscribing = false
    }

    private func startRecording() async {
        guard !isRecording && !isTranscribing else { return }
        guard await requestPermissions() else { return }
        guard recognizer?.isAvailable == true else {
            statusMessage = "音声認識を利用できません。少し時間をおいて試してください。"
            return
        }

        do {
            activeSessionID = UUID()
            cancelPreviousRecognition()
            transcript = ""
            isTranscribing = false
            statusMessage = "録音を準備しています…"

            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
            try audioSession.setActive(true, options: .notifyOthersOnDeactivation)

            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent("grow-recording-\(UUID().uuidString)")
                .appendingPathExtension("m4a")
            let settings: [String: Any] = [
                AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                AVSampleRateKey: 44_100,
                AVNumberOfChannelsKey: 1,
                AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
            ]

            let recorder = try AVAudioRecorder(url: url, settings: settings)
            recorder.isMeteringEnabled = true
            recorder.prepareToRecord()
            guard recorder.record() else {
                throw AddGrowthSpeechError.recordingDidNotStart
            }

            audioRecorder = recorder
            recordingURL = url
            isRecording = true
            statusMessage = "録音中…"
        } catch {
            debugPrint("Grow voice recording failed:", error.localizedDescription)
            failRecording("録音を開始できませんでした。マイク設定を確認するか、文字で少し残せます。")
        }
    }

    private func cancelPreviousRecognition() {
        audioRecorder?.stop()
        audioRecorder = nil
        recognitionTask?.cancel()
        recognitionTask = nil
        isRecording = false
        isTranscribing = false
    }

    private func transcribeAudio(at url: URL) {
        let sessionID = activeSessionID
        let request = SFSpeechURLRecognitionRequest(url: url)
        request.shouldReportPartialResults = false

        recognitionTask = recognizer?.recognitionTask(with: request) { [weak self] result, error in
            Task { @MainActor in
                guard let self, self.activeSessionID == sessionID else { return }
                if let result {
                    self.transcript = result.bestTranscription.formattedString
                }

                if result?.isFinal == true {
                    self.finishTranscription(message: self.transcript.isEmpty ? "音声を文字にできませんでした。文字で少し残せます。" : "文字に起こしました。必要なら編集できます。")
                } else if error != nil {
                    self.finishTranscription(message: self.transcript.isEmpty ? "音声を文字にできませんでした。文字で少し残せます。" : "文字に起こしました。必要なら編集できます。")
                }
            }
        }

        finishTranscriptionIfNeededAfterDelay(sessionID: sessionID)
    }

    private func finishTranscriptionIfNeededAfterDelay(sessionID: UUID) {
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 2_500_000_000)
            guard let self, self.activeSessionID == sessionID, self.isTranscribing else { return }
            self.recognitionTask?.cancel()
            self.finishTranscription(message: self.transcript.isEmpty ? "音声を文字にできませんでした。文字で少し残せます。" : "文字に起こしました。必要なら編集できます。")
        }
    }

    private func finishTranscription(message: String) {
        recognitionTask = nil
        isRecording = false
        isTranscribing = false
        statusMessage = message
    }

    private func failRecording(_ message: String) {
        activeSessionID = UUID()
        audioRecorder?.stop()
        audioRecorder = nil
        recognitionTask?.cancel()
        cleanupRecognition()
        statusMessage = message
    }

    private func requestPermissions() async -> Bool {
        let speechAllowed = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status == .authorized)
            }
        }

        guard speechAllowed else {
            statusMessage = "音声認識の許可が必要です。"
            return false
        }

        let microphoneAllowed = await withCheckedContinuation { continuation in
            AVAudioSession.sharedInstance().requestRecordPermission { allowed in
                continuation.resume(returning: allowed)
            }
        }

        if !microphoneAllowed {
            statusMessage = "マイクの許可が必要です。"
        }
        return microphoneAllowed
    }
}

private enum AddGrowthSpeechError: Error {
    case recordingDidNotStart
}

private struct AddGrowthView_Previews: PreviewProvider {
    static var previews: some View {
        GrowPreviewHost { path in
            AddGrowthView(path: path, domainID: "domain-photography")
        }
        .previewDisplayName("Add Growth")
    }
}
