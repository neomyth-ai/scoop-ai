use crate::models::{
    now_unix, AppSettings, FeedCategory, FeedItem, FeedMetrics, FeedPayload, FeedStats,
    SourceStatus,
};
use chrono::{DateTime, Duration, Utc};
use quick_xml::events::Event;
use quick_xml::Reader;
use reqwest::Client;
use serde::Deserialize;
use sha2::{Digest, Sha256};
use std::collections::HashSet;
use std::fs;
use std::path::PathBuf;
use std::time::Duration as StdDuration;
use tokio::task::JoinSet;
use tokio::time::timeout;

pub fn app_data_dir() -> PathBuf {
    let base = dirs::data_dir().unwrap_or_else(std::env::temp_dir);
    let dir = base.join("Scoop.AI");
    let _ = fs::create_dir_all(&dir);
    dir
}

pub fn load_settings() -> AppSettings {
    let path = app_data_dir().join("settings.json");
    if let Ok(bytes) = fs::read(&path) {
        if let Ok(mut parsed) = serde_json::from_slice::<AppSettings>(&bytes) {
            parsed.hydrate_defaults();
            return parsed;
        }
    }
    AppSettings::default()
}

pub fn save_settings(settings: &AppSettings) {
    let path = app_data_dir().join("settings.json");
    if let Ok(bytes) = serde_json::to_vec_pretty(settings) {
        let _ = fs::write(&path, bytes);
    }
}

pub fn load_cached_payload() -> Option<FeedPayload> {
    let path = app_data_dir().join("feed_cache.json");
    let bytes = fs::read(&path).ok()?;
    let mut cached = serde_json::from_slice::<FeedPayload>(&bytes).ok()?;
    cached.from_cache = true;
    Some(cached)
}

fn save_cache(payload: &FeedPayload) {
    let path = app_data_dir().join("feed_cache.json");
    if let Ok(bytes) = serde_json::to_vec(payload) {
        let _ = fs::write(&path, bytes);
    }
}

#[derive(Clone)]
enum SourceKind {
    Rss(String),
    GitHubRepos {
        query: String,
        sort: String,
        per_page: usize,
        tag_hint: String,
    },
    HackerNews {
        query: String,
    },
    HfDailyPapers,
    HfModels {
        pipeline_tag: String,
    },
}

#[derive(Clone)]
struct SourceJob {
    id: String,
    name: String,
    category: FeedCategory,
    kind: SourceKind,
}

fn build_http_client() -> Client {
    Client::builder()
        .timeout(StdDuration::from_millis(6500))
        .connect_timeout(StdDuration::from_millis(4000))
        .user_agent("Scoop.AI/2.6.4 (Windows; NeoMyth News Aggregator)")
        .build()
        .unwrap_or_else(|_| Client::new())
}

fn make_id(seed: &str) -> String {
    let mut hasher = Sha256::new();
    hasher.update(seed.as_bytes());
    let digest = hasher.finalize();
    digest[..8].iter().map(|b| format!("{:02x}", b)).collect()
}

fn extract_domain(url: &str) -> String {
    url.split("://")
        .nth(1)
        .unwrap_or(url)
        .split('/')
        .next()
        .unwrap_or("web")
        .trim_start_matches("www.")
        .to_string()
}

fn strip_html(input: &str) -> String {
    let mut out = String::with_capacity(input.len());
    let mut in_tag = false;
    for ch in input.chars() {
        match ch {
            '<' => in_tag = true,
            '>' => {
                in_tag = false;
                out.push(' ');
            }
            _ if !in_tag => out.push(ch),
            _ => {}
        }
    }
    let decoded = out
        .replace("&amp;", "&")
        .replace("&lt;", "<")
        .replace("&gt;", ">")
        .replace("&quot;", "\"")
        .replace("&#39;", "'")
        .replace("&apos;", "'")
        .replace("&nbsp;", " ")
        .replace("&#8217;", "'")
        .replace("&#8220;", "\"")
        .replace("&#8221;", "\"")
        .replace("&#8211;", "-")
        .replace("&#8212;", "—");
    decoded
        .split_whitespace()
        .collect::<Vec<_>>()
        .join(" ")
}

