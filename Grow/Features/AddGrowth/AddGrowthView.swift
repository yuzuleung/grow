import AVFoundation
import PhotosUI
import Speech
import SwiftUI
import UIKit

struct AddGrowthView: View {
    @EnvironmentObject private var appState: GrowAppState
    @Binding var path: [GrowRoute]
    var domainID: String?
    @StateObject private var speechController = AddGrowthSpeechController()
    @State private var selectedDirectionID: String?
    @State private var textBeforeRecording = ""
    @State private var selectedPhotos: [PhotosPickerItem] = []
    @State private var selectedPhotoData: [Data] = []
    @FocusState private var inputFocused: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text(L10n.key("phase1.add.title"))
                    .font(.system(size: 28, weight: .semibold))
                    .fixedSize(horizontal: false, vertical: true)
                Text(L10n.key("phase1.add.subtitle"))
                    .font(.subheadline).foregroundStyle(.secondary)
                recordDirectionPicker
                voiceRecorder
                    .opacity(speechController.isRecording || speechController.isPreparing || speechController.isTranscribing ? 0 : 1)
                    .allowsHitTesting(!speechController.isRecording && !speechController.isPreparing && !speechController.isTranscribing)

                TextField(L10n.string("phase1.add.placeholder"), text: $appState.recordText, axis: .vertical)
                    .lineLimit(3...6)
                    .padding(16)
                    .background(GrowColors.adaptiveWhite.opacity(0.9), in: RoundedRectangle(cornerRadius: 8))
                    .focused($inputFocused)
                    .opacity(speechController.isRecording || speechController.isPreparing || speechController.isTranscribing ? 0 : 1)
                    .allowsHitTesting(!speechController.isRecording && !speechController.isPreparing && !speechController.isTranscribing)
                    .overlay {
                        if speechController.isRecording || speechController.isPreparing || speechController.isTranscribing {
                            VoiceRecordingContent(controller: speechController) { speechController.stopRecording() }
                                .frame(maxHeight: .infinity)
                                .background(GrowColors.adaptiveWhite.opacity(0.9), in: RoundedRectangle(cornerRadius: 8))
                        }
                    }

                photoPickerRow
                    .opacity(speechController.isRecording || speechController.isPreparing || speechController.isTranscribing ? 0 : 1)
                    .allowsHitTesting(!speechController.isRecording && !speechController.isPreparing && !speechController.isTranscribing)

