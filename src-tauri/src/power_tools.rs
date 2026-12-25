use crate::models::{
    now_unix, AssistantAnswer, AssistantRelatedItem, FeedCategory, FeedItem, MorningBriefBullet,
    MorningBriefPayload, RepoReadmeResult, SpeechSegment, SpeechStatusPayload, VoiceOption,
    YouTubeVideo,
};
use reqwest::Client;
use rodio::{Decoder, OutputStream, Sink};
use serde::Deserialize;
use std::fs::File;
use std::io::BufReader;
use std::path::PathBuf;
use std::process::Command;
use std::sync::atomic::{AtomicBool, AtomicUsize, Ordering};
use std::sync::{Arc, Mutex};
use std::time::Duration;

#[cfg(target_os = "windows")]
use std::os::windows::process::CommandExt;

pub fn available_voices() -> Vec<VoiceOption> {
    vec![
        VoiceOption {
            id: "female".into(),
            name: "Maya".into(),
            provider: "kokoro".into(),
            subtitle: "Warm, natural neural voice · Offline (No API)".into(),
            quality_tier: 3,
        },
        VoiceOption {
            id: "male".into(),
            name: "Dev".into(),
            provider: "kokoro".into(),
            subtitle: "Crisp, grounded neural voice · Offline (No API)".into(),
            quality_tier: 3,
        },
    ]
}

fn clean_for_speech(input: &str) -> String {
    let mut s = input
        .replace("**", "")
        .replace('*', "")
        .replace('`', "")
        .replace('#', "")
        .replace("http://", "")
        .replace("https://", "");
    s = s.split_whitespace().collect::<Vec<_>>().join(" ");
    if s.len() > 650 {
        s.chars().take(650).collect()
    } else {
        s
    }
}

pub struct SpeechPlayer {
    queue: Arc<Mutex<Vec<SpeechSegment>>>,
    current_index: Arc<AtomicUsize>,
    playback_token: Arc<AtomicUsize>,
    is_paused: Arc<AtomicBool>,
    active_sink: Arc<Mutex<Option<Arc<Sink>>>>,
    resource_dir: PathBuf,
}

impl SpeechPlayer {
    pub fn new(resource_dir: PathBuf) -> Self {
        Self {
            queue: Arc::new(Mutex::new(Vec::new())),
            current_index: Arc::new(AtomicUsize::new(0)),
            playback_token: Arc::new(AtomicUsize::new(0)),
            is_paused: Arc::new(AtomicBool::new(false)),
            active_sink: Arc::new(Mutex::new(None)),
            resource_dir,
        }
    }

    pub fn stop(&self, on_status: Option<&dyn Fn(SpeechStatusPayload)>) {
        self.playback_token.fetch_add(1, Ordering::SeqCst);
        self.is_paused.store(false, Ordering::SeqCst);
        if let Ok(mut guard) = self.active_sink.lock() {
            if let Some(sink) = guard.take() {
                sink.stop();
            }
        }
        if let Some(cb) = on_status {
            cb(SpeechStatusPayload {
                state: "idle".into(),
                provider: "kokoro".into(),
                voice_name: "Maya".into(),
                segment_index: 0,
                total_segments: 0,
                current_title: String::new(),
                current_text: String::new(),
                current_url: None,
            });
        }
    }

    pub fn toggle_pause(&self, on_status: &dyn Fn(SpeechStatusPayload)) {
        let was_paused = self.is_paused.load(Ordering::SeqCst);
        let next_paused = !was_paused;
        self.is_paused.store(next_paused, Ordering::SeqCst);
        if let Ok(guard) = self.active_sink.lock() {
            if let Some(sink) = guard.as_ref() {
                if next_paused {
                    sink.pause();
                } else {
                    sink.play();
                }
            }
        }
        let idx = self.current_index.load(Ordering::SeqCst);
        let (total, title, text, url) = self
            .queue
            .lock()
            .ok()
            .map(|q| {
                let seg = q.get(idx);
                (
                    q.len(),
                    seg.map(|s| s.title.clone()).unwrap_or_default(),
                    seg.map(|s| s.text.clone()).unwrap_or_default(),
                    seg.and_then(|s| s.url.clone()),
                )
            })
            .unwrap_or((0, String::new(), String::new(), None));
        on_status(SpeechStatusPayload {
            state: if next_paused { "paused".into() } else { "playing".into() },
            provider: "kokoro".into(),
            voice_name: "Maya · Neural".into(),
            segment_index: idx,
            total_segments: total,
            current_title: title,
            current_text: text,
            current_url: url,
        });
    }

