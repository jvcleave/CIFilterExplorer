import CoreImage
import Foundation

enum FilterIssue: String, CaseIterable, Codable {
    case requiresFiniteExtent
    case hasEmptyDefaultExtent
    case failsWithDefaults
    case renderError
    case objcException
}

struct FilterAuditResult {
    let filterName: String
    var issues: Set<FilterIssue> = []
}

final class CIFilterAuditRunner: @unchecked Sendable {
    static let shared = CIFilterAuditRunner()

    private(set) var results: [String: FilterAuditResult] = [:]
    private(set) var filtersRequiringFiniteExtent: Set<String> = []
    private(set) var filtersWithEmptyDefaultExtent: Set<String> = []
    private(set) var filtersFailingWithDefaults: Set<String> = []
    private(set) var filtersWithRenderErrors: Set<String> = []
    private(set) var hasRun = false
    private(set) var logFilePath: String?

    private var logLines: [String] = []

    /// Filters known to call abort() or cause unrecoverable crashes when audited.
    /// These are private Apple filters not useful for general use.
    private let crashingFilters: Set<String> = [
        "CUIGlassHighlight",
        "CUIGlassHighlightFromAlpha",
        "CUIGlassHighlightInternal",
        "CUISDFClamp",
        "CUIShapeAwareGradientMask",
        "CUISimplifiedShapeAwareGradientMask",
    ]

    private init() {}

    // MARK: - Background + Cached Entry Point

    /// Runs the audit on a background thread. Loads from disk cache if available
    /// for the current macOS version; otherwise runs the full audit and caches results.
    func runInBackground(filterModel: CoreImageFilterModel) async {
        await Task.detached(priority: .utility) {
            if self.loadCachedResults() {
                if let url = self.cacheFileURL() {
                    self.logFilePath = url.path
                    Logger.info("[CIFilterAudit] Loaded cached audit results from: \(url.path)")
                }
                return
            }
            self.run(filterModel: filterModel)
            self.saveCacheFile()
        }.value
    }

    // MARK: - Synchronous Audit (called from background)

    func run(filterModel: CoreImageFilterModel) {
        logLines.removeAll()
        results.removeAll()
        filtersRequiringFiniteExtent.removeAll()
        filtersWithEmptyDefaultExtent.removeAll()
        filtersFailingWithDefaults.removeAll()
        filtersWithRenderErrors.removeAll()

        log("[CIFilterAudit] Starting audit...")

        let testExtent = CGRect(x: 0, y: 0, width: 64, height: 64)
        let testImage = createTestImage(extent: testExtent)

        let allFilterNames = filterModel.filterDict.values.flatMap { $0 }
        let uniqueNames = Set(allFilterNames)

        for filterName in uniqueNames.sorted() {
            if crashingFilters.contains(filterName) {
                log("[CIFilterAudit] \(filterName): skipped (known to abort)")
                continue
            }

            let result = auditFilter(
                name: filterName,
                testImage: testImage,
                testExtent: testExtent
            )

            if !result.issues.isEmpty {
                results[filterName] = result

                for issue in result.issues {
                    switch issue {
                    case .requiresFiniteExtent:
                        filtersRequiringFiniteExtent.insert(filterName)
                    case .hasEmptyDefaultExtent:
                        filtersWithEmptyDefaultExtent.insert(filterName)
                    case .failsWithDefaults:
                        filtersFailingWithDefaults.insert(filterName)
                    case .renderError:
                        filtersWithRenderErrors.insert(filterName)
                    case .objcException:
                        filtersWithRenderErrors.insert(filterName)
                    }
                }
            }
        }

        hasRun = true
        logSummary(totalTested: uniqueNames.count)
        writeLogFile()
    }

    // MARK: - Disk Cache

    private struct AuditCache: Codable {
        let filtersRequiringFiniteExtent: [String]
        let filtersWithEmptyDefaultExtent: [String]
        let filtersFailingWithDefaults: [String]
        let filtersWithRenderErrors: [String]
    }

