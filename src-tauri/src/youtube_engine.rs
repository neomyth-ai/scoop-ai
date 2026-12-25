use crate::feed_engine::app_data_dir;
use crate::models::{now_unix, YouTubeChannel, YouTubeChannelFeed, YouTubePayload, YouTubeVideo};
use chrono::DateTime;
use quick_xml::events::Event;
use quick_xml::Reader;
use reqwest::Client;
use std::fs;
use std::time::Duration;
use tokio::task::JoinSet;
use tokio::time::timeout;

fn build_client() -> Client {
    Client::builder()
        .timeout(Duration::from_secs(7))
        .user_agent("Scoop.AI/2.6.4 (Windows; NeoMyth)")
        .build()
        .unwrap_or_else(|_| Client::new())
}

pub fn load_cache() -> Option<YouTubePayload> {
    let path = app_data_dir().join("youtube_cache.json");
    let bytes = fs::read(&path).ok()?;
    let mut parsed = serde_json::from_slice::<YouTubePayload>(&bytes).ok()?;
    parsed.from_cache = true;
    Some(parsed)
}

fn save_cache(payload: &YouTubePayload) {
    let path = app_data_dir().join("youtube_cache.json");
    if let Ok(bytes) = serde_json::to_vec(payload) {
        let _ = fs::write(&path, bytes);
    }
}

async fn fetch_channel_feed(client: &Client, ch: YouTubeChannel) -> YouTubeChannelFeed {
    let url = format!("https://www.youtube.com/feeds/videos.xml?channel_id={}", ch.id);
    let resp = match timeout(Duration::from_secs(7), client.get(&url).send()).await {
        Ok(Ok(r)) if r.status().is_success() => r,
        _ => {
            return YouTubeChannelFeed {
                channel: ch,
                latest_videos: vec![],
                best_videos: vec![],
                total_fetched: 0,
                ok: false,
            }
        }
    };

    let xml = match resp.text().await {
        Ok(t) => t,
        Err(_) => {
            return YouTubeChannelFeed {
                channel: ch,
                latest_videos: vec![],
                best_videos: vec![],
                total_fetched: 0,
                ok: false,
            }
        }
    };

    let mut reader = Reader::from_str(&xml);
    reader.config_mut().trim_text(true);
    let mut buf = Vec::new();
    let mut videos = Vec::new();

    let mut in_entry = false;
    let mut cur_tag = String::new();
    let mut vid_id = String::new();
    let mut title = String::new();
    let mut desc = String::new();
    let mut published = String::new();
    let mut views: i64 = 0;
    let mut likes: i64 = 0;

    loop {
        match reader.read_event_into(&mut buf) {
            Ok(Event::Start(ref e)) => {
                let name = String::from_utf8_lossy(e.local_name().as_ref()).to_lowercase();
                if name == "entry" {
                    in_entry = true;
                    vid_id.clear();
                    title.clear();
                    desc.clear();
                    published.clear();
                    views = 0;
                    likes = 0;
                } else if in_entry {
                    cur_tag = name.clone();
                    if name == "statistics" {
                        for attr in e.attributes().flatten() {
                            if attr.key.as_ref() == b"views" {
                                if let Ok(v) = attr.unescape_value() {
                                    views = v.parse().unwrap_or(0);
                                }
                            }
                        }
                    } else if name == "starrating" {
                        for attr in e.attributes().flatten() {
                            if attr.key.as_ref() == b"count" {
                                if let Ok(v) = attr.unescape_value() {
                                    likes = v.parse().unwrap_or(0);
                                }
                            }
                        }
                    }
                }
            }
            Ok(Event::Empty(ref e)) if in_entry => {
                let name = String::from_utf8_lossy(e.local_name().as_ref()).to_lowercase();
                if name == "statistics" {
                    for attr in e.attributes().flatten() {
                        if attr.key.as_ref() == b"views" {
                            if let Ok(v) = attr.unescape_value() {
                                views = v.parse().unwrap_or(0);
                            }
                        }
                    }
                } else if name == "starrating" {
                    for attr in e.attributes().flatten() {
                        if attr.key.as_ref() == b"count" {
                            if let Ok(v) = attr.unescape_value() {
                                likes = v.parse().unwrap_or(0);
                            }
                        }
                    }
                }
            }
            Ok(Event::Text(e)) if in_entry => {
                if let Ok(txt) = e.unescape() {
                    match cur_tag.as_str() {
                        "videoid" if vid_id.is_empty() => vid_id.push_str(&txt),
                        "title" if title.is_empty() => title.push_str(&txt),
                        "description" if desc.is_empty() => desc.push_str(&txt),
                        "published" if published.is_empty() => published.push_str(&txt),
                        _ => {}
                    }
                }
            }
            Ok(Event::End(ref e)) => {
                let name = String::from_utf8_lossy(e.local_name().as_ref()).to_lowercase();
                if name == "entry" && in_entry {
                    in_entry = false;
                    if !vid_id.is_empty() && !title.is_empty() {
                        let ts = DateTime::parse_from_rfc3339(published.trim())
                            .map(|d| d.timestamp() as f64)
                            .unwrap_or_else(|_| now_unix());
                        videos.push(YouTubeVideo {
                            id: vid_id.clone(),
                            title: title.clone(),
                            description: desc.chars().take(220).collect(),
                            url: format!("https://www.youtube.com/watch?v={}", vid_id),
                            thumbnail_url: format!(
                                "https://i.ytimg.com/vi/{}/hqdefault.jpg",
                                vid_id
                            ),
                            channel_id: ch.id.clone(),
                            channel_name: ch.name.clone(),
                            channel_handle: ch.handle.clone(),
                            channel_accent: ch.accent.clone(),
                            published_at: ts,
                            views,
                            likes,
                        });
                    }
                }
            }
            Ok(Event::Eof) => break,
            Err(_) => break,
            _ => {}
        }
        buf.clear();
    }

    let total_fetched = videos.len();
    let mut latest = videos.clone();
    latest.sort_by(|a, b| {
        b.published_at
            .partial_cmp(&a.published_at)
            .unwrap_or(std::cmp::Ordering::Equal)
    });
    latest.truncate(6);

    let mut best = videos;
    best.sort_by(|a, b| b.views.cmp(&a.views));
    best.truncate(5);

    YouTubeChannelFeed {
        channel: ch,
        latest_videos: latest,
        best_videos: best,
        total_fetched,
        ok: total_fetched > 0,
    }
}

