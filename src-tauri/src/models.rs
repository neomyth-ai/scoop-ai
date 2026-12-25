use serde::{Deserialize, Serialize};
use std::collections::HashMap;
use std::time::{SystemTime, UNIX_EPOCH};

pub fn now_unix() -> f64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_secs_f64())
        .unwrap_or(0.0)
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq, Eq, Hash)]
#[serde(rename_all = "lowercase")]
pub enum FeedCategory {
    Filmmaking,
    Repos,
    Skills,
    Tools,
    Models,
}

impl FeedCategory {
    pub fn as_str(&self) -> &'static str {
        match self {
            Self::Filmmaking => "filmmaking",
            Self::Repos => "repos",
            Self::Skills => "skills",
            Self::Tools => "tools",
            Self::Models => "models",
        }
    }
}

#[derive(Debug, Clone, Default, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct FeedMetrics {
    #[serde(skip_serializing_if = "Option::is_none")]
    pub stars: Option<i64>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub forks: Option<i64>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub points: Option<i64>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub downloads: Option<i64>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub likes: Option<i64>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub language: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub clone_url: Option<String>,
    #[serde(skip_serializing_if = "Option::is_none")]
    pub badge: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct FeedItem {
    pub id: String,
    pub title: String,
    pub summary: String,
    pub url: String,
    pub source_name: String,
    pub source_domain: String,
    pub category: FeedCategory,
    pub published_at: f64,
    #[serde(default)]
    pub image_url: Option<String>,
    #[serde(default)]
    pub author: Option<String>,
    #[serde(default)]
    pub tags: Vec<String>,
    #[serde(default)]
    pub metrics: FeedMetrics,
    #[serde(default)]
    pub score: f64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct SourceStatus {
    pub id: String,
    pub name: String,
    pub category: FeedCategory,
    pub ok: bool,
    pub count: usize,
    #[serde(default)]
    pub error: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct CustomSource {
    pub id: String,
    pub name: String,
    pub url: String,
    pub category: FeedCategory,
    pub enabled: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct InstagramCreator {
    pub id: String,
    pub handle: String,
    pub name: String,
    pub tagline: String,
    pub accent: String,
}

impl InstagramCreator {
    pub fn defaults() -> Vec<Self> {
        vec![
            Self { id: "runwayapp".into(), handle: "runwayapp".into(), name: "Runway".into(), tagline: "Gen-4 & AI Cinema Research".into(), accent: "orange".into() },
            Self { id: "klingai_official".into(), handle: "klingai_official".into(), name: "Kling AI".into(), tagline: "Cinematic AI Video Reels".into(), accent: "violet".into() },
            Self { id: "lumalabsai".into(), handle: "lumalabsai".into(), name: "Luma AI".into(), tagline: "Dream Machine & Ray3".into(), accent: "lime".into() },
            Self { id: "higgsfield.ai".into(), handle: "higgsfield.ai".into(), name: "Higgsfield".into(), tagline: "Camera Control & Cinema FX".into(), accent: "orange".into() },
            Self { id: "curiousrefuge".into(), handle: "curiousrefuge".into(), name: "Curious Refuge".into(), tagline: "AI Filmmaking Community".into(), accent: "violet".into() },
            Self { id: "pika_labs".into(), handle: "pika_labs".into(), name: "Pika".into(), tagline: "VFX & Motion Experiments".into(), accent: "lime".into() },
            Self { id: "dorbrothers".into(), handle: "dorbrothers".into(), name: "The Dor Brothers".into(), tagline: "Viral AI Film Directors".into(), accent: "obsidian".into() },
            Self { id: "kavan.the.kid".into(), handle: "kavan.the.kid".into(), name: "Kavan the Kid".into(), tagline: "AI Commercial & Film Craft".into(), accent: "orange".into() },
            Self { id: "pjaccetturo".into(), handle: "pjaccetturo".into(), name: "PJ Accetturo".into(), tagline: "AI Cinema Breakdowns".into(), accent: "violet".into() },
            Self { id: "neuralviz".into(), handle: "neuralviz".into(), name: "Neural Viz".into(), tagline: "AI Narrative Short Films".into(), accent: "lime".into() },
            Self { id: "elevenlabsio".into(), handle: "elevenlabsio".into(), name: "ElevenLabs".into(), tagline: "AI Voice, SFX & Dubbing".into(), accent: "obsidian".into() },
            Self { id: "neomyth.ai".into(), handle: "neomyth.ai".into(), name: "NeoMyth".into(), tagline: "Studio Feed & Releases".into(), accent: "orange".into() },
        ]
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct YouTubeChannel {
    pub id: String,
    pub handle: String,
    pub name: String,
    pub tagline: String,
    pub accent: String,
}

impl YouTubeChannel {
    pub fn defaults() -> Vec<Self> {
        vec![
            Self { id: "UClnFtyUEaxQOCd1s5NKYGFA".into(), handle: "@CuriousRefuge".into(), name: "Curious Refuge".into(), tagline: "AI Filmmaking, Trailers & Craft".into(), accent: "orange".into() },
            Self { id: "UCSpFnDQr88xCZ80N-X7t0nQ".into(), handle: "@CorridorCrew".into(), name: "Corridor Crew".into(), tagline: "VFX, CGI & AI Cinema Breakdowns".into(), accent: "violet".into() },
            Self { id: "UCUBqu_z5uP0AZhYtuyFZB3g".into(), handle: "@RunwayML".into(), name: "Runway".into(), tagline: "Official Gen-4 & AI Film Releases".into(), accent: "lime".into() },
            Self { id: "UCbfYPyITQ-7l4upoX8nvctg".into(), handle: "@TwoMinutePapers".into(), name: "Two Minute Papers".into(), tagline: "AI Video, Graphics & Simulation Papers".into(), accent: "orange".into() },
            Self { id: "UChpleBmo18P08aKCIgti38g".into(), handle: "@mreflow".into(), name: "Matt Wolfe".into(), tagline: "Weekly AI Tools & Video Drops".into(), accent: "violet".into() },
            Self { id: "UC5Wz4fFacYuON6IKbhSa7Zw".into(), handle: "@MattVidPro".into(), name: "MattVidPro".into(), tagline: "AI Video Model Tests & Workflows".into(), accent: "lime".into() },
            Self { id: "UCCKx8mAHiFus-XYQLy_WnaA".into(), handle: "@OlivioSarikas".into(), name: "Olivio Sarikas".into(), tagline: "ComfyUI, Flux & Generative Visuals".into(), accent: "obsidian".into() },
            Self { id: "UCvKqTb-65iAmXK59sFNKINQ".into(), handle: "@sebastiankamph".into(), name: "Sebastian Kamph".into(), tagline: "Open-Source AI Video & ComfyUI".into(), accent: "orange".into() },
            Self { id: "UCbY9xX3_jW5c2fjlZVBI4cg".into(), handle: "@TheAIGRID".into(), name: "TheAIGRID".into(), tagline: "Breaking AI & Creative Model News".into(), accent: "violet".into() },
            Self { id: "UCNz7Bd4cOw7f19Sz6nQjZNQ".into(), handle: "@CineD".into(), name: "CineD".into(), tagline: "Cinema Cameras, Lenses & Post-Prod".into(), accent: "obsidian".into() },
        ]
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct YouTubeVideo {
    pub id: String,
    pub title: String,
    pub description: String,
    pub url: String,
    #[serde(rename = "thumbnailURL")]
    pub thumbnail_url: String,
    #[serde(rename = "channelID")]
    pub channel_id: String,
    pub channel_name: String,
    pub channel_handle: String,
    pub channel_accent: String,
    pub published_at: f64,
    pub views: i64,
    pub likes: i64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct YouTubeChannelFeed {
    pub channel: YouTubeChannel,
    pub latest_videos: Vec<YouTubeVideo>,
    pub best_videos: Vec<YouTubeVideo>,
    pub total_fetched: usize,
    pub ok: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct YouTubePayload {
    pub top_best_videos: Vec<YouTubeVideo>,
    pub channels: Vec<YouTubeChannelFeed>,
    pub last_updated: f64,
    pub from_cache: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct ProjectCollection {
    pub id: String,
    pub name: String,
    pub accent: String,
}

impl ProjectCollection {
    pub fn defaults() -> Vec<Self> {
        vec![
            Self { id: "col_rd".into(), name: "Studio R&D".into(), accent: "orange".into() },
            Self { id: "col_vfx".into(), name: "VFX & Lighting".into(), accent: "violet".into() },
            Self { id: "col_audio".into(), name: "Audio & Voice".into(), accent: "lime".into() },
            Self { id: "col_edit".into(), name: "Editing & Post".into(), accent: "obsidian".into() },
        ]
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct VaultPrompt {
    pub id: String,
    pub title: String,
    pub category: String,
    pub model_tag: String,
    pub body: String,
    pub created_at: f64,
}

impl VaultPrompt {
    pub fn starter_prompts() -> Vec<Self> {
        vec![
            Self { id: "vp_2".into(), title: "Locked 180° Over-the-Shoulder Reaction".into(), category: "Camera".into(), model_tag: "Veo 3.1 / Kling".into(), body: "Over-the-shoulder 50mm reaction shot preserving locked 180-degree eyeline and mirrored key-light cheek direction. Listener holds eye contact, subtle jaw tension and slow blink before exhaling; zero unwanted mouth movement or off-script speech, natural fabric shift.".into(), created_at: 1765000100.0 },
            Self { id: "vp_5".into(), title: "Anamorphic Dolly-In Tension Push".into(), category: "Camera".into(), model_tag: "Runway Gen-4 / Veo 3.1".into(), body: "Slow, deliberate 40mm anamorphic dolly-in on a lone protagonist standing at the edge of a rain-washed concrete bridge at dusk. Background sodium streetlamps compress into oval bokeh as the camera closes from medium wide to tight chest-up; organic 24fps film grain, zero warp.".into(), created_at: 1765000400.0 },
            Self { id: "vp_6".into(), title: "Steadicam One-Take Backstage Follow".into(), category: "Camera".into(), model_tag: "Seedance / Kling 2.1".into(), body: "Continuous handheld Steadicam tracking shot following behind a character's shoulder through a narrow backstage corridor into bright stage backlight. Seamless exposure shift from warm tungsten practicals to blinding volumetric spotlights, subtle footsteps sway, crisp 35mm depth.".into(), created_at: 1765000500.0 },
            Self { id: "vp_7".into(), title: "Low-Angle Hero Reveal Crane Rise".into(), category: "Camera".into(), model_tag: "Veo 3.1 / Luma Ray 2".into(), body: "Starts inches above rain-slicked cobblestones looking up at a dramatic silhouette, rising smoothly on a Jib crane past billowing coat fabric to reveal the skyline behind. 28mm wide-angle lens, subtle wet lens reflections, dramatic overcast sky.".into(), created_at: 1765000600.0 },
            Self { id: "vp_1".into(), title: "35mm Practical Firelight Close-Up".into(), category: "Lighting".into(), model_tag: "Veo / Nano Banana".into(), body: "35mm anamorphic medium close-up, practical brass oil-lamp key light from camera left casting warm tungsten falloff across natural skin pores and woven cotton, deep cool dusk shadows on camera right, subtle floating hearth embers, shallow depth of field, handheld micro-breathing.".into(), created_at: 1765000000.0 },
            Self { id: "vp_8".into(), title: "Deakins Silhouette Through Haze".into(), category: "Lighting".into(), model_tag: "Nano Banana / Flux / Veo".into(), body: "Single hard amber Fresnel backlight piercing thick atmospheric haze behind a standing figure in a dark industrial warehouse. Deep crushed obsidian foreground, sharp rim light tracing hair and shoulders, dusty shafts of volumetric light, pure 2.39:1 cinema contrast.".into(), created_at: 1765000700.0 },
            Self { id: "vp_9".into(), title: "Motel Neon & Rain-Streaked Window Noir".into(), category: "Lighting".into(), model_tag: "Kling / Runway Gen-4".into(), body: "Interior medium shot of a weary detective seated beside a rain-beaded motel window at 2 AM. Flickering magenta and warm sodium neon light outside casts moving water-drop shadows across his face; muted teal shadows, practical bedside lamp off-frame, 50mm f/1.4.".into(), created_at: 1765000800.0 },
            Self { id: "vp_10".into(), title: "Golden Hour Backlit Dust Motes".into(), category: "Lighting".into(), model_tag: "Veo 3.1 / Seedance".into(), body: "Late-afternoon golden sunlight streaming horizontally through tall wooden shutters into a quiet courtyard. Suspended golden dust particles drift lazily through warm shafts of light, natural lens halation, rich Kodachrome shadow warmth, gentle breeze moving sheer curtains.".into(), created_at: 1765000900.0 },
            Self { id: "vp_11".into(), title: "3-Angle Character Consistency Turnaround".into(), category: "Characters".into(), model_tag: "Nano Banana / Flux Kontext".into(), body: "Photorealistic studio casting turnaround of an adult character (front, 3/4 profile, side profile) under neutral softbox lighting against a matte 18% grey backdrop. Identical facial bone structure, natural skin texture with pores and subtle expression lines, exact wardrobe folds and collar detail across all angles.".into(), created_at: 1765001000.0 },
            Self { id: "vp_12".into(), title: "Silent Micro-Expression Emotional Beat".into(), category: "Characters".into(), model_tag: "Kling / Veo 3.1 / Omni".into(), body: "Intimate 85mm close-up holding quietly on an adult lead's eyes as bad news lands. No exaggerated acting—just a fractional widening of the eyes, a quiet swallow, eyes glancing down camera-left before hardening with resolve; natural skin micro-texture, soft window key light.".into(), created_at: 1765001100.0 },
            Self { id: "vp_3".into(), title: "Physical Storm Wind & Dust Plate".into(), category: "VFX".into(), model_tag: "Veo 3.1 / Runway".into(), body: "Wide 24mm establishing shot at overcast blue hour, practical crosswind whipping loose cloth and dry red dust across stone steps, volumetric mist drifting past silhouetted trees, grounded atmospheric perspective, real camera lens flare, zero synthetic glow.".into(), created_at: 1765000200.0 },
            Self { id: "vp_14".into(), title: "120fps High-Speed Rain & Sparks Impact".into(), category: "VFX".into(), model_tag: "Veo 3.1 / Kling / Wan 2.2".into(), body: "Ultra-crisp 120fps slow-motion capture of heavy rain droplets shattering across hot metal as bright orange welding sparks arc across a dark workshop. Razor-thin depth of field, physical motion blur on fast embers, specular water streaks, photoreal IMAX texture.".into(), created_at: 1765001300.0 },
            Self { id: "vp_4".into(), title: "Eleven v3 Directed Whispered VO".into(), category: "Audio".into(), model_tag: "ElevenLabs v3".into(), body: "[low, tense whisper] [slow pace] Every silence in this courtyard has a memory... [quiet breath] and tonight, it remembers your name.".into(), created_at: 1765000300.0 },
            Self { id: "vp_16".into(), title: "Foley & Room-Tone Ambience Bed Prompt".into(), category: "Audio".into(), model_tag: "ElevenLabs SFX / MMAudio".into(), body: "Distant low rolling monsoon thunder over a quiet stone courtyard, soft rain pattering on terracotta roof tiles, subtle wooden door creak in the background, warm natural room tone, zero music, broadcast clean 48kHz stereo.".into(), created_at: 1765001500.0 },
            Self { id: "vp_18".into(), title: "Wan 2.2 I2V Camera Motion Lock Recipe".into(), category: "ComfyUI".into(), model_tag: "ComfyUI · Wan 2.2".into(), body: "Workflow settings: Wan2.2-I2V-14B-FP8 | 720x1280 (9:16) | 81 frames @ 24fps | Shift 5.0 | CFG 3.5 | UniPC 28 steps | Nag/Teacache 0.15 | Start with locked keyframe PNG + subtle 15% camera dolly prompt to preserve face identity without morphing.".into(), created_at: 1765001700.0 },
            Self { id: "vp_20".into(), title: "35mm Film Emulation Color Grade LUT Spec".into(), category: "Color & Edit".into(), model_tag: "DaVinci Resolve · ACES".into(), body: "Node tree: CST (Rec.709 -> DaVinci Wide Gamut) -> Exposure & Contrast Pivot (0.435) -> Split Tone (warm amber highlights +3%, cool cyan shadows -2%) -> Kodak 2383 D65 Print LUT @ 45% -> Subtle 35mm Halation (Red threshold 0.82) -> Fine organic grain 0.18 -> CST Out.".into(), created_at: 1765001900.0 },
        ]
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct UserProfile {
    #[serde(default)]
    pub google_sub: Option<String>,
    #[serde(default)]
    pub email: Option<String>,
    pub display_name: String,
    pub role_title: String,
    pub bio: String,
    #[serde(default, rename = "avatarURL")]
    pub avatar_url: Option<String>,
    pub signed_in: bool,
    #[serde(default)]
    pub last_synced_at: Option<f64>,
}

impl Default for UserProfile {
    fn default() -> Self {
        Self {
            google_sub: None,
            email: None,
            display_name: "Creator".into(),
            role_title: "AI Filmmaker · Scoop.AI".into(),
            bio: "Tracking AI cinema models, open-source video repos, skills & post-production craft.".into(),
            avatar_url: None,
            signed_in: false,
            last_synced_at: None,
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AppSettings {
    #[serde(default = "default_theme_mode")]
    pub theme_mode: String,
    #[serde(default = "default_refresh_minutes")]
    pub auto_refresh_minutes: i32,
    #[serde(default)]
    pub bookmarks: Vec<String>,
    #[serde(default)]
    pub saved_items: Option<Vec<FeedItem>>,
    #[serde(default)]
    pub read_ids: Vec<String>,
    #[serde(default)]
    pub disabled_sources: Vec<String>,
    #[serde(default)]
    pub custom_sources: Vec<CustomSource>,
    #[serde(default)]
    pub instagram_creators: Option<Vec<InstagramCreator>>,
    #[serde(default)]
    pub youtube_channels: Option<Vec<YouTubeChannel>>,
    #[serde(default)]
    pub collections: Option<Vec<ProjectCollection>>,
    #[serde(default)]
    pub item_collections: Option<HashMap<String, String>>,
    #[serde(default)]
    pub item_notes: Option<HashMap<String, String>>,
    #[serde(default)]
    pub prompt_vault: Option<Vec<VaultPrompt>>,
    #[serde(default)]
    pub watchlist_keywords: Option<Vec<String>>,
    #[serde(default)]
    pub notifications_enabled: Option<bool>,
    #[serde(default)]
    pub gemini_api_key: Option<String>,
    #[serde(default)]
    pub eleven_labs_api_key: Option<String>,
    #[serde(default)]
    pub interactive_bg_enabled: Option<bool>,
    #[serde(default)]
    pub assistant_voice_provider: Option<String>,
    #[serde(default)]
    pub assistant_voice_id: Option<String>,
    #[serde(default)]
    pub assistant_rate: Option<f64>,
    #[serde(default)]
    pub profile: Option<UserProfile>,
    #[serde(default, rename = "googleClientID")]
    pub google_client_id: Option<String>,
    #[serde(default)]
    pub google_client_secret: Option<String>,
    #[serde(default, rename = "supabaseURL")]
    pub supabase_url: Option<String>,
    #[serde(default)]
    pub supabase_anon_key: Option<String>,
    #[serde(default)]
    pub cloud_auto_sync: Option<bool>,
    #[serde(default)]
    pub updated_at: Option<f64>,
}

fn default_theme_mode() -> String { "auto".into() }
fn default_refresh_minutes() -> i32 { 15 }

impl Default for AppSettings {
    fn default() -> Self {
        Self {
            theme_mode: "auto".into(),
            auto_refresh_minutes: 15,
            bookmarks: vec![],
            saved_items: Some(vec![]),
            read_ids: vec![],
            disabled_sources: vec![],
            custom_sources: vec![],
            instagram_creators: Some(InstagramCreator::defaults()),
            youtube_channels: Some(YouTubeChannel::defaults()),
            collections: Some(ProjectCollection::defaults()),
            item_collections: Some(HashMap::new()),
            item_notes: Some(HashMap::new()),
            prompt_vault: Some(VaultPrompt::starter_prompts()),
            watchlist_keywords: Some(vec![
                "Veo".into(), "Kling".into(), "ComfyUI".into(),
                "lip-sync".into(), "DaVinci".into(), "Remotion".into(), "SKILL.md".into(),
            ]),
            notifications_enabled: Some(true),
            gemini_api_key: Some(String::new()),
            eleven_labs_api_key: Some(String::new()),
            interactive_bg_enabled: Some(true),
            assistant_voice_provider: Some("kokoro".into()),
            assistant_voice_id: Some("female".into()),
            assistant_rate: Some(1.0),
            profile: Some(UserProfile::default()),
            google_client_id: None,
            google_client_secret: None,
            supabase_url: None,
            supabase_anon_key: None,
            cloud_auto_sync: Some(true),
            updated_at: Some(now_unix()),
        }
    }
}

impl AppSettings {
    pub fn hydrate_defaults(&mut self) {
        if self.instagram_creators.as_ref().map(|v| v.is_empty()).unwrap_or(true) {
            self.instagram_creators = Some(InstagramCreator::defaults());
        }
        if self.youtube_channels.as_ref().map(|v| v.is_empty()).unwrap_or(true) {
            self.youtube_channels = Some(YouTubeChannel::defaults());
        }
        if self.collections.as_ref().map(|v| v.is_empty()).unwrap_or(true) {
            self.collections = Some(ProjectCollection::defaults());
        }
        if self.item_collections.is_none() {
            self.item_collections = Some(HashMap::new());
        }
        if self.item_notes.is_none() {
            self.item_notes = Some(HashMap::new());
        }
        if self.prompt_vault.as_ref().map(|v| v.is_empty()).unwrap_or(true) {
            self.prompt_vault = Some(VaultPrompt::starter_prompts());
        }
        if self.watchlist_keywords.is_none() {
            self.watchlist_keywords = AppSettings::default().watchlist_keywords;
        }
        if self.notifications_enabled.is_none() {
            self.notifications_enabled = Some(true);
        }
        if self.profile.is_none() {
            self.profile = Some(UserProfile::default());
        }
        if self.saved_items.is_none() {
            self.saved_items = Some(vec![]);
        }
        if self.cloud_auto_sync.is_none() {
            self.cloud_auto_sync = Some(true);
        }
        if self.interactive_bg_enabled.is_none() {
            self.interactive_bg_enabled = Some(true);
        }
        if self.assistant_voice_provider.as_deref().unwrap_or("auto") == "auto" {
            self.assistant_voice_provider = Some("kokoro".into());
        }
        if self.assistant_voice_id.as_deref().unwrap_or("auto") == "auto" {
            self.assistant_voice_id = Some("female".into());
        }
        if self.assistant_rate.is_none() {
            self.assistant_rate = Some(1.0);
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct FeedStats {
    pub total: usize,
    pub today_count: usize,
    pub filmmaking_count: usize,
    pub repos_count: usize,
    pub skills_count: usize,
    pub tools_count: usize,
    pub models_count: usize,
    pub active_sources: usize,
    pub total_sources: usize,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct FeedPayload {
    pub items: Vec<FeedItem>,
    pub last_updated: f64,
    pub source_statuses: Vec<SourceStatus>,
    pub stats: FeedStats,
    pub from_cache: bool,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct RepoReadmeResult {
    pub repo: String,
    pub ok: bool,
    pub snippet: String,
    pub install_commands: Vec<String>,
    pub has_skill_file: bool,
    pub safety_note: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct MorningBriefBullet {
    pub tag: String,
    pub headline: String,
    pub detail: String,
    #[serde(default)]
    pub url: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct MorningBriefPayload {
    pub mode: String,
    pub generated_at: f64,
    pub subtitle: String,
    pub bullets: Vec<MorningBriefBullet>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AssistantRelatedItem {
    pub title: String,
    pub source: String,
    pub url: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct AssistantAnswer {
    pub question: String,
    pub headline: String,
    pub spoken_script: String,
    pub mode: String,
    pub related: Vec<AssistantRelatedItem>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct VoiceOption {
    pub id: String,
    pub name: String,
    pub provider: String,
    pub subtitle: String,
    pub quality_tier: i32,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct SpeechSegment {
    pub title: String,
    pub text: String,
    #[serde(default)]
    pub url: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct SpeechStatusPayload {
    pub state: String,
    pub provider: String,
    pub voice_name: String,
    pub segment_index: usize,
    pub total_segments: usize,
    pub current_title: String,
    pub current_text: String,
    #[serde(default, rename = "currentURL")]
    pub current_url: Option<String>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct UpdateProgressEvent {
    pub state: String,
    pub progress: f64,
    pub message: String,
    #[serde(default)]
    pub latest_version: Option<String>,
    #[serde(default)]
    pub release_notes: Option<String>,
    #[serde(default, rename = "releaseURL")]
    pub release_url: Option<String>,
}
