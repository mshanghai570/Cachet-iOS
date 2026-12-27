import Foundation

// MARK: - User agents

enum UserAgents {
    static let app = "Cachet/2.0 (iPhone)"

    /// A current mobile Safari string. CDNs routinely reject unknown agents,
    /// so every request we make claims to be Safari.
    static let safari = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) "
        + "AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1"

    /// Historical names kept so call sites read clearly.
    static var extractor: String { safari }
    static var browser: String { safari }
}

// MARK: - Status / kinds

enum DownloadStatus: String, Codable {
    case queued
    case extracting
    case downloading
    case paused
    case postprocessing
    case done
    case failed
}

enum MediaKind: String, Codable {
    case unknown
    case direct
    case hls
    case dash

    var isDownloadable: Bool { self == .direct || self == .hls }
}

// MARK: - URL classification

enum MediaURLClassifier {
    static let videoExtensions: Set<String> = ["mp4", "m4v", "mov", "webm", "mkv", "3gp", "avi"]
    static let audioExtensions: Set<String> = ["m4a", "mp3", "aac", "wav", "flac"]
    static let directExtensions: Set<String> = videoExtensions.union(audioExtensions)

    /// Classifies a URL by shape alone. Returns `nil` when the URL carries no
    /// usable signal, so callers can tell "definitely media" apart from
    /// "needs a page to be sniffed".
    static func kind(for url: URL) -> MediaKind? {
        classify(url).kind
    }

    static func classify(_ url: URL) -> (kind: MediaKind, isProgressive: Bool) {
        let address = url.absoluteString.lowercased()
        // Query strings frequently hide the real path, so check both.
        if address.contains(".m3u8") { return (.hls, false) }
        if address.contains(".mpd") { return (.dash, false) }

        let ext = url.pathExtension.lowercased()
        guard !ext.isEmpty else { return (.unknown, false) }
        if directExtensions.contains(ext) { return (.direct, true) }
        return (.unknown, false)
    }

    /// True when the URL looks like a web page rather than a media file, i.e.
    /// the extractor should be used before attempting a download.
    static func looksLikePage(_ url: URL) -> Bool {
        guard classify(url).kind == .unknown else { return false }
        let ext = url.pathExtension.lowercased()
        if ext.isEmpty { return true }
        let pageExtensions: Set<String> = ["html", "htm", "php", "asp", "aspx", "jsp", "json", "xml"]
        return pageExtensions.contains(ext)
    }
}

// MARK: - Quality

/// Ordering weight for a candidate so the picker can default to "best".
enum QualityRank: Int, Comparable {
    case audioOnly = 0
    case low = 1
    case standard = 2
    case high = 3
    case maximum = 4

    init(pixelHeight: Int?, isAudioOnly: Bool) {
        if isAudioOnly { self = .audioOnly; return }
        guard let pixelHeight else { self = .standard; return }
        switch pixelHeight {
        case ..<361: self = .low
        case ..<721: self = .standard
        case ..<1081: self = .high
        default: self = .maximum
        }
    }

    init(pixelHeight: Int?) {
        self.init(pixelHeight: pixelHeight, isAudioOnly: false)
    }

    static func < (lhs: QualityRank, rhs: QualityRank) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var label: String {
        switch self {
        case .audioOnly: return "Audio only"
        case .low: return "Low"
        case .standard: return "Standard"
        case .high: return "High"
        case .maximum: return "Best"
        }
    }
}

// MARK: - Candidates

struct MediaCandidate: Identifiable, Hashable {
    let streamURL: URL
    let kind: MediaKind
    let pageURL: URL
    let source: String

    /// Pixel height when known (from an HLS `RESOLUTION` attribute, a
    /// `height=` query parameter, or the site naming the quality in the URL).
    let pixelHeight: Int?
    /// Nominal bitrate in bits/sec when advertised.
    let bitrate: Int?
    /// Extension of the downloaded file.
    let fileExtension: String
    /// Title suggested by the site, if the sniffer found one.
    let suggestedTitle: String?
    /// Site-specific quality text, e.g. "1080p60" or "audio only".
    let qualityLabel: String?

    init(streamURL: URL,
         kind: MediaKind,
         pageURL: URL,
         source: String = "Detected stream",
         pixelHeight: Int? = nil,
         bitrate: Int? = nil,
         fileExtension: String? = nil,
         suggestedTitle: String? = nil,
         qualityLabel: String? = nil) {
        self.streamURL = streamURL
        self.kind = kind
        self.pageURL = pageURL
        self.source = source
        self.pixelHeight = pixelHeight
        self.bitrate = bitrate
        self.suggestedTitle = suggestedTitle
        self.qualityLabel = qualityLabel
        self.fileExtension = fileExtension
            ?? MediaCandidate.defaultExtension(for: streamURL, kind: kind)
    }

    var id: String { streamURL.absoluteString }

    var rank: QualityRank {
        if fileExtension.lowercased() == "m4a" || fileExtension.lowercased() == "mp3" {
            return .audioOnly
        }
        return QualityRank(pixelHeight: pixelHeight)
    }

