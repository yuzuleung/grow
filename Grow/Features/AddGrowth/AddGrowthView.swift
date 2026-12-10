import AVFoundation
import Speech
import SwiftUI
import UIKit

// Shared editing adapters preserve optional values until the user changes a field.
enum GrowthRecordFields {
    static func durationText(_ value: Binding<Int?>) -> Binding<String> {
        Binding(get: { value.wrappedValue.map(String.init) ?? "" },
                set: { value.wrappedValue = Int($0).flatMap { $0 > 0 ? $0 : nil } })
    }

    static func date(_ value: Binding<Date?>) -> Binding<Date> {
        Binding(get: { value.wrappedValue ?? Date() }, set: { value.wrappedValue = $0 })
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
    @Environment(\.growTheme) private var theme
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
                        Capsule().fill(darkBackground ? Color.white.opacity(0.75) : theme.seaBlue.opacity(0.8))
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
        .foregroundStyle(darkBackground ? Color.white : theme.text)
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private enum AddGrowthSpeechError: Error {
    case recordingDidNotStart
}