    private func cacheFileURL() -> URL? {
        let fileManager = FileManager.default
        guard let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else { return nil }

        let auditDir = appSupport.appendingPathComponent("CoreImageEffectCreator/Audits")
        try? fileManager.createDirectory(at: auditDir, withIntermediateDirectories: true)

        let version = ProcessInfo.processInfo.operatingSystemVersionString
            .replacingOccurrences(of: " ", with: "_")
            .replacingOccurrences(of: "(", with: "")
            .replacingOccurrences(of: ")", with: "")
        return auditDir.appendingPathComponent("audit_cache_\(version).json")
    }

    private func loadCachedResults() -> Bool {
        guard let url = cacheFileURL(),
              FileManager.default.fileExists(atPath: url.path) else { return false }

        do {
            let data = try Data(contentsOf: url)
            let cache = try JSONDecoder().decode(AuditCache.self, from: data)

            filtersRequiringFiniteExtent = Set(cache.filtersRequiringFiniteExtent)
            filtersWithEmptyDefaultExtent = Set(cache.filtersWithEmptyDefaultExtent)
            filtersFailingWithDefaults = Set(cache.filtersFailingWithDefaults)
            filtersWithRenderErrors = Set(cache.filtersWithRenderErrors)
            hasRun = true
            return true
        } catch {
            Logger.error("[CIFilterAudit] Failed to load cache: \(error)")
            return false
        }
    }

    private func saveCacheFile() {
        guard let url = cacheFileURL() else { return }

        let cache = AuditCache(
            filtersRequiringFiniteExtent: filtersRequiringFiniteExtent.sorted(),
            filtersWithEmptyDefaultExtent: filtersWithEmptyDefaultExtent.sorted(),
            filtersFailingWithDefaults: filtersFailingWithDefaults.sorted(),
            filtersWithRenderErrors: filtersWithRenderErrors.sorted()
        )

        do {
            let data = try JSONEncoder().encode(cache)
            try data.write(to: url, options: .atomic)
            Logger.info("[CIFilterAudit] Cache written to: \(url.path)")
        } catch {
            Logger.error("[CIFilterAudit] Failed to write cache: \(error)")
        }
    }

    // MARK: - Per-Filter Audit

    private func auditFilter(
        name: String,
        testImage: CIImage,
        testExtent: CGRect
    ) -> FilterAuditResult {
        var result = FilterAuditResult(filterName: name)

        guard let filter = CIFilter(name: name) else { return result }

        // Check for empty default extent parameters
        for key in filter.inputKeys {
            guard let attr = filter.attributes[key] as? [String: Any] else { continue }
            let classType = attr[kCIAttributeClass] as? String
            let attributeType = attr[kCIAttributeType] as? String
            let looksLikeExtentVector = classType == "CIVector"
                && (attributeType == kCIAttributeTypeRectangle || key.lowercased().contains("extent"))

            if looksLikeExtentVector {
                if let defaultVec = attr[kCIAttributeDefault] as? CIVector,
                   defaultVec.count >= 4,
                   defaultVec.cgRectValue.isEmpty
                {
                    result.issues.insert(.hasEmptyDefaultExtent)
                    log("[CIFilterAudit] \(name): hasEmptyDefaultExtent (\(key))")
                }
            }
        }

        // Test with finite input (wrapped to catch NSExceptions)
        var finiteOutput: CIImage?
        var finiteRenderOK = false

        let finiteSuccess = ObjCExceptionCatcher.`try`({
            filter.setValue(testImage, forKey: kCIInputImageKey)
            filter.setDefaultsForMissingParameters(sourceExtent: testExtent, sourceImage: testImage)

            guard filter.allRequiredParametersSet else {
                result.issues.insert(.failsWithDefaults)
                return
            }

            finiteOutput = filter.outputImage
            if let output = finiteOutput {
                finiteRenderOK = self.testRender(output, extent: testExtent)
            }
        }, error: { exception in
            result.issues.insert(.objcException)
            self.log("[CIFilterAudit] \(name): objcException (finite) — \(exception.name.rawValue): \(exception.reason ?? "unknown")")
        })

        if !finiteSuccess {
            return result
        }

        if result.issues.contains(.failsWithDefaults) {
            log("[CIFilterAudit] \(name): failsWithDefaults")
            return result
        }

        if finiteOutput == nil {
            result.issues.insert(.failsWithDefaults)
            log("[CIFilterAudit] \(name): failsWithDefaults (nil outputImage)")
            return result
        }

        // Test with infinite (clamped) input to detect finite-extent requirements
        let infiniteImage = testImage.clampedToExtent()

        _ = ObjCExceptionCatcher.`try`({
            guard let infiniteFilter = CIFilter(name: name) else { return }
            infiniteFilter.setValue(infiniteImage, forKey: kCIInputImageKey)
            infiniteFilter.setDefaultsForMissingParameters(sourceExtent: testExtent, sourceImage: infiniteImage)

            if let infiniteOutput = infiniteFilter.outputImage {
                let infiniteRenderOK = self.testRender(infiniteOutput, extent: testExtent)
                if finiteRenderOK && !infiniteRenderOK {
                    result.issues.insert(.requiresFiniteExtent)
                    self.log("[CIFilterAudit] \(name): requiresFiniteExtent")
                }
            } else {
                result.issues.insert(.requiresFiniteExtent)
                self.log("[CIFilterAudit] \(name): requiresFiniteExtent (nil output with infinite input)")
            }
        }, error: { exception in
            result.issues.insert(.requiresFiniteExtent)
            self.log("[CIFilterAudit] \(name): requiresFiniteExtent (exception with infinite input — \(exception.name.rawValue))")
        })

        if !finiteRenderOK {
            result.issues.insert(.renderError)
            log("[CIFilterAudit] \(name): renderError")
        }

        return result
    }