    pub fn speak_queue<F>(&self, segments: Vec<SpeechSegment>, voice_id: String, rate: f64, on_status: F)
    where
        F: Fn(SpeechStatusPayload) + Send + Sync + 'static,
    {
        if segments.is_empty() {
            return;
        }
        self.stop(None);
        let token = self.playback_token.fetch_add(1, Ordering::SeqCst) + 1;
        if let Ok(mut q) = self.queue.lock() {
            *q = segments;
        }
        self.current_index.store(0, Ordering::SeqCst);
        self.spawn_loop(token, voice_id, rate, Arc::new(on_status));
    }

    pub fn skip<F>(&self, delta: isize, voice_id: String, rate: f64, on_status: F)
    where
        F: Fn(SpeechStatusPayload) + Send + Sync + 'static,
    {
        let total = self.queue.lock().map(|q| q.len()).unwrap_or(0);
        if total == 0 {
            return;
        }
        let cur = self.current_index.load(Ordering::SeqCst) as isize;
        let next = (cur + delta).clamp(0, (total as isize) - 1) as usize;
        self.stop(None);
        let token = self.playback_token.fetch_add(1, Ordering::SeqCst) + 1;
        self.current_index.store(next, Ordering::SeqCst);
        self.spawn_loop(token, voice_id, rate, Arc::new(on_status));
    }

    fn spawn_loop(
        &self,
        token: usize,
        voice_id: String,
        rate: f64,
        on_status: Arc<dyn Fn(SpeechStatusPayload) + Send + Sync>,
    ) {
        let queue = self.queue.clone();
        let current_index = self.current_index.clone();
        let playback_token = self.playback_token.clone();
        let active_sink = self.active_sink.clone();
        let res_dir = self.resource_dir.clone();

        let is_male = voice_id.eq_ignore_ascii_case("male") || voice_id.eq_ignore_ascii_case("dev");
        let sid = if is_male { "16" } else { "3" };
        let voice_label = if is_male { "Dev · Neural" } else { "Maya · Neural" };
        let speed = rate.clamp(0.75, 1.45);

        std::thread::spawn(move || {
            let tts_dir = res_dir.join("resources").join("tts");
            let bin_path = tts_dir.join("sherpa-onnx-offline-tts.exe");
            let model_dir = tts_dir.join("kokoro-int8-en-v0_19");

            loop {
                if playback_token.load(Ordering::SeqCst) != token {
                    break;
                }
                let idx = current_index.load(Ordering::SeqCst);
                let (seg, total) = match queue.lock() {
                    Ok(q) => {
                        if idx >= q.len() {
                            break;
                        }
                        (q[idx].clone(), q.len())
                    }
                    Err(_) => break,
                };

                on_status(SpeechStatusPayload {
                    state: "loading".into(),
                    provider: "kokoro".into(),
                    voice_name: voice_label.into(),
                    segment_index: idx,
                    total_segments: total,
                    current_title: seg.title.clone(),
                    current_text: seg.text.clone(),
                    current_url: seg.url.clone(),
                });

                let clean_text = clean_for_speech(&seg.text);
                let wav_path = std::env::temp_dir().join(format!("scoop_tts_{}_{}.wav", token, idx));

                let mut synthesized = false;
                if bin_path.exists() && model_dir.exists() {
                    let mut cmd = Command::new(&bin_path);
                    cmd.args([
                        &format!("--kokoro-model={}", model_dir.join("model.int8.onnx").display()),
                        &format!("--kokoro-voices={}", model_dir.join("voices.bin").display()),
                        &format!("--kokoro-tokens={}", model_dir.join("tokens.txt").display()),
                        &format!("--kokoro-data-dir={}", model_dir.join("espeak-ng-data").display()),
                        &format!("--sid={}", sid),
                        &format!("--kokoro-length-scale={:.2}", 1.0 / speed),
                        &format!("--output-filename={}", wav_path.display()),
                        &clean_text,
                    ]);
                    #[cfg(target_os = "windows")]
                    {
                        // CREATE_NO_WINDOW (0x08000000) so zero console window ever flashes
                        cmd.creation_flags(0x08000000);
                    }
                    if let Ok(status) = cmd.status() {
                        if status.success() && wav_path.exists() {
                            synthesized = true;
                        }
                    }
                }

                if playback_token.load(Ordering::SeqCst) != token {
                    let _ = std::fs::remove_file(&wav_path);
                    break;
                }

                if synthesized {
                    on_status(SpeechStatusPayload {
                        state: "playing".into(),
                        provider: "kokoro".into(),
                        voice_name: voice_label.into(),
                        segment_index: idx,
                        total_segments: total,
                        current_title: seg.title.clone(),
                        current_text: seg.text.clone(),
                        current_url: seg.url.clone(),
                    });

                    if let Ok((_stream, handle)) = OutputStream::try_default() {
                        if let Ok(sink) = Sink::try_new(&handle) {
                            if let Ok(file) = File::open(&wav_path) {
                                if let Ok(source) = Decoder::new(BufReader::new(file)) {
                                    sink.append(source);
                                    let arc_sink = Arc::new(sink);
                                    if let Ok(mut g) = active_sink.lock() {
                                        *g = Some(arc_sink.clone());
                                    }
                                    arc_sink.sleep_until_end();
                                }
                            }
                        }
                    }
                    let _ = std::fs::remove_file(&wav_path);
                }

                if playback_token.load(Ordering::SeqCst) != token {
                    break;
                }
                current_index.fetch_add(1, Ordering::SeqCst);
            }

            if playback_token.load(Ordering::SeqCst) == token {
                on_status(SpeechStatusPayload {
                    state: "idle".into(),
                    provider: "kokoro".into(),
                    voice_name: voice_label.into(),
                    segment_index: 0,
                    total_segments: 0,
                    current_title: String::new(),
                    current_text: String::new(),
                    current_url: None,
                });
            }
        });
    }
}

