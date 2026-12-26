import Foundation

public enum HackerNewsCommercialCategory: String, Codable, Hashable, Sendable {
    case developerTooling
    case aiModelInfrastructure
    case openSourceCommercialization
    case enterpriseWorkflow
    case securityCompliance
    case cloudInfrastructure
    case dataInfrastructure
    case paymentsBilling
    case customerSupport
    case productivityAutomation
    case consumerCuriosity
    case researchOnly
    case unknown
}

public enum HackerNewsBuyerIntent: String, Codable, Hashable, Sendable {
    case strong
    case moderate
    case weak
    case none
}

public enum HackerNewsMonetizationAngle: String, Codable, Hashable, Sendable {
    case hostedAlternative
    case integrationGuide
    case competitiveMonitoring
    case implementationService
    case paidReport
    case apiWrapper
    case migrationTool
    case complianceBrief
    case developerEducation
    case none
}

public struct HackerNewsOpportunityScoringExplanation: Codable, Hashable, Sendable {
    public let hnScore: Int
    public let commentCount: Int
    public let ageHours: Double
    public let attentionScore: Double
    public let commercialRelevanceScore: Double
    public let painDemandScore: Double
    public let commercialCategory: HackerNewsCommercialCategory
    public let buyerIntent: HackerNewsBuyerIntent
    public let buyerIntentScore: Double
    public let monetizationAngle: HackerNewsMonetizationAngle
    public let monetizationAngleScore: Double
    public let evidenceQualityScore: Double
    public let noveltyScore: Double
    public let urgencyScore: Double
    public let riskScore: Double
    public let finalConfidenceScore: Double
    public let matchedCommercialTerms: [String]
    public let matchedPainTerms: [String]
    public let confidenceCapApplied: Bool
    public let commentsAffectedUrgency: Bool
    public let sourceURLImprovedEvidence: Bool
    public let stalePostReducedUrgency: Bool
    public let qualityNotes: [String]

    public init(
        hnScore: Int,
        commentCount: Int,
        ageHours: Double,
        attentionScore: Double,
        commercialRelevanceScore: Double,
        painDemandScore: Double,
        commercialCategory: HackerNewsCommercialCategory,
        buyerIntent: HackerNewsBuyerIntent,
        buyerIntentScore: Double,
        monetizationAngle: HackerNewsMonetizationAngle,
        monetizationAngleScore: Double,
        evidenceQualityScore: Double,
        noveltyScore: Double,
        urgencyScore: Double,
        riskScore: Double,
        finalConfidenceScore: Double,
        matchedCommercialTerms: [String],
        matchedPainTerms: [String],
        confidenceCapApplied: Bool,
        commentsAffectedUrgency: Bool,
        sourceURLImprovedEvidence: Bool,
        stalePostReducedUrgency: Bool,
        qualityNotes: [String]
    ) {
        self.hnScore = hnScore
        self.commentCount = commentCount
        self.ageHours = ageHours
        self.attentionScore = Self.clamp(attentionScore)
        self.commercialRelevanceScore = Self.clamp(commercialRelevanceScore)
        self.painDemandScore = Self.clamp(painDemandScore)
        self.commercialCategory = commercialCategory
        self.buyerIntent = buyerIntent
        self.buyerIntentScore = Self.clamp(buyerIntentScore)
        self.monetizationAngle = monetizationAngle
        self.monetizationAngleScore = Self.clamp(monetizationAngleScore)
        self.evidenceQualityScore = Self.clamp(evidenceQualityScore)
        self.noveltyScore = Self.clamp(noveltyScore)
        self.urgencyScore = Self.clamp(urgencyScore)
        self.riskScore = Self.clamp(riskScore)
        self.finalConfidenceScore = Self.clamp(finalConfidenceScore)
        self.matchedCommercialTerms = matchedCommercialTerms
        self.matchedPainTerms = matchedPainTerms
        self.confidenceCapApplied = confidenceCapApplied
        self.commentsAffectedUrgency = commentsAffectedUrgency
        self.sourceURLImprovedEvidence = sourceURLImprovedEvidence
        self.stalePostReducedUrgency = stalePostReducedUrgency
        self.qualityNotes = qualityNotes
    }

    public var relevanceBoostTerms: [String] { matchedCommercialTerms }
    public var confidenceScore: Double { finalConfidenceScore }
    public var relevanceBoost: Double { commercialRelevanceScore }
    public var commentBoost: Double { urgencyScore }
    public var evidenceCompletenessBoost: Double { evidenceQualityScore }
    public var recencyBoost: Double { stalePostReducedUrgency ? 0 : min(max(1 - (ageHours / (24 * 7)), 0), 1) }
    public var baseScore: Double { 0 }
    public var attentionBoost: Double { attentionScore }