    var resolutionLabel: String? {
        guard let pixelHeight, pixelHeight > 0 else { return nil }
        return "\(pixelHeight)p"
    }

    var label: String {
        if let qualityLabel, !qualityLabel.isEmpty { return qualityLabel }
        switch kind {
        case .hls:
            return resolutionLabel.map { "HLS \($0)" } ?? "HLS stream"
        case .direct:
            return resolutionLabel.map { "MP4 \($0)" } ?? (fileExtension.uppercased() + " file")
        case .dash:
            return "MPEG-DASH (unsupported)"
        case .unknown:
            return "Video stream"
        }
    }

    /// Deduplication key. Signed URLs differ only in their query string very
    /// often, so the path is the identity; but two genuinely different
    /// renditions can share a path, so the resolution is folded in too.
    var dedupeKey: String {
        var key = "\(streamURL.host ?? "")\(streamURL.path)"
        if let pixelHeight { key += "@\(pixelHeight)" }
        return key
    }

    static func defaultExtension(for url: URL, kind: MediaKind) -> String {
        let ext = url.pathExtension.lowercased()
        if MediaURLClassifier.directExtensions.contains(ext) { return ext }
        switch kind {
        case .direct, .hls: return "mp4"
        default: return "mp4"
        }
    }
}

/// An ordered, de-duplicated set of candidates discovered on one page.
struct MediaCandidateCatalog: Equatable {
    private(set) var candidates: [MediaCandidate]

    init(candidates: [MediaCandidate] = []) {
        self.candidates = []
        for candidate in candidates { insert(candidate) }
    }

    private var keys: Set<String> { Set(candidates.map(\.dedupeKey)) }

    mutating func insert(_ candidate: MediaCandidate) {
        let key = candidate.dedupeKey
        guard !keys.contains(key) else {
            // Keep whichever duplicate carries more metadata.
            if let index = candidates.firstIndex(where: { $0.dedupeKey == key }),
               candidates[index].pixelHeight == nil, candidate.pixelHeight != nil {
                candidates[index] = candidate
            }
            return
        }
        candidates.append(candidate)
    }

    mutating func insert(contentsOf new: [MediaCandidate]) {
        for candidate in new { insert(candidate) }
    }

    var bestCandidate: MediaCandidate? {
        candidates.max { Self.rank($0) < Self.rank($1) }
    }

    private static func rank(_ candidate: MediaCandidate) -> (QualityRank, Int) {
        (candidate.rank, candidate.bitrate ?? 0)
    }
}

// MARK: - Cookies

/// `HTTPCookie` is `NSSecureCoding` but not `Codable`, so persisted downloads
/// store a plain record instead. Round-tripping through `HTTPCookie` keeps the
/// domain/path/secure attributes that scope matching depends on.
struct CookieJar: Codable, Equatable {
    struct Record: Codable, Equatable {
        var domain: String
        var path: String
        var name: String
        var value: String
        var isSecure: Bool
        var expires: Date?
    }

    var records: [Record]

    init(records: [Record] = []) {
        self.records = records
    }

    init(cookies: [HTTPCookie]) {
        self.records = cookies.map {
            Record(domain: $0.domain, path: $0.path, name: $0.name, value: $0.value,
                   isSecure: $0.isSecure, expires: $0.expiresDate)
        }
    }

    var isEmpty: Bool { records.isEmpty }

    var cookies: [HTTPCookie] {
        records.compactMap { record in
            var properties: [HTTPCookiePropertyKey: Any] = [
                .domain: record.domain,
                .path: record.path,
                .name: record.name,
                .value: record.value
            ]
            if record.isSecure { properties[.secure] = "TRUE" }
            if let expires = record.expires { properties[.expires] = expires }
            return HTTPCookie(properties: properties)
        }
    }
}

// MARK: - Request

struct DownloadRequest {
    let streamURL: URL
    let pageURL: URL
    let cookies: [HTTPCookie]
    let userAgent: String
    let referer: String
    let suggestedTitle: String?

    init(streamURL: URL,
         pageURL: URL,
         cookies: [HTTPCookie],
         userAgent: String,
         referer: String? = nil,
         suggestedTitle: String? = nil) {
        self.streamURL = streamURL
        self.pageURL = pageURL
        self.cookies = cookies
        self.userAgent = userAgent
        self.referer = referer ?? pageURL.absoluteString
        self.suggestedTitle = suggestedTitle
    }

    /// Builds a `URLRequest` carrying the browser identity and only the cookies
    /// that are actually valid for the stream host.
    func makeURLRequest() -> URLRequest {
        makeURLRequest(for: streamURL)
    }

    /// The same request aimed at a different URL — used for HLS manifests and
    /// segments, which live on the CDN rather than on the page.
    func makeURLRequest(for url: URL) -> URLRequest {
        var request = URLRequest(url: url)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue(referer, forHTTPHeaderField: "Referer")
        request.setValue("en-US,en;q=0.9", forHTTPHeaderField: "Accept-Language")
        request.setValue("*/*", forHTTPHeaderField: "Accept")
        // Cookies are re-filtered per target host; segment URLs often live on a
        // different CDN than the manifest.
        for (field, value) in HTTPCookie.requestHeaderFields(with: cookies(for: url)) {
            request.setValue(value, forHTTPHeaderField: field)
        }
        return request
    }