fn extract_img_src(html: &str) -> Option<String> {
    let lower = html.to_lowercase();
    let idx = lower.find("<img")?;
    let slice = &html[idx..];
    let end = slice.find('>')?;
    let tag = &slice[..end];
    for attr in ["src=\"", "src='"] {
        if let Some(s) = tag.find(attr) {
            let rest = &tag[s + attr.len()..];
            let quote = attr.chars().last().unwrap();
            if let Some(e) = rest.find(quote) {
                let candidate = rest[..e].trim();
                if candidate.starts_with("http://") || candidate.starts_with("https://") {
                    return Some(candidate.to_string());
                }
            }
        }
    }
    None
}

fn parse_date_ts(raw: &str) -> f64 {
    let trimmed = raw.trim();
    if let Ok(dt) = DateTime::parse_from_rfc2822(trimmed) {
        return dt.timestamp() as f64;
    }
    if let Ok(dt) = DateTime::parse_from_rfc3339(trimmed) {
        return dt.timestamp() as f64;
    }
    now_unix()
}

fn recency_score(published_at: f64, bonus: f64) -> f64 {
    let age_hours = ((now_unix() - published_at).max(0.0)) / 3600.0;
    let recency = (100.0 - age_hours * 0.45).max(5.0);
    recency + bonus
}

fn is_cinema_relevant(title: &str, summary: &str, tags: &[String]) -> bool {
    let hay = format!(
        "{} {} {}",
        title.to_lowercase(),
        summary.to_lowercase(),
        tags.join(" ").to_lowercase()
    );
    const KEYWORDS: &[&str] = &[
        "video", "film", "cinema", "veo", "kling", "runway", "sora", "luma", "comfyui",
        "nano banana", "seedance", "higgsfield", "wan2", "ltx", "davinci", "premiere",
        "elevenlabs", "kokoro", "audio", "music", "suno", "udio", "flux", "midjourney",
        "remotion", "blender", "vfx", "animation", "3d", "camera", "director",
    ];
    KEYWORDS.iter().any(|k| hay.contains(k))
}

