import Foundation
import CryptoKit

final class FeedEngine: @unchecked Sendable {
    private let session: URLSession
    private let appSupportDir: URL
    private let cacheFileURL: URL
    private let settingsFileURL: URL
    private let ogLock = NSLock()
    private var ogImageCache: [String: String] = [:]

    init() {
        let config = URLSessionConfiguration.ephemeral
        config.urlCache = nil
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        config.timeoutIntervalForRequest = 6.5
        config.timeoutIntervalForResource = 7.5
        config.waitsForConnectivity = false
        config.httpAdditionalHeaders = [
            "User-Agent": "Scoop.AI/1.0 (macOS; NeoMyth.AI News Aggregator)",
            "Accept": "application/json, application/rss+xml, application/atom+xml, application/xml, text/xml, */*"
        ]
        self.session = URLSession(configuration: config)

        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        let dir = base.appendingPathComponent("Scoop.AI", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        self.appSupportDir = dir
        self.cacheFileURL = dir.appendingPathComponent("feed_cache.json")
        self.settingsFileURL = dir.appendingPathComponent("settings.json")
    }

    // MARK: - Settings Persistence

    func loadSettings() -> AppSettings {
        guard let data = try? Data(contentsOf: settingsFileURL),
              var decoded = try? JSONDecoder().decode(AppSettings.self, from: data) else {
            return .default
        }
        if decoded.instagramCreators == nil || decoded.instagramCreators?.isEmpty == true {
            decoded.instagramCreators = InstagramCreator.defaultCreators
        }
        if decoded.youtubeChannels == nil || decoded.youtubeChannels?.isEmpty == true {
            decoded.youtubeChannels = YouTubeChannel.defaultChannels
        }
        if decoded.collections == nil || decoded.collections?.isEmpty == true {
            decoded.collections = ProjectCollection.defaultCollections
        }
        if decoded.itemCollections == nil { decoded.itemCollections = [:] }
        if decoded.itemNotes == nil { decoded.itemNotes = [:] }
        if decoded.promptVault == nil || decoded.promptVault?.isEmpty == true {
            decoded.promptVault = VaultPrompt.starterPrompts
        } else if var existing = decoded.promptVault {
            // Merge any newly curated v2.5 filmmaking prompts without touching user's custom prompts
            let existingIDs = Set(existing.map { $0.id })
            for p in VaultPrompt.starterPrompts where !existingIDs.contains(p.id) {
                existing.append(p)
            }
            decoded.promptVault = existing
        }
        if decoded.watchlistKeywords == nil { decoded.watchlistKeywords = AppSettings.defaultWatchlist }
        if decoded.notificationsEnabled == nil { decoded.notificationsEnabled = true }
        if decoded.profile == nil { decoded.profile = .guest }
        if decoded.savedItems == nil { decoded.savedItems = [] }
        if decoded.cloudAutoSync == nil { decoded.cloudAutoSync = true }
        if decoded.interactiveBgEnabled == nil { decoded.interactiveBgEnabled = true }
        if decoded.assistantVoiceProvider == nil || decoded.assistantVoiceProvider == "auto" { decoded.assistantVoiceProvider = "kokoro" }
        if decoded.assistantVoiceId == nil || decoded.assistantVoiceId == "auto" { decoded.assistantVoiceId = "female" }
        if decoded.assistantRate == nil { decoded.assistantRate = 1.0 }
        return decoded
    }

    func saveSettings(_ settings: AppSettings) {
        if let data = try? JSONEncoder().encode(settings) {
            try? data.write(to: settingsFileURL, options: .atomic)
        }
    }

    // MARK: - Cache Persistence

    func loadCachedPayload() -> FeedPayload? {
        guard let data = try? Data(contentsOf: cacheFileURL),
              let cached = try? JSONDecoder().decode(FeedPayload.self, from: data) else {
            return nil
        }
        return FeedPayload(
            items: cached.items,
            lastUpdated: cached.lastUpdated,
            sourceStatuses: cached.sourceStatuses,
            stats: cached.stats,
            fromCache: true
        )
    }

    private func saveCache(_ payload: FeedPayload) {
        if let data = try? JSONEncoder().encode(payload) {
            try? data.write(to: cacheFileURL, options: .atomic)
        }
    }

    // MARK: - Live Parallel Fetch

    func fetchAll(settings: AppSettings) async -> FeedPayload {
        let disabled = Set(settings.disabledSources)
        let now = Date()
        let cal = Calendar(identifier: .gregorian)
        let d30 = isoDateString(cal.date(byAdding: .day, value: -30, to: now) ?? now)
        let d60 = isoDateString(cal.date(byAdding: .day, value: -60, to: now) ?? now)
        let d90 = isoDateString(cal.date(byAdding: .day, value: -90, to: now) ?? now)

        struct SourceJob: Sendable {
            let id: String
            let name: String
            let category: FeedCategory
            let kind: Kind

            enum Kind: Sendable {
                case rss(String)
                case githubRepos(query: String, sort: String, perPage: Int, tagHint: String)
                case hackerNews(query: String)
                case hfDailyPapers
                case hfModels(pipelineTag: String)
                case reddit(subreddit: String)
            }
        }

        var jobs: [SourceJob] = [
            // 1. Breaking AI Content Creation, Filmmaking, Image & Multimodal News (Nano Banana, Veo, Midjourney, Flux, Kling, Runway, Sora)
            SourceJob(
                id: "google_ai_blog",
                name: "Google AI Blog",
                category: .filmmaking,
                kind: .rss("https://blog.google/technology/ai/rss/")
            ),
            SourceJob(
                id: "gnews_image_models",
                name: "Nano Banana & Image AI",
                category: .filmmaking,
                kind: .rss("https://news.google.com/rss/search?q=(%22Nano+Banana%22+OR+Midjourney+OR+%22Flux+AI%22+OR+Seedream+OR+%22GPT+Image%22+OR+Ideogram+OR+Imagen)+when:14d&hl=en-US&gl=US&ceid=US:en")
            ),
            SourceJob(
                id: "gnews_ai_film",
                name: "AI Video & Cinema",
                category: .filmmaking,
                kind: .rss("https://news.google.com/rss/search?q=(%22AI+filmmaking%22+OR+%22AI+video%22+OR+Runway+OR+Kling+OR+%22Google+Veo%22+OR+Sora)+video+when:14d&hl=en-US&gl=US&ceid=US:en")
            ),
            SourceJob(
                id: "gnews_open_video",
                name: "Open Video & Workflows",
                category: .filmmaking,
                kind: .rss("https://news.google.com/rss/search?q=(ComfyUI+OR+Seedance+OR+Higgsfield+OR+%22Luma+Dream+Machine%22+OR+HunyuanVideo+OR+Wan2+OR+LTX-Video)+when:30d&hl=en-US&gl=US&ceid=US:en")
            ),
            SourceJob(
                id: "techcrunch_ai",
                name: "TechCrunch AI",
                category: .filmmaking,
                kind: .rss("https://techcrunch.com/category/artificial-intelligence/feed/")
            ),
            SourceJob(
                id: "venturebeat_ai",
                name: "VentureBeat AI",
                category: .filmmaking,
                kind: .rss("https://venturebeat.com/category/ai/feed/")
            ),
            SourceJob(
                id: "verge_ai",
                name: "The Verge AI",
                category: .filmmaking,
                kind: .rss("https://www.theverge.com/rss/ai-artificial-intelligence/index.xml")
            ),
            SourceJob(
                id: "cined",
                name: "CineD Cinema",
                category: .filmmaking,
                kind: .rss("https://www.cined.com/feed/")
            ),
            SourceJob(
                id: "fxguide",
                name: "fxguide VFX",
                category: .filmmaking,
                kind: .rss("https://www.fxguide.com/feed/")
            ),
            SourceJob(
                id: "petapixel",
                name: "PetaPixel",
                category: .filmmaking,
                kind: .rss("https://petapixel.com/feed/")
            ),

            // 2. GitHub Repos — Inclusive for ALL Content Creators (Video, Image, Audio, 3D, Design, Automation)
            SourceJob(
                id: "gh_video_repos",
                name: "GitHub AI Video",
                category: .repos,
                kind: .githubRepos(
                    query: "(comfyui OR \"video generation\" OR \"ai-video\" OR filmmaking) pushed:>\(d30)",
                    sort: "stars",
                    perPage: 18,
                    tagHint: "Repo"
                )
            ),
            SourceJob(
                id: "gh_fresh_repos",
                name: "GitHub New Drops",
                category: .repos,
                kind: .githubRepos(
                    query: "(video OR image OR audio) generation ai created:>\(d90)",
                    sort: "stars",
                    perPage: 16,
                    tagHint: "New Repo"
                )
            ),
            SourceJob(
                id: "gh_comfy_nodes",
                name: "GitHub ComfyUI Nodes",
                category: .repos,
                kind: .githubRepos(
                    query: "comfyui (video OR flux OR image OR audio) pushed:>\(d30)",
                    sort: "updated",
                    perPage: 16,
                    tagHint: "ComfyUI"
                )
            ),
            SourceJob(
                id: "gh_creator_repos",
                name: "GitHub Creator Tools",
                category: .repos,
                kind: .githubRepos(
                    query: "(remotion OR whisper OR blender OR ffmpeg) ai pushed:>\(d60)",
                    sort: "stars",
                    perPage: 16,
                    tagHint: "Creator Repo"
                )
            ),

            // 3. Agent Skills, MCP Servers & Creator Workflows (Inclusive for all content creators!)
            SourceJob(
                id: "gh_agent_skills",
                name: "GitHub Agent Skills",
                category: .skills,
                kind: .githubRepos(
                    query: "claude skills pushed:>\(d60)",
                    sort: "stars",
                    perPage: 18,
                    tagHint: "Skill"
                )
            ),
            SourceJob(
                id: "gh_mcp_creative",
                name: "GitHub Creative MCP",
                category: .skills,
                kind: .githubRepos(
                    query: "mcp-server (video OR ffmpeg OR blender OR audio) pushed:>\(d90)",
                    sort: "stars",
                    perPage: 16,
                    tagHint: "MCP"
                )
            ),
            SourceJob(
                id: "gh_creator_mcp",
                name: "GitHub Creator MCP",
                category: .skills,
                kind: .githubRepos(
                    query: "mcp-server (figma OR youtube OR image OR design) pushed:>\(d90)",
                    sort: "stars",
                    perPage: 16,
                    tagHint: "Creator MCP"
                )
            ),
            SourceJob(
                id: "gnews_skills_mcp",
                name: "Skills & MCP Wire",
                category: .skills,
                kind: .rss("https://news.google.com/rss/search?q=(%22Claude+skills%22+OR+%22agent+skills%22+OR+%22MCP+server%22+OR+%22Model+Context+Protocol%22)+when:14d&hl=en-US&gl=US&ceid=US:en")
            ),
            SourceJob(
                id: "hn_creative_ai",
                name: "Hacker News AI",
                category: .skills,
                kind: .hackerNews(query: "video AI")
            ),

            // 4. Editing, Design, Audio, Music, Voice & Production Workflows
            SourceJob(
                id: "gnews_editing_tools",
                name: "Post, Edit & Design",
                category: .tools,
                kind: .rss("https://news.google.com/rss/search?q=(%22DaVinci+Resolve%22+OR+%22Premiere+Pro%22+OR+%22After+Effects%22+OR+CapCut+OR+Descript+OR+Figma+OR+Remotion)+AI+when:21d&hl=en-US&gl=US&ceid=US:en")
            ),
            SourceJob(
                id: "gnews_audio_music",
                name: "AI Audio, Voice & Music",
                category: .tools,
                kind: .rss("https://news.google.com/rss/search?q=(Suno+OR+Udio+OR+ElevenLabs+OR+%22AI+music%22+OR+%22AI+voice%22+OR+Lyria+OR+Kokoro)+when:21d&hl=en-US&gl=US&ceid=US:en")
            ),
            SourceJob(
                id: "gnews_workflows",
                name: "Creator Workflows Wire",
                category: .tools,
                kind: .rss("https://news.google.com/rss/search?q=(%22AI+filmmaking+workflow%22+OR+%22ComfyUI+workflow%22+OR+%22Nano+Banana%22+OR+%22AI+content+creation+workflow%22)+when:30d&hl=en-US&gl=US&ceid=US:en")
            ),
            SourceJob(
                id: "gh_editing_tools",
                name: "GitHub Edit & Audio",
                category: .tools,
                kind: .githubRepos(
                    query: "video editor ai pushed:>\(d30)",
                    sort: "stars",
                    perPage: 16,
                    tagHint: "Post Tool"
                )
            ),

            // 5. Open Models (Video, Image, Audio) & Daily Research Papers
            SourceJob(
                id: "hf_daily_papers",
                name: "HF Daily Papers",
                category: .models,
                kind: .hfDailyPapers
            ),
            SourceJob(
                id: "hf_video_models",
                name: "HF Text-to-Video",
                category: .models,
                kind: .hfModels(pipelineTag: "text-to-video")
            ),
            SourceJob(
                id: "hf_i2v_models",
                name: "HF Image-to-Video",
                category: .models,
                kind: .hfModels(pipelineTag: "image-to-video")
            ),
            SourceJob(
                id: "hf_t2i_models",
                name: "HF Text-to-Image",
                category: .models,
                kind: .hfModels(pipelineTag: "text-to-image")
            ),
            SourceJob(
                id: "hf_audio_models",
                name: "HF Audio & Music AI",
                category: .models,
                kind: .hfModels(pipelineTag: "text-to-audio")
            ),
            SourceJob(
                id: "hf_blog",
                name: "HuggingFace Blog",
                category: .models,
                kind: .rss("https://huggingface.co/blog/feed.xml")
            )
        ]

        // Add user custom RSS feeds
        for custom in settings.customSources where custom.enabled {
            jobs.append(SourceJob(
                id: "custom_\(custom.id)",
                name: custom.name,
                category: custom.category,
                kind: .rss(custom.url)
            ))
        }

        let activeJobs = jobs.filter { !disabled.contains($0.id) }

        var allItems: [FeedItem] = []
        var statuses: [SourceStatus] = []

        await withTaskGroup(of: (SourceStatus, [FeedItem]).self) { group in
            for job in activeJobs {
                group.addTask {
                    do {
                        let items: [FeedItem] = try await self.withPerSourceTimeout(seconds: 7.0) {
                            switch job.kind {
                            case .rss(let urlStr):
                                return try await self.fetchRSS(urlString: urlStr, sourceName: job.name, category: job.category)
                            case .githubRepos(let q, let sort, let perPage, let tagHint):
                                return try await self.fetchGitHub(query: q, sort: sort, perPage: perPage, sourceName: job.name, category: job.category, tagHint: tagHint)
                            case .hackerNews(let q):
                                return try await self.fetchHackerNews(query: q, sourceName: job.name)
                            case .hfDailyPapers:
                                return try await self.fetchHFDailyPapers(sourceName: job.name)
                            case .hfModels(let pipelineTag):
                                return try await self.fetchHFModels(pipelineTag: pipelineTag, sourceName: job.name)
                            case .reddit(let sub):
                                return try await self.fetchReddit(subreddit: sub, sourceName: job.name, category: job.category)
                            }
                        }
                        let st = SourceStatus(id: job.id, name: job.name, category: job.category, ok: true, count: items.count, error: nil)
                        return (st, items)
                    } catch {
                        let errMsg = Self.friendlyUnavailableReason(error)
                        let st = SourceStatus(id: job.id, name: job.name, category: job.category, ok: false, count: 0, error: errMsg)
                        return (st, [])
                    }
                }
            }

            for await (status, items) in group {
                statuses.append(status)
                allItems.append(contentsOf: items)
            }
        }

        // Retain previously cached items for any source that temporarily failed (e.g., GitHub 10/min rate limit)
        if let prevCache = loadCachedPayload() {
            let failedSourceNames = Set(statuses.filter { !$0.ok || $0.count == 0 }.map { $0.name })
            if !failedSourceNames.isEmpty {
                let retained = prevCache.items.filter { failedSourceNames.contains($0.sourceName) }
                allItems.append(contentsOf: retained)
            }
        }

        // Priority-boost AI Filmmaking news/models gently while preserving exact natural GitHub Repos & Skills/MCP ranking!
        allItems = allItems.map { item in
            guard item.category != .repos && item.category != .skills else { return item }
            let isFilm = isCinemaRelevant(title: item.title, summary: item.summary, tags: item.tags, category: item.category)
            guard isFilm else { return item }
            return FeedItem(
                id: item.id,
                title: item.title,
                summary: item.summary,
                url: item.url,
                sourceName: item.sourceName,
                sourceDomain: item.sourceDomain,
                category: item.category,
                publishedAt: item.publishedAt,
                imageURL: item.imageURL,
                author: item.author,
                tags: item.tags,
                metrics: item.metrics,
                score: item.score * 1.25 + 15.0
            )
        }

        // Deduplicate by normalized URL and normalized title
        var seenURLs = Set<String>()
        var seenTitles = Set<String>()
        var deduped: [FeedItem] = []

        // Sort preliminarily by score desc so higher-signal version wins dedup
        let sortedPrelim = allItems.sorted { $0.score > $1.score }
        for item in sortedPrelim {
            let normURL = normalizeURL(item.url)
            let normTitle = normalizeTitle(item.title)
            if normURL.isEmpty || normTitle.count < 5 { continue }
            if seenURLs.contains(normURL) || seenTitles.contains(normTitle) { continue }
            seenURLs.insert(normURL)
            seenTitles.insert(normTitle)
            deduped.append(item)
            if deduped.count >= 210 { break }
        }

        // Enrich top imageless direct articles with real source og:image / twitter:image in parallel
        deduped = await enrichOpenGraphImages(items: deduped)

        // If every single live source failed (e.g. offline), fall back to cached items if available
        let nowEpoch = Date().timeIntervalSince1970
        if deduped.isEmpty, let cached = loadCachedPayload(), !cached.items.isEmpty {
            return FeedPayload(
                items: cached.items,
                lastUpdated: cached.lastUpdated,
                sourceStatuses: statuses.sorted { $0.name < $1.name },
                stats: cached.stats,
                fromCache: true
            )
        }

        // Compute stats
        let dayAgo = nowEpoch - 86400
        let stats = FeedStats(
            total: deduped.count,
            todayCount: deduped.filter { $0.publishedAt >= dayAgo }.count,
            filmmakingCount: deduped.filter { $0.category == .filmmaking }.count,
            reposCount: deduped.filter { $0.category == .repos }.count,
            skillsCount: deduped.filter { $0.category == .skills }.count,
            toolsCount: deduped.filter { $0.category == .tools }.count,
            modelsCount: deduped.filter { $0.category == .models }.count,
            activeSources: statuses.filter { $0.ok && $0.count > 0 }.count,
            totalSources: statuses.count
        )

        let payload = FeedPayload(
            items: deduped,
            lastUpdated: nowEpoch,
            sourceStatuses: statuses.sorted { $0.name < $1.name },
            stats: stats,
            fromCache: false
        )

        if !deduped.isEmpty {
            saveCache(payload)
        }
        return payload
    }

    // MARK: - RSS / Atom Fetcher

    private func fetchRSS(urlString: String, sourceName: String, category: FeedCategory) async throws -> [FeedItem] {
        guard let url = URL(string: urlString) else { return [] }
        let (data, response) = try await session.data(from: url)
        if let http = response as? HTTPURLResponse, http.statusCode >= 400 {
            throw NSError(domain: "Scoop.RSS", code: http.statusCode, userInfo: [NSLocalizedDescriptionKey: "HTTP \(http.statusCode)"])
        }

        let parser = XMLFeedParser()
        let entries = parser.parse(data: data)
        var items: [FeedItem] = []

        for entry in entries.prefix(16) {
            let cleanTitle = XMLFeedParser.cleanHTML(entry.title)
            var cleanSummary = XMLFeedParser.cleanHTML(entry.summary)
            if cleanSummary.count > 260 {
                cleanSummary = String(cleanSummary.prefix(257)) + "…"
            }
            if cleanSummary.isEmpty || cleanSummary.lowercased() == cleanTitle.lowercased() {
                cleanSummary = "Latest drop from \(entry.sourceTitle.isEmpty ? sourceName : entry.sourceTitle). Open the full story to explore details and links."
            }

            let pubTs = XMLFeedParser.parseDate(entry.pubDate)
            let displaySource = entry.sourceTitle.isEmpty ? sourceName : entry.sourceTitle
            let domain = extractDomain(entry.link)
            let finalCategory = refineCategory(title: cleanTitle, summary: cleanSummary, defaultCategory: category)
            var tags = entry.categories.prefix(3).map { XMLFeedParser.cleanHTML($0) }.filter { !$0.isEmpty && $0.count < 24 }
            if tags.isEmpty {
                tags = inferTags(from: cleanTitle + " " + cleanSummary, category: finalCategory)
            }

            let score = computeScore(publishedAt: pubTs, engagement: 25, categoryBoost: 1.0)
            items.append(FeedItem(
                id: stableID(entry.link + cleanTitle),
                title: stripGoogleNewsSourceSuffix(cleanTitle),
                summary: cleanSummary,
                url: entry.link,
                sourceName: displaySource,
                sourceDomain: domain,
                category: finalCategory,
                publishedAt: pubTs,
                imageURL: entry.imageURL,
                author: entry.author.isEmpty ? nil : entry.author,
                tags: Array(tags.prefix(3)),
                metrics: FeedMetrics(badge: finalCategory == .filmmaking ? "WIRE" : "ARTICLE"),
                score: score
            ))
        }
        return items
    }

    // MARK: - GitHub Search API Fetcher

    private struct GitHubSearchResponse: Decodable {
        let items: [GitHubRepo]?
    }

    private struct GitHubRepo: Decodable {
        let full_name: String
        let name: String
        let html_url: String
        let clone_url: String?
        let description: String?
        let stargazers_count: Int
        let forks_count: Int
        let language: String?
        let topics: [String]?
        let pushed_at: String?
        let updated_at: String?
        let created_at: String?
        let owner: GitHubOwner?
    }

    private struct GitHubOwner: Decodable {
        let login: String
        let avatar_url: String?
    }

    private func fetchGitHub(query: String, sort: String, perPage: Int, sourceName: String, category: FeedCategory, tagHint: String) async throws -> [FeedItem] {
        var comps = URLComponents(string: "https://api.github.com/search/repositories")!
        comps.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "sort", value: sort),
            URLQueryItem(name: "order", value: "desc"),
            URLQueryItem(name: "per_page", value: "\(perPage)")
        ]
        guard let url = comps.url else { return [] }

