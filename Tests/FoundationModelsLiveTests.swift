@main
struct FoundationModelsLiveTests {
    struct QuickContext: Encodable {
        struct Skill: Encodable { let island: String; let name: String }
        let selectedIsland: String?
        let islands: [String]
        let skills: [Skill]
        let input: String
        let fullContext: String?
    }
    struct LegacyContext: Encodable {
        let language: String
        let selectedIsland: String?
        let islands: [GrowthDomain]
        let skills: [GrowthSkill]
        let experience: String
    }
    struct AuditCandidate: Encodable { let excerpt: String; let island: String; let skill: String; let title: String; let detail: String; let durationMinutes: Int?; let occurredAt: String? }
    struct AuditInput: Encodable { let currentInput: String; let candidates: [AuditCandidate] }
    struct LegacyMimoContext: Encodable { let nickname: String; let currentDirection: String; let todayOne: String; let currentConversation: [String]; let datedHistoricalEvidence: [String]; let previousReflection: String?; let latestMessage: String }

    @MainActor static func main() async throws {
        guard #available(macOS 26.4, *), SystemLanguageModel.default.availability == .available else {
            print("SKIP: Foundation Models or token counting unavailable")
            return
        }
        let language = ResolvedOutputLanguage(name: "日本語", identifier: "ja-JP")
        var world = GrowthWorld()
        let work = try world.addDomain(name: "仕事", style: .work)
        _ = try world.addDomain(name: "学び", style: .learning)
        _ = try world.addDomain(name: "健康", style: .health)
        world.skills = [GrowthSkill(id: "payments", domainId: work, name: "決済"), GrowthSkill(id: "react", domainId: work, name: "React")]
        let sample = "今日は2時間楽天ペイオンラインとau PAYネット決済について調査しました"
        let legacyInstructions = LiveInstructions.legacyQuickInstructions(language)
        let legacyPrompt = String(decoding: try JSONEncoder().encode(LegacyContext(language: language.identifier, selectedIsland: nil, islands: world.orderedDomains, skills: world.skills, experience: sample)), as: UTF8.self)
        let compactInstructions = LiveInstructions.quick(language)
        func compactPrompt(_ input: String, _ world: GrowthWorld, fullContext: String? = nil) throws -> String {
            let matching = GrowthOrganizeRules.quickContext(world: world, input: input, selectedID: nil)
            let data = QuickContext(selectedIsland: nil, islands: matching.domains.map(\.name), skills: matching.skills.compactMap { item in world.domain(id: item.domainId).map { QuickContext.Skill(island: $0.name, name: item.name) } }, input: input, fullContext: fullContext)
            return String(decoding: try JSONEncoder().encode(data), as: UTF8.self)
        }
        let prompt = try compactPrompt(sample, world)
        let model = SystemLanguageModel.default
        let oldI = try await model.tokenCount(for: Instructions(legacyInstructions))
        let oldP = try await model.tokenCount(for: legacyPrompt)
        let oldS = try await model.tokenCount(for: SuggestedGrowthOrganization.generationSchema)
        let newI = try await model.tokenCount(for: Instructions(compactInstructions))
        let newP = try await model.tokenCount(for: prompt)
        let newS = try await model.tokenCount(for: QuickSingleResult.generationSchema)
        print("TOKEN_COUNTS synthetic fixture: old instructions=\(oldI) prompt=\(oldP) schema=\(oldS) total=\(oldI+oldP+oldS); new instructions=\(newI) prompt=\(newP) schema=\(newS) total=\(newI+newP+newS) reserve=800")
        var failures = 0
        let legacyMimoInput = LegacyMimoContext(nickname: "Yuzu", currentDirection: "今日のこと", todayOne: "未設定", currentConversation: [], datedHistoricalEvidence: [], previousReflection: nil, latestMessage: sample)
        let legacyMimoPrompt = String(decoding: try JSONEncoder().encode(legacyMimoInput), as: UTF8.self)
        let comparisons = [("minimal", "あなたは日本語で自然に話す対話相手です。相手の発言に短く返答してください。", sample), ("legacy", LiveInstructions.legacyMimoInstructions, legacyMimoPrompt), ("current", LiveInstructions.mimo(), sample)]
        for (name, instruction, input) in comparisons {
            do {
                let raw = try await LanguageModelSession(instructions: instruction).respond(to: input, options: GenerationOptions(maximumResponseTokens: 180)).content
                print("MIMO_COMPARE \(name): \(raw)")
            } catch { print("MIMO_COMPARE \(name) error=\(AIExecution.reason(for: error).rawValue)") }
        }
        let oldSession = LanguageModelSession(instructions: legacyInstructions)
        do {
            let old = try await oldSession.respond(to: legacyPrompt, generating: SuggestedGrowthOrganization.self).content
            print("LEGACY stage=primary success candidates=\(old.candidates.count)")
            let items = old.candidates.map { AuditCandidate(excerpt: $0.sourceExcerpt, island: $0.suggestedIsland, skill: $0.suggestedSkill, title: $0.experienceTitle, detail: $0.detailSummary, durationMinutes: $0.durationMinutes, occurredAt: nil) }
            let auditData = String(decoding: try JSONEncoder().encode(AuditInput(currentInput: sample, candidates: items)), as: UTF8.self)
            do {
                _ = try await oldSession.respond(to: "Verify these proposed records against currentInput only. Check factual summary, uncertainty, duration, classification, and whether actions are split without duplicates. Return safeToPresent=false when a factual or classification error is apparent.\n\(auditData)", generating: SuggestedGrowthAudit.self)
                print("LEGACY stage=audit success")
            } catch { print("LEGACY stage=audit error=\(AIExecution.reason(for: error).rawValue)") }
        } catch { print("LEGACY stage=primary error=\(AIExecution.reason(for: error).rawValue)") }

