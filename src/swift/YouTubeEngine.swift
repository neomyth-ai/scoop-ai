import Foundation

enum YouTubeError: LocalizedError {
    case invalidInput
    case channelNotFound
    case rssUnavailable

    var errorDescription: String? {
        switch self {
        case .invalidInput:
            return "Enter a YouTube @handle, channel URL, or UC... Channel ID."
        case .channelNotFound:
            return "Could not resolve that YouTube channel. Try pasting the channel URL or @handle."
        case .rssUnavailable:
            return "Channel found, but its YouTube RSS feed could not be loaded right now."
        }
    }
}

final class YouTubeEngine: @unchecked Sendable {
    private let session: URLSession
    private let cacheFileURL: URL

    init() {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 12
        cfg.timeoutIntervalForResource = 18
        cfg.httpAdditionalHeaders = [
            "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15",
            "Accept-Language": "en-US,en;q=0.9"
        ]
        self.session = URLSession(configuration: cfg)

        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        let dir = base.appendingPathComponent("Scoop.AI", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        self.cacheFileURL = dir.appendingPathComponent("youtube_cache.json")
    }

    func loadCache() -> YouTubePayload? {
        guard let data = try? Data(contentsOf: cacheFileURL),
              let cached = try? JSONDecoder().decode(YouTubePayload.self, from: data) else {
            return nil
        }
        return YouTubePayload(
            topBestVideos: cached.topBestVideos,
            channels: cached.channels,
            lastUpdated: cached.lastUpdated,
            fromCache: true
        )
    }

    private func saveCache(_ payload: YouTubePayload) {
        if let data = try? JSONEncoder().encode(payload) {
            try? data.write(to: cacheFileURL, options: .atomic)
        }
    }

    // MARK: - Parallel Fetch All Curated + Custom YouTube Channels

    func fetchAll(channels: [YouTubeChannel]) async -> YouTubePayload {
        let activeChannels = channels.isEmpty ? YouTubeChannel.defaultChannels : channels
        var channelFeedsByID: [String: YouTubeChannelFeed] = [:]

        await withTaskGroup(of: YouTubeChannelFeed.self) { group in
            for ch in activeChannels {
                group.addTask {
                    await self.fetchSingleChannel(ch)
                }
            }
            for await feed in group {
                channelFeedsByID[feed.channel.id] = feed
            }
        }

        // Preserve user's channel order
        let orderedFeeds = activeChannels.compactMap { channelFeedsByID[$0.id] }

        // Build Top Best Videos list (at least 10 — we take top 12 across channels!)
        // First ensure up to 1 top video per channel for diversity, then fill remaining slots by highest views
        let allFetched = orderedFeeds.flatMap { $0.bestVideos }
        var seen = Set<String>()
        var topBest: [YouTubeVideo] = []

        // Pass 1: #1 best video from each channel sorted by views
        let perChannelWinners = orderedFeeds
            .compactMap { $0.bestVideos.first }
            .sorted { $0.views > $1.views }
        for vid in perChannelWinners {
            if seen.insert(vid.id).inserted {
                topBest.append(vid)
            }
            if topBest.count >= 12 { break }
        }

        // Pass 2: fill up to 12 total best videos by global views
        if topBest.count < 12 {
            let globalSorted = allFetched.sorted { $0.views > $1.views }
            for vid in globalSorted {
                if seen.insert(vid.id).inserted {
                    topBest.append(vid)
                }
                if topBest.count >= 12 { break }
            }
        }

        // Keep topBest sorted by views descending
        topBest.sort { $0.views > $1.views }

        if allFetched.isEmpty, let cached = loadCache() {
            return cached
        }

        let payload = YouTubePayload(
            topBestVideos: topBest,
            channels: orderedFeeds,
            lastUpdated: Date().timeIntervalSince1970,
            fromCache: false
        )
        if !allFetched.isEmpty {
            saveCache(payload)
        }
        return payload
    }

    private func fetchSingleChannel(_ channel: YouTubeChannel) async -> YouTubeChannelFeed {
        guard let url = URL(string: "https://www.youtube.com/feeds/videos.xml?channel_id=\(channel.id)") else {
            return YouTubeChannelFeed(channel: channel, latestVideos: [], bestVideos: [], totalFetched: 0, ok: false)
        }
        do {
            let (data, resp) = try await session.data(from: url)
            if let http = resp as? HTTPURLResponse, http.statusCode >= 400 {
                return YouTubeChannelFeed(channel: channel, latestVideos: [], bestVideos: [], totalFetched: 0, ok: false)
            }
            let parser = YouTubeAtomParser(channel: channel)
            let videos = parser.parse(data: data)

            // Latest 5 videos of this channel (ordered by newest first)
            let latest5 = Array(videos.sorted { $0.publishedAt > $1.publishedAt }.prefix(5))
            // Best videos of this channel (ordered by views desc)
            let bestSorted = videos.sorted { ($0.views, $0.likes) > ($1.views, $1.likes) }

            return YouTubeChannelFeed(
                channel: channel,
                latestVideos: latest5,
                bestVideos: bestSorted,
                totalFetched: videos.count,
                ok: !videos.isEmpty
            )
        } catch {
            return YouTubeChannelFeed(channel: channel, latestVideos: [], bestVideos: [], totalFetched: 0, ok: false)
        }
    }

    // MARK: - Resolve Any YouTube @handle, Channel URL, or UC... ID

    func resolveChannel(input rawInput: String) async throws -> YouTubeChannel {
        let trimmed = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw YouTubeError.invalidInput }

        // Direct UC... Channel ID
        if trimmed.hasPrefix("UC"), trimmed.count == 24, !trimmed.contains("/") {
            let feedTitle = await fetchChannelTitleFromRSS(channelID: trimmed) ?? trimmed
            return YouTubeChannel(
                id: trimmed,
                handle: "@\(feedTitle.replacingOccurrences(of: " ", with: ""))",
                name: feedTitle,
                tagline: "Custom AI Cinema Channel",
                accent: randomAccent(seed: trimmed)
            )
        }

        // Channel URL containing /channel/UC...
        if let range = trimmed.range(of: #"/channel/(UC[A-Za-z0-9_-]{22})"#, options: .regularExpression) {
            let cid = String(trimmed[range]).replacingOccurrences(of: "/channel/", with: "")
            let feedTitle = await fetchChannelTitleFromRSS(channelID: cid) ?? cid
            return YouTubeChannel(
                id: cid,
                handle: "@\(feedTitle.replacingOccurrences(of: " ", with: ""))",
                name: feedTitle,
                tagline: "Custom AI Cinema Channel",
                accent: randomAccent(seed: cid)
            )
        }

        // Normalize @handle or full youtube.com/@handle URL
        let pageURLString: String
        var displayHandle: String
        if trimmed.lowercased().hasPrefix("http://") || trimmed.lowercased().hasPrefix("https://") {
            pageURLString = trimmed
            if let atRange = trimmed.range(of: #"@[A-Za-z0-9._-]+"#, options: .regularExpression) {
                displayHandle = String(trimmed[atRange])
            } else {
                displayHandle = "@channel"
            }
        } else {
            let cleanHandle = trimmed.hasPrefix("@") ? trimmed : "@\(trimmed)"
            displayHandle = cleanHandle
            pageURLString = "https://www.youtube.com/\(cleanHandle)"
        }

        guard let pageURL = URL(string: pageURLString) else { throw YouTubeError.invalidInput }
        let (data, resp) = try await session.data(from: pageURL)
        if let http = resp as? HTTPURLResponse, http.statusCode >= 400 {
            throw YouTubeError.channelNotFound
        }
        guard let html = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .isoLatin1) else {
            throw YouTubeError.channelNotFound
        }

