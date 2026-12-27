import AVFoundation
import Foundation

// MARK: - Manifest model

/// One rendition advertised by an HLS master playlist.
struct HLSVariant: Equatable {
    let url: URL
    let bandwidth: Int
    let pixelWidth: Int?
    let pixelHeight: Int?
    let frameRate: Double?
    let codecs: String?

    var label: String {
        if let pixelHeight, pixelHeight > 0 { return "\(pixelHeight)p" }
        if bandwidth > 0 { return ByteFormat.string(Double(bandwidth) / 1000) + " kbps" }
        return "Stream"
    }
}

/// A parsed playlist: either a master (with variants) or a media playlist
/// (with segments).
enum HLSPlaylist {

    /// The segment list of a single rendition.
    struct Media {
        /// Media segment URIs, in playback order.
        let segments: [String]
        /// `EXT-X-MAP` initialisation segment, required for fMP4 renditions.
        let initializationSegment: String?
        let targetDuration: Double
        let sequenceStart: Int
    }

    case master(variants: [HLSVariant])
    case media(Media)

    var variants: [HLSVariant] {
        if case .master(let variants) = self { return variants }
        return []
    }

    /// The media half of the playlist, or `nil` for a master playlist.
    var mediaPlaylist: Media? {
        if case .media(let playlist) = self { return playlist }
        return nil
    }

    var segments: [String] { mediaPlaylist?.segments ?? [] }

    var isMaster: Bool {
        if case .master = self { return true }
        return false
    }
}

enum HLSManifestParser {

    /// Extracts the value of a `#TAG:value` line. These tags carry a bare value
    /// rather than an attribute list, so they need their own split.
    static func tagValue(in line: String) -> String? {
        guard let colon = line.firstIndex(of: ":") else { return nil }
        let value = line[line.index(after: colon)...]
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }

    /// Extracts the attribute list from an `#EXT-X-STREAM-INF`-style tag such as
    /// `#EXT-X-STREAM-INF:BANDWIDTH=1200000,RESOLUTION=1920x1080,CODECS="avc1.4d401f"`.
    /// Values may be quoted and may themselves contain commas.
    static func attributes(in line: String) -> [String: String] {
        guard let colon = line.firstIndex(of: ":") else { return [:] }
        var result: [String: String] = [:]
        var key = ""
        var value = ""
        var inQuotes = false
        var readingKey = true

        for character in line[line.index(after: colon)...] {
            if character == "\"" {
                inQuotes.toggle()
            } else if character == "," && !inQuotes {
                commit(&result, key: key, value: value, readingKey: &readingKey)
                key = ""
                value = ""
                readingKey = true
            } else if character == "=" && !inQuotes && readingKey {
                readingKey = false
            } else {
                if readingKey { key.append(character) } else { value.append(character) }
            }
        }
        commit(&result, key: key, value: value, readingKey: &readingKey)
        return result
    }

    private static func commit(_ result: inout [String: String],
                              key: String,
                              value: String,
                              readingKey: inout Bool) {
        guard !readingKey, !key.isEmpty else { return }
        result[key.uppercased()] = value
    }

    /// Parses `RESOLUTION=1920x1080` into a pixel height.
    static func pixelHeight(fromResolution resolution: String?) -> Int? {
        guard let resolution else { return nil }
        let parts = resolution.lowercased().split(separator: "x")
        guard parts.count == 2, let height = Int(parts[1]) else { return nil }
        return height
    }

    static func pixelWidth(fromResolution resolution: String?) -> Int? {
        guard let resolution else { return nil }
        let parts = resolution.lowercased().split(separator: "x")
        guard parts.count == 2, let width = Int(parts[0]) else { return nil }
        return width
    }

    /// `FRAME-RATE=59.940`
    static func frameRate(from value: String?) -> Double? {
        guard let value else { return nil }
        return Double(value)
    }

