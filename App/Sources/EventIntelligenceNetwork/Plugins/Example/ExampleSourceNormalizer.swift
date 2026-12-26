import Foundation

public struct ExampleSourceNormalizer: SourceNormalizer {
    public let sourceID = ExampleSourceAdapter.sourceID

    public let supportedSchemaVersions: [SourceSchemaVersion] = [
        SourceSchemaVersion(
            sourceID: ExampleSourceAdapter.sourceID,
            major: 1,
            minor: 0,
            patch: 0,
            rawLabel: "example-prediction-market-v1"
        )
    ]

    public init() {}

    public func normalize(
        _ input: NormalizationInput,
        context: NormalizationContext
    ) async -> NormalizationOutput {
        guard input.sourceID == sourceID else {
            return .failure(
                input: input,
                errors: [.sourceMismatch(expectedSourceID: sourceID, actualSourceID: input.sourceID)]
            )
        }

        guard supportedSchemaVersions.contains(input.sourceSchemaVersion),
              context.allows(schemaVersion: input.sourceSchemaVersion) else {
            return .failure(
                input: input,
                errors: [.unsupportedSchemaVersion(sourceID: input.sourceID, schemaVersion: input.sourceSchemaVersion)]
            )
        }

        guard input.payloadEnvelope.rawSizeBytes <= context.maximumPayloadSizeBytes else {
            return .failure(
                input: input,
                errors: [
                    .payloadTooLarge(
                        sourceID: input.sourceID,
                        byteCount: input.payloadEnvelope.rawSizeBytes,
                        maximumByteCount: context.maximumPayloadSizeBytes
                    )
                ]
            )
        }

        guard let payloadData = input.payloadDataForParsing, !payloadData.isEmpty else {
            return .failure(
                input: input,
                errors: [.missingPayload(sourceID: input.sourceID)]
            )
        }

        let payload: [String: Any]
        do {
            let object = try JSONSerialization.jsonObject(with: payloadData)
            guard let dictionary = object as? [String: Any] else {
                return .failure(
                    input: input,
                    errors: [.malformedPayload(sourceID: input.sourceID, reason: "Root JSON value must be an object.")]
                )
            }
            payload = dictionary
        } catch {
            return .failure(
                input: input,
                errors: [.malformedPayload(sourceID: input.sourceID, reason: "Payload is not valid JSON.")]
            )
        }

        let fieldReport = extractFields(from: payload)
        let missingFieldCount = fieldReport.missingFields.count
        let malformedFieldCount = fieldReport.malformedFields.count

        if context.strictMode && (missingFieldCount > 0 || malformedFieldCount > 0) {
            return .failure(
                input: input,
                qualityReport: qualityReport(
                    parseSuccess: true,
                    missingFieldCount: missingFieldCount,
                    malformedFieldCount: malformedFieldCount,
                    hasEvidence: false,
                    entityCount: 0,
                    hasEvent: false
                ),
                warnings: fieldReport.warnings,
                errors: [
                    .strictModeViolation(
                        sourceID: input.sourceID,
                        reason: "Missing fields: \(fieldReport.missingFields.sorted().joined(separator: ", ")); malformed fields: \(fieldReport.malformedFields.keys.sorted().joined(separator: ", "))"
                    )
                ]
            )
        }

        guard let market = fieldReport.market else {
            return .failure(
                input: input,
                qualityReport: qualityReport(
                    parseSuccess: true,
                    missingFieldCount: missingFieldCount,
                    malformedFieldCount: malformedFieldCount,
                    hasEvidence: false,
                    entityCount: 0,
                    hasEvent: false
                ),
                warnings: fieldReport.warnings,
                errors: [.missingRequiredField(sourceID: input.sourceID, field: "market")]
            )
        }

        guard let volume24h = fieldReport.volume24h else {
            return .failure(
                input: input,
                qualityReport: qualityReport(
                    parseSuccess: true,
                    missingFieldCount: missingFieldCount,
                    malformedFieldCount: malformedFieldCount,
                    hasEvidence: false,
                    entityCount: 0,
                    hasEvent: false
                ),
                warnings: fieldReport.warnings,
                errors: [.missingRequiredField(sourceID: input.sourceID, field: "volume24h")]
            )
        }

        let sourceMetadata = input.sourceMetadata ?? context.sourceMetadata
        let sourceName = sourceMetadata?.displayName ?? input.sourceID
        let sourceType = sourceMetadata?.sourceType ?? .syntheticExample
        let sourceURL = sourceMetadata?.homepageURL
        let eventTags = fieldReport.eventTags.isEmpty ? ["Prediction Market"] : fieldReport.eventTags
        let yesPriceText = fieldReport.yesPrice.map(formatDecimal) ?? "unknown"

        var metadata = [
            "market": market,
            "volume24h": formatDecimal(volume24h),
            "noPrice": fieldReport.noPrice.map(formatDecimal) ?? "unknown",
            "eventTags": eventTags.joined(separator: ","),
            "normalizationSchemaVersion": input.sourceSchemaVersion.rawLabel,
            "normalizationTraceID": input.traceID
        ]
        if let yesPrice = fieldReport.yesPrice {
            metadata["yesPrice"] = formatDecimal(yesPrice)
        }

        let rawSignal = RawSignal(
            id: input.requestID,
            sourceType: sourceType,
            sourceName: sourceName,
            sourceURL: sourceURL,
            receivedAt: input.fetchedAt,
            content: "Prediction market \(market) shows 24h volume \(formatDecimal(volume24h)) with yes price \(yesPriceText).",
            payloadReference: input.fetchResultReference,
            metadata: metadata
        )

        let evidence = EvidenceItem(
            id: input.requestID,
            kind: .marketData,
            title: "Prediction market normalized payload",
            detail: "Normalized source payload reports 24h volume \(formatDecimal(volume24h)) and yes price \(yesPriceText).",
            url: sourceURL,
            source: sourceName,
            capturedAt: input.fetchedAt,
            confidence: fieldReport.yesPrice == nil ? 0.68 : 0.86
        )

        let entityExtractions = makeEntityExtractions(
            sourceID: input.sourceID,
            eventTags: eventTags,
            evidenceID: evidence.id
        )
        let eventExtraction = makeEventExtraction(
            sourceID: input.sourceID,
            market: market,
            timestamp: input.fetchedAt,
            evidenceID: evidence.id,
            yesPrice: fieldReport.yesPrice,
            volume24h: volume24h
        )

        let normalizedSignal = NormalizedSignal(
            id: input.requestID,
            rawSignalID: rawSignal.id,
            title: market,
            summary: rawSignal.content,
            source: sourceName,
            sourceURL: sourceURL,
            timestamp: input.fetchedAt,
            entities: entityExtractions.map(\.entity.name),
            marketCategory: .regulation,
            sentiment: .mixed,
            confidenceScore: qualityReport(
                parseSuccess: true,
                missingFieldCount: missingFieldCount,
                malformedFieldCount: malformedFieldCount,
                hasEvidence: true,
                entityCount: entityExtractions.count,
                hasEvent: true
            ).overallConfidence,
            evidence: [evidence],
            tags: eventTags,
            rawPayloadReference: input.fetchResultReference
        )

        let quality = qualityReport(
            parseSuccess: true,
            missingFieldCount: missingFieldCount,
            malformedFieldCount: malformedFieldCount,
            hasEvidence: true,
            entityCount: entityExtractions.count,
            hasEvent: true
        )

        return NormalizationOutput(
            sourceID: input.sourceID,
            requestID: input.requestID,
            traceID: input.traceID,
            rawSignals: [rawSignal],
            normalizedSignals: [normalizedSignal],
            evidenceItems: [evidence],
            entityExtractions: entityExtractions,
            eventExtractions: [eventExtraction],
            qualityReport: quality,
            warnings: input.warnings + fieldReport.warnings
        )
    }