        let cidPatterns = [
            #""externalId":"(UC[A-Za-z0-9_-]{22})""#,
            #"itemprop="identifier" content="(UC[A-Za-z0-9_-]{22})""#,
            #""channelId":"(UC[A-Za-z0-9_-]{22})""#,
            #"https://www\.youtube\.com/channel/(UC[A-Za-z0-9_-]{22})"#
        ]
        var foundCID: String?
        let nsRange = NSRange(html.startIndex..., in: html)
        for pat in cidPatterns {
            if let rx = try? NSRegularExpression(pattern: pat),
               let match = rx.firstMatch(in: html, range: nsRange),
               match.numberOfRanges > 1,
               let r = Range(match.range(at: 1), in: html) {
                foundCID = String(html[r])
                break
            }
        }
        guard let cid = foundCID else { throw YouTubeError.channelNotFound }

        var channelName: String?
        if let titleRx = try? NSRegularExpression(pattern: #"<meta property="og:title" content="([^"]+)""#),
           let m = titleRx.firstMatch(in: html, range: nsRange),
           m.numberOfRanges > 1,
           let r = Range(m.range(at: 1), in: html) {
            channelName = XMLFeedParser.cleanHTML(String(html[r]))
        }
        if channelName == nil || channelName?.isEmpty == true {
            channelName = await fetchChannelTitleFromRSS(channelID: cid)
        }
        let finalName = channelName ?? displayHandle

        return YouTubeChannel(
            id: cid,
            handle: displayHandle,
            name: finalName,
            tagline: "Custom YouTube Channel",
            accent: randomAccent(seed: cid)
        )
    }