    /// Parses a manifest body against the URL it was fetched from so that
    /// relative segment and variant URIs resolve correctly.
    static func parse(_ text: String, baseURL: URL) -> HLSPlaylist {
        var variants: [HLSVariant] = []
        var segments: [String] = []
        var pendingAttributes: [String: String]?
        var initializationSegment: String?
        var sequenceStart = 0
        var sawSequenceTag = false

        // Strip BOM and normalize line endings so CRLF playlists parse.
        var body = text
        if body.hasPrefix("\u{feff}") { body.removeFirst() }
        let lines = body.components(separatedBy: .newlines)

        for rawLine in lines {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            guard !line.isEmpty else { continue }

            if line.hasPrefix("#EXT-X-STREAM-INF") {
                pendingAttributes = attributes(in: line)
            } else if line.hasPrefix("#EXT-X-MEDIA") {
                // Audio renditions are kept out of the picker; the video
                // variant already carries the muxed audio for our targets.
                pendingAttributes = nil
            } else if line.hasPrefix("#EXT-X-MEDIA-SEQUENCE") {
                sequenceStart = Int(tagValue(in: line) ?? "") ?? 0
                sawSequenceTag = true
            } else if line.hasPrefix("#EXT-X-MAP") {
                // fMP4 initialisation segment: #EXT-X-MAP:URI="init.mp4"
                if let uri = attributes(in: line)["URI"],
                   let resolved = resolve(uri, against: baseURL) {
                    initializationSegment = resolved.absoluteString
                }
            } else if line.hasPrefix("#EXT-X-I-FRAME-STREAM-INF") {
                pendingAttributes = nil
            } else if line.hasPrefix("#") {
                // Any other tag (#EXTINF, #EXT-X-KEY, #EXT-X-ENDLIST...) is
                // not needed for downloading.
                continue
            } else {
                // A bare URI line closes the previous tag, if any.
                guard let absolute = resolve(line, against: baseURL) else {
                    pendingAttributes = nil
                    continue
                }
                if let attributes = pendingAttributes {
                    variants.append(variant(url: absolute, attributes: attributes))
                } else {
                    segments.append(absolute.absoluteString)
                }
                pendingAttributes = nil
            }
        }

        if !variants.isEmpty { return .master(variants: variants) }
        if !sawSequenceTag { sequenceStart = 0 }
        return .media(HLSPlaylist.Media(
            segments: segments,
            initializationSegment: initializationSegment,
            targetDuration: targetDuration(in: text),
            sequenceStart: sequenceStart
        ))
    }

    private static func variant(url: URL, attributes: [String: String]) -> HLSVariant {
        let resolution = attributes["RESOLUTION"]
        let bandwidth = Int(attributes["BANDWIDTH"] ?? attributes["AVERAGE-BANDWIDTH"] ?? "") ?? 0
        return HLSVariant(
            url: url,
            bandwidth: bandwidth,
            pixelWidth: pixelWidth(fromResolution: resolution),
            pixelHeight: pixelHeight(fromResolution: resolution),
            frameRate: frameRate(from: attributes["FRAME-RATE"]),
            codecs: attributes["CODECS"]
        )
    }

    private static func targetDuration(in text: String) -> Double {
        for line in text.components(separatedBy: .newlines) {
            if line.hasPrefix("#EXT-X-TARGETDURATION") {
                return tagValue(in: line).flatMap(Double.init) ?? 0
            }
        }
        return 0
    }

    static func resolve(_ reference: String, against baseURL: URL) -> URL? {
        let trimmed = reference.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if let direct = URL(string: trimmed), direct.scheme != nil {
            return direct
        }
        return URL(string: trimmed, relativeTo: baseURL)?.absoluteURL
    }
}

// MARK: - Downloader

enum HLSDownloadError: LocalizedError {
    case playlistUnavailable
    case noPlayableVariant
    case segment(index: Int, underlying: Error)
    case exportFailed(String)
    case partWriteFailed
    case emptySegment
    case cancelled