    private static func clamp(_ value: Double) -> Double {
        min(max(value, 0), 1)
    }
}

public struct HackerNewsOpportunityMapper: Sendable {
    public static let commercialRelevanceTerms = [
        "api",
        "sdk",
        "cli",
        "database",
        "postgres",
        "vector",
        "cloud",
        "kubernetes",
        "serverless",
        "devtool",
        "developer tool",
        "github",
        "repo",
        "license",
        "framework",
        "library",
        "tool",
        "workflow",
        "automation",
        "spreadsheet",
        "docs",
        "monitoring",
        "observability",
        "security",
        "auth",
        "vulnerability",
        "soc2",
        "compliance",
        "billing",
        "payments",
        "stripe",
        "crm",
        "ticket",
        "helpdesk",
        "sales",
        "support",
        "infra",
        "hosting",
        "deployment",
        "data pipeline",
        "etl",
        "pipeline",
        "ai",
        "ai agent",
        "llm",
        "gpt",
        "claude",
        "opus",
        "model",
        "inference",
        "training",
        "embedding",
        "agent",
        "open source",
        "enterprise",
        "b2b",
        "saas",
        "startup",
        "launch",
        "pricing",
        "cost",
        "latency",
        "performance",
        "slow",
        "broken",
        "outage",
        "migration",
        "integration"
    ]

    public static let painDemandTerms = [
        "problem",
        "pain",
        "frustrating",
        "slow",
        "expensive",
        "broken",
        "failed",
        "outage",
        "blocked",
        "difficult",
        "hard to",
        "why does",
        "how do i",
        "alternative to",
        "migrating from",
        "replacing",
        "can't",
        "cannot",
        "limitation",
        "issue",
        "bug",
        "pricing",
        "cost",
        "vendor lock-in",
        "security issue"
    ]

    public static let strongBuyerIntentTerms = [
        "alternative to",
        "migrating from",
        "replacing",
        "pricing",
        "cost",
        "expensive",
        "vendor lock-in",
        "broken",
        "outage",
        "slow",
        "security issue",
        "security",
        "compliance",
        "integration",
        "deployment",
        "monitoring",
        "observability",
        "api",
        "sdk",
        "database",
        "cloud",
        "migration",
        "auth",
        "vulnerability",
        "billing",
        "payments"
    ]

    public static let moderateBuyerIntentTerms = [
        "launch",
        "show hn",
        "open source",
        "tool",
        "framework",
        "library",
        "model",
        "workflow",
        "automation",
        "github",
        "repo",
        "agent",
        "llm"
    ]

    public static let relevanceTerms = commercialRelevanceTerms

    private static let securityTerms = ["soc2", "compliance", "security", "auth", "vulnerability", "security issue"]
    private static let paymentsTerms = ["billing", "payments", "stripe", "pricing"]
    private static let customerSupportTerms = ["support", "ticket", "crm", "helpdesk"]
    private static let dataInfrastructureTerms = ["database", "postgres", "vector", "etl", "pipeline", "data pipeline"]
    private static let cloudInfrastructureTerms = ["cloud", "hosting", "deployment", "kubernetes", "serverless", "infra"]
    private static let aiInfrastructureTerms = ["llm", "gpt", "claude", "opus", "model", "inference", "training", "embedding", "agent", "ai agent"]
    private static let openSourceTerms = ["open source", "github", "repo", "license"]
    private static let developerToolingTerms = ["api", "sdk", "cli", "devtool", "developer tool", "framework", "library", "tool", "github"]
    private static let productivityTerms = ["workflow", "automation", "spreadsheet", "docs"]
    private static let enterpriseTerms = ["enterprise", "b2b", "saas", "sales"]
    private static let consumerCuriosityTerms = ["curiosity", "history", "obfuscated", "t-shirt", "shirt", "strange", "weird", "artifact", "personal"]
    private static let researchOnlyTerms = ["research", "paper", "study", "science", "history", "essay"]

    private let now: Date

    public init(now: Date = Date()) {
        self.now = now
    }

