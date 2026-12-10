import Foundation
import FoundationModels
import NaturalLanguage
import os

enum AIFeature: String { case quickRecord, mimoReply, mimoOrganize, homeChat, islandInsight, worldFeedback, homeFeedback, letter, growthReview, morning, diagnostic }
enum AIAvailability: String { case available, simulator, unsupportedOS, deviceIneligible, intelligenceDisabled, modelNotReady, unknown }
enum AIOutcome: String { case success, unavailable, generationFailed, validationFailed, skipped }
enum AIValidation: String { case passed, failed, notRun }
enum AIFailureReason: String { case none, debugDisabled, modelUnavailable, generationError, timeout, contextTooLong, assetsUnavailable, guardrail, unsupportedGuide, unsupportedLanguage, decodingFailure, rateLimited, concurrentRequests, refusal, invalidResponse, cancelled, noInput, cached, manualSelected, needsClarification }
enum AIValidationDetail: String {
    case none, emptyModelOutput, emptyAfterCleanup, repeatedQuestion, unsupportedDuration, unsupportedClaim, excessiveLength, roleConfusion, repeatedGreeting, echoedInput, multipleQuestions, incompleteRecall
    case missingGrowthCandidate, invalidCandidate, ambiguousCandidateSource, auditRejected, emptyGuidance
    case emptyRequiredField, languageMismatch, unsupportedNumber, worldFeedbackTooLong, worldFeedbackMultiline, worldFeedbackMissingIsland
    case morningActionEmpty, morningActionTooLong, morningFieldEmpty, morningFieldTooLong, morningFieldMultiline, cancelledWhileValidating
}

struct AIExecutionStatus: Identifiable {
    let id = UUID()
    let date: Date
    let feature: AIFeature
    let availability: AIAvailability
    let outcome: AIOutcome
    let usedFallback: Bool
    let reason: AIFailureReason
    let validation: AIValidation
    let validationDetail: AIValidationDetail
    let latencyMilliseconds: Int
    let queueMilliseconds: Int
    let inferenceMilliseconds: Int
    let validationMilliseconds: Int
    let context: AIContextMetrics?
}

struct AIContextMetrics {
    let stage: String
    let attempt: Int
    let chunk: Int
    let chunks: Int
    let instructionTokens: Int
    let promptTokens: Int
    let schemaTokens: Int
    let legacyTokens: Int
    let outputReserve: Int
    let measured: Bool
    let islandCount: Int
    let skillCount: Int
    let historyEntries: Int = 0
}

struct AIResponse<Value> {
    let value: Value?
    let status: AIExecutionStatus
}

#if DEBUG
struct MimoDiagnosticResult: Identifiable {
    let id = UUID()
    let label: String
    let instructions: String
    let prompt: String
    let rawOutput: String?
    let cleanedOutput: String?
    let history: String
    let error: AIFailureReason?
}
#endif

@MainActor
final class AIDiagnostics: ObservableObject {
    static let shared = AIDiagnostics()
    #if DEBUG
    @Published var disableBackgroundGeneration = false
    @Published private(set) var entries: [AIExecutionStatus] = []
    @Published private(set) var captureNextMimoOutput = false
    @Published private(set) var capturedMimoOutput: String?
    @Published private(set) var mimoComparison: [MimoDiagnosticResult] = []
    private let logger = Logger(subsystem: "Grow", category: "AIExecution")

    func setCaptureNextMimoOutput(_ enabled: Bool) {
        captureNextMimoOutput = enabled
        if enabled { capturedMimoOutput = nil }
    }

    func captureMimoOutputIfEnabled(_ output: String) {
        guard captureNextMimoOutput else { return }
        captureNextMimoOutput = false
        capturedMimoOutput = output
    }

    func clearCapturedMimoOutput() { capturedMimoOutput = nil }
    func setMimoComparison(_ results: [MimoDiagnosticResult]) { mimoComparison = results }
    func clearMimoComparison() { mimoComparison = [] }
    #endif

    func record(_ status: AIExecutionStatus) {
        #if DEBUG
        entries.insert(status, at: 0)
        if entries.count > 150 { entries.removeLast(entries.count - 150) }
        logger.debug("feature=\(status.feature.rawValue, privacy: .public) availability=\(status.availability.rawValue, privacy: .public) outcome=\(status.outcome.rawValue, privacy: .public) fallback=\(status.usedFallback, privacy: .public) reason=\(status.reason.rawValue, privacy: .public) validation=\(status.validation.rawValue, privacy: .public) detail=\(status.validationDetail.rawValue, privacy: .public) latency_ms=\(status.latencyMilliseconds, privacy: .public) queue_ms=\(status.queueMilliseconds, privacy: .public) inference_ms=\(status.inferenceMilliseconds, privacy: .public) validation_ms=\(status.validationMilliseconds, privacy: .public)")
        if let context = status.context {
            logger.debug("stage=\(context.stage, privacy: .public) attempt=\(context.attempt, privacy: .public) chunk=\(context.chunk, privacy: .public) chunks=\(context.chunks, privacy: .public) instructions_tokens=\(context.instructionTokens, privacy: .public) prompt_tokens=\(context.promptTokens, privacy: .public) schema_tokens=\(context.schemaTokens, privacy: .public) reserve_tokens=\(context.outputReserve, privacy: .public) measured=\(context.measured, privacy: .public)")
        }
        #endif
    }
}