pub async fn fetch_repo_readme(repo_full_name: &str) -> RepoReadmeResult {
    let clean = repo_full_name
        .replace("https://github.com/", "")
        .replace(".git", "")
        .trim_matches(|c| c == '/' || c == ' ')
        .to_string();

    let client = Client::builder()
        .timeout(Duration::from_secs(12))
        .user_agent("Scoop.AI/2.6.4 (Windows; NeoMyth)")
        .build()
        .unwrap_or_else(|_| Client::new());

    let candidates = [
        format!("https://raw.githubusercontent.com/{}/HEAD/README.md", clean),
        format!("https://raw.githubusercontent.com/{}/main/README.md", clean),
        format!("https://raw.githubusercontent.com/{}/master/README.md", clean),
    ];

    let mut raw_md: Option<String> = None;
    for url in &candidates {
        if let Ok(resp) = client.get(url).send().await {
            if resp.status().is_success() {
                if let Ok(txt) = resp.text().await {
                    if !txt.is_empty() {
                        raw_md = Some(txt);
                        break;
                    }
                }
            }
        }
    }

    let mut has_skill = clean.to_lowercase().contains("skill");
    if !has_skill {
        let skill_url = format!("https://raw.githubusercontent.com/{}/HEAD/SKILL.md", clean);
        if let Ok(resp) = client.head(&skill_url).send().await {
            if resp.status().is_success() {
                has_skill = true;
            }
        }
    }

    let default_clone = format!("git clone https://github.com/{}.git", clean);
    let Some(md) = raw_md else {
        return RepoReadmeResult {
            repo: clean,
            ok: false,
            snippet: "README.md not found on default branch. Open the repo directly to inspect files.".into(),
            install_commands: vec![default_clone],
            has_skill_file: has_skill,
            safety_note: if has_skill {
                "Skill repo detected — review SKILL.md & scripts before pinning.".into()
            } else {
                "Open-source repo — review license & dependencies before running.".into()
            },
        };
    };

    let prefixes = [
        "pip install ", "pip3 install ", "uv pip install ", "npm install ",
        "npm i ", "npx ", "pnpm add ", "winget install ", "git clone ",
    ];
    let mut commands = Vec::new();
    for line in md.lines() {
        let t = line.trim().trim_start_matches("$ ");
        let lower = t.to_lowercase();
        if prefixes.iter().any(|p| lower.starts_with(p)) && t.len() <= 140 && !commands.contains(&t.to_string()) {
            commands.push(t.to_string());
            if commands.len() >= 4 {
                break;
            }
        }
    }
    if !commands.iter().any(|c| c.to_lowercase().starts_with("git clone")) {
        commands.insert(0, default_clone);
    }

    let snippet: String = md.chars().take(2100).collect();
    let safety = if has_skill {
        "SKILL.md / Agent Skill detected — inspect scripts & diff before installing into your live skills folder."
    } else {
        "Verify repo license, Python/Node dependencies, and model weights before production use."
    };

    RepoReadmeResult {
        repo: clean,
        ok: true,
        snippet,
        install_commands: commands.into_iter().take(4).collect(),
        has_skill_file: has_skill,
        safety_note: safety.into(),
    }
}