    public func map(
        items: [HackerNewsItem],
        normalizedSignals: [NormalizedSignal] = []
    ) -> [OpportunityCandidate] {
        let signalsByItemID = Dictionary(uniqueKeysWithValues: normalizedSignals.compactMap { signal -> (Int, NormalizedSignal)? in
            guard let itemID = itemID(from: signal) else {
                return nil
            }
            return (itemID, signal)
        })

        return items
            .map { map(item: $0, normalizedSignal: signalsByItemID[$0.id]) }
            .sorted { lhs, rhs in
                if lhs.confidenceScore == rhs.confidenceScore {
                    return lhs.title < rhs.title
                }
                return lhs.confidenceScore > rhs.confidenceScore
            }
    }

    public func map(
        item: HackerNewsItem,
        normalizedSignal: NormalizedSignal? = nil
    ) -> OpportunityCandidate {
        let title = item.displayTitle
        let explanation = explain(item: item)
        let urgency = urgencyLevel(explanation: explanation)
        let risk = riskLevel(score: explanation.riskScore)
        let evidence = normalizedSignal?.evidence ?? [makeEvidence(item: item)]
        let relatedSignalIDs = normalizedSignal.map { [$0.id] } ?? []
        let angle = monetizationDescription(for: explanation.monetizationAngle)

        return OpportunityCandidate(
            id: HackerNewsItem.stableUUID(itemID: item.id, salt: 50),
            title: title,
            thesis: thesis(
                title: title,
                score: explanation.hnScore,
                comments: explanation.commentCount,
                angle: angle,
                explanation: explanation
            ),
            category: marketCategory(for: explanation, title: title),
            confidenceScore: explanation.finalConfidenceScore,
            evidence: evidence,
            relatedSignalIDs: relatedSignalIDs,
            monetizationAngle: angle,
            urgency: urgency,
            riskLevel: risk,
            createdAt: now
        )
    }

    public func explain(item: HackerNewsItem) -> HackerNewsOpportunityScoringExplanation {
        let title = item.displayTitle
        let searchableText = searchableText(title: title, item: item)
        let score = max(item.score ?? 0, 0)
        let comments = max(item.descendants ?? 0, 0)
        let ageHours = ageHours(for: item)
        let commercialTerms = matchedTerms(in: searchableText, terms: Self.commercialRelevanceTerms)
        let painTerms = matchedTerms(in: searchableText, terms: Self.painDemandTerms)
        let attention = attentionScore(score: score, comments: comments)
        let commercial = commercialRelevanceScore(terms: commercialTerms)
        let pain = painDemandScore(terms: painTerms, comments: comments)
        let category = classifyCommercialCategory(text: searchableText, commercialTerms: commercialTerms)
        let buyerIntent = classifyBuyerIntent(text: searchableText, category: category, commercialTerms: commercialTerms, painTerms: painTerms)
        let buyerScore = buyerIntentScore(for: buyerIntent)
        let monetizationAngle = classifyMonetizationAngle(
            text: searchableText,
            category: category,
            commercialTerms: commercialTerms,
            painTerms: painTerms,
            buyerIntent: buyerIntent
        )
        let monetizationScore = monetizationAngleScore(for: monetizationAngle)
        let evidence = evidenceQualityScore(item: item)
        let novelty = noveltyScore(title: title, commercialTerms: commercialTerms, ageHours: ageHours)
        let urgency = urgencyScore(attentionScore: attention, comments: comments, ageHours: ageHours)
        let risk = riskScore(title: title, comments: comments, painDemandScore: pain)
        let uncappedConfidence = finalConfidenceScore(
            attentionScore: attention,
            commercialRelevanceScore: commercial,
            painDemandScore: pain,
            buyerIntentScore: buyerScore,
            monetizationAngleScore: monetizationScore,
            evidenceQualityScore: evidence,
            noveltyScore: novelty,
            urgencyScore: urgency,
            riskScore: risk
        )
        let capLimit = confidenceCapLimit(
            category: category,
            buyerIntent: buyerIntent,
            monetizationAngle: monetizationAngle,
            commercialRelevanceScore: commercial,
            painDemandScore: pain
        )
        let capApplies = capLimit != nil
        let confidence = capLimit.map { min(uncappedConfidence, $0) } ?? uncappedConfidence
        let stale = ageHours > 24 * 7
        let hasExternalURL = item.externalURL != nil

        return HackerNewsOpportunityScoringExplanation(
            hnScore: score,
            commentCount: comments,
            ageHours: ageHours,
            attentionScore: attention,
            commercialRelevanceScore: commercial,
            painDemandScore: pain,
            commercialCategory: category,
            buyerIntent: buyerIntent,
            buyerIntentScore: buyerScore,
            monetizationAngle: monetizationAngle,
            monetizationAngleScore: monetizationScore,
            evidenceQualityScore: evidence,
            noveltyScore: novelty,
            urgencyScore: urgency,
            riskScore: risk,
            finalConfidenceScore: confidence,
            matchedCommercialTerms: commercialTerms,
            matchedPainTerms: painTerms,
            confidenceCapApplied: capApplies,
            commentsAffectedUrgency: comments >= 20,
            sourceURLImprovedEvidence: hasExternalURL,
            stalePostReducedUrgency: stale,
            qualityNotes: qualityNotes(
                category: category,
                buyerIntent: buyerIntent,
                buyerIntentScore: buyerScore,
                monetizationAngle: monetizationAngle,
                monetizationAngleScore: monetizationScore,
                commercialTerms: commercialTerms,
                painTerms: painTerms,
                comments: comments,
                hasExternalURL: hasExternalURL,
                ageHours: ageHours,
                timestampWasMissing: item.time == nil,
                confidenceCapApplied: capApplies
            )
        )
    }

