import Foundation

public struct RateLimitDecision: Codable, Hashable, Sendable {
    public let sourceID: String
    public let isAllowed: Bool
    public let remainingRequests: Int?
    public let resetAt: Date?
    public let retryAfterSeconds: Double?
    public let reason: String?

    public init(
        sourceID: String,
        isAllowed: Bool,
        remainingRequests: Int? = nil,
        resetAt: Date? = nil,
        retryAfterSeconds: Double? = nil,
        reason: String? = nil
    ) {
        self.sourceID = sourceID
        self.isAllowed = isAllowed
        self.remainingRequests = remainingRequests
        self.resetAt = resetAt
        self.retryAfterSeconds = retryAfterSeconds
        self.reason = reason
    }

    public var sourceRateLimitState: SourceRateLimitState {
        SourceRateLimitState(
            remainingRequests: remainingRequests,
            resetAt: resetAt,
            retryAfterSeconds: retryAfterSeconds
        )
    }
}

public actor RateLimitCoordinator {
    private struct WindowState: Sendable {
        var attempts: [Date] = []
        var cooldownUntil: Date?
    }

    private var stateBySourceID: [String: WindowState] = [:]

    public init() {}

    public func check(
        sourceID: String,
        policy: RateLimitPolicy,
        at date: Date = Date()
    ) -> RateLimitDecision {
        var state = stateBySourceID[sourceID] ?? WindowState()
        pruneAttempts(&state, policy: policy, at: date)
        return evaluate(sourceID: sourceID, state: state, policy: policy, at: date, recordsAttempt: false)
    }

    public func checkAndRecordAttempt(
        sourceID: String,
        policy: RateLimitPolicy,
        at date: Date = Date()
    ) -> RateLimitDecision {
        var state = stateBySourceID[sourceID] ?? WindowState()
        pruneAttempts(&state, policy: policy, at: date)

        let decision = evaluate(sourceID: sourceID, state: state, policy: policy, at: date, recordsAttempt: true)
        if decision.isAllowed {
            state.attempts.append(date)
        }

        stateBySourceID[sourceID] = state
        return decision
    }

    public func recordAttempt(sourceID: String, policy: RateLimitPolicy, at date: Date = Date()) {
        var state = stateBySourceID[sourceID] ?? WindowState()
        pruneAttempts(&state, policy: policy, at: date)
        state.attempts.append(date)
        stateBySourceID[sourceID] = state
    }

    public func recordSuccess(sourceID: String, at date: Date = Date()) {
        _ = date
        if stateBySourceID[sourceID] == nil {
            stateBySourceID[sourceID] = WindowState()
        }
    }

    public func recordFailure(sourceID: String, policy: RateLimitPolicy, at date: Date = Date()) {
        var state = stateBySourceID[sourceID] ?? WindowState()
        if let cooldownSeconds = policy.cooldownSeconds, cooldownSeconds > 0 {
            state.cooldownUntil = date.addingTimeInterval(TimeInterval(cooldownSeconds))
        }
        stateBySourceID[sourceID] = state
    }

    public func reset(sourceID: String) {
        stateBySourceID.removeValue(forKey: sourceID)
    }

    private func evaluate(
        sourceID: String,
        state: WindowState,
        policy: RateLimitPolicy,
        at date: Date,
        recordsAttempt: Bool
    ) -> RateLimitDecision {
        if let cooldownUntil = state.cooldownUntil, cooldownUntil > date {
            return RateLimitDecision(
                sourceID: sourceID,
                isAllowed: false,
                remainingRequests: 0,
                resetAt: cooldownUntil,
                retryAfterSeconds: cooldownUntil.timeIntervalSince(date),
                reason: "Source is cooling down after a failure."
            )
        }

        guard let capacity = effectiveCapacity(for: policy) else {
            return RateLimitDecision(sourceID: sourceID, isAllowed: true)
        }

        let used = state.attempts.count
        guard used < capacity else {
            let resetAt = resetDate(for: state, policy: policy, at: date)
            return RateLimitDecision(
                sourceID: sourceID,
                isAllowed: false,
                remainingRequests: 0,
                resetAt: resetAt,
                retryAfterSeconds: resetAt.map { max(0, $0.timeIntervalSince(date)) },
                reason: "Rate limit capacity is exhausted."
            )
        }

        let projectedUsed = recordsAttempt ? used + 1 : used
        return RateLimitDecision(
            sourceID: sourceID,
            isAllowed: true,
            remainingRequests: max(0, capacity - projectedUsed),
            resetAt: resetDate(for: state, policy: policy, at: date)
        )
    }

    private func pruneAttempts(
        _ state: inout WindowState,
        policy: RateLimitPolicy,
        at date: Date
    ) {
        guard let windowSeconds = policy.windowSeconds, windowSeconds > 0 else {
            return
        }

        state.attempts = state.attempts.filter {
            date.timeIntervalSince($0) < TimeInterval(windowSeconds)
        }
    }

    private func resetDate(
        for state: WindowState,
        policy: RateLimitPolicy,
        at date: Date
    ) -> Date? {
        guard let windowSeconds = policy.windowSeconds, windowSeconds > 0 else {
            return nil
        }

        guard let earliestAttempt = state.attempts.min() else {
            return date.addingTimeInterval(TimeInterval(windowSeconds))
        }

        return earliestAttempt.addingTimeInterval(TimeInterval(windowSeconds))
    }

    private func effectiveCapacity(for policy: RateLimitPolicy) -> Int? {
        let values = [policy.maxRequests, policy.burstLimit]
            .compactMap { $0 }
            .filter { $0 > 0 }

        return values.min()
    }
}