    private struct FieldReport {
        var market: String?
        var volume24h: Double?
        var yesPrice: Double?
        var noPrice: Double?
        var eventTags: [String]
        var missingFields: Set<String>
        var malformedFields: [String: String]
        var warnings: [String]
    }

    private func extractFields(from payload: [String: Any]) -> FieldReport {
        var missingFields: Set<String> = []
        var malformedFields: [String: String] = [:]
        var warnings: [String] = []

        let market = stringValue(payload["market"])
        if market == nil {
            missingFields.insert("market")
            warnings.append("Missing market.")
        }

        let volume24h = numericValue(payload["volume24h"])
        if volume24h == nil {
            missingFields.insert("volume24h")
            warnings.append("Missing volume24h.")
        }

        let yesPrice = numericValue(payload["yesPrice"])
        if yesPrice == nil {
            missingFields.insert("yesPrice")
            warnings.append("Missing yesPrice.")
        }

        let noPrice = numericValue(payload["noPrice"])
        if noPrice == nil {
            missingFields.insert("noPrice")
            warnings.append("Missing noPrice.")
        }

        let eventTags: [String]
        if let rawTags = payload["eventTags"] as? [String] {
            eventTags = rawTags
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
            if eventTags.isEmpty {
                missingFields.insert("eventTags")
                warnings.append("Missing eventTags.")
            }
        } else if payload["eventTags"] == nil {
            eventTags = []
            missingFields.insert("eventTags")
            warnings.append("Missing eventTags.")
        } else {
            eventTags = []
            malformedFields["eventTags"] = "Expected an array of strings."
            warnings.append("Malformed eventTags.")
        }

        for key in ["market"] where payload[key] != nil && stringValue(payload[key]) == nil {
            malformedFields[key] = "Expected a non-empty string."
        }

        for key in ["volume24h", "yesPrice", "noPrice"] where payload[key] != nil && numericValue(payload[key]) == nil {
            malformedFields[key] = "Expected a number."
        }

        return FieldReport(
            market: market,
            volume24h: volume24h,
            yesPrice: yesPrice,
            noPrice: noPrice,
            eventTags: eventTags,
            missingFields: missingFields,
            malformedFields: malformedFields,
            warnings: warnings
        )
    }