    public static func demoItems(now: Date = Date()) -> [HackerNewsItem] {
        [
            HackerNewsItem(
                id: 1,
                title: "Show HN: AI agent workflow tool for API cost visibility",
                url: "https://example.com/api-cost-visibility",
                by: "demo",
                score: 186,
                time: Int(now.timeIntervalSince1970) - 1_800,
                descendants: 42,
                type: "story"
            ),
            HackerNewsItem(
                id: 2,
                title: "Why database migrations are still slow and broken for cloud teams",
                url: "https://example.com/database-migrations",
                by: "demo",
                score: 241,
                time: Int(now.timeIntervalSince1970) - 3_600,
                descendants: 96,
                type: "story"
            )
        ]
    }

    public static func demoCandidates(now: Date = Date()) -> [OpportunityCandidate] {
        let mapper = HackerNewsOpportunityMapper(now: now)
        return mapper.map(items: demoItems(now: now))
    }

    private func attentionScore(score: Int, comments: Int) -> Double {
        let scoreSignal = min(Double(score) / 500, 1)
        let commentSignal = min(Double(comments) / 250, 1)
        return clamp((scoreSignal * 0.65) + (commentSignal * 0.35))
    }

    private func commercialRelevanceScore(terms: [String]) -> Double {
        let weighted = terms.reduce(0.0) { partial, term in
            partial + commercialWeight(for: term)
        }
        return clamp(weighted)
    }

    private func commercialWeight(for term: String) -> Double {
        switch term {
        case "developer tool", "data pipeline", "ai agent", "enterprise", "b2b", "saas", "observability", "security", "compliance", "billing", "payments", "migration", "integration", "kubernetes", "serverless", "vulnerability", "soc2", "inference", "training", "embedding":
            return 0.18
        case "api", "sdk", "cli", "database", "postgres", "vector", "cloud", "workflow", "automation", "monitoring", "deployment", "hosting", "open source", "framework", "library", "github", "repo", "auth", "stripe", "etl", "pipeline", "llm", "gpt", "claude", "opus", "model", "agent":
            return 0.14
        default:
            return 0.12
        }
    }

    private func painDemandScore(terms: [String], comments: Int) -> Double {
        guard !terms.isEmpty else {
            return 0
        }
        let termSignal = min(Double(terms.count) * 0.22, 0.88)
        let commentSignal = min(Double(comments) / 250, 1) * 0.12
        return clamp(termSignal + commentSignal)
    }

    private func evidenceQualityScore(item: HackerNewsItem) -> Double {
        var score = item.externalURL == nil ? 0.46 : 0.78
        if item.title?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false {
            score += 0.08
        }
        if (item.score ?? 0) > 0 || (item.descendants ?? 0) > 0 {
            score += 0.06
        }
        return clamp(score)
    }

    private func noveltyScore(title: String, commercialTerms: [String], ageHours: Double) -> Double {
        let lowercased = title.lowercased()
        var score = 0.18
        if lowercased.contains("show hn") || commercialTerms.contains("launch") {
            score += 0.22
        }
        if commercialTerms.contains("open source") || commercialTerms.contains("ai agent") || commercialTerms.contains("llm") || commercialTerms.contains("gpt") || commercialTerms.contains("claude") || commercialTerms.contains("opus") || commercialTerms.contains("model") || commercialTerms.contains("inference") {
            score += 0.18
        }
        score += recencyFactor(ageHours: ageHours) * 0.30
        return clamp(score)
    }