        var req = URLRequest(url: url)
        req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        req.setValue("Scoop.AI-macOS-App", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await session.data(for: req)
        if let http = response as? HTTPURLResponse, http.statusCode >= 400 {
            throw NSError(domain: "Scoop.GitHub", code: http.statusCode, userInfo: [NSLocalizedDescriptionKey: "GitHub HTTP \(http.statusCode)"])
        }

        let decoded = try JSONDecoder().decode(GitHubSearchResponse.self, from: data)
        let repos = decoded.items ?? []
        var items: [FeedItem] = []

        for repo in repos {
            let desc = (repo.description?.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap { $0.isEmpty ? nil : $0 }
                ?? "Open-source repository \(repo.full_name) on GitHub."
            // Use updated_at / created_at for fairer freshness instead of automated bot commits every 5m
            let ts = XMLFeedParser.parseDate(repo.created_at ?? repo.updated_at ?? repo.pushed_at ?? "")
            var tags = (repo.topics ?? []).prefix(3).map { $0 }
            if tags.isEmpty {
                tags = [tagHint, repo.language ?? "Open Source"].filter { !$0.isEmpty }
            }
            // Logarithmic star boost so 150k-star generic repos don't bury fresh AI filmmaking drops
            let engagement = min(log10(Double(max(10, repo.stargazers_count))) * 32.0, 150.0) + 20.0
            let score = computeScore(publishedAt: ts, engagement: engagement, categoryBoost: 1.05)

            items.append(FeedItem(
                id: stableID(repo.html_url),
                title: repo.full_name,
                summary: desc,
                url: repo.html_url,
                sourceName: sourceName,
                sourceDomain: "github.com",
                category: category,
                publishedAt: ts,
                imageURL: "https://opengraph.githubassets.com/1/\(repo.full_name)",
                author: repo.owner?.login,
                tags: Array(tags.prefix(3)),
                metrics: FeedMetrics(
                    stars: repo.stargazers_count,
                    forks: repo.forks_count,
                    language: repo.language,
                    cloneURL: repo.clone_url ?? (repo.html_url + ".git"),
                    badge: tagHint.uppercased()
                ),
                score: score
            ))
        }
        return items
    }

    // MARK: - Hacker News Algolia Fetcher

    private struct HNResponse: Decodable {
        let hits: [HNHit]?
    }

    private struct HNHit: Decodable {
        let objectID: String
        let title: String?
        let url: String?
        let author: String?
        let points: Int?
        let num_comments: Int?
        let created_at_i: Double?
    }

    private func fetchHackerNews(query: String, sourceName: String) async throws -> [FeedItem] {
        var comps = URLComponents(string: "https://hn.algolia.com/api/v1/search_by_date")!
        comps.queryItems = [
            URLQueryItem(name: "query", value: query),
            URLQueryItem(name: "tags", value: "story"),
            URLQueryItem(name: "numericFilters", value: "points>5"),
            URLQueryItem(name: "hitsPerPage", value: "16")
        ]
        guard let url = comps.url else { return [] }

        let (data, _) = try await session.data(from: url)
        let decoded = try JSONDecoder().decode(HNResponse.self, from: data)
        var items: [FeedItem] = []

        for hit in decoded.hits ?? [] {
            guard let title = hit.title, !title.isEmpty else { continue }
            let targetURL = (hit.url?.isEmpty == false) ? hit.url! : "https://news.ycombinator.com/item?id=\(hit.objectID)"
            let ts = hit.created_at_i ?? Date().timeIntervalSince1970 - 3600
            let pts = hit.points ?? 15
            let comments = hit.num_comments ?? 0
            let cat = refineCategory(title: title, summary: targetURL, defaultCategory: .skills)
            let domain = extractDomain(targetURL)
            let score = computeScore(publishedAt: ts, engagement: Double(pts) * 0.65, categoryBoost: 1.05)

            items.append(FeedItem(
                id: stableID("hn_\(hit.objectID)"),
                title: title,
                summary: "\(pts) points · \(comments) comments on Hacker News (\(domain)). Tap through to read or inspect the launch.",
                url: targetURL,
                sourceName: "Hacker News",
                sourceDomain: domain,
                category: cat,
                publishedAt: ts,
                imageURL: nil,
                author: hit.author,
                tags: inferTags(from: title, category: cat),
                metrics: FeedMetrics(
                    points: pts,
                    cloneURL: domain == "github.com" ? (targetURL + ".git") : nil,
                    badge: "HN \(pts)▲"
                ),
                score: score
            ))
        }
        return items
    }

    // MARK: - HuggingFace Daily Papers Fetcher

    private struct HFDailyPaperWrapper: Decodable {
        let publishedAt: String?
        let title: String?
        let summary: String?
        let paper: HFPaperDetail?
    }

    private struct HFPaperDetail: Decodable {
        let id: String
        let title: String?
        let summary: String?
        let upvotes: Int?
        let publishedAt: String?
    }

    private func fetchHFDailyPapers(sourceName: String) async throws -> [FeedItem] {
        guard let url = URL(string: "https://huggingface.co/api/daily_papers") else { return [] }
        let (data, _) = try await session.data(from: url)
        let wrappers = try JSONDecoder().decode([HFDailyPaperWrapper].self, from: data)

        let mediaKeywords = ["video", "film", "cinema", "vfx", "diffusion", "3d", "audio", "foley", "speech", "voice", "camera", "motion", "avatar", "lipsync", "lip-sync", "render", "gaussian", "splat", "storyboard", "lighting", "relighting", "inpainting", "character", "world model"]
        var items: [FeedItem] = []

        for w in wrappers {
            guard let paper = w.paper else { continue }
            let title = (w.title ?? paper.title ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !title.isEmpty else { continue }
            let rawSummary = (w.summary ?? paper.summary ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let combined = (title + " " + rawSummary).lowercased()

            let isRelevant = mediaKeywords.contains { combined.contains($0) }
            // Keep ALL daily papers up to 16 — cinema/video/audio papers get boosted to the top!
            var summary = XMLFeedParser.cleanHTML(rawSummary)
            if summary.count > 250 { summary = String(summary.prefix(247)) + "…" }
            if summary.isEmpty { summary = "Trending AI research paper on Hugging Face Daily Papers." }

            let ts = XMLFeedParser.parseDate(w.publishedAt ?? paper.publishedAt ?? "")
            let upvotes = paper.upvotes ?? 10
            let paperURL = "https://huggingface.co/papers/\(paper.id)"
            let score = computeScore(publishedAt: ts, engagement: Double(upvotes) * 1.4 + (isRelevant ? 55 : 0), categoryBoost: isRelevant ? 1.25 : 0.95)

            items.append(FeedItem(
                id: stableID(paperURL),
                title: title,
                summary: summary,
                url: paperURL,
                sourceName: sourceName,
                sourceDomain: "huggingface.co",
                category: .models,
                publishedAt: ts,
                imageURL: "https://cdn-thumbnails.huggingface.co/social-thumbnails/papers/\(paper.id).png",
                author: nil,
                tags: inferTags(from: combined, category: .models),
                metrics: FeedMetrics(likes: upvotes, badge: "PAPER"),
                score: score
            ))
            if items.count >= 16 { break }
        }
        return items
    }

    // MARK: - HuggingFace Trending Models Fetcher

    private struct HFModelEntry: Decodable {
        let id: String
        let likes: Int?
        let downloads: Int?
        let pipeline_tag: String?
        let lastModified: String?
        let tags: [String]?
    }

    private func fetchHFModels(pipelineTag: String, sourceName: String) async throws -> [FeedItem] {
        var comps = URLComponents(string: "https://huggingface.co/api/models")!
        comps.queryItems = [
            URLQueryItem(name: "pipeline_tag", value: pipelineTag),
            URLQueryItem(name: "sort", value: "trendingScore"),
            URLQueryItem(name: "direction", value: "-1"),
            URLQueryItem(name: "limit", value: "10")
        ]
        guard let url = comps.url else { return [] }
        let (data, _) = try await session.data(from: url)
        let models = try JSONDecoder().decode([HFModelEntry].self, from: data)

        var items: [FeedItem] = []
        for m in models {
            let modelURL = "https://huggingface.co/\(m.id)"
            let ts = XMLFeedParser.parseDate(m.lastModified ?? "")
            let likes = m.likes ?? 0
            let dls = m.downloads ?? 0
            let label: String
            if pipelineTag == "text-to-video" { label = "Text → Video" }
            else if pipelineTag == "image-to-video" { label = "Image → Video" }
            else if pipelineTag == "text-to-image" { label = "Text → Image" }
            else if pipelineTag == "text-to-audio" { label = "Text → Audio/SFX" }
            else { label = "Creator Model" }
            let summary = "Trending \(label) open-weight model on Hugging Face with \(formatCompact(dls)) downloads and \(formatCompact(likes)) likes — ready for ComfyUI or local creator pipelines."
            let score = computeScore(publishedAt: ts, engagement: Double(likes) * 0.4 + 45.0, categoryBoost: 1.1)

            items.append(FeedItem(
                id: stableID(modelURL),
                title: m.id,
                summary: summary,
                url: modelURL,
                sourceName: sourceName,
                sourceDomain: "huggingface.co",
                category: .models,
                publishedAt: ts,
                imageURL: "https://cdn-thumbnails.huggingface.co/social-thumbnails/models/\(m.id).png",
                author: m.id.split(separator: "/").first.map(String.init),
                tags: [label, "Open Weights", "HuggingFace"],
                metrics: FeedMetrics(
                    downloads: dls,
                    likes: likes,
                    cloneURL: "https://huggingface.co/\(m.id)",
                    badge: label.uppercased()
                ),
                score: score
            ))
        }
        return items
    }

    // MARK: - Reddit Fetcher (RSS first for reliability without OAuth)

    private func fetchReddit(subreddit: String, sourceName: String, category: FeedCategory) async throws -> [FeedItem] {
        let rssURL = "https://www.reddit.com/r/\(subreddit)/hot.rss?limit=14"
        return try await fetchRSS(urlString: rssURL, sourceName: sourceName, category: category)
    }

    // MARK: - Open Graph Source Image Enrichment

    private func enrichOpenGraphImages(items: [FeedItem]) async -> [FeedItem] {
        var result = items
        // Seed memory cache from any already-resolved items and reuse instantly (zero duplicate fetches!)
        var targetIndices: [Int] = []
        ogLock.lock()
        if ogImageCache.count > 220 {
            ogImageCache.removeAll(keepingCapacity: false)
        }
        for idx in result.indices {
            if let existing = result[idx].imageURL, !existing.isEmpty {
                ogImageCache[result[idx].url] = existing
                continue
            }
            if let cachedImg = ogImageCache[result[idx].url] {
                if !cachedImg.isEmpty { result[idx].imageURL = cachedImg }
                continue
            }
            if result[idx].sourceDomain.contains("news.google.com") || result[idx].url.contains("news.google.com") {
                continue
            }
            if targetIndices.count < 16 {
                targetIndices.append(idx)
            }
        }
        ogLock.unlock()
        guard !targetIndices.isEmpty else { return result }

        let ogConfig = URLSessionConfiguration.ephemeral
        ogConfig.timeoutIntervalForRequest = 4.0
        ogConfig.timeoutIntervalForResource = 5.0
        ogConfig.httpAdditionalHeaders = [
            "User-Agent": "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.4 Safari/605.1.15"
        ]
        let ogSession = URLSession(configuration: ogConfig)

        await withTaskGroup(of: (Int, String, String?).self) { group in
            for idx in targetIndices {
                let urlStr = result[idx].url
                group.addTask {
                    let img = await Self.fetchOGImage(urlString: urlStr, session: ogSession)
                    return (idx, urlStr, img)
                }
            }
            for await (idx, urlStr, img) in group {
                ogLock.lock()
                ogImageCache[urlStr] = img ?? ""
                ogLock.unlock()
                if let img, !img.isEmpty {
                    result[idx].imageURL = img
                }
            }
        }
        ogSession.finishTasksAndInvalidate()
        return result
    }

    private static func fetchOGImage(urlString: String, session: URLSession) async -> String? {
        guard let url = URL(string: urlString) else { return nil }
        var req = URLRequest(url: url)
        req.setValue("bytes=0-45000", forHTTPHeaderField: "Range")
        do {
            let (data, response) = try await session.data(for: req)
            if let http = response as? HTTPURLResponse, http.statusCode >= 400 { return nil }
            let slice = data.prefix(48000)
            guard let html = String(data: slice, encoding: .utf8) ?? String(data: slice, encoding: .isoLatin1) else {
                return nil
            }
            let patterns = [
                #"<meta[^>]+(?:property|name)=[\"'](?:og:image|og:image:secure_url|twitter:image|twitter:image:src)[\"'][^>]+content=[\"']([^\"']+)[\"']"#,
                #"<meta[^>]+content=[\"']([^\"']+)[\"'][^>]+(?:property|name)=[\"'](?:og:image|og:image:secure_url|twitter:image|twitter:image:src)[\"']"#
            ]
            let range = NSRange(html.startIndex..., in: html)
            for pat in patterns {
                if let regex = try? NSRegularExpression(pattern: pat, options: .caseInsensitive),
                   let match = regex.firstMatch(in: html, options: [], range: range),
                   match.numberOfRanges > 1,
                   let r = Range(match.range(at: 1), in: html) {
                    var found = XMLFeedParser.cleanImageURL(String(html[r]))
                    if found.hasPrefix("//") { found = "https:" + found }
                    else if found.hasPrefix("/"), let host = url.host, let scheme = url.scheme {
                        found = "\(scheme)://\(host)\(found)"
                    }
                    if found.hasPrefix("http://") || found.hasPrefix("https://") {
                        return found
                    }
                }
            }
            return nil
        } catch {
            return nil
        }
    }

    // MARK: - AI Filmmaking Strict Relevance Filter & Curated Cinema Skills/MCP

    private func isCinemaRelevant(title: String, summary: String, tags: [String], category: FeedCategory) -> Bool {
        let hay = (title + " " + summary + " " + tags.joined(separator: " ")).lowercased()
        // Always allow curated filmmaking skills/models/repos with clear cinema DNA
        let cinemaKeywords: [String] = [
            "film", "cinema", "video", "vfx", "camera", "lens", "lighting", "relight", "director",
            "storyboard", "shot", "edit", "editing", "color grad", "colour grad", "lut", "davinci",
            "premiere", "after effects", "blender", "unreal", "houdini", "nuke", "maya", "3d",
            "gaussian", "splat", "comfyui", "veo", "kling", "runway", "sora", "seedance", "luma",
            "hailuo", "pika", "higgsfield", "wan2", "wan 2", "ltx", "hunyuan", "cogvideo", "framepack",
            "liveportrait", "lip-sync", "lipsync", "dubbing", "voice", "elevenlabs", "kokoro", "foley",
            "sfx", "sound design", "audio", "music gen", "ffmpeg", "remotion", "topaz", "capcut",
            "descript", "midjourney", "flux", "diffusion", "controlnet", "lora", "ip-adapter", "avatar",
            "motion", "animation", "animate", "render", "shader", "virtual production", "green screen",
            "rotoscop", "upscal", "keyframe", "screenplay", "script", "actor", "character", "cinematog",
            "movie", "documentary", "reel", "short film", "production", "post-prod", "studio", "frame"
        ]
        if cinemaKeywords.contains(where: { hay.contains($0) }) {
            return true
        }
        return false
    }

    private func curatedFilmmakingSkillsMCP(nowEpoch: Double) -> [FeedItem] {
        let picks: [(title: String, summary: String, url: String, stars: Int, tags: [String], badge: String)] = [
            (
                "ahujasid/blender-mcp",
                "Connect your AI agent directly to Blender 3D via Model Context Protocol to block camera rigs, sculpt studio lighting, build 3D sets, and render previs plates on demand.",
                "https://github.com/ahujasid/blender-mcp",
                14800,
                ["Blender", "MCP", "3D Previs"],
                "FILM MCP"
            ),
            (
                "elevenlabs/elevenlabs-mcp",
                "Official ElevenLabs MCP server for directed character voiceovers, voice cloning, cinema Foley SFX generation, and broadcast audio cleanup right inside your agent workflow.",
                "https://github.com/elevenlabs/elevenlabs-mcp",
                2600,
                ["ElevenLabs", "Voice & SFX", "MCP"],
                "AUDIO MCP"
            ),
            (
                "Comfy-Org/ComfyUI",
                "The industry-standard node-based AI filmmaking engine powering local Wan 2.2, LTX-Video, Flux Kontext, ControlNet, and camera-controlled cinema pipelines.",
                "https://github.com/Comfy-Org/ComfyUI",
                76000,
                ["ComfyUI", "Video Nodes", "Workflow"],
                "STUDIO CORE"
            ),
            (
                "remotion-dev/remotion",
                "Programmatic React-to-MP4 cinema motion graphics, kinetic typography, and AI agent video assembly engine for automated title cards and trailer cuts.",
                "https://github.com/remotion-dev/remotion",
                22500,
                ["Remotion", "Motion GFX", "Video Agent"],
                "FILM SKILL"
            ),
            (
                "video-creator/ffmpeg-mcp",
                "Model Context Protocol server exposing FFmpeg frame-exact 24fps cuts, LUFS loudness normalization, subtitle burn-in, and contact-sheet extraction to AI agents.",
                "https://github.com/video-creator/ffmpeg-mcp",
                1250,
                ["FFmpeg", "Post-Prod", "MCP"],
                "POST MCP"
            ),
            (
                "samuelgursky/davinci-resolve-mcp",
                "Control DaVinci Resolve timelines, media bins, color grade nodes, and XML exports directly from an AI filmmaking copilot via MCP.",
                "https://github.com/samuelgursky/davinci-resolve-mcp",
                940,
                ["DaVinci", "Color Grade", "MCP"],
                "EDIT MCP"
            ),
            (
                "chongdashu/unreal-mcp",
                "Bridge AI directors directly into Unreal Engine 5 for live virtual production cameras, CineCameraActor blocking, volumetric fog lighting, and sequencer renders.",
                "https://github.com/chongdashu/unreal-mcp",
                2100,
                ["Unreal 5", "Virtual Prod", "MCP"],
                "3D MCP"
            ),
            (
                "runwayml/sdk-python",
                "Official Runway Gen-4 video generation SDK & agent tooling for automated shot generation, camera motion control, and image-to-video studio pipelines.",
                "https://github.com/runwayml/sdk-python",
                1100,
                ["Runway", "Video Gen", "SDK"],
                "FILM SKILL"
            )
        ]

        return picks.enumerated().map { idx, p in
            let ts = nowEpoch - Double(idx * 1800 + 900)
            return FeedItem(
                id: stableID(p.url),
                title: p.title,
                summary: p.summary,
                url: p.url,
                sourceName: "Curated Cinema MCP",
                sourceDomain: "github.com",
                category: .skills,
                publishedAt: ts,
                imageURL: nil,
                author: p.title.split(separator: "/").first.map(String.init),
                tags: p.tags,
                metrics: FeedMetrics(
                    stars: p.stars,
                    cloneURL: p.url + ".git",
                    badge: p.badge
                ),
                score: computeScore(publishedAt: ts, engagement: 115.0, categoryBoost: 1.15)
            )
        }
    }

    // MARK: - Per-Source Timeout Guard & Helpers

    private enum FeedTimeoutError: LocalizedError {
        case timedOut
        var errorDescription: String? { "Source unavailable (timed out after 7s)" }
    }

    private func withPerSourceTimeout<T: Sendable>(
        seconds: Double,
        operation: @escaping @Sendable () async throws -> T
    ) async throws -> T {
        try await withThrowingTaskGroup(of: T.self) { group in
            group.addTask {
                try await operation()
            }
            group.addTask {
                try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
                throw FeedTimeoutError.timedOut
            }
            guard let first = try await group.next() else {
                throw FeedTimeoutError.timedOut
            }
            group.cancelAll()
            return first
        }
    }

    private static func friendlyUnavailableReason(_ error: Error) -> String {
        if error is FeedTimeoutError {
            return "Source unavailable (timed out)"
        }
        let ns = error as NSError
        if ns.domain == NSURLErrorDomain && ns.code == NSURLErrorTimedOut {
            return "Source unavailable (timed out)"
        }
        if ns.domain == NSURLErrorDomain && (ns.code == NSURLErrorNotConnectedToInternet || ns.code == NSURLErrorCannotFindHost || ns.code == NSURLErrorCannotConnectToHost) {
            return "Source unavailable (unreachable)"
        }
        let raw = error.localizedDescription.trimmingCharacters(in: .whitespacesAndNewlines)
        return raw.isEmpty ? "Source unavailable" : "Source unavailable (\(String(raw.prefix(64))))"
    }

    private func computeScore(publishedAt: Double, engagement: Double, categoryBoost: Double) -> Double {
        let ageHours = max(0.25, (Date().timeIntervalSince1970 - publishedAt) / 3600.0)
        let recency = 120.0 / pow(ageHours + 2.0, 0.72)
        return (recency + min(engagement, 180.0) * 0.45) * categoryBoost
    }

    private func refineCategory(title: String, summary: String, defaultCategory: FeedCategory) -> FeedCategory {
        let text = (title + " " + summary).lowercased()
        if text.contains("skill.md") || text.contains("agent skill") || text.contains("claude skill") || text.contains("mcp server") || text.contains("mcp-server") {
            return .skills
        }
        if text.contains("davinci") || text.contains("premiere pro") || text.contains("after effects") || text.contains("elevenlabs") || text.contains("video editor") || text.contains("capcut") || text.contains("descript") || text.contains("remotion") || text.contains("topaz") {
            return .tools
        }
        if text.contains("github.com/") && (text.contains("comfyui") || text.contains("wan2") || text.contains("ltx") || text.contains("open-source") || text.contains("repo")) {
            return .repos
        }
        if text.contains("runway") || text.contains("kling") || text.contains("veo") || text.contains("sora") || text.contains("seedance") || text.contains("higgsfield") || text.contains("filmmaking") || text.contains("luma") || text.contains("cinema") {
            return .filmmaking
        }
        return defaultCategory
    }

    private func inferTags(from text: String, category: FeedCategory) -> [String] {
        let lower = text.lowercased()
        var found: [String] = []
        let map: [(String, String)] = [
            ("nano banana", "Nano Banana"),
            ("midjourney", "Midjourney"),
            ("flux", "Flux"),
            ("seedream", "Seedream"),
            ("suno", "Suno"),
            ("udio", "Udio"),
            ("comfyui", "ComfyUI"),
            ("veo", "Veo"),
            ("runway", "Runway"),
            ("kling", "Kling"),
            ("sora", "Sora"),
            ("seedance", "Seedance"),
            ("luma", "Luma"),
            ("wan2", "Wan2"),
            ("ltx", "LTX-Video"),
            ("mcp", "MCP"),
            ("claude", "Claude"),
            ("skill", "Skills"),
            ("davinci", "DaVinci"),
            ("premiere", "Premiere"),
            ("elevenlabs", "ElevenLabs"),
            ("ffmpeg", "FFmpeg"),
            ("remotion", "Remotion"),
            ("vfx", "VFX"),
            ("3d", "3D"),
            ("audio", "Audio"),
            ("lipsync", "Lip-Sync")
        ]
        for (needle, label) in map {
            if lower.contains(needle) && !found.contains(label) {
                found.append(label)
            }
            if found.count == 3 { break }
        }
        if found.isEmpty {
            switch category {
            case .filmmaking: return ["AI Cinema", "Video"]
            case .repos: return ["GitHub", "Open Source"]
            case .skills: return ["Agent Skill", "Workflow"]
            case .tools: return ["Editing", "Post-Prod"]
            case .models: return ["Model", "Research"]
            }
        }
        return found
    }

    private func stripGoogleNewsSourceSuffix(_ title: String) -> String {
        if let range = title.range(of: " - ", options: .backwards) {
            let suffix = title[range.upperBound...]
            if suffix.count <= 32 && !suffix.contains(":") {
                return String(title[..<range.lowerBound]).trimmingCharacters(in: .whitespaces)
            }
        }
        return title
    }

    private func extractDomain(_ urlStr: String) -> String {
        guard let host = URL(string: urlStr)?.host else { return "web" }
        return host.replacingOccurrences(of: "^www\\.", with: "", options: .regularExpression)
    }

    private func normalizeURL(_ urlStr: String) -> String {
        guard var comps = URLComponents(string: urlStr) else { return urlStr.lowercased() }
        comps.query = nil
        comps.fragment = nil
        return (comps.string ?? urlStr).lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "/"))
    }

    private func normalizeTitle(_ title: String) -> String {
        let lower = title.lowercased()
        return lower.unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) }.map { String($0) }.joined()
    }

    private func stableID(_ input: String) -> String {
        let digest = SHA256.hash(data: Data(input.utf8))
        return digest.prefix(8).map { String(format: "%02x", $0) }.joined()
    }

    private func isoDateString(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        return f.string(from: date)
    }

    private func formatCompact(_ num: Int) -> String {
        if num >= 1_000_000 { return String(format: "%.1fM", Double(num) / 1_000_000.0) }
        if num >= 1_000 { return String(format: "%.1fk", Double(num) / 1_000.0) }
        return "\(num)"
    }
}