pub async fn generate_morning_brief(
    items: &[FeedItem],
    videos: &[YouTubeVideo],
    keywords: &[String],
) -> MorningBriefPayload {
    let mut bullets = Vec::new();

    if let Some(film) = items.iter().find(|i| i.category == FeedCategory::Filmmaking) {
        bullets.push(MorningBriefBullet {
            tag: "AI CINEMA".into(),
            headline: film.title.clone(),
            detail: bite_size(&film.summary, &format!("Fresh filmmaking drop from {}.", film.source_name)),
            url: Some(film.url.clone()),
        });
    }
    if let Some(repo) = items.iter().find(|i| i.category == FeedCategory::Repos) {
        bullets.push(MorningBriefBullet {
            tag: "CINEMA REPO".into(),
            headline: repo.title.clone(),
            detail: bite_size(&repo.summary, "Trending open-source creative repository on GitHub."),
            url: Some(repo.url.clone()),
        });
    }
    if let Some(skill) = items.iter().find(|i| i.category == FeedCategory::Skills || i.category == FeedCategory::Tools) {
        bullets.push(MorningBriefBullet {
            tag: "SKILL & MCP".into(),
            headline: skill.title.clone(),
            detail: bite_size(&skill.summary, &format!("New creative agent skill or workflow from {}.", skill.source_name)),
            url: Some(skill.url.clone()),
        });
    }
    if let Some(model) = items.iter().find(|i| i.category == FeedCategory::Models) {
        bullets.push(MorningBriefBullet {
            tag: "OPEN MODEL".into(),
            headline: model.title.clone(),
            detail: bite_size(&model.summary, "Fresh open-weight model trending on Hugging Face."),
            url: Some(model.url.clone()),
        });
    }
    if let Some(vid) = videos.first() {
        bullets.push(MorningBriefBullet {
            tag: "ON SCREEN".into(),
            headline: vid.title.clone(),
            detail: format!("{} just dropped a new breakdown catching fire with AI creators.", vid.channel_name),
            url: Some(vid.url.clone()),
        });
    }

    let kw_hits = items
        .iter()
        .filter(|i| {
            let hay = format!("{} {}", i.title, i.summary).to_lowercase();
            keywords.iter().any(|k| !k.is_empty() && hay.contains(&k.to_lowercase()))
        })
        .count();

    MorningBriefPayload {
        mode: "smart".into(),
        generated_at: now_unix(),
        subtitle: format!(
            "Bite-sized director's rundown from {} live drops · {} Watchlist hits",
            items.len(),
            kw_hits
        ),
        bullets,
    }
}

fn bite_size(raw: &str, fallback: &str) -> String {
    let clean = raw.split_whitespace().collect::<Vec<_>>().join(" ");
    if clean.is_empty() {
        return fallback.to_string();
    }
    if clean.len() <= 140 {
        return clean;
    }
    let truncated: String = clean.chars().take(136).collect();
    if let Some(idx) = truncated.rfind(' ') {
        format!("{}.", truncated[..idx].trim_end_matches(|c: char| " ,;:-".contains(c)))
    } else {
        format!("{}.", truncated)
    }
}

#[derive(Deserialize)]
struct GeminiResp {
    candidates: Option<Vec<GeminiCandidate>>,
}
#[derive(Deserialize)]
struct GeminiCandidate {
    content: Option<GeminiContent>,
}
#[derive(Deserialize)]
struct GeminiContent {
    parts: Option<Vec<GeminiPart>>,
}
#[derive(Deserialize)]
struct GeminiPart {
    text: Option<String>,
}