    private func urgencyScore(attentionScore: Double, comments: Int, ageHours: Double) -> Double {
        guard ageHours <= 24 * 7 else {
            return 0.12
        }
        let commentSignal = min(Double(comments) / 180, 1)
        let recency = recencyFactor(ageHours: ageHours)
        return clamp((commentSignal * 0.52) + (attentionScore * 0.28) + (recency * 0.20))
    }

    private func riskScore(title: String, comments: Int, painDemandScore: Double) -> Double {
        let lowercased = title.lowercased()
        var score = min(Double(comments) / 220, 1) * 0.45
        score += painDemandScore * 0.35
        if lowercased.contains("broken") || lowercased.contains("outage") || lowercased.contains("failed") {
            score += 0.20
        }
        return clamp(score)
    }

    private func finalConfidenceScore(
        attentionScore: Double,
        commercialRelevanceScore: Double,
        painDemandScore: Double,
        buyerIntentScore: Double,
        monetizationAngleScore: Double,
        evidenceQualityScore: Double,
        noveltyScore: Double,
        urgencyScore: Double,
        riskScore: Double
    ) -> Double {
        clamp(
            0.03
            + (attentionScore * 0.10)
            + (commercialRelevanceScore * 0.20)
            + (painDemandScore * 0.15)
            + (buyerIntentScore * 0.19)
            + (monetizationAngleScore * 0.17)
            + (evidenceQualityScore * 0.08)
            + (noveltyScore * 0.05)
            + (urgencyScore * 0.07)
            - (riskScore * 0.04)
        )
    }

    private func confidenceCapLimit(
        category: HackerNewsCommercialCategory,
        buyerIntent: HackerNewsBuyerIntent,
        monetizationAngle: HackerNewsMonetizationAngle,
        commercialRelevanceScore: Double,
        painDemandScore: Double
    ) -> Double? {
        var caps: [Double] = []
        if buyerIntent == .none && monetizationAngle == .none {
            caps.append(0.35)
        }
        if category == .consumerCuriosity || category == .researchOnly {
            caps.append(0.40)
        }
        if commercialRelevanceScore < 0.25,
           painDemandScore < 0.25,
           buyerIntent != .moderate,
           buyerIntent != .strong,
           monetizationAngle == .none {
            caps.append(0.45)
        }
        return caps.min()
    }

    private func urgencyLevel(explanation: HackerNewsOpportunityScoringExplanation) -> OpportunityUrgency {
        guard !explanation.stalePostReducedUrgency else {
            return .low
        }
        switch explanation.urgencyScore {
        case 0.78...:
            return .immediate
        case 0.55..<0.78:
            return .high
        case 0.32..<0.55:
            return .medium
        default:
            return .low
        }
    }

    private func riskLevel(score: Double) -> OpportunityRiskLevel {
        switch score {
        case 0.65...:
            return .high
        case 0.35..<0.65:
            return .medium
        default:
            return .low
        }
    }

    private func recencyFactor(ageHours: Double) -> Double {
        switch ageHours {
        case ..<0:
            return 1
        case 0..<24:
            return 1
        case 24..<(24 * 3):
            return 0.55
        case (24 * 3)..<(24 * 7):
            return 0.25
        default:
            return 0
        }
    }

    private func ageHours(for item: HackerNewsItem) -> Double {
        guard let date = item.storyDate else {
            return 0
        }
        return now.timeIntervalSince(date) / 3_600
    }

    private func classifyCommercialCategory(
        text: String,
        commercialTerms: [String]
    ) -> HackerNewsCommercialCategory {
        let hasCommercialTerms = !commercialTerms.isEmpty
        if containsAny(in: text, terms: Self.consumerCuriosityTerms), !hasCommercialTerms {
            return .consumerCuriosity
        }
        if containsAny(in: text, terms: Self.securityTerms) {
            return .securityCompliance
        }
        if containsAny(in: text, terms: Self.paymentsTerms) {
            return .paymentsBilling
        }
        if containsAny(in: text, terms: Self.dataInfrastructureTerms) {
            return .dataInfrastructure
        }
        if containsAny(in: text, terms: Self.cloudInfrastructureTerms) {
            return .cloudInfrastructure
        }
        if containsAny(in: text, terms: Self.aiInfrastructureTerms) {
            return .aiModelInfrastructure
        }
        if containsAny(in: text, terms: Self.openSourceTerms), containsAny(in: text, terms: ["open source", "repo", "license"]) {
            return .openSourceCommercialization
        }
        if containsAny(in: text, terms: Self.developerToolingTerms) {
            return .developerTooling
        }
        if containsAny(in: text, terms: Self.productivityTerms) {
            return .productivityAutomation
        }
        if containsAny(in: text, terms: Self.customerSupportTerms) {
            return .customerSupport
        }
        if containsAny(in: text, terms: Self.enterpriseTerms) {
            return .enterpriseWorkflow
        }
        if containsAny(in: text, terms: Self.researchOnlyTerms), !hasCommercialTerms {
            return .researchOnly
        }
        if containsAny(in: text, terms: Self.consumerCuriosityTerms) {
            return .consumerCuriosity
        }
        return .unknown
    }

