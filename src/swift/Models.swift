import Foundation

enum FeedCategory: String, Codable, CaseIterable, Sendable {
    case filmmaking
    case repos
    case skills
    case tools
    case models
}

struct FeedMetrics: Codable, Sendable {
    var stars: Int?
    var forks: Int?
    var points: Int?
    var downloads: Int?
    var likes: Int?
    var language: String?
    var cloneURL: String?
    var badge: String?
}

struct FeedItem: Codable, Identifiable, Sendable {
    let id: String
    let title: String
    let summary: String
    let url: String
    let sourceName: String
    let sourceDomain: String
    let category: FeedCategory
    let publishedAt: Double // Unix timestamp (seconds)
    var imageURL: String?
    let author: String?
    let tags: [String]
    let metrics: FeedMetrics
    var score: Double
}

struct SourceStatus: Codable, Sendable {
    let id: String
    let name: String
    let category: FeedCategory
    let ok: Bool
    let count: Int
    let error: String?
}

struct CustomSource: Codable, Identifiable, Sendable {
    let id: String
    var name: String
    var url: String
    var category: FeedCategory
    var enabled: Bool
}

struct InstagramCreator: Codable, Identifiable, Sendable {
    let id: String
    var handle: String
    var name: String
    var tagline: String
    var accent: String

    static let defaultCreators: [InstagramCreator] = [
        InstagramCreator(id: "runwayapp", handle: "runwayapp", name: "Runway", tagline: "Gen-4 & AI Cinema Research", accent: "orange"),
        InstagramCreator(id: "klingai_official", handle: "klingai_official", name: "Kling AI", tagline: "Cinematic AI Video Reels", accent: "violet"),
        InstagramCreator(id: "lumalabsai", handle: "lumalabsai", name: "Luma AI", tagline: "Dream Machine & Ray3", accent: "lime"),
        InstagramCreator(id: "higgsfield.ai", handle: "higgsfield.ai", name: "Higgsfield", tagline: "Camera Control & Cinema FX", accent: "orange"),
        InstagramCreator(id: "curiousrefuge", handle: "curiousrefuge", name: "Curious Refuge", tagline: "AI Filmmaking Community", accent: "violet"),
        InstagramCreator(id: "pika_labs", handle: "pika_labs", name: "Pika", tagline: "VFX & Motion Experiments", accent: "lime"),
        InstagramCreator(id: "dorbrothers", handle: "dorbrothers", name: "The Dor Brothers", tagline: "Viral AI Film Directors", accent: "obsidian"),
        InstagramCreator(id: "kavan.the.kid", handle: "kavan.the.kid", name: "Kavan the Kid", tagline: "AI Commercial & Film Craft", accent: "orange"),
        InstagramCreator(id: "pjaccetturo", handle: "pjaccetturo", name: "PJ Accetturo", tagline: "AI Cinema Breakdowns", accent: "violet"),
        InstagramCreator(id: "neuralviz", handle: "neuralviz", name: "Neural Viz", tagline: "AI Narrative Short Films", accent: "lime"),
        InstagramCreator(id: "elevenlabsio", handle: "elevenlabsio", name: "ElevenLabs", tagline: "AI Voice, SFX & Dubbing", accent: "obsidian"),
        InstagramCreator(id: "neomyth.ai", handle: "neomyth.ai", name: "NeoMyth", tagline: "Studio Feed & Releases", accent: "orange")
    ]
}

struct YouTubeChannel: Codable, Identifiable, Sendable {
    let id: String
    var handle: String
    var name: String
    var tagline: String
    var accent: String