        let examples = [
            ("short", sample, 1),
            ("mimo-topic", "今日は2時間楽天ペイオンラインとau PAYネット決済について調査しました。\n主に決済フローの違いを調べました。", 1),
            ("mimo-short", "今日は30分ランニングしました", 1),
            ("relative-date", "昨日Adobe Illustratorを30分勉強しました", 1),
            ("running", "今日は30分ランニングしました", 1),
            ("multiple", "今日は仕事でプレゼンし、帰ってから30分走り、夜Reactを勉強しました。", 2)
        ]
        for (name, input, minimum) in examples {
            var accepted: [QuickGrowthCandidate] = []
            guard let chunks = name.hasPrefix("mimo-") ? [input] : GrowthOrganizeRules.quickChunks(input) else { failures += 1; continue }
            for chunk in chunks {
                var chunkAccepted = false
                for attempt in 0...1 {
                    let instruction = attempt == 0 ? compactInstructions : LiveInstructions.quickRetry(language)
                    let session = LanguageModelSession(instructions: instruction)
                    do {
                        let output: QuickGrowthResult
                        if GrowthOrganizeRules.isClearlySingleAction(chunk) && (GrowthOrganizeRules.hasExplicitCompletedAction(chunk) || (chunks.count > 1 && GrowthOrganizeRules.isCompletedFragment(chunk, in: input))) {
                            let one = try await session.respond(to: compactPrompt(chunk, world), generating: QuickSingleResult.self, options: GenerationOptions(maximumResponseTokens: 800)).content
                            output = QuickGrowthResult(candidates: [one.candidate], question: "", guidance: "")
                        } else {
                            output = try await session.respond(to: compactPrompt(chunk, world), generating: QuickGrowthResult.self, options: GenerationOptions(maximumResponseTokens: 800)).content
                        }
                        print("QUICK \(name): part=\(chunks.count) attempt=\(attempt + 1) candidates=\(output.candidates.count)")
                        var valid = !output.candidates.isEmpty
                        for item in output.candidates {
                            print("  skill=\(item.skill) title=\(item.title) duration=\(item.minutes) excerpt=\(item.excerpt) detail=\(item.detail)")
                            let tenseValid = !GrowthOrganizeRules.isCompletedFragment(chunk, in: input) || !["予定", "つもり", "したい", "する予定"].contains(where: item.detail.contains)
                            let normalizedDetail = GrowthOrganizeRules.cleanedDetail(item.detail)
                            let detail = GrowthOrganizeRules.isCompletedFragment(chunk, in: input) ? GrowthOrganizeRules.completedFragmentDetail(normalizedDetail) : normalizedDetail
                            let itemValid = tenseValid && GrowthOrganizeRules.isCurrentSource(item.excerpt, input: chunk) && GrowthOrganizeRules.candidateIsPlausible(title: GrowthOrganizeRules.cleanedTitle(item.title), detail: detail, skill: GrowthOrganizeRules.specificSkill(item.skill, source: chunk), source: item.excerpt, modelMinutes: item.minutes, durationSource: output.candidates.count == 1 ? chunk : item.excerpt, allowShortFaithfulDetail: name.hasPrefix("mimo-"))
                            if !itemValid { print("  local validation rejected"); valid = false }
                        }
                        for (i, item) in output.candidates.enumerated() {
                            for other in output.candidates.dropFirst(i + 1) where GrowthWorld.matches(item.excerpt, other.excerpt) {
                                if !GrowthWorld.matches(item.skill, other.skill) && !GrowthWorld.matches(item.title, other.title) { valid = false; print("  ambiguous duplicate source rejected") }
                            }
                        }
                        if valid {
                            for item in output.candidates where !accepted.contains(where: { GrowthOrganizeRules.sameCandidateSource($0.excerpt, skill: $0.skill, item.excerpt, skill: item.skill) }) { accepted.append(item) }
                            chunkAccepted = true
                            break
                        }
                    } catch { print("QUICK \(name): error=\(AIExecution.reason(for: error).rawValue)") }
                }
                if !chunkAccepted { failures += 1 }
            }
            if accepted.count < minimum { failures += 1 }
            if (name == "short" || name == "mimo-topic") && accepted.count != 1 { failures += 1 }
            if name == "short", let first = accepted.first, GrowthOrganizeRules.verifiedDuration(modelMinutes: first.minutes, source: input) != 120 { failures += 1 }
            if name == "relative-date" && (accepted.first?.minutes != 30 || GrowthOrganizeRules.occurrence(in: input) == nil || accepted.first.map({ GrowthOrganizeRules.specificSkill($0.skill, source: input) }) != "Adobe Illustrator") { failures += 1 }
            if name == "running", let first = accepted.first, GrowthOrganizeRules.specificSkill(first.skill, source: input) != "ランニング" { failures += 1 }
        }
        let inputs = ["こんにちは", sample, "主に決済フローの違いを調べました", "明日はAPI仕様について調べたいです", "私が話したことを覚えている？"]
        let controller = MimoSessionController()
        var turns: [MimoConversationTurn] = []
        for (index, input) in inputs.enumerated() {
            let execution = AIExecution(.mimoReply)
            var finalReply: String?
            if MimoConversationRules.isRecallRequest(input) { controller.invalidate() }
            for attempt in 0...1 {
                do {
                    let recall = MimoConversationRules.isRecallRequest(input) ? "\n次の発言は会話の記憶についての質問です。『はい』『覚えています』だけでは答えず、同じ話題で本人が実際に話した以前の行動と次にしたいことを両方、本人の言葉として事実を足さずに簡潔に振り返ってください。" : ""
                    let retry = attempt == 0 ? "" : "\n前回は問題がありました。商品・技術の説明は一切せず、本人が話したことにだけ寄り添う短い一文を返してください。会話の相手としての言葉だけを書く。"
                    let instruction = LiveInstructions.mimo() + recall + retry
                    let raw = try await controller.respond(to: input, topic: "live-test", turns: turns, instructions: instruction, execution: execution)
                    let history = turns.map { "\($0.role == .user ? "本人" : "Mimo"): \($0.text)" }
                    let checked = MimoConversationRules.validate(raw, latestMessage: input, recentConversation: history)
                    print("MIMO turn=\(index + 1) attempt=\(attempt + 1) raw=\(raw) validation=\(checked.issue?.rawValue ?? "passed")")
                    if let reply = checked.text {
                        finalReply = reply
                        if reply == raw.trimmingCharacters(in: .whitespacesAndNewlines) { controller.accepted(previousTurnCount: turns.count) }
                        else { controller.invalidate() }
                        break
                    }
                    controller.invalidate()
                } catch { print("MIMO turn=\(index + 1) error=\(AIExecution.reason(for: error).rawValue)"); controller.invalidate() }
            }
            turns.append(MimoConversationTurn(role: .user, text: input))
            if let reply = finalReply {
                turns.append(MimoConversationTurn(role: .assistant, text: reply))
                if index == inputs.count - 1 && (!["楽天", "au", "決済"].contains(where: reply.contains) || !["API", "明日"].contains(where: reply.contains)) { print("MIMO memory response needs review"); failures += 1 }
            } else { failures += 1 }
        }
        print("LIVE RESULT: \(failures == 0 ? "PASS" : "FAIL (\(failures) cases)")")
        if failures > 0 { exit(1) }
    }
}