    private func classifyBuyerIntent(
        text: String,
        category: HackerNewsCommercialCategory,
        commercialTerms: [String],
        painTerms: [String]
    ) -> HackerNewsBuyerIntent {
        if (category == .consumerCuriosity || category == .researchOnly), painTerms.isEmpty {
            return .none
        }
        if !painTerms.isEmpty || containsAny(in: text, terms: Self.strongBuyerIntentTerms) {
            return .strong
        }
        if containsAny(in: text, terms: Self.moderateBuyerIntentTerms) {
            return .moderate
        }
        switch category {
        case .developerTooling, .aiModelInfrastructure, .openSourceCommercialization, .enterpriseWorkflow, .securityCompliance, .cloudInfrastructure, .dataInfrastructure, .paymentsBilling, .customerSupport, .productivityAutomation:
            return commercialTerms.isEmpty ? .weak : .moderate
        case .consumerCuriosity, .researchOnly, .unknown:
            return commercialTerms.isEmpty ? .none : .weak
        }
    }

    private func classifyMonetizationAngle(
        text: String,
        category: HackerNewsCommercialCategory,
        commercialTerms: [String],
        painTerms: [String],
        buyerIntent: HackerNewsBuyerIntent
    ) -> HackerNewsMonetizationAngle {
        if category == .consumerCuriosity || category == .researchOnly || buyerIntent == .none {
            return .none
        }
        if containsAny(in: text, terms: ["pricing", "cost", "expensive", "vendor lock-in", "alternative to"]) {
            return .competitiveMonitoring
        }
        if category == .securityCompliance || containsAny(in: text, terms: Self.securityTerms) {
            return .complianceBrief
        }
        let openSourceTool = containsAny(in: text, terms: ["open source", "github", "repo", "license"])
            && containsAny(in: text, terms: ["tool", "devtool", "developer tool", "framework", "library", "workflow"])
        if openSourceTool {
            return .hostedAlternative
        }
        if containsAny(in: text, terms: ["api", "sdk"]) {
            return .apiWrapper
        }
        if containsAny(in: text, terms: ["integration"]) {
            return .integrationGuide
        }
        if category == .dataInfrastructure || category == .cloudInfrastructure || containsAny(in: text, terms: ["database", "cloud", "migration", "kubernetes", "serverless", "deployment"]) {
            return .migrationTool
        }
        if category == .aiModelInfrastructure || containsAny(in: text, terms: ["ai", "llm", "gpt", "claude", "opus", "model", "inference", "training", "embedding", "agent"]) {
            return .paidReport
        }
        if category == .enterpriseWorkflow || category == .productivityAutomation || category == .customerSupport || !painTerms.isEmpty {
            return .implementationService
        }
        if category == .developerTooling {
            return .developerEducation
        }
        return commercialTerms.isEmpty ? .none : .developerEducation
    }

    private func buyerIntentScore(for buyerIntent: HackerNewsBuyerIntent) -> Double {
        switch buyerIntent {
        case .strong:
            return 0.92
        case .moderate:
            return 0.62
        case .weak:
            return 0.28
        case .none:
            return 0
        }
    }

    private func monetizationAngleScore(for angle: HackerNewsMonetizationAngle) -> Double {
        switch angle {
        case .hostedAlternative, .migrationTool:
            return 0.86
        case .apiWrapper, .complianceBrief:
            return 0.82
        case .integrationGuide, .implementationService, .competitiveMonitoring:
            return 0.76
        case .paidReport:
            return 0.64
        case .developerEducation:
            return 0.52
        case .none:
            return 0
        }
    }