pub async fn fetch_all(channels: Vec<YouTubeChannel>) -> YouTubePayload {
    let client = build_client();
    let mut set = JoinSet::new();
    for ch in channels {
        let c = client.clone();
        set.spawn(async move { fetch_channel_feed(&c, ch).await });
    }

    let mut feeds = Vec::new();
    let mut all_best = Vec::new();
    while let Some(res) = set.join_next().await {
        if let Ok(feed) = res {
            all_best.extend(feed.latest_videos.iter().take(3).cloned());
            feeds.push(feed);
        }
    }

    all_best.sort_by(|a, b| {
        let sa = (a.views as f64).max(1.0).log10() * 20.0 + (a.published_at / 86_400.0);
        let sb = (b.views as f64).max(1.0).log10() * 20.0 + (b.published_at / 86_400.0);
        sb.partial_cmp(&sa).unwrap_or(std::cmp::Ordering::Equal)
    });
    all_best.truncate(18);

    let payload = YouTubePayload {
        top_best_videos: all_best,
        channels: feeds,
        last_updated: now_unix(),
        from_cache: false,
    };
    save_cache(&payload);
    payload
}

pub async fn resolve_channel(input: &str) -> Result<YouTubeChannel, String> {
    let trimmed = input.trim();
    if trimmed.is_empty() {
        return Err("Enter a YouTube @handle, channel URL, or UC... channel ID.".into());
    }
    let page_url = if trimmed.starts_with("http://") || trimmed.starts_with("https://") {
        trimmed.to_string()
    } else if trimmed.starts_with("UC") && trimmed.len() >= 20 {
        format!("https://www.youtube.com/channel/{}", trimmed)
    } else {
        let handle = if trimmed.starts_with('@') {
            trimmed.to_string()
        } else {
            format!("@{}", trimmed)
        };
        format!("https://www.youtube.com/{}", handle)
    };

    let client = build_client();
    let html = client
        .get(&page_url)
        .send()
        .await
        .map_err(|e| format!("Could not reach YouTube: {}", e))?
        .text()
        .await
        .map_err(|e| e.to_string())?;

    let cid = extract_between(&html, "\"externalId\":\"", "\"")
        .or_else(|| extract_between(&html, "\"channelId\":\"", "\""))
        .ok_or_else(|| "Could not find a YouTube Channel ID for that handle/URL.".to_string())?;

    let name = extract_between(&html, "<meta property=\"og:title\" content=\"", "\"")
        .unwrap_or_else(|| trimmed.trim_start_matches('@').to_string());

    let handle = if trimmed.starts_with('@') {
        trimmed.to_string()
    } else {
        format!("@{}", name.replace(' ', ""))
    };

    Ok(YouTubeChannel {
        id: cid,
        handle,
        name,
        tagline: "Custom Creator Channel".into(),
        accent: "orange".into(),
    })
}

fn extract_between(hay: &str, start: &str, end: &str) -> Option<String> {
    let s = hay.find(start)? + start.len();
    let rest = &hay[s..];
    let e = rest.find(end)?;
    Some(rest[..e].to_string())
}