async fn fetch_rss(
    client: &Client,
    url: &str,
    source_name: &str,
    category: FeedCategory,
) -> Result<Vec<FeedItem>, String> {
    let resp = client
        .get(url)
        .send()
        .await
        .map_err(|e| format!("Network error: {}", e))?;
    if !resp.status().is_success() {
        return Err(format!("HTTP {}", resp.status().as_u16()));
    }
    let xml = resp
        .text()
        .await
        .map_err(|e| format!("Read error: {}", e))?;

    let mut reader = Reader::from_str(&xml);
    reader.config_mut().trim_text(true);

    let mut items = Vec::new();
    let mut in_item = false;
    let mut cur_tag = String::new();

    let mut title = String::new();
    let mut link = String::new();
    let mut desc = String::new();
    let mut pub_date = String::new();
    let mut author = String::new();
    let mut image_url: Option<String> = None;

    let mut buf = Vec::new();
    loop {
        match reader.read_event_into(&mut buf) {
            Ok(Event::Start(ref e)) => {
                let name = String::from_utf8_lossy(e.local_name().as_ref()).to_lowercase();
                if name == "item" || name == "entry" {
                    in_item = true;
                    title.clear();
                    link.clear();
                    desc.clear();
                    pub_date.clear();
                    author.clear();
                    image_url = None;
                } else if in_item {
                    cur_tag = name.clone();
                    if name == "link" && link.is_empty() {
                        for attr in e.attributes().flatten() {
                            if attr.key.as_ref() == b"href" {
                                if let Ok(v) = attr.unescape_value() {
                                    link = v.into_owned();
                                }
                            }
                        }
                    } else if (name == "enclosure" || name == "content" || name == "thumbnail")
                        && image_url.is_none()
                    {
                        for attr in e.attributes().flatten() {
                            if attr.key.as_ref() == b"url" {
                                if let Ok(v) = attr.unescape_value() {
                                    let s = v.into_owned();
                                    if s.starts_with("http") {
                                        image_url = Some(s);
                                    }
                                }
                            }
                        }
                    }
                }
            }
            Ok(Event::Empty(ref e)) if in_item => {
                let name = String::from_utf8_lossy(e.local_name().as_ref()).to_lowercase();
                if name == "link" && link.is_empty() {
                    for attr in e.attributes().flatten() {
                        if attr.key.as_ref() == b"href" {
                            if let Ok(v) = attr.unescape_value() {
                                link = v.into_owned();
                            }
                        }
                    }
                } else if (name == "enclosure" || name == "content" || name == "thumbnail")
                    && image_url.is_none()
                {
                    for attr in e.attributes().flatten() {
                        if attr.key.as_ref() == b"url" {
                            if let Ok(v) = attr.unescape_value() {
                                let s = v.into_owned();
                                if s.starts_with("http") {
                                    image_url = Some(s);
                                }
                            }
                        }
                    }
                }
            }
            Ok(Event::Text(e)) if in_item => {
                if let Ok(txt) = e.unescape() {
                    match cur_tag.as_str() {
                        "title" if title.is_empty() => title.push_str(&txt),
                        "link" if link.is_empty() => link.push_str(&txt),
                        "description" | "summary" | "encoded" | "content" if desc.len() < 800 => {
                            if image_url.is_none() {
                                image_url = extract_img_src(&txt);
                            }
                            desc.push_str(&txt);
                        }
                        "pubdate" | "published" | "updated" | "date" if pub_date.is_empty() => {
                            pub_date.push_str(&txt);
                        }
                        "creator" | "author" | "name" if author.is_empty() => {
                            author.push_str(&txt);
                        }
                        _ => {}
                    }
                }
            }
            Ok(Event::CData(e)) if in_item => {
                let txt = String::from_utf8_lossy(&e).into_owned();
                match cur_tag.as_str() {
                    "title" if title.is_empty() => title.push_str(&txt),
                    "description" | "summary" | "encoded" | "content" if desc.len() < 800 => {
                        if image_url.is_none() {
                            image_url = extract_img_src(&txt);
                        }
                        desc.push_str(&txt);
                    }
                    _ => {}
                }
            }
            Ok(Event::End(ref e)) => {
                let name = String::from_utf8_lossy(e.local_name().as_ref()).to_lowercase();
                if (name == "item" || name == "entry") && in_item {
                    in_item = false;
                    let clean_title = strip_html(&title);
                    let clean_link = link.trim().to_string();
                    if !clean_title.is_empty() && clean_link.starts_with("http") {
                        let clean_desc = strip_html(&desc);
                        let summary: String = clean_desc.chars().take(260).collect();
                        let ts = parse_date_ts(&pub_date);
                        items.push(FeedItem {
                            id: make_id(&clean_link),
                            title: clean_title,
                            summary,
                            url: clean_link.clone(),
                            source_name: source_name.to_string(),
                            source_domain: extract_domain(&clean_link),
                            category: category.clone(),
                            published_at: ts,
                            image_url: image_url.take(),
                            author: if author.is_empty() { None } else { Some(strip_html(&author)) },
                            tags: vec![category.as_str().to_string()],
                            metrics: FeedMetrics::default(),
                            score: recency_score(ts, 0.0),
                        });
                        if items.len() >= 18 {
                            break;
                        }
                    }
                }
            }
            Ok(Event::Eof) => break,
            Err(_) => break,
            _ => {}
        }
        buf.clear();
    }

    Ok(items)
}

#[derive(Deserialize)]
struct GhSearchResp {
    items: Vec<GhRepo>,
}

#[derive(Deserialize)]
struct GhRepo {
    full_name: String,
    html_url: String,
    description: Option<String>,
    stargazers_count: i64,
    forks_count: i64,
    language: Option<String>,
    clone_url: Option<String>,
    pushed_at: Option<String>,
    topics: Option<Vec<String>>,
    owner: Option<GhOwner>,
}

#[derive(Deserialize)]
struct GhOwner {
    login: String,
}