    private func thesis(
        title: String,
        score: Int,
        comments: Int,
        angle: String,
        explanation: HackerNewsOpportunityScoringExplanation
    ) -> String {
        let commercialText = explanation.matchedCommercialTerms.isEmpty ? "no strong commercial terms" : explanation.matchedCommercialTerms.joined(separator: ", ")
        let painText = explanation.matchedPainTerms.isEmpty ? "no explicit pain terms" : explanation.matchedPainTerms.joined(separator: ", ")
        let evidenceText = explanation.sourceURLImprovedEvidence ? "an external source URL" : "HN discussion fallback only"
        let weakening = weakeningFactors(for: explanation).joined(separator: " ")
        return "Signal: Hacker News discussion around \"\(title)\" is attracting developer attention. Commercial category: \(explanation.commercialCategory.rawValue). Buyer intent: \(explanation.buyerIntent.rawValue). Monetization angle: \(explanation.monetizationAngle.rawValue) - \(angle) Why it matters: matched commercial signals \(commercialText); pain/demand signals \(painText). Evidence: HN score \(score), \(comments) comments, and \(evidenceText). Caveat: \(weakening)"
    }

    private func weakeningFactors(for explanation: HackerNewsOpportunityScoringExplanation) -> [String] {
        var factors: [String] = []
        if explanation.matchedPainTerms.isEmpty {
            factors.append("No explicit buyer pain is visible.")
        }
        if explanation.buyerIntent == .weak || explanation.buyerIntent == .none {
            factors.append("Buyer intent is \(explanation.buyerIntent.rawValue).")
        }
        if explanation.monetizationAngle == .none {
            factors.append("No concrete monetization angle was detected.")
        }
        if !explanation.sourceURLImprovedEvidence {
            factors.append("Evidence is limited to the HN discussion.")
        }
        if explanation.stalePostReducedUrgency {
            factors.append("The stale timestamp reduced urgency.")
        }
        if explanation.confidenceCapApplied {
            factors.append("Confidence was capped by weak buyer intent, weak monetization, or curiosity/research classification.")
        }
        if factors.isEmpty {
            factors.append("Execution risk remains, but the signal has traceable commercial and evidence support.")
        }
        return factors
    }

    private func monetizationDescription(for angle: HackerNewsMonetizationAngle) -> String {
        switch angle {
        case .hostedAlternative:
            return "test a hosted alternative, support service, or implementation service for the open-source workflow."
        case .integrationGuide:
            return "create an integration guide, API implementation service, or developer workflow report."
        case .competitiveMonitoring:
            return "build a competitive monitoring report, migration advisory, or buyer-facing cost comparison."
        case .implementationService:
            return "offer an implementation service, workflow automation product, or operational playbook."
        case .paidReport:
            return "sell a paid technical report, model evaluation, or implementation service around the emerging AI workflow."
        case .apiWrapper:
            return "build an API wrapper, SDK helper, integration service, or technical buyer report."
        case .migrationTool:
            return "test a migration tool, hosted infrastructure workflow, or implementation service."
        case .complianceBrief:
            return "produce a compliance brief, security review service, or implementation guide."
        case .developerEducation:
            return "create developer education, technical guides, support services, or tooling templates."
        case .none:
            return "treat this as a weak research lead until a buyer, product, report, or service angle appears."
        }
    }

    private func marketCategory(for explanation: HackerNewsOpportunityScoringExplanation, title: String) -> MarketCategory {
        if explanation.matchedCommercialTerms.contains("startup") || explanation.matchedCommercialTerms.contains("launch") {
            return .startups
        }
        switch explanation.commercialCategory {
        case .developerTooling, .aiModelInfrastructure, .openSourceCommercialization, .enterpriseWorkflow, .securityCompliance, .cloudInfrastructure, .dataInfrastructure, .paymentsBilling, .customerSupport, .productivityAutomation:
            return .enterpriseSoftware
        case .consumerCuriosity, .researchOnly, .unknown:
            if explanation.painDemandScore > 0.25 || title.lowercased().contains("problem") {
                return .productDemand
            }
            return .news
        }
    }

    private func makeEvidence(item: HackerNewsItem) -> EvidenceItem {
        EvidenceItem(
            id: HackerNewsItem.stableUUID(itemID: item.id, salt: 51),
            kind: .source,
            title: item.displayTitle,
            detail: "Hacker News story score \(item.score ?? 0), comments \(item.descendants ?? 0).",
            url: item.bestSourceURL,
            source: "Hacker News",
            capturedAt: item.storyDate ?? now,
            confidence: item.externalURL == nil ? 0.66 : 0.84
        )
    }