    private func makeEntityExtractions(
        sourceID: String,
        eventTags: [String],
        evidenceID: UUID
    ) -> [NormalizedEntityExtraction] {
        eventTags.map { tag in
            let slug = slugify(tag)
            let kind: EntityKind
            switch tag.lowercased() {
            case let value where value.contains("ai"):
                kind = .technology
            case let value where value.contains("regulation"):
                kind = .regulation
            case let value where value.contains("market"):
                kind = .market
            default:
                kind = .unknown
            }

            let entity = EntityNode(
                id: "entity:\(sourceID):\(slug)",
                name: tag,
                kind: kind,
                metadata: ["sourceID": sourceID]
            )

            return NormalizedEntityExtraction(
                id: "entity-extraction:\(sourceID):\(slug)",
                entity: entity,
                sourceField: "eventTags",
                confidence: kind == .unknown ? 0.55 : 0.86,
                evidenceIDs: [evidenceID],
                metadata: ["normalizer": "ExampleSourceNormalizer"]
            )
        }
    }

    private func makeEventExtraction(
        sourceID: String,
        market: String,
        timestamp: Date,
        evidenceID: UUID,
        yesPrice: Double?,
        volume24h: Double
    ) -> NormalizedEventExtraction {
        let event = EventNode(
            id: "event:\(sourceID):\(slugify(market))",
            title: market,
            category: .regulation,
            timestamp: timestamp,
            summary: "Prediction-market event with 24h volume \(formatDecimal(volume24h)) and yes price \(yesPrice.map(formatDecimal) ?? "unknown").",
            metadata: [
                "sourceID": sourceID,
                "volume24h": formatDecimal(volume24h),
                "yesPrice": yesPrice.map(formatDecimal) ?? "unknown"
            ]
        )

        return NormalizedEventExtraction(
            id: "event-extraction:\(sourceID):\(slugify(market))",
            event: event,
            sourceField: "market",
            confidence: yesPrice == nil ? 0.72 : 0.88,
            evidenceIDs: [evidenceID],
            metadata: ["normalizer": "ExampleSourceNormalizer"]
        )
    }

    private func qualityReport(
        parseSuccess: Bool,
        missingFieldCount: Int,
        malformedFieldCount: Int,
        hasEvidence: Bool,
        entityCount: Int,
        hasEvent: Bool
    ) -> NormalizationQualityReport {
        NormalizationQualityReport(
            parseSuccess: parseSuccess,
            schemaMatchConfidence: parseSuccess ? 1 : 0,
            missingFieldCount: missingFieldCount,
            malformedFieldCount: malformedFieldCount,
            evidenceCompleteness: hasEvidence ? 1 : 0,
            entityExtractionConfidence: entityCount > 0 ? 0.86 : 0,
            eventExtractionConfidence: hasEvent ? 0.88 : 0
        )
    }

    private func stringValue(_ value: Any?) -> String? {
        guard let string = value as? String else {
            return nil
        }

        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private func numericValue(_ value: Any?) -> Double? {
        if let number = value as? NSNumber {
            return number.doubleValue
        }

        if let double = value as? Double {
            return double
        }

        if let int = value as? Int {
            return Double(int)
        }

        if let string = value as? String {
            return Double(string)
        }

        return nil
    }

    private func formatDecimal(_ value: Double) -> String {
        if value.rounded() == value {
            return String(Int(value))
        }

        var text = String(format: "%.4f", value)
        while text.contains(".") && text.hasSuffix("0") {
            text.removeLast()
        }
        if text.hasSuffix(".") {
            text.removeLast()
        }
        return text
    }

    private func slugify(_ value: String) -> String {
        let lowercased = value.lowercased()
        let scalars = lowercased.unicodeScalars.map { scalar -> Character in
            CharacterSet.alphanumerics.contains(scalar) ? Character(scalar) : "-"
        }
        let collapsed = String(scalars)
            .split(separator: "-", omittingEmptySubsequences: true)
            .joined(separator: "-")
        return collapsed.isEmpty ? "unknown" : collapsed
    }
}