async fn fetch_github(
    client: &Client,
    query: &str,
    sort: &str,
    per_page: usize,
    source_name: &str,
    category: FeedCategory,
    tag_hint: &str,
) -> Result<Vec<FeedItem>, String> {
    let url = format!(
        "https://api.github.com/search/repositories?q={}&sort={}&order=desc&per_page={}",
        urlencoding::encode(query),
        sort,
        per_page
    );
    let resp = client
        .get(&url)
        .header("Accept", "application/vnd.github+json")
        .send()
        .await
        .map_err(|e| format!("GitHub error: {}", e))?;
    if !resp.status().is_success() {
        return Err(format!("GitHub HTTP {}", resp.status().as_u16()));
    }
    let parsed: GhSearchResp = resp.json().await.map_err(|e| format!("JSON: {}", e))?;

    let items = parsed
        .items
        .into_iter()
        .map(|r| {
            let ts = r
                .pushed_at
                .as_deref()
                .map(parse_date_ts)
                .unwrap_or_else(now_unix);
            let mut tags = r.topics.unwrap_or_default().into_iter().take(3).collect::<Vec<_>>();
            if !tags.iter().any(|t| t.eq_ignore_ascii_case(tag_hint)) {
                tags.insert(0, tag_hint.to_string());
            }
            let og = format!("https://opengraph.githubassets.com/1/{}", r.full_name);
            let star_bonus = ((r.stargazers_count as f64).max(1.0).log10() * 14.0).min(65.0);
            FeedItem {
                id: make_id(&r.html_url),
                title: r.full_name.clone(),
                summary: r
                    .description
                    .unwrap_or_else(|| "Open-source AI repository on GitHub.".into()),
                url: r.html_url.clone(),
                source_name: source_name.to_string(),
                source_domain: "github.com".into(),
                category: category.clone(),
                published_at: ts,
                image_url: Some(og),
                author: r.owner.map(|o| o.login),
                tags,
                metrics: FeedMetrics {
                    stars: Some(r.stargazers_count),
                    forks: Some(r.forks_count),
                    language: r.language,
                    clone_url: r.clone_url,
                    badge: Some(tag_hint.to_string()),
                    ..Default::default()
                },
                score: recency_score(ts, star_bonus),
            }
        })
        .collect();
    Ok(items)
}

#[derive(Deserialize)]
struct HnResp {
    hits: Vec<HnHit>,
}

#[derive(Deserialize)]
struct HnHit {
    #[serde(rename = "objectID")]
    object_id: String,
    title: Option<String>,
    url: Option<String>,
    author: Option<String>,
    points: Option<i64>,
    created_at_i: Option<f64>,
}

async fn fetch_hacker_news(
    client: &Client,
    query: &str,
    source_name: &str,
) -> Result<Vec<FeedItem>, String> {
    let url = format!(
        "https://hn.algolia.com/api/v1/search_by_date?query={}&tags=story&hitsPerPage=15",
        urlencoding::encode(query)
    );
    let resp = client.get(&url).send().await.map_err(|e| e.to_string())?;
    if !resp.status().is_success() {
        return Err(format!("HN HTTP {}", resp.status().as_u16()));
    }
    let parsed: HnResp = resp.json().await.map_err(|e| e.to_string())?;
    let items = parsed
        .hits
        .into_iter()
        .filter_map(|h| {
            let title = h.title?;
            let link = h
                .url
                .unwrap_or_else(|| format!("https://news.ycombinator.com/item?id={}", h.object_id));
            let ts = h.created_at_i.unwrap_or_else(now_unix);
            let pts = h.points.unwrap_or(0);
            Some(FeedItem {
                id: make_id(&link),
                title,
                summary: format!("Trending on Hacker News ({} points).", pts),
                url: link.clone(),
                source_name: source_name.to_string(),
                source_domain: extract_domain(&link),
                category: FeedCategory::Skills,
                published_at: ts,
                image_url: None,
                author: h.author,
                tags: vec!["Hacker News".into(), "AI".into()],
                metrics: FeedMetrics {
                    points: Some(pts),
                    badge: Some("HN".into()),
                    ..Default::default()
                },
                score: recency_score(ts, (pts as f64).min(80.0) * 0.3),
            })
        })
        .collect();
    Ok(items)
}

#[derive(Deserialize)]
struct HfPaperWrapper {
    paper: HfPaper,
    #[serde(rename = "publishedAt")]
    published_at: Option<String>,
    thumbnail: Option<String>,
}

#[derive(Deserialize)]
struct HfPaper {
    id: String,
    title: String,
    summary: Option<String>,
    upvotes: Option<i64>,
}

