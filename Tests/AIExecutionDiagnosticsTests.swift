import Foundation
@main struct DiagnosticsTests {
    @MainActor static func main() async throws {
        let unavailable = AIExecution(.mimoReply).finish(.unavailable, reason: .modelUnavailable)
        precondition(unavailable.outcome == .unavailable && !unavailable.usedFallback && unavailable.validation == .notRun)
        let failed = AIExecution(.quickRecord).finish(.generationFailed, reason: .generationError)
        precondition(failed.outcome == .generationFailed && failed.reason == .generationError)
        let invalid = AIExecution(.mimoReply).finish(.validationFailed, reason: .invalidResponse, validation: .failed, detail: .repeatedQuestion)
        precondition(invalid.outcome == .validationFailed && invalid.validation == .failed && invalid.validationDetail == .repeatedQuestion && !invalid.usedFallback)
        let fallback = AIExecution(.morning).finish(.unavailable, fallback: true, reason: .modelUnavailable)
        precondition(fallback.usedFallback && fallback.feature == .morning)
        let success = AIExecution(.growthReview).finish(.success, validation: .passed)
        precondition(success.outcome == .success && success.validation == .passed && success.latencyMilliseconds >= 0)
        precondition(Set(Mirror(reflecting: success).children.compactMap(\.label)) == Set(["id", "date", "feature", "availability", "outcome", "usedFallback", "reason", "validation", "validationDetail", "latencyMilliseconds", "queueMilliseconds", "inferenceMilliseconds", "validationMilliseconds", "context"]))
        #if DEBUG
        precondition(AIDiagnostics.shared.entries.count == 5)
        AIDiagnostics.shared.captureMimoOutputIfEnabled("not captured")
        precondition(AIDiagnostics.shared.capturedMimoOutput == nil)
        AIDiagnostics.shared.setCaptureNextMimoOutput(true)
        AIDiagnostics.shared.captureMimoOutputIfEnabled("first raw output")
        AIDiagnostics.shared.captureMimoOutputIfEnabled("second output")
        precondition(!AIDiagnostics.shared.captureNextMimoOutput && AIDiagnostics.shared.capturedMimoOutput == "first raw output")
        AIDiagnostics.shared.clearCapturedMimoOutput()
        precondition(AIDiagnostics.shared.capturedMimoOutput == nil)
        for _ in 0..<160 { AIExecution(.morning).finish(.skipped, reason: .cached) }
        precondition(AIDiagnostics.shared.entries.count == 150)
        #endif
        var order: [String] = []
        var releaseFirst: CheckedContinuation<Void, Never>?
        let scheduler = AIModelScheduler.shared
        let first = Task { try await scheduler.run(AIExecution(.homeFeedback), priority: .background) {
            order.append("running")
            await withCheckedContinuation { releaseFirst = $0 }
        } }
        while releaseFirst == nil { await Task.yield() }
        let background = Task { try await scheduler.run(AIExecution(.worldFeedback), priority: .background) { order.append("background") } }
        try await Task.sleep(nanoseconds: 10_000_000)
        let foreground = Task { try await scheduler.run(AIExecution(.mimoReply), priority: .interactive) { order.append("mimo") } }
        try await Task.sleep(nanoseconds: 10_000_000)
        releaseFirst?.resume()
        try await first.value
        try await foreground.value
        try await background.value
        precondition(order == ["running", "mimo", "background"], "Interactive work must run before queued background work")
        var unblock: CheckedContinuation<Void, Never>?
        let blocker = Task { try await scheduler.run(AIExecution(.homeFeedback), priority: .background) { await withCheckedContinuation { unblock = $0 } } }
        while unblock == nil { await Task.yield() }
        var cancelledWorkRan = false
        let cancelled = Task { try await scheduler.run(AIExecution(.worldFeedback), priority: .background) { cancelledWorkRan = true } }
        try await Task.sleep(nanoseconds: 10_000_000)
        cancelled.cancel()
        do { _ = try await cancelled.value; preconditionFailure("Cancelled queue entry must throw") } catch is CancellationError {}
        precondition(!cancelledWorkRan, "Cancelled work must not start")
        unblock?.resume()
        try await blocker.value
        try await scheduler.run(AIExecution(.mimoReply), priority: .interactive) { order.append("afterCancellation") }
        precondition(order.last == "afterCancellation", "A cancelled waiter must not leave the model queue locked")
        #if DEBUG
        AIDiagnostics.shared.disableBackgroundGeneration = true
        for feature in [AIFeature.worldFeedback, .homeFeedback, .morning, .letter] {
            var disabledWorkRan = false
            do { try await scheduler.run(AIExecution(feature), priority: .background) { disabledWorkRan = true }; preconditionFailure("Expected isolation") }
            catch is AIDebugBackgroundDisabled {}
            precondition(!disabledWorkRan, "Disabled work must not run")
        }
        try await scheduler.run(AIExecution(.mimoReply), priority: .interactive) {}
        try await scheduler.run(AIExecution(.quickRecord), priority: .interactive) {}
        AIDiagnostics.shared.disableBackgroundGeneration = false
        #endif
        print("PASS: AI statuses distinguish failure, validation, fallback and success; diagnostics exclude message fields")
    }
}