pub async fn answer_question(
    question: &str,
    items: &[FeedItem],
    videos: &[YouTubeVideo],
    gemini_key: Option<&str>,
) -> AssistantAnswer {
    let q_lower = question.to_lowercase();
    let terms: Vec<&str> = q_lower
        .split_whitespace()
        .filter(|w| w.len() >= 3)
        .collect();

    let mut scored: Vec<(&FeedItem, usize)> = items
        .iter()
        .map(|item| {
            let hay = format!("{} {} {}", item.title, item.summary, item.source_name).to_lowercase();
            let score = terms.iter().filter(|t| hay.contains(**t)).count();
            (item, score)
        })
        .collect();
    scored.sort_by(|a, b| b.1.cmp(&a.1));

    let matched: Vec<&FeedItem> = scored.iter().filter(|(_, s)| *s > 0).take(6).map(|(i, _)| *i).collect();
    let context: Vec<&FeedItem> = if matched.is_empty() {
        items.iter().take(6).collect()
    } else {
        matched.clone()
    };

    if let Some(key) = gemini_key.map(|k| k.trim()).filter(|k| !k.is_empty()) {
        let client = Client::builder()
            .timeout(Duration::from_secs(16))
            .build()
            .unwrap_or_else(|_| Client::new());
        let feed_ctx = context
            .iter()
            .map(|i| format!("[{}] {} ({}): {}", i.category.as_str(), i.title, i.source_name, bite_size(&i.summary, "")))
            .collect::<Vec<_>>()
            .join("\n");
        let vid_ctx = videos
            .iter()
            .take(4)
            .map(|v| format!("[youtube] {} by {}", v.title, v.channel_name))
            .collect::<Vec<_>>()
            .join("\n");
        let prompt = format!(
            "You are Scoop, a warm, sharp AI filmmaking studio assistant briefing a director out loud. Answer in 3 to 4 crisp spoken sentences with no markdown or URLs.\nQuestion: {}\nLive Feed:\n{}\n{}",
            question, feed_ctx, vid_ctx
        );
        let url = format!(
            "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key={}",
            key
        );
        if let Ok(resp) = client
            .post(&url)
            .json(&serde_json::json!({
                "contents": [{"parts": [{"text": prompt}]}],
                "generationConfig": {"temperature": 0.45}
            }))
            .send()
            .await
        {
            if let Ok(parsed) = resp.json::<GeminiResp>().await {
                if let Some(text) = parsed
                    .candidates
                    .and_then(|c| c.into_iter().next())
                    .and_then(|c| c.content)
                    .and_then(|c| c.parts)
                    .and_then(|p| p.into_iter().next())
                    .and_then(|p| p.text)
                {
                    let clean = clean_for_speech(&text);
                    if !clean.is_empty() {
                        return AssistantAnswer {
                            question: question.into(),
                            headline: format!("Live Intelligence on \"{}\"", question),
                            spoken_script: clean,
                            mode: "gemini".into(),
                            related: context
                                .iter()
                                .take(4)
                                .map(|i| AssistantRelatedItem {
                                    title: i.title.clone(),
                                    source: i.source_name.clone(),
                                    url: i.url.clone(),
                                })
                                .collect(),
                        };
                    }
                }
            }
        }
    }

    let top: Vec<&FeedItem> = context.into_iter().take(3).collect();
    if top.is_empty() {
        return AssistantAnswer {
            question: question.into(),
            headline: "Waiting for Live Wires".into(),
            spoken_script: "Your live wires are still syncing. Hit refresh and ask again in a moment.".into(),
            mode: "smart".into(),
            related: vec![],
        };
    }

    let intro = if matched.is_empty() {
        "Here are the top highlights across your live AI filmmaking feed right now.".to_string()
    } else {
        format!("I found {} live drops matching your question.", matched.len())
    };
    let mut parts = vec![intro];
    for (idx, item) in top.iter().enumerate() {
        let lead = match idx {
            0 => "First",
            1 => "Next",
            _ => "And finally",
        };
        parts.push(format!("{}, from {}: {}. {}", lead, item.source_name, item.title, bite_size(&item.summary, "")));
    }

    AssistantAnswer {
        question: question.into(),
        headline: if matched.is_empty() {
            "Top Live Highlights".into()
        } else {
            format!("{} Live Matches", matched.len())
        },
        spoken_script: parts.join(" "),
        mode: "smart".into(),
        related: top
            .into_iter()
            .map(|i| AssistantRelatedItem {
                title: i.title.clone(),
                source: i.source_name.clone(),
                url: i.url.clone(),
            })
            .collect(),
    }
}