                GrowButton(
                    titleKey: "phase1.organize",
                    icon: "sparkles"
                ) {
                    inputFocused = false
                    let text = appState.recordText.trimmingCharacters(in: .whitespacesAndNewlines)
                    let input = text.isEmpty && !selectedPhotoData.isEmpty ? L10n.string("phase1.photo.note") : text
                    path.append(.extraction(input, domainID ?? selectedDirectionID, false, selectedPhotoData))
                }
                .disabled(
                    (appState.recordText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && selectedPhotoData.isEmpty) ||
                    speechController.isRecording || speechController.isTranscribing || speechController.isPreparing
                )
                .opacity(speechController.isRecording || speechController.isPreparing || speechController.isTranscribing ? 0 : 1)
            }
            .padding(22)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .scrollDismissesKeyboard(.interactively)
        .foregroundStyle(GrowColors.text)
        .background { GrowSeaBackground() }
        .navigationBarBackButtonHidden(false)
        .toolbar(path.isEmpty ? .hidden : .visible, for: .navigationBar)
        .onAppear { if let domainID { selectedDirectionID = domainID } }
        .onChange(of: selectedPhotos) { _, items in
            Task {
                var loaded: [Data] = []
                for item in items {
                    if let data = try? await item.loadTransferable(type: Data.self) {
                        loaded.append(data)
                    }
                }
                selectedPhotoData = loaded
            }
        }
        .onChange(of: speechController.isTranscribing) { _, transcribing in
            guard !transcribing else { return }
            let value = speechController.transcript
            guard !value.isEmpty else { return }
            appState.recordText = [textBeforeRecording, value].filter { !$0.isEmpty }.joined(separator: "\n")
        }
        .onDisappear { speechController.cancelRecording() }
    }

    @ViewBuilder
    private var voiceRecorder: some View {
        VStack(spacing: 14) {
            Button {
                inputFocused = false
                if !speechController.isRecording { textBeforeRecording = appState.recordText }
                speechController.toggleRecording()
            } label: {
                Image(systemName: speechController.isRecording ? "stop.fill" : "mic.fill")
                    .font(.system(size: 36))
                    .frame(width: 116, height: 116)
                    .background(GrowColors.adaptiveWhite.opacity(0.86), in: Circle())
                    .overlay(Circle().stroke(speechController.isRecording ? Color.red : GrowColors.lineBlue, lineWidth: speechController.isRecording ? 4 : 1))
            }
            .disabled(speechController.isPreparing || speechController.isTranscribing)
            .accessibilityLabel(L10n.string(speechController.isRecording ? "phase1.voice.stop" : "phase1.voice.start"))
            Text(L10n.key(speechController.isRecording ? "phase1.voice.recording" : "phase1.voice.start"))
                .font(.title3.weight(.semibold))
            if let status = speechController.displayError {
                Text(status).font(.caption).foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
    }

    @ViewBuilder
    private var recordDirectionPicker: some View {
        if let domainID, let domain = appState.world.domain(id: domainID) {
            Label(domain.name, systemImage: domain.islandStyle.icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(GrowColors.text.opacity(0.82))
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(GrowColors.primary.opacity(0.20), in: Capsule())
                .accessibilityLabel(domain.name)
        } else {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(appState.recommendedRecordDirections) { direction in
                        Button {
                            selectedDirectionID = selectedDirectionID == direction.id ? nil : direction.id
                        } label: {
                            Label(direction.title, systemImage: direction.icon)
                                .padding(.horizontal, 14).padding(.vertical, 10)
                                .background(selectedDirectionID == direction.id ? GrowColors.primary.opacity(0.2) : .white.opacity(0.8), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var photoPickerRow: some View {
        HStack(alignment: .top, spacing: 10) {
            PhotosPicker(selection: $selectedPhotos, maxSelectionCount: 8, matching: .images) {
                Label(L10n.string("phase1.photo.add"), systemImage: "photo")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(GrowColors.text.opacity(0.78))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(GrowColors.adaptiveWhite.opacity(0.78), in: Capsule())
            }
            .buttonStyle(.plain)

            if !selectedPhotoData.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(selectedPhotoData.enumerated()), id: \.offset) { index, data in
                            if let image = UIImage(data: data) {
                                photoThumbnail(image, index: index)
                            }
                        }

                        PhotosPicker(selection: $selectedPhotos, maxSelectionCount: 8, matching: .images) {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 24, weight: .semibold))
                                .foregroundStyle(GrowColors.seaBlue)
                                .frame(width: 52, height: 52)
                        }
                        .accessibilityLabel(L10n.string("phase1.photo.addMore"))
                    }
                }
            }

            Spacer(minLength: 0)
        }
    }

    private func photoThumbnail(_ image: UIImage, index: Int) -> some View {
        ZStack(alignment: .topTrailing) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: 52, height: 52)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).stroke(Color.white.opacity(0.9)))
                .accessibilityLabel(L10n.string("phase1.photo.selected"))

            Button {
                removePhoto(at: index)
            } label: {
                Image(systemName: "minus.circle.fill")
                    .font(.system(size: 18))
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, Color.black.opacity(0.42))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.string("phase1.photo.remove"))
            .offset(x: 5, y: -5)
        }
    }

    private func removePhoto(at index: Int) {
        guard selectedPhotoData.indices.contains(index) else { return }
        selectedPhotoData.remove(at: index)
        if selectedPhotos.indices.contains(index) {
            selectedPhotos.remove(at: index)
        }
    }

}

@MainActor
final class AddGrowthSpeechController: NSObject, ObservableObject {
    @Published var isRecording = false
    @Published var isPreparing = false
    @Published var isTranscribing = false
    @Published var transcript = ""
    @Published var statusMessage: String?
    @Published private(set) var recordingDuration: TimeInterval = 0
    @Published private(set) var recordingLevel: CGFloat = 0

    var displayError: String? {
        guard !isRecording, !isPreparing, !isTranscribing, let message = statusMessage,
              message != L10n.string("phase1.voice.ready") else { return nil }
        if message == L10n.string("phase1.voice.transcribeError") {
            return "音声を認識できませんでした。もう一度試すか、文字で入力してください。"
        }
        return message
    }

    private let recognizer = SFSpeechRecognizer(locale: GrowLocale.presentation)
    private var audioRecorder: AVAudioRecorder?
    private var recordingURL: URL?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var activeSessionID = UUID()
    private var meterTimer: Timer?

    func toggleRecording() {
        guard !isPreparing && !isTranscribing else { return }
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
        stopMetering()
        audioRecorder?.stop()
        audioRecorder = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        isRecording = false
        isTranscribing = true
        statusMessage = L10n.string("phase1.voice.transcribing")

        guard let recordingURL else {
            finishTranscription(message: L10n.string("phase1.voice.saveError"))
            return
        }

        transcribeAudio(at: recordingURL)
    }

    func cancelRecording() {
        stopMetering()
        activeSessionID = UUID()
        isPreparing = false
        audioRecorder?.stop()
        audioRecorder = nil
        recognitionTask?.cancel()
        cleanupRecognition()
        releaseAudio()
    }

    private func cleanupRecognition() {
        recognitionTask = nil
        isRecording = false
        isTranscribing = false
    }