    private func fetchChannelTitleFromRSS(channelID: String) async -> String? {
        guard let url = URL(string: "https://www.youtube.com/feeds/videos.xml?channel_id=\(channelID)") else { return nil }
        guard let (data, _) = try? await session.data(from: url),
              let xml = String(data: data, encoding: .utf8) else { return nil }
        if let rx = try? NSRegularExpression(pattern: #"<feed[\s\S]*?<title>([^<]+)</title>"#),
           let m = rx.firstMatch(in: xml, range: NSRange(xml.startIndex..., in: xml)),
           m.numberOfRanges > 1,
           let r = Range(m.range(at: 1), in: xml) {
            return XMLFeedParser.cleanHTML(String(xml[r]))
        }
        return nil
    }

    private func randomAccent(seed: String) -> String {
        let accents = ["orange", "violet", "lime", "obsidian"]
        let sum = seed.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        return accents[sum % accents.count]
    }
}

// MARK: - Dedicated YouTube Atom XML Parser

private final class YouTubeAtomParser: NSObject, XMLParserDelegate {
    private let channel: YouTubeChannel
    private var videos: [YouTubeVideo] = []
    private var inEntry = false
    private var currentText = ""

    private var videoID = ""
    private var title = ""
    private var desc = ""
    private var published = ""
    private var thumb = ""
    private var views = 0
    private var likes = 0

    init(channel: YouTubeChannel) {
        self.channel = channel
    }

    func parse(data: Data) -> [YouTubeVideo] {
        let parser = XMLParser(data: data)
        parser.delegate = self
        parser.shouldResolveExternalEntities = false
        parser.parse()
        return videos
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String : String] = [:]) {
        let lower = elementName.lowercased()
        currentText = ""
        if lower == "entry" {
            inEntry = true
            videoID = ""
            title = ""
            desc = ""
            published = ""
            thumb = ""
            views = 0
            likes = 0
        } else if inEntry {
            if lower == "media:thumbnail", let u = attributeDict["url"], !u.isEmpty {
                thumb = u
            } else if lower == "media:statistics", let v = attributeDict["views"], let iv = Int(v) {
                views = iv
            } else if lower == "media:starrating", let c = attributeDict["count"], let ic = Int(c) {
                likes = ic
            }
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        currentText += string
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        let lower = elementName.lowercased()
        let trimmed = currentText.trimmingCharacters(in: .whitespacesAndNewlines)

        if lower == "entry" {
            if !videoID.isEmpty && !title.isEmpty {
                let cleanTitle = XMLFeedParser.cleanHTML(title)
                var cleanDesc = XMLFeedParser.cleanHTML(desc)
                if cleanDesc.count > 220 { cleanDesc = String(cleanDesc.prefix(217)) + "…" }
                let finalThumb = thumb.isEmpty ? "https://i.ytimg.com/vi/\(videoID)/hqdefault.jpg" : thumb
                videos.append(YouTubeVideo(
                    id: videoID,
                    title: cleanTitle,
                    description: cleanDesc,
                    url: "https://www.youtube.com/watch?v=\(videoID)",
                    thumbnailURL: finalThumb,
                    channelID: channel.id,
                    channelName: channel.name,
                    channelHandle: channel.handle,
                    channelAccent: channel.accent,
                    publishedAt: XMLFeedParser.parseDate(published),
                    views: views,
                    likes: likes
                ))
            }
            inEntry = false
            currentText = ""
            return
        }

        guard inEntry else {
            currentText = ""
            return
        }

        switch lower {
        case "yt:videoid":
            videoID = trimmed
        case "title":
            if title.isEmpty { title = trimmed }
        case "media:description":
            desc = trimmed
        case "published":
            published = trimmed
        default:
            break
        }
        currentText = ""
    }
}