    var errorDescription: String? {
        switch self {
        case .playlistUnavailable:
            return "Couldn't read the stream playlist. The link may have expired."
        case .noPlayableVariant:
            return "That stream has no downloadable video quality."
        case .segment(let index, let underlying):
            return "Video segment \(index + 1) failed: \(underlying.localizedDescription)"
        case .exportFailed(let reason):
            return "Couldn't finish the video: \(reason)"
        case .partWriteFailed:
            return "Couldn't write the video to disk."
        case .emptySegment:
            return "The stream returned an empty segment."
        case .cancelled:
            return "The download was cancelled."
        }
    }
}

/// Downloads an HLS stream by fetching the manifest, pulling every segment and
/// then muxing the result into a single MP4.
///
/// The previous implementation used `AVAssetDownloadURLSession`, which cannot
/// report its output location before iOS 18 and produces an opaque `.movpkg`
/// bundle that is awkward to share. This path gives real byte progress, a
/// plain playable file, and cancellability.
actor HLSDownloader {

    typealias ProgressHandler = @Sendable (_ received: Int64, _ total: Int64?) -> Void

    private let request: DownloadRequest
    private let destination: URL
    private let scratchDirectory: URL
    private let fileManager = FileManager.default
    private let progress: ProgressHandler
    private var isCancelled = false

    // Byte accounting. Segments download concurrently, so the visible total is
    // everything finished plus whatever is in flight right now.
    private var completedBytes: Int64 = 0
    private var inFlightBytes: [Int: Int64] = [:]
    private var segmentTotal: Int64 = 0
    private var declaredTotalBytes: Int64?

    init(request: DownloadRequest, destination: URL, scratchDirectory: URL,
         progress: @escaping ProgressHandler) {
        self.request = request
        self.destination = destination
        self.scratchDirectory = scratchDirectory
        self.progress = progress
    }

    func cancel() { isCancelled = true }

    /// Runs the full pipeline. `selection == nil` means "pick the best".
    func run(picking selection: HLSSelection?) async throws -> URL {
        let text = try await fetchText(for: request.streamURL)
        let playlist = HLSManifestParser.parse(text, baseURL: request.streamURL)

        let variant: HLSVariant
        switch playlist {
        case .master(let variants):
            guard !variants.isEmpty else { throw HLSDownloadError.noPlayableVariant }
            variant = selectVariant(from: variants, matching: selection)
        case .media:
            // Already a single rendition.
            variant = HLSVariant(url: request.streamURL, bandwidth: 0,
                                 pixelWidth: nil, pixelHeight: nil,
                                 frameRate: nil, codecs: nil)
        }

        let segments: HLSPlaylist.Media
        if playlist.isMaster {
            let mediaText = try await fetchText(for: variant.url)
            guard let media = HLSManifestParser.parse(mediaText, baseURL: variant.url).mediaPlaylist else {
                throw HLSDownloadError.playlistUnavailable
            }
            segments = media
        } else if let media = playlist.mediaPlaylist {
            segments = media
        } else {
            throw HLSDownloadError.playlistUnavailable
        }

        let segmentURLs = segments.segments
        guard !segmentURLs.isEmpty else { throw HLSDownloadError.playlistUnavailable }

        try prepareScratchDirectory()
        completedBytes = 0
        inFlightBytes.removeAll()
        segmentTotal = Int64(segmentURLs.count)

        // `EXT-X-MAP` is the fMP4 initialisation segment. It carries the codec
        // configuration for every media segment, so it has to be downloaded
        // first and prepended during assembly or the result is unplayable.
        var parts: [URL] = []
        if let mapReference = segments.initializationSegment {
            let mapURL = try await fetchInitializationSegment(at: mapReference)
            parts.append(mapURL)
        }
        parts.append(contentsOf: try await downloadSegments(segmentURLs).map(\.url))
        try Task.checkCancellation()

        // Every byte is on disk; the only work left is joining and muxing.
        reportProgress()

        let file = try await assemble(parts)
        try? fileManager.removeItem(at: scratchDirectory)
        return file
    }

    // MARK: Variant selection

    private func selectVariant(from variants: [HLSVariant], matching selection: HLSSelection?) -> HLSVariant {
        // Highest resolution first, then highest bandwidth as a tie-break.
        let ordered = variants.sorted { lhs, rhs in
            let leftHeight = lhs.pixelHeight ?? 0
            let rightHeight = rhs.pixelHeight ?? 0
            if leftHeight != rightHeight { return leftHeight < rightHeight }
            return lhs.bandwidth < rhs.bandwidth
        }
        guard let selection else { return ordered.last ?? variants[0] }
        if let exactHeight = selection.pixelHeight,
           let match = ordered.last(where: { $0.pixelHeight == exactHeight }) {
            return match
        }
        return ordered.last ?? variants[0]
    }

    // MARK: Segments

    private struct DownloadedSegment {
        let index: Int
        let url: URL
        let byteCount: Int64
    }

    /// Batched write size for segment streaming.
    private static let writeBufferSize = 256 * 1024

    private func prepareScratchDirectory() throws {
        try? fileManager.removeItem(at: scratchDirectory)
        try fileManager.createDirectory(at: scratchDirectory, withIntermediateDirectories: true)
    }

    private func downloadSegments(_ urls: [String]) async throws -> [DownloadedSegment] {
        var downloaded: [DownloadedSegment] = []
        downloaded.reserveCapacity(urls.count)

        // Bounded concurrency: enough to outrun per-connection throttling,
        // not so many that a CDN starts refusing connections.
        let limit = 6
        var next = 0

        try await withThrowingTaskGroup(of: DownloadedSegment.self) { group in
            func addTask() {
                guard next < urls.count else { return }
                let index = next
                next += 1
                group.addTask { [self] in
                    try await fetchSegment(at: urls[index], index: index)
                }
            }

            for _ in 0..<min(limit, urls.count) { addTask() }

            while let segment = try await group.next() {
                if isCancelled { throw HLSDownloadError.cancelled }
                downloaded.append(segment)
                addTask()
            }
        }

        // Playback requires playlist order, not completion order.
        return downloaded.sorted { $0.index < $1.index }
    }

    private func noteInFlight(index: Int, written: Int64) {
        inFlightBytes[index] = written
        reportProgress()
    }

    private func reportProgress() {
        let inFlight = inFlightBytes.values.reduce(0, +)
        report(completedBytes + inFlight, declaredTotalBytes)
    }

    private func report(_ received: Int64, _ total: Int64?) {
        progress(received, total)
    }

    private func fetchSegment(at reference: String, index: Int) async throws -> DownloadedSegment {
        guard let url = URL(string: reference) else {
            throw HLSDownloadError.segment(index: index, underlying: URLError(.badURL))
        }
        var attempt = 0
        var lastError: Error = URLError(.unknown)

        while attempt < 3 {
            if isCancelled { throw HLSDownloadError.cancelled }
            let destination = segmentURL(index: index, source: url)
            do {
                let written = try await streamSegment(from: url, to: destination, index: index)
                inFlightBytes[index] = nil
                completedBytes += written
                reportProgress()
                return DownloadedSegment(index: index, url: destination, byteCount: written)
            } catch {
                lastError = error
                inFlightBytes[index] = nil
                try? fileManager.removeItem(at: destination)
                attempt += 1
                if attempt < 3 {
                    try? await Task.sleep(nanoseconds: UInt64(attempt) * 400_000_000)
                }
            }
        }
        throw HLSDownloadError.segment(index: index, underlying: lastError)
    }

    /// Streams a segment straight to disk instead of buffering it whole, so a
    /// large segment cannot exhaust memory.
    private func streamSegment(from url: URL, to destination: URL, index: Int) async throws -> Int64 {
        let (bytes, response) = try await URLSession.shared.bytes(for: request.makeURLRequest(for: url))
        let http = response as? HTTPURLResponse
        if let http, !(200...299).contains(http.statusCode) {
            throw HLSDownloadError.segment(index: index, underlying: URLError(.badServerResponse))
        }
        // Most CDNs send Content-Length on segments, which lets the UI show a
        // true percentage instead of an indeterminate bar.
        if declaredTotalBytes == nil, let length = http?.expectedContentLength, length > 0 {
            declaredTotalBytes = length * segmentTotal
        }

        guard fileManager.createFile(atPath: destination.path, contents: nil) else {
            throw HLSDownloadError.partWriteFailed
        }
        let handle = try FileHandle(forWritingTo: destination)
        defer { try? handle.close() }

        // `AsyncBytes` yields one byte at a time; writing each one would mean
        // tens of millions of syscalls, so bytes are batched before hitting
        // the file.
        var buffer = Data()
        buffer.reserveCapacity(Self.writeBufferSize)
        var written: Int64 = 0

        for try await byte in bytes {
            if isCancelled { throw HLSDownloadError.cancelled }
            buffer.append(byte)
            if buffer.count >= Self.writeBufferSize {
                try handle.write(contentsOf: buffer)
                written += Int64(buffer.count)
                buffer.removeAll(keepingCapacity: true)
                noteInFlight(index: index, written: written)
            }
        }
        if !buffer.isEmpty {
            try handle.write(contentsOf: buffer)
            written += Int64(buffer.count)
        }
        noteInFlight(index: index, written: written)

        guard written > 0 else { throw HLSDownloadError.emptySegment }
        return written
    }

    /// Index-prefixed filename: guarantees uniqueness even when several
    /// segments share a basename, and sorts into playlist order on disk.
    private func segmentURL(index: Int, source: URL) -> URL {
        let raw = source.lastPathComponent
        let allowed = raw.unicodeScalars.filter {
            CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "._-")).contains($0)
        }
        var name = String(String.UnicodeScalarView(allowed))
        if name.isEmpty || name == "." || name == ".." { name = "segment" }
        name = String(name.prefix(48))
        return scratchDirectory.appendingPathComponent(String(format: "%06d-%@", index, name))
    }

    // MARK: Assembly

    /// Joins the downloaded parts into one progressive stream and muxes it to
    /// MP4.
    ///
    /// `AVAssetExportSession` refuses to export an `.m3u8` playlist asset
    /// ("The operation is not supported for this media"), so the segments are
    /// concatenated into a single stream first. That works because every HLS
    /// segment continues one elementary stream:
    ///
    /// - MPEG-TS renditions concatenate into a valid transport stream.
    /// - fMP4 renditions concatenate into a valid fragmented MP4 once the
    ///   `EXT-X-MAP` initialisation segment leads.
    ///
    /// The joined file is then remuxed. Even the fMP4 case needs this: a bare
    /// `init + fragments` concatenation parses but reports itself as
    /// unplayable, whereas the remuxed file is seekable and shareable.
    private func assemble(_ parts: [URL]) async throws -> URL {
        guard !parts.isEmpty else { throw HLSDownloadError.playlistUnavailable }

        let raw = scratchDirectory.appendingPathComponent("joined-stream.bin")
        try concatenate(parts, into: raw)

        // AVFoundation uses the file extension to pick a demuxer, so the joined
        // stream has to be named for what it actually contains.
        let container = try containerFormat(of: raw)
        let joined = scratchDirectory.appendingPathComponent("joined-stream.\(container)")
        try? fileManager.removeItem(at: joined)
        try fileManager.moveItem(at: raw, to: joined)

        return try await remux(joined, container: container)
    }

    private enum ContainerFormat: String {
        case mp4, ts
    }

    /// Sniffs the container by magic bytes: an ISO base media file has an `ftyp`
    /// box at offset 4, a transport stream starts with a 0x47 sync byte.
    private func containerFormat(of url: URL) throws -> ContainerFormat {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        guard let head = try handle.read(upToCount: 8), head.count >= 8 else {
            throw HLSDownloadError.emptySegment
        }
        if head[4] == 0x66, head[5] == 0x74, head[6] == 0x79, head[7] == 0x70 { return .mp4 }
        if head[0] == 0x47 { return .ts }
        throw HLSDownloadError.exportFailed("unrecognised segment format")
    }

    /// Byte-wise concatenation, streamed so assembly never loads the whole
    /// video into memory.
    private func concatenate(_ parts: [URL], into destination: URL) throws {
        guard fileManager.createFile(atPath: destination.path, contents: nil) else {
            throw HLSDownloadError.partWriteFailed
        }
        let output = try FileHandle(forWritingTo: destination)
        defer { try? output.close() }

        for part in parts {
            if isCancelled { throw HLSDownloadError.cancelled }
            let input = try FileHandle(forReadingFrom: part)
            defer { try? input.close() }
            while let chunk = try input.read(upToCount: 1 << 20), !chunk.isEmpty {
                try output.write(contentsOf: chunk)
            }
        }
    }

    /// An ISO base media file begins with a 4-byte box size followed by the
    /// `ftyp` box type; a transport stream instead starts with a 0x47 sync byte.

    /// Remuxes the joined stream to MP4. Passthrough only rewrites containers,
    /// so it is fast and lossless; the transcode preset is a fallback for the
    /// rare stream whose codecs MP4 cannot carry.
    private func remux(_ source: URL, container: ContainerFormat) async throws -> URL {
        let asset = AVURLAsset(url: source)
        // Resolving the duration up front turns an unreadable join into a
        // clear failure here rather than an opaque "Operation Stopped".
        _ = try? await asset.load(.duration)
        var reasons: [String] = []

        for preset in [AVAssetExportPresetPassthrough, AVAssetExportPresetHighestQuality] {
            if isCancelled { throw HLSDownloadError.cancelled }
            guard let session = AVAssetExportSession(asset: asset, presetName: preset),
                  session.supportedFileTypes.contains(.mp4)
            else {
                reasons.append("\(preset) unsupported")
                continue
            }
            try? fileManager.removeItem(at: destination)
            session.outputURL = destination
            session.outputFileType = .mp4
            session.shouldOptimizeForNetworkUse = true
            await session.export()

            switch session.status {
            case .completed:
                return destination
            case .cancelled:
                throw HLSDownloadError.cancelled
            default:
                reasons.append("\(container.rawValue)/\(preset): "
                               + (session.error?.localizedDescription ?? "unknown error"))
            }
        }
        try? fileManager.removeItem(at: destination)
        throw HLSDownloadError.exportFailed(reasons.joined(separator: " | "))
    }

    /// Downloads the fMP4 initialisation segment. It carries the codec
    /// configuration for the media segments, so it is fetched with the same
    /// retry policy as any other part.
    private func fetchInitializationSegment(at reference: String) async throws -> URL {
        guard let url = URL(string: reference) else { throw HLSDownloadError.playlistUnavailable }
        let destination = scratchDirectory.appendingPathComponent("000000-init.mp4")
        var lastError: Error = URLError(.cannotConnectToHost)

        for attempt in 1...3 {
            if isCancelled { throw HLSDownloadError.cancelled }
            do {
                let (data, response) = try await URLSession.shared.data(for: request.makeURLRequest(for: url))
                if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                    throw URLError(.badServerResponse)
                }
                guard !data.isEmpty else { throw HLSDownloadError.emptySegment }
                try data.write(to: destination, options: .atomic)
                return destination
            } catch {
                lastError = error
                try? fileManager.removeItem(at: destination)
                if attempt < 3 { try? await Task.sleep(nanoseconds: UInt64(attempt) * 300_000_000) }
            }
        }
        throw HLSDownloadError.segment(index: 0, underlying: lastError)
    }

    // MARK: Networking helpers

    private func fetchText(for url: URL) async throws -> String {
        if isCancelled { throw HLSDownloadError.cancelled }
        var urlRequest = request.makeURLRequest(for: url)
        urlRequest.setValue("application/vnd.apple.mpegurl, application/x-mpegURL, */*",
                            forHTTPHeaderField: "Accept")
        let (data, response) = try await URLSession.shared.data(for: urlRequest)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw HLSDownloadError.playlistUnavailable
        }
        guard let text = String(data: data, encoding: .utf8), !text.isEmpty else {
            throw HLSDownloadError.playlistUnavailable
        }
        return text
    }
}

/// Identifies which rendition the user picked in the quality list.
struct HLSSelection: Equatable {
    let pixelHeight: Int?
}