    private func searchableText(title: String, item: HackerNewsItem) -> String {
        [title, item.url, item.type]
            .compactMap { $0 }
            .joined(separator: " ")
    }

    private func containsAny(in text: String, terms: [String]) -> Bool {
        !matchedTerms(in: text, terms: terms).isEmpty
    }

    private func matchedTerms(in title: String, terms: [String]) -> [String] {
        let lowercased = title.lowercased()
        let titleTokens = normalizedTokens(in: lowercased)
        let tokenSet = Set(titleTokens)

        return terms.filter { term in
            let termTokens = normalizedTokens(in: term.lowercased())
            guard !termTokens.isEmpty else {
                return false
            }
            if termTokens.count == 1, let token = termTokens.first {
                return tokenSet.contains(token)
            }
            return containsPhrase(termTokens, in: titleTokens)
        }
    }

    private func normalizedTokens(in value: String) -> [String] {
        let rawTokens = value.split { character in
            !character.unicodeScalars.allSatisfy { scalar in
                CharacterSet.alphanumerics.contains(scalar) || scalar == "'"
            }
        }
        return rawTokens
            .map { singularized(String($0)) }
            .filter { !$0.isEmpty }
    }

    private func singularized(_ token: String) -> String {
        let lowercased = token.lowercased()
        guard lowercased.count > 3, lowercased.hasSuffix("s") else {
            return lowercased
        }
        return String(lowercased.dropLast())
    }

    private func containsPhrase(_ phraseTokens: [String], in titleTokens: [String]) -> Bool {
        guard phraseTokens.count <= titleTokens.count else {
            return false
        }
        if phraseTokens.isEmpty {
            return false
        }
        for index in 0...(titleTokens.count - phraseTokens.count) {
            let window = Array(titleTokens[index..<(index + phraseTokens.count)])
            if window == phraseTokens {
                return true
            }
        }
        return false
    }

    private func qualityNotes(
        category: HackerNewsCommercialCategory,
        buyerIntent: HackerNewsBuyerIntent,
        buyerIntentScore: Double,
        monetizationAngle: HackerNewsMonetizationAngle,
        monetizationAngleScore: Double,
        commercialTerms: [String],
        painTerms: [String],
        comments: Int,
        hasExternalURL: Bool,
        ageHours: Double,
        timestampWasMissing: Bool,
        confidenceCapApplied: Bool
    ) -> [String] {
        var notes: [String] = []
        notes.append("Commercial category: \(category.rawValue).")
        notes.append("Buyer intent: \(buyerIntent.rawValue) (\(percent(buyerIntentScore))).")
        notes.append("Monetization angle: \(monetizationAngle.rawValue) (\(percent(monetizationAngleScore))).")

        if commercialTerms.isEmpty {
            notes.append("No commercial relevance terms were detected.")
        } else {
            notes.append("Commercial relevance terms: \(commercialTerms.joined(separator: ", ")).")
        }

        if painTerms.isEmpty {
            notes.append("No explicit pain or demand terms were detected.")
        } else {
            notes.append("Pain/demand terms: \(painTerms.joined(separator: ", ")).")
        }

        switch comments {
        case 150...:
            notes.append("Comment count strongly affected urgency.")
        case 75...:
            notes.append("Comment count affected urgency.")
        case 20...:
            notes.append("Comment count modestly affected urgency.")
        default:
            notes.append("Comment count did not materially affect urgency.")
        }

        if hasExternalURL {
            notes.append("An external URL improved evidence completeness.")
        } else {
            notes.append("No external URL; evidence falls back to the Hacker News discussion URL.")
        }

        if timestampWasMissing {
            notes.append("Missing timestamp; recency was treated as current.")
        } else if ageHours > 24 * 7 {
            notes.append("The stale timestamp reduced urgency.")
        } else if ageHours <= 24 {
            notes.append("Fresh timestamp preserved urgency.")
        } else {
            notes.append("Older timestamp partially reduced recency boost.")
        }

        if confidenceCapApplied {
            notes.append("Confidence cap applied because buyer intent, monetization, or commercial category was too weak.")
        }

        return notes
    }

    private func itemID(from signal: NormalizedSignal) -> Int? {
        guard let reference = signal.rawPayloadReference else {
            return nil
        }
        return Int(reference.replacingOccurrences(of: "hn://item/", with: ""))
    }

    private func percent(_ value: Double) -> String {
        "\(Int((clamp(value) * 100).rounded()))%"
    }

    private func clamp(_ value: Double) -> Double {
        min(max(value, 0), 1)
    }
}