    private func testRender(_ image: CIImage, extent: CGRect) -> Bool {
        let context = MetalContext.context
        let renderExtent = image.extent.isInfinite ? extent : image.extent.intersection(extent)
        guard !renderExtent.isEmpty else { return false }
        var success = false
        ObjCExceptionCatcher.`try`({
            success = context.createCGImage(image, from: renderExtent) != nil
        }, error: nil)
        return success
    }

    private func createTestImage(extent: CGRect) -> CIImage {
        CIImage(color: CIColor(red: 0.5, green: 0.5, blue: 0.5)).cropped(to: extent)
    }

    private func log(_ message: String) {
        logLines.append(message)
        Logger.info(message)
    }

    private func logSummary(totalTested: Int) {
        log("[CIFilterAudit] ===== Audit Complete =====")
        log("[CIFilterAudit] Tested: \(totalTested) filters")
        log("[CIFilterAudit] Require finite extent: \(filtersRequiringFiniteExtent.count) — \(filtersRequiringFiniteExtent.sorted().joined(separator: ", "))")
        log("[CIFilterAudit] Empty default extent: \(filtersWithEmptyDefaultExtent.count) — \(filtersWithEmptyDefaultExtent.sorted().joined(separator: ", "))")
        log("[CIFilterAudit] Fail with defaults: \(filtersFailingWithDefaults.count) — \(filtersFailingWithDefaults.sorted().joined(separator: ", "))")
        log("[CIFilterAudit] Render errors: \(filtersWithRenderErrors.count) — \(filtersWithRenderErrors.sorted().joined(separator: ", "))")
    }

    private func writeLogFile() {
        let fileManager = FileManager.default
        guard let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else { return }

        let auditDir = appSupport.appendingPathComponent("CoreImageEffectCreator/Audits")
        try? fileManager.createDirectory(at: auditDir, withIntermediateDirectories: true)

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_HHmmss"
        let filename = "filter_audit_\(formatter.string(from: Date())).log"
        let fileURL = auditDir.appendingPathComponent(filename)

        let content = logLines.joined(separator: "\n")
        try? content.write(to: fileURL, atomically: true, encoding: .utf8)

        logFilePath = fileURL.path
        log("[CIFilterAudit] Log written to: \(fileURL.path)")
    }
}
