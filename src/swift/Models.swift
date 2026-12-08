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
        // CAMERA & BLOCKING
        VaultPrompt(
            id: "vp_2",
            title: "Locked 180° Over-the-Shoulder Reaction",
            category: "Camera",
            modelTag: "Veo 3.1 / Kling",
            body: "Over-the-shoulder 50mm reaction shot preserving locked 180-degree eyeline and mirrored key-light cheek direction. Listener holds eye contact, subtle jaw tension and slow blink before exhaling; zero unwanted mouth movement or off-script speech, natural fabric shift.",
            createdAt: 1765000100
        ),
        VaultPrompt(
            id: "vp_5",
            title: "Anamorphic Dolly-In Tension Push",
            category: "Camera",
            modelTag: "Runway Gen-4 / Veo 3.1",
            body: "Slow, deliberate 40mm anamorphic dolly-in on a lone protagonist standing at the edge of a rain-washed concrete bridge at dusk. Background sodium streetlamps compress into oval bokeh as the camera closes from medium wide to tight chest-up; organic 24fps film grain, zero warp.",
            createdAt: 1765000400
        ),
        VaultPrompt(
            id: "vp_6",
            title: "Steadicam One-Take Backstage Follow",
            category: "Camera",
            modelTag: "Seedance / Kling 2.1",
            body: "Continuous handheld Steadicam tracking shot following behind a character's shoulder through a narrow backstage corridor into bright stage backlight. Seamless exposure shift from warm tungsten practicals to blinding volumetric spotlights, subtle footsteps sway, crisp 35mm depth.",
            createdAt: 1765000500
        ),
        VaultPrompt(
            id: "vp_7",
            title: "Low-Angle Hero Reveal Crane Rise",
            category: "Camera",
            modelTag: "Veo 3.1 / Luma Ray 2",
            body: "Starts inches above rain-slicked cobblestones looking up at a dramatic silhouette, rising smoothly on a Jib crane past billowing coat fabric to reveal the skyline behind. 28mm wide-angle lens, subtle wet lens reflections, dramatic overcast sky.",
            createdAt: 1765000600
        ),

        // LIGHTING & MOOD
        VaultPrompt(
            id: "vp_1",
            title: "35mm Practical Firelight Close-Up",
            category: "Lighting",
            modelTag: "Veo / Nano Banana",
            body: "35mm anamorphic medium close-up, practical brass oil-lamp key light from camera left casting warm tungsten falloff across natural skin pores and woven cotton, deep cool dusk shadows on camera right, subtle floating hearth embers, shallow depth of field, handheld micro-breathing.",
            createdAt: 1765000000
        ),
        VaultPrompt(
            id: "vp_8",
            title: "Deakins Silhouette Through Haze",
            category: "Lighting",
            modelTag: "Nano Banana / Flux / Veo",
            body: "Single hard amber Fresnel backlight piercing thick atmospheric haze behind a standing figure in a dark industrial warehouse. Deep crushed obsidian foreground, sharp rim light tracing hair and shoulders, dusty shafts of volumetric light, pure 2.39:1 cinema contrast.",
            createdAt: 1765000700
        ),
        VaultPrompt(
            id: "vp_9",
            title: "Motel Neon & Rain-Streaked Window Noir",
            category: "Lighting",
            modelTag: "Kling / Runway Gen-4",
            body: "Interior medium shot of a weary detective seated beside a rain-beaded motel window at 2 AM. Flickering magenta and warm sodium neon light outside casts moving water-drop shadows across his face; muted teal shadows, practical bedside lamp off-frame, 50mm f/1.4.",
            createdAt: 1765000800
        ),
        VaultPrompt(
            id: "vp_10",
            title: "Golden Hour Backlit Dust Motes",
            category: "Lighting",
            modelTag: "Veo 3.1 / Seedance",
            body: "Late-afternoon golden sunlight streaming horizontally through tall wooden shutters into a quiet courtyard. Suspended golden dust particles drift lazily through warm shafts of light, natural lens halation, rich Kodachrome shadow warmth, gentle breeze moving sheer curtains.",
            createdAt: 1765000900
        ),

        // CHARACTERS & PERFORMANCE
        VaultPrompt(
            id: "vp_11",
            title: "3-Angle Character Consistency Turnaround",
            category: "Characters",
            modelTag: "Nano Banana / Flux Kontext",
            body: "Photorealistic studio casting turnaround of an adult character (front, 3/4 profile, side profile) under neutral softbox lighting against a matte 18% grey backdrop. Identical facial bone structure, natural skin texture with pores and subtle expression lines, exact wardrobe folds and collar detail across all angles.",
            createdAt: 1765001000
        ),
        VaultPrompt(
            id: "vp_12",
            title: "Silent Micro-Expression Emotional Beat",
            category: "Characters",
            modelTag: "Kling / Veo 3.1 / Omni",
            body: "Intimate 85mm close-up holding quietly on an adult lead's eyes as bad news lands. No exaggerated acting—just a fractional widening of the eyes, a quiet swallow, eyes glancing down camera-left before hardening with resolve; natural skin micro-texture, soft window key light.",
            createdAt: 1765001100
        ),
        VaultPrompt(
            id: "vp_13",
            title: "Period Drama Costume & Set Anchor Plate",
            category: "Characters",
            modelTag: "Nano Banana / Midjourney v7",
            body: "Full-body 35mm wardrobe continuity plate of an adult character in weathered hand-loomed linen and aged leather standing on a dusty village verandah. Physically motivated overcast daylight, grounded shoe shadows on stone floor, authentic textile wear, zero plastic sheen.",
            createdAt: 1765001200
        ),

        // VFX & PRACTICAL ACTION
        VaultPrompt(
            id: "vp_3",
            title: "Physical Storm Wind & Dust Plate",
            category: "VFX",
            modelTag: "Veo 3.1 / Runway",
            body: "Wide 24mm establishing shot at overcast blue hour, practical crosswind whipping loose cloth and dry red dust across stone steps, volumetric mist drifting past silhouetted trees, grounded atmospheric perspective, real camera lens flare, zero synthetic glow.",
            createdAt: 1765000200
        ),
        VaultPrompt(
            id: "vp_14",
            title: "120fps High-Speed Rain & Sparks Impact",
            category: "VFX",
            modelTag: "Veo 3.1 / Kling / Wan 2.2",
            body: "Ultra-crisp 120fps slow-motion capture of heavy rain droplets shattering across hot metal as bright orange welding sparks arc across a dark workshop. Razor-thin depth of field, physical motion blur on fast embers, specular water streaks, photoreal IMAX texture.",
            createdAt: 1765001300
        ),
        VaultPrompt(
            id: "vp_15",
            title: "Seamless Match-Cut Day-to-Night Wipe",
            category: "VFX",
            modelTag: "Runway / LTX-Video",
            body: "Locked-off wide architectural shot of a narrow heritage alleyway; as a dark silhouette walks across the immediate foreground wiping the frame, daylight seamlessly transitions to rain-slicked midnight illuminated by warm glowing shopfronts. Exact perspective lock.",
            createdAt: 1765001400
        ),

        // AUDIO, DIALOGUE & FOLEY
        VaultPrompt(
            id: "vp_4",
            title: "Eleven v3 Directed Whispered VO",
            category: "Audio",
            modelTag: "ElevenLabs v3",
            body: "[low, tense whisper] [slow pace] Every silence in this courtyard has a memory... [quiet breath] and tonight, it remembers your name.",
            createdAt: 1765000300
        ),
        VaultPrompt(
            id: "vp_16",
            title: "Foley & Room-Tone Ambience Bed Prompt",
            category: "Audio",
            modelTag: "ElevenLabs SFX / MMAudio",
            body: "Distant low rolling monsoon thunder over a quiet stone courtyard, soft rain pattering on terracotta roof tiles, subtle wooden door creak in the background, warm natural room tone, zero music, broadcast clean 48kHz stereo.",
            createdAt: 1765001500
        ),
        VaultPrompt(
            id: "vp_17",
            title: "Emotional Dialogue Break & Breath Direction",
            category: "Audio",
            modelTag: "ElevenLabs v3 / Kokoro",
            body: "[restrained anger, steady cadence] You didn't build this city to protect anyone. [short pause, exhale] You built it so nobody could leave.",
            createdAt: 1765001600
        ),

        // COMFYUI & OPEN WORKFLOWS
        VaultPrompt(
            id: "vp_18",
            title: "Wan 2.2 I2V Camera Motion Lock Recipe",
            category: "ComfyUI",
            modelTag: "ComfyUI · Wan 2.2",
            body: "Workflow settings: Wan2.2-I2V-14B-FP8 | 720x1280 (9:16) | 81 frames @ 24fps | Shift 5.0 | CFG 3.5 | UniPC 28 steps | Nag/Teacache 0.15 | Start with locked keyframe PNG + subtle 15% camera dolly prompt to preserve face identity without morphing.",
            createdAt: 1765001700
        ),
        VaultPrompt(
            id: "vp_19",
            title: "LTX-Video Fast Previs Animatic Graph",
            category: "ComfyUI",
            modelTag: "ComfyUI · LTX-Video",
            body: "Workflow settings: LTX-Video-0.9.7-13B | 768x512 rapid blocking pass | 97 frames | STG guidance 1.0 | 20 Euler steps (~12s render on Apple Silicon / 4090) — ideal for testing blocking, 180-degree cuts, and pacing before spending credits on hero renders.",
            createdAt: 1765001800
        ),
        VaultPrompt(
            id: "vp_20",
            title: "35mm Film Emulation Color Grade LUT Spec",
            category: "Color & Edit",
            modelTag: "DaVinci Resolve · ACES",
            body: "Node tree: CST (Rec.709 -> DaVinci Wide Gamut) -> Exposure & Contrast Pivot (0.435) -> Split Tone (warm amber highlights +3%, cool cyan shadows -2%) -> Kodak 2383 D65 Print LUT @ 45% -> Subtle 35mm Halation (Red threshold 0.82) -> Fine organic grain 0.18 -> CST Out.",
            createdAt: 1765001900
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