    static let defaultChannels: [YouTubeChannel] = [
        YouTubeChannel(id: "UClnFtyUEaxQOCd1s5NKYGFA", handle: "@CuriousRefuge", name: "Curious Refuge", tagline: "AI Filmmaking, Trailers & Craft", accent: "orange"),
        YouTubeChannel(id: "UCSpFnDQr88xCZ80N-X7t0nQ", handle: "@CorridorCrew", name: "Corridor Crew", tagline: "VFX, CGI & AI Cinema Breakdowns", accent: "violet"),
        YouTubeChannel(id: "UCUBqu_z5uP0AZhYtuyFZB3g", handle: "@RunwayML", name: "Runway", tagline: "Official Gen-4 & AI Film Releases", accent: "lime"),
        YouTubeChannel(id: "UCbfYPyITQ-7l4upoX8nvctg", handle: "@TwoMinutePapers", name: "Two Minute Papers", tagline: "AI Video, Graphics & Simulation Papers", accent: "orange"),
        YouTubeChannel(id: "UChpleBmo18P08aKCIgti38g", handle: "@mreflow", name: "Matt Wolfe", tagline: "Weekly AI Tools & Video Drops", accent: "violet"),
        YouTubeChannel(id: "UC5Wz4fFacYuON6IKbhSa7Zw", handle: "@MattVidPro", name: "MattVidPro", tagline: "AI Video Model Tests & Workflows", accent: "lime"),
        YouTubeChannel(id: "UCCKx8mAHiFus-XYQLy_WnaA", handle: "@OlivioSarikas", name: "Olivio Sarikas", tagline: "ComfyUI, Flux & Generative Visuals", accent: "obsidian"),
        YouTubeChannel(id: "UCvKqTb-65iAmXK59sFNKINQ", handle: "@sebastiankamph", name: "Sebastian Kamph", tagline: "Open-Source AI Video & ComfyUI", accent: "orange"),
        YouTubeChannel(id: "UCbY9xX3_jW5c2fjlZVBI4cg", handle: "@TheAIGRID", name: "TheAIGRID", tagline: "Breaking AI & Creative Model News", accent: "violet"),
        YouTubeChannel(id: "UCNz7Bd4cOw7f19Sz6nQjZNQ", handle: "@CineD", name: "CineD", tagline: "Cinema Cameras, Lenses & Post-Prod", accent: "obsidian")
    ]
}

struct YouTubeVideo: Codable, Identifiable, Sendable {
    let id: String
    let title: String
    let description: String
    let url: String
    let thumbnailURL: String
    let channelID: String
    let channelName: String
    let channelHandle: String
    let channelAccent: String
    let publishedAt: Double
    let views: Int
    let likes: Int
}

struct YouTubeChannelFeed: Codable, Sendable {
    let channel: YouTubeChannel
    let latestVideos: [YouTubeVideo]
    let bestVideos: [YouTubeVideo]
    let totalFetched: Int
    let ok: Bool
}

struct YouTubePayload: Codable, Sendable {
    let topBestVideos: [YouTubeVideo]
    let channels: [YouTubeChannelFeed]
    let lastUpdated: Double
    let fromCache: Bool
}

// MARK: - v2.0 AI Filmmaker Power Models (Collections, Director Notes, Prompt Vault, Watchlist)

struct ProjectCollection: Codable, Identifiable, Sendable {
    let id: String
    var name: String
    var accent: String // "orange", "violet", "lime", "obsidian"

    static let defaultCollections: [ProjectCollection] = [
        ProjectCollection(id: "col_rd", name: "Studio R&D", accent: "orange"),
        ProjectCollection(id: "col_vfx", name: "VFX & Lighting", accent: "violet"),
        ProjectCollection(id: "col_audio", name: "Audio & Voice", accent: "lime"),
        ProjectCollection(id: "col_edit", name: "Editing & Post", accent: "obsidian")
    ]
}

struct VaultPrompt: Codable, Identifiable, Sendable {
    let id: String
    var title: String
    var category: String // "Lighting", "Camera", "VFX", "Dialogue", "Audio", "ComfyUI"
    var modelTag: String // e.g., "Veo 3.1 / Flow", "Kling", "Nano Banana", "ComfyUI"
    var body: String
    var createdAt: Double

    static let starterPrompts: [VaultPrompt] = [
        VaultPrompt(
            id: "vp_1",
            title: "35mm Practical Firelight Close-Up",
            category: "Lighting",
            modelTag: "Veo / Nano Banana",
            body: "35mm anamorphic medium close-up, practical brass oil-lamp key light from camera left casting warm tungsten falloff across natural skin pores and woven cotton, deep cool dusk shadows on camera right, subtle floating hearth embers, shallow depth of field, handheld micro-breathing.",
            createdAt: 1765000000
        ),
        VaultPrompt(
            id: "vp_2",
            title: "Locked 180° Over-the-Shoulder Reaction",
            category: "Camera",
            modelTag: "Omni / Kling",
            body: "Over-the-shoulder 50mm reaction shot preserving locked 180-degree eyeline and mirrored key-light cheek direction. Listener holds eye contact, subtle jaw tension and slow blink before exhaling; zero unwanted mouth movement or off-script speech, natural fabric shift.",
            createdAt: 1765000100
        ),
        VaultPrompt(
            id: "vp_3",
            title: "Physical Storm Wind & Dust Plate",
            category: "VFX",
            modelTag: "Veo 3.1 / Runway",
            body: "Wide 24mm establishing shot at overcast blue hour, practical crosswind whipping loose cloth and dry red dust across stone steps, volumetric mist drifting past silhouetted trees, grounded atmospheric perspective, real camera lens flare, zero synthetic glow.",
            createdAt: 1765000200
        ),
        VaultPrompt(
            id: "vp_4",
            title: "Eleven v3 Directed Whispered VO",
            category: "Audio",
            modelTag: "ElevenLabs v3",
            body: "[low, tense whisper] [slow pace] Every silence in this courtyard has a memory... [quiet breath] and tonight, it remembers your name.",
            createdAt: 1765000300
        )
    ]
}