    /// Cookies valid for `url` by domain, path, secure flag and expiry. Sending
    /// the whole jar leaks unrelated credentials to a CDN and gets requests
    /// rejected, so this filter matters.
    func cookies(for url: URL) -> [HTTPCookie] {
        guard let host = url.host?.lowercased() else { return [] }
        return cookies.filter { cookie in
            let rawDomain = cookie.domain.lowercased()
            let domain = rawDomain.trimmingCharacters(in: CharacterSet(charactersIn: "."))
            let domainMatches = host == domain
                || (rawDomain.hasPrefix(".") && host.hasSuffix("." + domain))
                || host.hasSuffix("." + domain)
            guard domainMatches else { return false }
            guard url.path.hasPrefix(cookie.path) else { return false }
            guard !cookie.isSecure || url.scheme == "https" else { return false }
            guard cookie.expiresDate.map({ $0 > Date() }) ?? true else { return false }
            return true
        }
    }

    var applicableCookies: [HTTPCookie] { cookies(for: streamURL) }
}

// MARK: - Routing

enum DownloadRoute: Equatable {
    case direct
    case hls
    case unsupported

    init(request: DownloadRequest) {
        switch MediaURLClassifier.classify(request.streamURL).kind {
        case .hls: self = .hls
        case .direct: self = .direct
        case .dash: self = .unsupported
        // An extensionless URL can still be a perfectly good media file, so
        // only reject it once we actually know the response is not media.
        case .unknown: self = .direct
        }
    }
}

// MARK: - Progress

struct TransferProgressTracker: Equatable {
    let totalBytes: Int64?
    private(set) var receivedBytes: Int64 = 0

    init(totalBytes: Int64?) {
        self.totalBytes = totalBytes
    }

    mutating func record(chunkByteCount: Int) -> Int64 {
        receivedBytes += Int64(chunkByteCount)
        return receivedBytes
    }

    var fractionCompleted: Double {
        guard let totalBytes, totalBytes > 0 else { return 0 }
        return min(1, Double(receivedBytes) / Double(totalBytes))
    }
}

// MARK: - Formatting

enum ByteFormat {
    private static let units = ["B", "KB", "MB", "GB", "TB"]

    static func string(_ bytes: Double) -> String {
        guard bytes > 0 else { return "0 B" }
        var scaled = bytes
        var unit = 0
        while scaled >= 1000, unit < units.count - 1 {
            scaled /= 1000
            unit += 1
        }
        return unit == 0 ? "\(Int(scaled)) \(units[unit])"
                         : String(format: "%.1f %@", scaled, units[unit])
    }

    static func speed(_ bytesPerSecond: Double) -> String {
        string(max(0, bytesPerSecond)) + "/s"
    }
}

// MARK: - Persisted item

struct DownloadItem: Identifiable, Equatable, Codable {
    let id: UUID
    var title: String
    var urlString: String
    var kind: MediaKind
    var progress: Double
    var receivedBytes: Int64
    var totalBytes: Int64?
    var speedString: String
    var sizeString: String
    var status: DownloadStatus
    var errorMessage: String?
    var fileURL: URL?

    // Provenance, so a retry can repeat the same request without re-sniffing.
    var pageURLString: String?
    var qualityLabel: String?
    var cookieJar: CookieJar?
    var userAgent: String?
    var referer: String?
    var attemptCount: Int
    var createdAt: Date

    init(id: UUID = UUID(),
         title: String,
         urlString: String,
         kind: MediaKind = .unknown,
         progress: Double = 0.0,
         receivedBytes: Int64 = 0,
         totalBytes: Int64? = nil,
         speedString: String = "",
         sizeString: String = "Preparing",
         status: DownloadStatus = .queued,
         errorMessage: String? = nil,
         fileURL: URL? = nil,
         pageURLString: String? = nil,
         qualityLabel: String? = nil,
         cookieJar: CookieJar? = nil,
         userAgent: String? = nil,
         referer: String? = nil,
         attemptCount: Int = 0,
         createdAt: Date = Date()) {
        self.id = id
        self.title = title
        self.urlString = urlString
        self.kind = kind
        self.progress = progress
        self.receivedBytes = receivedBytes
        self.totalBytes = totalBytes
        self.speedString = speedString
        self.sizeString = sizeString
        self.status = status
        self.errorMessage = errorMessage
        self.fileURL = fileURL
        self.pageURLString = pageURLString
        self.qualityLabel = qualityLabel
        self.cookieJar = cookieJar
        self.userAgent = userAgent
        self.referer = referer
        self.attemptCount = attemptCount
        self.createdAt = createdAt
    }

    var isActive: Bool {
        status == .queued || status == .extracting
            || status == .downloading || status == .postprocessing
    }

    var isResumable: Bool {
        switch status {
        case .paused, .failed: return true
        default: return false
        }
    }
}