@MainActor
final class AIExecution {
    let feature: AIFeature
    let availability: AIAvailability
    private let started = ProcessInfo.processInfo.systemUptime
    var queueMilliseconds = 0
    var inferenceMilliseconds = 0
    var validationMilliseconds = 0
    var context: AIContextMetrics?

    init(_ feature: AIFeature) {
        self.feature = feature
        #if targetEnvironment(simulator)
        availability = .simulator
        #else
        if #available(iOS 26.0, *) {
            switch SystemLanguageModel.default.availability {
            case .available: availability = .available
            case .unavailable(let reason):
                switch reason {
                case .deviceNotEligible: availability = .deviceIneligible
                case .appleIntelligenceNotEnabled: availability = .intelligenceDisabled
                case .modelNotReady: availability = .modelNotReady
                @unknown default: availability = .unknown
                }
            }
        } else { availability = .unsupportedOS }
        #endif
    }

    func measureValidation<T>(_ block: () -> T) -> T {
        let start = ProcessInfo.processInfo.systemUptime
        defer { validationMilliseconds += max(0, Int((ProcessInfo.processInfo.systemUptime - start) * 1000)) }
        return block()
    }

    @discardableResult
    func finish(_ outcome: AIOutcome, fallback: Bool = false, reason: AIFailureReason = .none, validation: AIValidation = .notRun, detail: AIValidationDetail = .none) -> AIExecutionStatus {
        let status = AIExecutionStatus(date: .now, feature: feature, availability: availability, outcome: outcome, usedFallback: fallback, reason: reason, validation: validation, validationDetail: detail, latencyMilliseconds: max(0, Int((ProcessInfo.processInfo.systemUptime - started) * 1000)), queueMilliseconds: queueMilliseconds, inferenceMilliseconds: inferenceMilliseconds, validationMilliseconds: validationMilliseconds, context: context)
        AIDiagnostics.shared.record(status)
        return status
    }

    static func reason(for error: Error) -> AIFailureReason {
        if error is AIDebugBackgroundDisabled { return .debugDisabled }
        if error is CancellationError { return .cancelled }
        if #available(iOS 26.0, *), let failure = error as? LanguageModelSession.GenerationError {
            switch failure {
            case .exceededContextWindowSize: return .contextTooLong
            case .assetsUnavailable: return .assetsUnavailable
            case .guardrailViolation: return .guardrail
            case .unsupportedGuide: return .unsupportedGuide
            case .unsupportedLanguageOrLocale: return .unsupportedLanguage
            case .decodingFailure: return .decodingFailure
            case .rateLimited: return .rateLimited
            case .concurrentRequests: return .concurrentRequests
            case .refusal: return .refusal
            @unknown default: return .generationError
            }
        }
        return .generationError
    }
}

struct AIDebugBackgroundDisabled: Error {}

/// Model requests share a cancellable priority queue. A running generation is
/// not interrupted, but an interactive request is chosen before queued work.
@MainActor
final class AIModelScheduler {
    static let shared = AIModelScheduler()
    enum Priority { case interactive, background }
    private struct Waiter { let id: UUID; let priority: Priority; let continuation: CheckedContinuation<Void, Error> }
    private var active = false
    private var waiting: [Waiter] = []

    private func acquire(_ priority: Priority) async throws {
        try Task.checkCancellation()
        let id = UUID()
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                if Task.isCancelled { continuation.resume(throwing: CancellationError()) }
                else if !active { active = true; continuation.resume() }
                else { waiting.append(Waiter(id: id, priority: priority, continuation: continuation)) }
            }
        } onCancel: {
            Task { @MainActor in
                if let index = self.waiting.firstIndex(where: { $0.id == id }) {
                    self.waiting.remove(at: index).continuation.resume(throwing: CancellationError())
                }
            }
        }
        if Task.isCancelled { release(); throw CancellationError() }
    }

    private func release() {
        guard !waiting.isEmpty else { active = false; return }
        let index = waiting.firstIndex(where: { $0.priority == .interactive }) ?? 0
        waiting.remove(at: index).continuation.resume()
    }

    func run<T>(_ execution: AIExecution, priority: Priority, operation: () async throws -> T) async throws -> T {
        #if DEBUG
        let disabledFeatures: [AIFeature] = [.worldFeedback, .homeFeedback, .morning, .letter]
        if AIDiagnostics.shared.disableBackgroundGeneration && disabledFeatures.contains(execution.feature) { throw AIDebugBackgroundDisabled() }
        #endif
        let queued = ProcessInfo.processInfo.systemUptime
        do { try await acquire(priority) }
        catch { execution.queueMilliseconds += max(0, Int((ProcessInfo.processInfo.systemUptime - queued) * 1000)); throw error }
        execution.queueMilliseconds += max(0, Int((ProcessInfo.processInfo.systemUptime - queued) * 1000))
        #if DEBUG
        if AIDiagnostics.shared.disableBackgroundGeneration && [.worldFeedback, .homeFeedback, .morning, .letter].contains(execution.feature) { release(); throw AIDebugBackgroundDisabled() }
        #endif
        let start = ProcessInfo.processInfo.systemUptime
        defer {
            execution.inferenceMilliseconds += max(0, Int((ProcessInfo.processInfo.systemUptime - start) * 1000))
            release()
        }
        return try await operation()
    }
}