    private func startRecording() async {
        guard !isRecording && !isTranscribing && !isPreparing else { return }
        isPreparing = true
        activeSessionID = UUID()
        let sessionID = activeSessionID
        defer { isPreparing = false }
        guard await requestPermissions(), activeSessionID == sessionID, !Task.isCancelled else { return }
        guard recognizer?.isAvailable == true else {
            statusMessage = L10n.string("phase1.voice.unavailable")
            return
        }

        do {
            activeSessionID = UUID()
            cancelPreviousRecognition()
            transcript = ""
            isTranscribing = false
            statusMessage = L10n.string("phase1.voice.preparing")

            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
            try audioSession.setActive(true)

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
            guard recorder.prepareToRecord() else { throw AddGrowthSpeechError.recordingDidNotStart }
            guard recorder.record() else {
                throw AddGrowthSpeechError.recordingDidNotStart
            }

            audioRecorder = recorder
            recordingURL = url
            isRecording = true
            recordingDuration = 0
            recordingLevel = 0
            startMetering()
            statusMessage = L10n.string("phase1.voice.recording")
        } catch {
            debugPrint("Grow voice recording failed:", error.localizedDescription)
            failRecording(L10n.string("phase1.voice.startError"))
        }
    }

    private func cancelPreviousRecognition() {
        stopMetering()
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
                    self.finishTranscription(message: self.transcript.isEmpty ? L10n.string("phase1.voice.transcribeError") : L10n.string("phase1.voice.ready"))
                } else if error != nil {
                    self.finishTranscription(message: self.transcript.isEmpty ? L10n.string("phase1.voice.transcribeError") : L10n.string("phase1.voice.ready"))
                }
            }
        }

        finishTranscriptionIfNeededAfterDelay(sessionID: sessionID)
    }

    private func finishTranscriptionIfNeededAfterDelay(sessionID: UUID) {
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 30_000_000_000)
            guard let self, self.activeSessionID == sessionID, self.isTranscribing else { return }
            self.recognitionTask?.cancel()
            self.finishTranscription(message: self.transcript.isEmpty ? L10n.string("phase1.voice.transcribeError") : L10n.string("phase1.voice.ready"))
        }
    }

    private func finishTranscription(message: String) {
        stopMetering()
        recognitionTask = nil
        isRecording = false
        isTranscribing = false
        releaseAudio()
        statusMessage = message
    }

    private func failRecording(_ message: String) {
        stopMetering()
        activeSessionID = UUID()
        audioRecorder?.stop()
        audioRecorder = nil
        recognitionTask?.cancel()
        cleanupRecognition()
        releaseAudio()
        statusMessage = message
    }

    private func startMetering() {
        meterTimer?.invalidate()
        meterTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.isRecording, let recorder = self.audioRecorder else { return }
                recorder.updateMeters()
                self.recordingDuration = recorder.currentTime
                self.recordingLevel = CGFloat(max(0, min(1, pow(10, recorder.averagePower(forChannel: 0) / 20))))
            }
        }
    }

    private func stopMetering() {
        meterTimer?.invalidate()
        meterTimer = nil
        recordingLevel = 0
    }

    private func releaseAudio() {
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        if let recordingURL { try? FileManager.default.removeItem(at: recordingURL) }
        recordingURL = nil
    }

    private func requestPermissions() async -> Bool {
        let speechAllowed = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status == .authorized)
            }
        }

        guard speechAllowed else {
            statusMessage = L10n.string("phase1.voice.speechPermission")
            return false
        }

        let microphoneAllowed = await withCheckedContinuation { continuation in
            AVAudioApplication.requestRecordPermission { allowed in
                continuation.resume(returning: allowed)
            }
        }

        if !microphoneAllowed {
            statusMessage = L10n.string("phase1.voice.micPermission")
        }
        return microphoneAllowed
    }
}

/// Shared inline recording presentation; the controller owns all audio work.
struct VoiceRecordingContent: View {
    @ObservedObject var controller: AddGrowthSpeechController
    var darkBackground = false
    let onStop: () -> Void

    private var time: String {
        let seconds = max(0, Int(controller.recordingDuration))
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    var body: some View {
        HStack(spacing: 10) {
            if controller.isRecording {
                Button(action: onStop) {
                    Image(systemName: "stop.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(Color.red.opacity(0.88), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("録音を止める")
                Text(verbatim: time)
                    .font(.system(size: 13, weight: .medium, design: .monospaced)).monospacedDigit()
                HStack(spacing: 3) {
                    ForEach(0..<12, id: \.self) { index in
                        Capsule().fill(darkBackground ? Color.white.opacity(0.75) : GrowColors.seaBlue.opacity(0.8))
                            .frame(width: 3, height: 3 + controller.recordingLevel * CGFloat(index.isMultiple(of: 3) ? 22 : 14))
                    }
                }
                .frame(height: 28)
                .animation(.easeOut(duration: 0.12), value: controller.recordingLevel)
                .accessibilityHidden(true)
                Spacer(minLength: 0)
            } else {
                ProgressView().controlSize(.small)
                Text(controller.isTranscribing ? "文字に変換しています…" : "録音の準備をしています…")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                Spacer(minLength: 0)
            }
        }
        .foregroundStyle(darkBackground ? Color.white : GrowColors.text)
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview("Add a memory") {
    GrowPreviewHost { path in
        AddGrowthView(
            path: path,
            domainID: GrowthWorld.canvas.orderedDomains[0].id
        )
    }
}

private enum AddGrowthSpeechError: Error {
    case recordingDidNotStart
}