struct UserProfile: Codable, Sendable {
    var googleSub: String?
    var email: String?
    var displayName: String
    var roleTitle: String
    var bio: String
    var avatarURL: String?
    var signedIn: Bool
    var lastSyncedAt: Double?

    static let guest = UserProfile(
        googleSub: nil,
        email: nil,
        displayName: "Creator",
        roleTitle: "AI Filmmaker · Scoop.AI",
        bio: "Tracking AI cinema models, open-source video repos, skills & post-production craft.",
        avatarURL: nil,
        signedIn: false,
        lastSyncedAt: nil
    )
}

struct CloudSyncState: Codable, Sendable {
    var schemaVersion: Int
    var updatedAt: Double
    var profile: UserProfile
    var themeMode: String
    var autoRefreshMinutes: Int
    var bookmarks: [String]
    var savedItems: [FeedItem]
    var customSources: [CustomSource]
    var disabledSources: [String]
    var instagramCreators: [InstagramCreator]
    var youtubeChannels: [YouTubeChannel]?
    var collections: [ProjectCollection]?
    var itemCollections: [String: String]?
    var itemNotes: [String: String]?
    var promptVault: [VaultPrompt]?
    var watchlistKeywords: [String]?
}

struct AppSettings: Codable, Sendable {
    var themeMode: String
    var autoRefreshMinutes: Int
    var bookmarks: [String]
    var savedItems: [FeedItem]?
    var readIds: [String]
    var disabledSources: [String]
    var customSources: [CustomSource]
    var instagramCreators: [InstagramCreator]?
    var youtubeChannels: [YouTubeChannel]?
    var collections: [ProjectCollection]?
    var itemCollections: [String: String]? // itemId -> collectionId
    var itemNotes: [String: String]?       // itemId -> director note
    var promptVault: [VaultPrompt]?
    var watchlistKeywords: [String]?
    var notificationsEnabled: Bool?
    var geminiApiKey: String?
    var elevenLabsApiKey: String?
    var interactiveBgEnabled: Bool?
    var assistantVoiceProvider: String? // "auto", "apple", "gemini", "elevenlabs"
    var assistantVoiceId: String?
    var assistantRate: Double?
    var profile: UserProfile?
    var googleClientID: String?
    var googleClientSecret: String?
    var supabaseURL: String?
    var supabaseAnonKey: String?
    var cloudAutoSync: Bool?
    var updatedAt: Double?

    static let defaultWatchlist: [String] = ["Veo", "Kling", "ComfyUI", "lip-sync", "DaVinci", "Remotion", "SKILL.md"]

    static let `default` = AppSettings(
        themeMode: "auto",
        autoRefreshMinutes: 15,
        bookmarks: [],
        savedItems: [],
        readIds: [],
        disabledSources: [],
        customSources: [],
        instagramCreators: InstagramCreator.defaultCreators,
        youtubeChannels: YouTubeChannel.defaultChannels,
        collections: ProjectCollection.defaultCollections,
        itemCollections: [:],
        itemNotes: [:],
        promptVault: VaultPrompt.starterPrompts,
        watchlistKeywords: defaultWatchlist,
        notificationsEnabled: true,
        geminiApiKey: "",
        elevenLabsApiKey: "",
        interactiveBgEnabled: true,
        assistantVoiceProvider: "kokoro",
        assistantVoiceId: "female",
        assistantRate: 1.0,
        profile: .guest,
        googleClientID: nil,
        googleClientSecret: nil,
        supabaseURL: nil,
        supabaseAnonKey: nil,
        cloudAutoSync: true,
        updatedAt: Date().timeIntervalSince1970
    )
}

struct FeedStats: Codable, Sendable {
    let total: Int
    let todayCount: Int
    let filmmakingCount: Int
    let reposCount: Int
    let skillsCount: Int
    let toolsCount: Int
    let modelsCount: Int
    let activeSources: Int
    let totalSources: Int
}

struct FeedPayload: Codable, Sendable {
    let items: [FeedItem]
    let lastUpdated: Double
    let sourceStatuses: [SourceStatus]
    let stats: FeedStats
    let fromCache: Bool
}