async fn fetch_hf_daily_papers(client: &Client, source_name: &str) -> Result<Vec<FeedItem>, String> {
    let resp = client
        .get("https://huggingface.co/api/daily_papers?limit=15")
        .send()
        .await
        .map_err(|e| e.to_string())?;
    if !resp.status().is_success() {
        return Err(format!("HF Papers HTTP {}", resp.status().as_u16()));
    }
    let parsed: Vec<HfPaperWrapper> = resp.json().await.map_err(|e| e.to_string())?;
    let items = parsed
        .into_iter()
        .map(|w| {
            let url = format!("https://huggingface.co/papers/{}", w.paper.id);
            let ts = w
                .published_at
                .as_deref()
                .map(parse_date_ts)
                .unwrap_or_else(now_unix);
            let up = w.paper.upvotes.unwrap_or(0);
            let summary: String = w
                .paper
                .summary
                .unwrap_or_default()
                .chars()
                .take(260)
                .collect();
            FeedItem {
                id: make_id(&url),
                title: w.paper.title,
                summary,
                url,
                source_name: source_name.to_string(),
                source_domain: "huggingface.co".into(),
                category: FeedCategory::Models,
                published_at: ts,
                image_url: w.thumbnail,
                author: None,
                tags: vec!["Paper".into(), "HuggingFace".into()],
                metrics: FeedMetrics {
                    likes: Some(up),
                    badge: Some("Paper".into()),
                    ..Default::default()
                },
                score: recency_score(ts, (up as f64).min(120.0) * 0.25),
            }
        })
        .collect();
    Ok(items)
}

#[derive(Deserialize)]
struct HfModel {
    id: String,
    downloads: Option<i64>,
    likes: Option<i64>,
    #[serde(rename = "lastModified")]
    last_modified: Option<String>,
    tags: Option<Vec<String>>,
}

async fn fetch_hf_models(
    client: &Client,
    pipeline_tag: &str,
    source_name: &str,
) -> Result<Vec<FeedItem>, String> {
    let url = format!(
        "https://huggingface.co/api/models?pipeline_tag={}&sort=trendingScore&direction=-1&limit=12",
        urlencoding::encode(pipeline_tag)
    );
    let resp = client.get(&url).send().await.map_err(|e| e.to_string())?;
    if !resp.status().is_success() {
        return Err(format!("HF Models HTTP {}", resp.status().as_u16()));
    }
    let parsed: Vec<HfModel> = resp.json().await.map_err(|e| e.to_string())?;
    let items = parsed
        .into_iter()
        .map(|m| {
            let link = format!("https://huggingface.co/{}", m.id);
            let ts = m
                .last_modified
                .as_deref()
                .map(parse_date_ts)
                .unwrap_or_else(now_unix);
            let dl = m.downloads.unwrap_or(0);
            let likes = m.likes.unwrap_or(0);
            let tags = m
                .tags
                .unwrap_or_default()
                .into_iter()
                .take(3)
                .collect::<Vec<_>>();
            FeedItem {
                id: make_id(&link),
                title: m.id.clone(),
                summary: format!(
                    "Open-weight {} model on Hugging Face ({} downloads, {} likes).",
                    pipeline_tag, dl, likes
                ),
                url: link,
                source_name: source_name.to_string(),
                source_domain: "huggingface.co".into(),
                category: FeedCategory::Models,
                published_at: ts,
                image_url: None,
                author: m.id.split('/').next().map(|s| s.to_string()),
                tags,
                metrics: FeedMetrics {
                    downloads: Some(dl),
                    likes: Some(likes),
                    badge: Some(pipeline_tag.to_string()),
                    ..Default::default()
                },
                score: recency_score(ts, ((likes as f64).max(1.0).log10() * 12.0).min(50.0)),
            }
        })
        .collect();
    Ok(items)
}

pub async fn fetch_all(settings: &AppSettings) -> FeedPayload {
    let disabled: HashSet<String> = settings.disabled_sources.iter().cloned().collect();
    let now = Utc::now();
    let d30 = (now - Duration::days(30)).format("%Y-%m-%d").to_string();
    let d60 = (now - Duration::days(60)).format("%Y-%m-%d").to_string();
    let d90 = (now - Duration::days(90)).format("%Y-%m-%d").to_string();

    let mut jobs: Vec<SourceJob> = vec![
        // 1. AI Filmmaking, Image & Multimodal News
        SourceJob { id: "google_ai_blog".into(), name: "Google AI Blog".into(), category: FeedCategory::Filmmaking, kind: SourceKind::Rss("https://blog.google/technology/ai/rss/".into()) },
        SourceJob { id: "gnews_image_models".into(), name: "Nano Banana & Image AI".into(), category: FeedCategory::Filmmaking, kind: SourceKind::Rss("https://news.google.com/rss/search?q=(%22Nano+Banana%22+OR+Midjourney+OR+%22Flux+AI%22+OR+Seedream+OR+%22GPT+Image%22+OR+Ideogram+OR+Imagen)+when:14d&hl=en-US&gl=US&ceid=US:en".into()) },
        SourceJob { id: "gnews_ai_film".into(), name: "AI Video & Cinema".into(), category: FeedCategory::Filmmaking, kind: SourceKind::Rss("https://news.google.com/rss/search?q=(%22AI+filmmaking%22+OR+%22AI+video%22+OR+Runway+OR+Kling+OR+%22Google+Veo%22+OR+Sora)+video+when:14d&hl=en-US&gl=US&ceid=US:en".into()) },
        SourceJob { id: "gnews_open_video".into(), name: "Open Video & Workflows".into(), category: FeedCategory::Filmmaking, kind: SourceKind::Rss("https://news.google.com/rss/search?q=(ComfyUI+OR+Seedance+OR+Higgsfield+OR+%22Luma+Dream+Machine%22+OR+HunyuanVideo+OR+Wan2+OR+LTX-Video)+when:30d&hl=en-US&gl=US&ceid=US:en".into()) },
        SourceJob { id: "techcrunch_ai".into(), name: "TechCrunch AI".into(), category: FeedCategory::Filmmaking, kind: SourceKind::Rss("https://techcrunch.com/category/artificial-intelligence/feed/".into()) },
        SourceJob { id: "venturebeat_ai".into(), name: "VentureBeat AI".into(), category: FeedCategory::Filmmaking, kind: SourceKind::Rss("https://venturebeat.com/category/ai/feed/".into()) },
        SourceJob { id: "verge_ai".into(), name: "The Verge AI".into(), category: FeedCategory::Filmmaking, kind: SourceKind::Rss("https://www.theverge.com/rss/ai-artificial-intelligence/index.xml".into()) },
        SourceJob { id: "cined".into(), name: "CineD Cinema".into(), category: FeedCategory::Filmmaking, kind: SourceKind::Rss("https://www.cined.com/feed/".into()) },
        SourceJob { id: "fxguide".into(), name: "fxguide VFX".into(), category: FeedCategory::Filmmaking, kind: SourceKind::Rss("https://www.fxguide.com/feed/".into()) },
        SourceJob { id: "petapixel".into(), name: "PetaPixel".into(), category: FeedCategory::Filmmaking, kind: SourceKind::Rss("https://petapixel.com/feed/".into()) },

        // 2. GitHub Repos
        SourceJob { id: "gh_video_repos".into(), name: "GitHub AI Video".into(), category: FeedCategory::Repos, kind: SourceKind::GitHubRepos { query: format!("(comfyui OR \"video generation\" OR \"ai-video\" OR filmmaking) pushed:>{}", d30), sort: "stars".into(), per_page: 18, tag_hint: "Repo".into() } },
        SourceJob { id: "gh_fresh_repos".into(), name: "GitHub New Drops".into(), category: FeedCategory::Repos, kind: SourceKind::GitHubRepos { query: format!("(video OR image OR audio) generation ai created:>{}", d90), sort: "stars".into(), per_page: 16, tag_hint: "New Repo".into() } },
        SourceJob { id: "gh_comfy_nodes".into(), name: "GitHub ComfyUI Nodes".into(), category: FeedCategory::Repos, kind: SourceKind::GitHubRepos { query: format!("comfyui (video OR flux OR image OR audio) pushed:>{}", d30), sort: "updated".into(), per_page: 16, tag_hint: "ComfyUI".into() } },
        SourceJob { id: "gh_creator_repos".into(), name: "GitHub Creator Tools".into(), category: FeedCategory::Repos, kind: SourceKind::GitHubRepos { query: format!("(remotion OR whisper OR blender OR ffmpeg) ai pushed:>{}", d60), sort: "stars".into(), per_page: 16, tag_hint: "Creator Repo".into() } },

        // 3. Agent Skills, MCP Servers & HN
        SourceJob { id: "gh_agent_skills".into(), name: "GitHub Agent Skills".into(), category: FeedCategory::Skills, kind: SourceKind::GitHubRepos { query: format!("claude skills pushed:>{}", d60), sort: "stars".into(), per_page: 18, tag_hint: "Skill".into() } },
        SourceJob { id: "gh_mcp_creative".into(), name: "GitHub Creative MCP".into(), category: FeedCategory::Skills, kind: SourceKind::GitHubRepos { query: format!("mcp-server (video OR ffmpeg OR blender OR audio) pushed:>{}", d90), sort: "stars".into(), per_page: 16, tag_hint: "MCP".into() } },
        SourceJob { id: "gh_creator_mcp".into(), name: "GitHub Creator MCP".into(), category: FeedCategory::Skills, kind: SourceKind::GitHubRepos { query: format!("mcp-server (figma OR youtube OR image OR design) pushed:>{}", d90), sort: "stars".into(), per_page: 16, tag_hint: "Creator MCP".into() } },
        SourceJob { id: "gnews_skills_mcp".into(), name: "Skills & MCP Wire".into(), category: FeedCategory::Skills, kind: SourceKind::Rss("https://news.google.com/rss/search?q=(%22Claude+skills%22+OR+%22agent+skills%22+OR+%22MCP+server%22+OR+%22Model+Context+Protocol%22)+when:14d&hl=en-US&gl=US&ceid=US:en".into()) },
        SourceJob { id: "hn_creative_ai".into(), name: "Hacker News AI".into(), category: FeedCategory::Skills, kind: SourceKind::HackerNews { query: "video AI".into() } },

        // 4. Editing, Audio, Music & Workflows
        SourceJob { id: "gnews_editing_tools".into(), name: "Post, Edit & Design".into(), category: FeedCategory::Tools, kind: SourceKind::Rss("https://news.google.com/rss/search?q=(%22DaVinci+Resolve%22+OR+%22Premiere+Pro%22+OR+%22After+Effects%22+OR+CapCut+OR+Descript+OR+Figma+OR+Remotion)+AI+when:21d&hl=en-US&gl=US&ceid=US:en".into()) },
        SourceJob { id: "gnews_audio_music".into(), name: "AI Audio, Voice & Music".into(), category: FeedCategory::Tools, kind: SourceKind::Rss("https://news.google.com/rss/search?q=(Suno+OR+Udio+OR+ElevenLabs+OR+%22AI+music%22+OR+%22AI+voice%22+OR+Lyria+OR+Kokoro)+when:21d&hl=en-US&gl=US&ceid=US:en".into()) },
        SourceJob { id: "gnews_workflows".into(), name: "Creator Workflows Wire".into(), category: FeedCategory::Tools, kind: SourceKind::Rss("https://news.google.com/rss/search?q=(%22AI+filmmaking+workflow%22+OR+%22ComfyUI+workflow%22+OR+%22Nano+Banana%22+OR+%22AI+content+creation+workflow%22)+when:30d&hl=en-US&gl=US&ceid=US:en".into()) },
        SourceJob { id: "gh_editing_tools".into(), name: "GitHub Edit & Audio".into(), category: FeedCategory::Tools, kind: SourceKind::GitHubRepos { query: format!("video editor ai pushed:>{}", d30), sort: "stars".into(), per_page: 16, tag_hint: "Post Tool".into() } },

        // 5. Open Models & Daily Papers
        SourceJob { id: "hf_daily_papers".into(), name: "HF Daily Papers".into(), category: FeedCategory::Models, kind: SourceKind::HfDailyPapers },
        SourceJob { id: "hf_video_models".into(), name: "HF Text-to-Video".into(), category: FeedCategory::Models, kind: SourceKind::HfModels { pipeline_tag: "text-to-video".into() } },
        SourceJob { id: "hf_i2v_models".into(), name: "HF Image-to-Video".into(), category: FeedCategory::Models, kind: SourceKind::HfModels { pipeline_tag: "image-to-video".into() } },
        SourceJob { id: "hf_t2i_models".into(), name: "HF Text-to-Image".into(), category: FeedCategory::Models, kind: SourceKind::HfModels { pipeline_tag: "text-to-image".into() } },
        SourceJob { id: "hf_audio_models".into(), name: "HF Audio & Music AI".into(), category: FeedCategory::Models, kind: SourceKind::HfModels { pipeline_tag: "text-to-audio".into() } },
        SourceJob { id: "hf_blog".into(), name: "HuggingFace Blog".into(), category: FeedCategory::Models, kind: SourceKind::Rss("https://huggingface.co/blog/feed.xml".into()) },
    ];

    for custom in &settings.custom_sources {
        if custom.enabled {
            jobs.push(SourceJob {
                id: format!("custom_{}", custom.id),
                name: custom.name.clone(),
                category: custom.category.clone(),
                kind: SourceKind::Rss(custom.url.clone()),
            });
        }
    }

    let active_jobs: Vec<SourceJob> = jobs
        .into_iter()
        .filter(|j| !disabled.contains(&j.id))
        .collect();

    let client = build_http_client();
    let mut set = JoinSet::new();

    for job in active_jobs {
        let c = client.clone();
        set.spawn(async move {
            let res = timeout(StdDuration::from_secs(7), async {
                match &job.kind {
                    SourceKind::Rss(url) => fetch_rss(&c, url, &job.name, job.category.clone()).await,
                    SourceKind::GitHubRepos { query, sort, per_page, tag_hint } => {
                        fetch_github(&c, query, sort, *per_page, &job.name, job.category.clone(), tag_hint).await
                    }
                    SourceKind::HackerNews { query } => fetch_hacker_news(&c, query, &job.name).await,
                    SourceKind::HfDailyPapers => fetch_hf_daily_papers(&c, &job.name).await,
                    SourceKind::HfModels { pipeline_tag } => fetch_hf_models(&c, pipeline_tag, &job.name).await,
                }
            })
            .await;

            match res {
                Ok(Ok(items)) => (
                    SourceStatus {
                        id: job.id,
                        name: job.name,
                        category: job.category,
                        ok: true,
                        count: items.len(),
                        error: None,
                    },
                    items,
                ),
                Ok(Err(e)) => (
                    SourceStatus {
                        id: job.id,
                        name: job.name,
                        category: job.category,
                        ok: false,
                        count: 0,
                        error: Some(format!("Source unavailable ({})", e)),
                    },
                    vec![],
                ),
                Err(_) => (
                    SourceStatus {
                        id: job.id,
                        name: job.name,
                        category: job.category,
                        ok: false,
                        count: 0,
                        error: Some("Source unavailable (timed out after 7s)".into()),
                    },
                    vec![],
                ),
            }
        });
    }

    let mut all_items: Vec<FeedItem> = Vec::new();
    let mut statuses: Vec<SourceStatus> = Vec::new();

    while let Some(joined) = set.join_next().await {
        if let Ok((st, items)) = joined {
            statuses.push(st);
            all_items.extend(items);
        }
    }

    // Retain previously cached items for any source that temporarily failed
    if let Some(prev) = load_cached_payload() {
        let failed: HashSet<String> = statuses
            .iter()
            .filter(|s| !s.ok || s.count == 0)
            .map(|s| s.name.clone())
            .collect();
        if !failed.is_empty() {
            for item in prev.items {
                if failed.contains(&item.source_name) {
                    all_items.push(item);
                }
            }
        }
    }

    // Gentle priority boost for cinema-relevant items outside Repos/Skills
    for item in &mut all_items {
        if item.category != FeedCategory::Repos && item.category != FeedCategory::Skills {
            if is_cinema_relevant(&item.title, &item.summary, &item.tags) {
                item.score += 14.0;
            }
        }
    }

    // Deduplicate by URL & sort by score descending
    let mut seen = HashSet::new();
    all_items.sort_by(|a, b| b.score.partial_cmp(&a.score).unwrap_or(std::cmp::Ordering::Equal));
    all_items.retain(|item| seen.insert(item.url.clone()));
    all_items.truncate(320);

    let now_ts = now_unix();
    let day_ago = now_ts - 86_400.0;
    let stats = FeedStats {
        total: all_items.len(),
        today_count: all_items.iter().filter(|i| i.published_at >= day_ago).count(),
        filmmaking_count: all_items.iter().filter(|i| i.category == FeedCategory::Filmmaking).count(),
        repos_count: all_items.iter().filter(|i| i.category == FeedCategory::Repos).count(),
        skills_count: all_items.iter().filter(|i| i.category == FeedCategory::Skills).count(),
        tools_count: all_items.iter().filter(|i| i.category == FeedCategory::Tools).count(),
        models_count: all_items.iter().filter(|i| i.category == FeedCategory::Models).count(),
        active_sources: statuses.iter().filter(|s| s.ok).count(),
        total_sources: statuses.len(),
    };

    statuses.sort_by(|a, b| a.name.cmp(&b.name));

    let payload = FeedPayload {
        items: all_items,
        last_updated: now_ts,
        source_statuses: statuses,
        stats,
        from_cache: false,
    };
    save_cache(&payload);
    payload
}
