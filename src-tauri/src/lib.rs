mod auto_updater;
mod feed_engine;
mod models;
mod power_tools;
mod supabase_sync;
mod youtube_engine;

use crate::auto_updater::UpdateCheckResult;
use crate::models::{
    now_unix, AppSettings, FeedItem, SpeechSegment, UpdateProgressEvent, YouTubeChannel,
    YouTubeVideo,
};
use crate::power_tools::SpeechPlayer;
use serde_json::Value;
use std::sync::{Arc, Mutex};
use tauri::menu::{Menu, MenuItem};
use tauri::tray::{MouseButton, MouseButtonState, TrayIconBuilder, TrayIconEvent};
use tauri::{AppHandle, Manager, State, WindowEvent};
use tauri_plugin_opener::OpenerExt;

pub struct AppState {
    pub settings: Mutex<AppSettings>,
    pub latest_items: Mutex<Vec<FeedItem>>,
    pub latest_videos: Mutex<Vec<YouTubeVideo>>,
    pub latest_update: Mutex<Option<UpdateCheckResult>>,
    pub is_fetching: Mutex<bool>,
    pub is_fetching_yt: Mutex<bool>,
    pub speech: Arc<SpeechPlayer>,
}

fn eval_js(app: &AppHandle, js: &str) {
    if let Some(win) = app.get_webview_window("main") {
        let _ = win.eval(js);
    }
}

fn send_settings(app: &AppHandle, settings: &AppSettings) {
    if let Ok(json) = serde_json::to_string(settings) {
        eval_js(app, &format!("window.ScoopNative && window.ScoopNative.onSettings({});", json));
    }
}

fn send_voices(app: &AppHandle) {
    let voices = power_tools::available_voices();
    if let Ok(json) = serde_json::to_string(&voices) {
        eval_js(app, &format!("window.ScoopNative && window.ScoopNative.onVoices({});", json));
    }
}

fn push_cloud_status(app: &AppHandle, state: &str, message: &str) {
    let payload = serde_json::json!({ "state": state, "message": message });
    eval_js(
        app,
        &format!("window.ScoopNative && window.ScoopNative.onCloudStatus({});", payload),
    );
}

fn push_update_event(app: &AppHandle, ev: &UpdateProgressEvent) {
    if let Ok(json) = serde_json::to_string(ev) {
        eval_js(
            app,
            &format!("window.ScoopNative && window.ScoopNative.onUpdateEvent({});", json),
        );
    }
}

fn trigger_feed_refresh(app: AppHandle) {
    tauri::async_runtime::spawn(async move {
        let state = app.state::<AppState>();
        {
            let mut fetching = state.is_fetching.lock().unwrap();
            if *fetching {
                return;
            }
            *fetching = true;
        }
        eval_js(&app, "window.ScoopNative && window.ScoopNative.onLoading(true);");

        let settings = state.settings.lock().unwrap().clone();
        let payload = feed_engine::fetch_all(&settings).await;

        {
            *state.latest_items.lock().unwrap() = payload.items.clone();
            *state.is_fetching.lock().unwrap() = false;
        }

        if let Ok(json) = serde_json::to_string(&payload) {
            eval_js(&app, &format!("window.ScoopNative && window.ScoopNative.onFeedData({});", json));
        }
        eval_js(&app, "window.ScoopNative && window.ScoopNative.onLoading(false);");
    });
}

fn trigger_youtube_refresh(app: AppHandle) {
    tauri::async_runtime::spawn(async move {
        let state = app.state::<AppState>();
        {
            let mut fetching = state.is_fetching_yt.lock().unwrap();
            if *fetching {
                return;
            }
            *fetching = true;
        }
        eval_js(&app, "window.ScoopNative && window.ScoopNative.onYouTubeLoading(true);");

        let channels = state
            .settings
            .lock()
            .unwrap()
            .youtube_channels
            .clone()
            .unwrap_or_else(YouTubeChannel::defaults);
        let payload = youtube_engine::fetch_all(channels).await;

        {
            *state.latest_videos.lock().unwrap() = payload.top_best_videos.clone();
            *state.is_fetching_yt.lock().unwrap() = false;
        }

        if let Ok(json) = serde_json::to_string(&payload) {
            eval_js(&app, &format!("window.ScoopNative && window.ScoopNative.onYouTubeData({});", json));
        }
        eval_js(&app, "window.ScoopNative && window.ScoopNative.onYouTubeLoading(false);");
    });
}

fn trigger_update_check(app: AppHandle, silent: bool) {
    tauri::async_runtime::spawn(async move {
        if !silent {
            push_update_event(
                &app,
                &UpdateProgressEvent {
                    state: "checking".into(),
                    progress: 0.0,
                    message: "Checking GitHub for Scoop.ai updates…".into(),
                    latest_version: None,
                    release_notes: None,
                    release_url: None,
                },
            );
        }

        let res = auto_updater::check_latest_release().await;
        {
            let state = app.state::<AppState>();
            *state.latest_update.lock().unwrap() = Some(res.clone());
        }

        if let Some(err) = res.error {
            if !silent {
                push_update_event(
                    &app,
                    &UpdateProgressEvent {
                        state: "error".into(),
                        progress: 0.0,
                        message: err,
                        latest_version: None,
                        release_notes: None,
                        release_url: Some(res.release_url),
                    },
                );
            }
            return;
        }

        if res.available {
            push_update_event(
                &app,
                &UpdateProgressEvent {
                    state: "available".into(),
                    progress: 0.0,
                    message: format!(
                        "Scoop.ai v{} is available (you have v{})",
                        res.latest_version,
                        auto_updater::CURRENT_VERSION
                    ),
                    latest_version: Some(res.latest_version),
                    release_notes: Some(res.release_notes),
                    release_url: Some(res.release_url),
                },
            );
        } else if !silent {
            push_update_event(
                &app,
                &UpdateProgressEvent {
                    state: "up_to_date".into(),
                    progress: 1.0,
                    message: format!("You’re up to date on Scoop.ai v{}", auto_updater::CURRENT_VERSION),
                    latest_version: Some(res.latest_version),
                    release_notes: Some(res.release_notes),
                    release_url: Some(res.release_url),
                },
            );
        }
    });
}

#[tauri::command]
async fn scoop_action(
    app: AppHandle,
    state: State<'_, AppState>,
    payload: Value,
) -> Result<(), String> {
    let action = payload
        .get("action")
        .and_then(|v| v.as_str())
        .unwrap_or("");

    match action {
        "ready" => {
            let settings = state.settings.lock().unwrap().clone();
            send_settings(&app, &settings);
            send_voices(&app);

            let now = now_unix();
            let mut feed_fresh = false;
            if let Some(cached) = feed_engine::load_cached_payload() {
                *state.latest_items.lock().unwrap() = cached.items.clone();
                if let Ok(json) = serde_json::to_string(&cached) {
                    eval_js(&app, &format!("window.ScoopNative && window.ScoopNative.onFeedData({});", json));
                }
                feed_fresh = (now - cached.last_updated) < 300.0 && !cached.items.is_empty();
            }

            let mut yt_fresh = false;
            if let Some(cached_yt) = youtube_engine::load_cache() {
                *state.latest_videos.lock().unwrap() = cached_yt.top_best_videos.clone();
                if let Ok(json) = serde_json::to_string(&cached_yt) {
                    eval_js(&app, &format!("window.ScoopNative && window.ScoopNative.onYouTubeData({});", json));
                }
                yt_fresh = (now - cached_yt.last_updated) < 600.0 && !cached_yt.top_best_videos.is_empty();
            }

            if !feed_fresh {
                trigger_feed_refresh(app.clone());
            }
            if !yt_fresh {
                trigger_youtube_refresh(app.clone());
            }
        }

        "refresh" => {
            trigger_feed_refresh(app.clone());
            trigger_youtube_refresh(app.clone());
        }

        "youtubeRefresh" => {
            trigger_youtube_refresh(app.clone());
        }

        "openURL" | "openExternalURL" | "browserOpenExternal" | "igOpenExternal" => {
            if let Some(url) = payload.get("url").and_then(|v| v.as_str()) {
                let _ = app.opener().open_url(url, None::<&str>);
            }
        }

        "openReleasesPage" => {
            let url = format!(
                "https://github.com/{}/{}/releases",
                auto_updater::GITHUB_OWNER,
                auto_updater::GITHUB_REPO
            );
            let _ = app.opener().open_url(&url, None::<&str>);
        }

        "copyText" => {
            if let Some(text) = payload.get("text").and_then(|v| v.as_str()) {
                if let Ok(mut cb) = arboard::Clipboard::new() {
                    let _ = cb.set_text(text.to_string());
                }
            }
        }

        "saveSettings" => {
            if let Some(raw) = payload.get("settings") {
                if let Ok(mut decoded) = serde_json::from_value::<AppSettings>(raw.clone()) {
                    decoded.hydrate_defaults();
                    decoded.updated_at = Some(now_unix());
                    let prev_custom_count = state.settings.lock().unwrap().custom_sources.len();
                    let prev_disabled = state.settings.lock().unwrap().disabled_sources.clone();
                    let should_refresh = prev_custom_count != decoded.custom_sources.len()
                        || prev_disabled != decoded.disabled_sources;
                    feed_engine::save_settings(&decoded);
                    *state.settings.lock().unwrap() = decoded.clone();
                    if should_refresh {
                        trigger_feed_refresh(app.clone());
                    }
                    if decoded.profile.as_ref().map(|p| p.signed_in).unwrap_or(false)
                        && decoded.cloud_auto_sync != Some(false)
                    {
                        let app_clone = app.clone();
                        tauri::async_runtime::spawn(async move {
                            let _ = supabase_sync::sync_settings(&decoded).await;
                            push_cloud_status(&app_clone, "synced", "");
                        });
                    }
                }
            }
        }

        "googleSignIn" => {
            push_cloud_status(&app, "signing_in", "Complete Google sign-in in your browser…");
            let settings = state.settings.lock().unwrap().clone();
            let app_clone = app.clone();
            tauri::async_runtime::spawn(async move {
                let open_handle = app_clone.clone();
                match supabase_sync::sign_in_with_google(&settings, move |url| {
                    let _ = open_handle.opener().open_url(url, None::<&str>);
                })
                .await
                {
                    Ok(profile) => {
                        let st = app_clone.state::<AppState>();
                        let mut updated = st.settings.lock().unwrap().clone();
                        updated.profile = Some(profile);
                        updated.updated_at = Some(now_unix());
                        feed_engine::save_settings(&updated);
                        *st.settings.lock().unwrap() = updated.clone();
                        send_settings(&app_clone, &updated);
                        push_cloud_status(&app_clone, "syncing", "Syncing with Scoop.ai Cloud…");
                        match supabase_sync::sync_settings(&updated).await {
                            Ok(merged) => {
                                feed_engine::save_settings(&merged);
                                *st.settings.lock().unwrap() = merged.clone();
                                send_settings(&app_clone, &merged);
                                push_cloud_status(&app_clone, "synced", "Signed in & synced via Supabase Cloud");
                            }
                            Err(e) => push_cloud_status(&app_clone, "error", &e),
                        }
                    }
                    Err(e) => push_cloud_status(&app_clone, "error", &e),
                }
            });
        }

        "googleSyncNow" => {
            push_cloud_status(&app, "syncing", "Syncing with Scoop.ai Cloud…");
            let settings = state.settings.lock().unwrap().clone();
            let app_clone = app.clone();
            tauri::async_runtime::spawn(async move {
                match supabase_sync::sync_settings(&settings).await {
                    Ok(merged) => {
                        let st = app_clone.state::<AppState>();
                        feed_engine::save_settings(&merged);
                        *st.settings.lock().unwrap() = merged.clone();
                        send_settings(&app_clone, &merged);
                        push_cloud_status(&app_clone, "synced", "Synced with Supabase Cloud");
                    }
                    Err(e) => push_cloud_status(&app_clone, "error", &e),
                }
            });
        }

        "googleSignOut" => {
            supabase_sync::clear_tokens();
            let mut updated = state.settings.lock().unwrap().clone();
            let mut prof = updated.profile.unwrap_or_default();
            prof.signed_in = false;
            prof.email = None;
            prof.google_sub = None;
            prof.avatar_url = None;
            updated.profile = Some(prof);
            updated.updated_at = Some(now_unix());
            feed_engine::save_settings(&updated);
            *state.settings.lock().unwrap() = updated.clone();
            send_settings(&app, &updated);
            push_cloud_status(&app, "signed_out", "Signed out of Scoop.ai Cloud");
        }

        "checkForUpdates" => {
            trigger_update_check(app.clone(), false);
        }

        "installUpdate" => {
            let latest = state.latest_update.lock().unwrap().clone();
            let app_clone = app.clone();
            tauri::async_runtime::spawn(async move {
                let res = match latest {
                    Some(r) => r,
                    None => auto_updater::check_latest_release().await,
                };
                let cb_app = app_clone.clone();
                if let Err(e) = auto_updater::download_and_launch_installer(&res, move |ev| {
                    push_update_event(&cb_app, &ev);
                })
                .await
                {
                    push_update_event(
                        &app_clone,
                        &UpdateProgressEvent {
                            state: "error".into(),
                            progress: 0.0,
                            message: e,
                            latest_version: Some(res.latest_version),
                            release_notes: None,
                            release_url: Some(res.release_url),
                        },
                    );
                } else {
                    app_clone.exit(0);
                }
            });
        }

        "youtubeAddChannel" => {
            if let Some(input) = payload.get("input").and_then(|v| v.as_str()) {
                let input_owned = input.to_string();
                let app_clone = app.clone();
                eval_js(
                    &app,
                    "window.ScoopNative && window.ScoopNative.onYouTubeAddStatus({ state: \"resolving\", message: \"Resolving YouTube channel…\" });",
                );
                tauri::async_runtime::spawn(async move {
                    match youtube_engine::resolve_channel(&input_owned).await {
                        Ok(ch) => {
                            let st = app_clone.state::<AppState>();
                            let mut updated = st.settings.lock().unwrap().clone();
                            let mut list = updated
                                .youtube_channels
                                .clone()
                                .unwrap_or_else(YouTubeChannel::defaults);
                            if list.iter().any(|c| c.id == ch.id) {
                                let msg = serde_json::json!({ "state": "error", "message": format!("{} is already in your channels.", ch.name) });
                                eval_js(&app_clone, &format!("window.ScoopNative && window.ScoopNative.onYouTubeAddStatus({});", msg));
                                return;
                            }
                            let name = ch.name.clone();
                            list.insert(0, ch);
                            updated.youtube_channels = Some(list);
                            updated.updated_at = Some(now_unix());
                            feed_engine::save_settings(&updated);
                            *st.settings.lock().unwrap() = updated.clone();
                            send_settings(&app_clone, &updated);
                            let msg = serde_json::json!({ "state": "added", "message": format!("Added {}! Loading latest videos…", name) });
                            eval_js(&app_clone, &format!("window.ScoopNative && window.ScoopNative.onYouTubeAddStatus({});", msg));
                            trigger_youtube_refresh(app_clone);
                        }
                        Err(e) => {
                            let msg = serde_json::json!({ "state": "error", "message": e });
                            eval_js(&app_clone, &format!("window.ScoopNative && window.ScoopNative.onYouTubeAddStatus({});", msg));
                        }
                    }
                });
            }
        }

        "youtubeRemoveChannel" => {
            if let Some(cid) = payload.get("channelId").and_then(|v| v.as_str()) {
                let mut updated = state.settings.lock().unwrap().clone();
                let mut list = updated
                    .youtube_channels
                    .clone()
                    .unwrap_or_else(YouTubeChannel::defaults);
                list.retain(|c| c.id != cid);
                updated.youtube_channels = Some(list);
                updated.updated_at = Some(now_unix());
                feed_engine::save_settings(&updated);
                *state.settings.lock().unwrap() = updated.clone();
                send_settings(&app, &updated);
                trigger_youtube_refresh(app.clone());
            }
        }

        "generateBrief" => {
            let items = state.latest_items.lock().unwrap().clone();
            let videos = state.latest_videos.lock().unwrap().clone();
            let keywords = state
                .settings
                .lock()
                .unwrap()
                .watchlist_keywords
                .clone()
                .unwrap_or_default();
            let app_clone = app.clone();
            tauri::async_runtime::spawn(async move {
                let brief = power_tools::generate_morning_brief(&items, &videos, &keywords).await;
                if let Ok(json) = serde_json::to_string(&brief) {
                    eval_js(&app_clone, &format!("window.ScoopNative && window.ScoopNative.onMorningBrief({});", json));
                }
            });
        }

        "fetchRepoReadme" => {
            if let Some(repo) = payload.get("repo").and_then(|v| v.as_str()) {
                let repo_owned = repo.to_string();
                let app_clone = app.clone();
                tauri::async_runtime::spawn(async move {
                    let res = power_tools::fetch_repo_readme(&repo_owned).await;
                    if let Ok(json) = serde_json::to_string(&res) {
                        eval_js(&app_clone, &format!("window.ScoopNative && window.ScoopNative.onRepoReadme({});", json));
                    }
                });
            }
        }

        "assistantGetVoices" => {
            send_voices(&app);
        }

        "assistantSpeakQueue" => {
            if let Some(raw_segs) = payload.get("segments") {
                if let Ok(segs) = serde_json::from_value::<Vec<SpeechSegment>>(raw_segs.clone()) {
                    let settings = state.settings.lock().unwrap().clone();
                    let vid = payload
                        .get("voiceId")
                        .and_then(|v| v.as_str())
                        .map(|s| s.to_string())
                        .or(settings.assistant_voice_id)
                        .unwrap_or_else(|| "female".into());
                    let rate = payload
                        .get("rate")
                        .and_then(|v| v.as_f64())
                        .or(settings.assistant_rate)
                        .unwrap_or(1.0);
                    let app_cb = app.clone();
                    state.speech.speak_queue(segs, vid, rate, move |st| {
                        if let Ok(json) = serde_json::to_string(&st) {
                            let speaking = st.state == "playing" || st.state == "loading";
                            eval_js(&app_cb, &format!("window.ScoopNative && window.ScoopNative.onSpeechStatus({});", json));
                            eval_js(&app_cb, &format!("window.ScoopNative && window.ScoopNative.onSpeechState({});", speaking));
                        }
                    });
                }
            }
        }

        "speechSpeak" => {
            if let Some(text) = payload.get("text").and_then(|v| v.as_str()) {
                let title = payload
                    .get("title")
                    .and_then(|v| v.as_str())
                    .unwrap_or("Scoop.AI Voice Brief")
                    .to_string();
                let settings = state.settings.lock().unwrap().clone();
                let vid = settings.assistant_voice_id.unwrap_or_else(|| "female".into());
                let rate = settings.assistant_rate.unwrap_or(1.0);
                let app_cb = app.clone();
                state.speech.speak_queue(
                    vec![SpeechSegment {
                        title,
                        text: text.to_string(),
                        url: None,
                    }],
                    vid,
                    rate,
                    move |st| {
                        if let Ok(json) = serde_json::to_string(&st) {
                            let speaking = st.state == "playing" || st.state == "loading";
                            eval_js(&app_cb, &format!("window.ScoopNative && window.ScoopNative.onSpeechStatus({});", json));
                            eval_js(&app_cb, &format!("window.ScoopNative && window.ScoopNative.onSpeechState({});", speaking));
                        }
                    },
                );
            }
        }

        "assistantPauseResume" => {
            let app_cb = app.clone();
            state.speech.toggle_pause(&move |st| {
                if let Ok(json) = serde_json::to_string(&st) {
                    eval_js(&app_cb, &format!("window.ScoopNative && window.ScoopNative.onSpeechStatus({});", json));
                }
            });
        }

        "assistantSkipNext" => {
            let settings = state.settings.lock().unwrap().clone();
            let vid = settings.assistant_voice_id.unwrap_or_else(|| "female".into());
            let rate = settings.assistant_rate.unwrap_or(1.0);
            let app_cb = app.clone();
            state.speech.skip(1, vid, rate, move |st| {
                if let Ok(json) = serde_json::to_string(&st) {
                    eval_js(&app_cb, &format!("window.ScoopNative && window.ScoopNative.onSpeechStatus({});", json));
                }
            });
        }

        "assistantSkipPrev" => {
            let settings = state.settings.lock().unwrap().clone();
            let vid = settings.assistant_voice_id.unwrap_or_else(|| "female".into());
            let rate = settings.assistant_rate.unwrap_or(1.0);
            let app_cb = app.clone();
            state.speech.skip(-1, vid, rate, move |st| {
                if let Ok(json) = serde_json::to_string(&st) {
                    eval_js(&app_cb, &format!("window.ScoopNative && window.ScoopNative.onSpeechStatus({});", json));
                }
            });
        }

        "speechStop" => {
            let app_cb = app.clone();
            state.speech.stop(Some(&move |st| {
                if let Ok(json) = serde_json::to_string(&st) {
                    eval_js(&app_cb, &format!("window.ScoopNative && window.ScoopNative.onSpeechStatus({});", json));
                    eval_js(&app_cb, "window.ScoopNative && window.ScoopNative.onSpeechState(false);");
                }
            }));
        }

        "assistantAsk" => {
            if let Some(q) = payload.get("question").and_then(|v| v.as_str()) {
                let q_owned = q.to_string();
                let auto_speak = payload.get("autoSpeak").and_then(|v| v.as_bool()).unwrap_or(true);
                let items = state.latest_items.lock().unwrap().clone();
                let videos = state.latest_videos.lock().unwrap().clone();
                let settings = state.settings.lock().unwrap().clone();
                let app_clone = app.clone();
                let speech = state.speech.clone();

                tauri::async_runtime::spawn(async move {
                    let ans = power_tools::answer_question(
                        &q_owned,
                        &items,
                        &videos,
                        settings.gemini_api_key.as_deref(),
                    )
                    .await;
                    if let Ok(json) = serde_json::to_string(&ans) {
                        eval_js(&app_clone, &format!("window.ScoopNative && window.ScoopNative.onAssistantAnswer({});", json));
                    }
                    if auto_speak {
                        let vid = settings.assistant_voice_id.unwrap_or_else(|| "female".into());
                        let rate = settings.assistant_rate.unwrap_or(1.0);
                        let app_cb = app_clone.clone();
                        speech.speak_queue(
                            vec![SpeechSegment {
                                title: ans.headline,
                                text: ans.spoken_script,
                                url: None,
                            }],
                            vid,
                            rate,
                            move |st| {
                                if let Ok(json) = serde_json::to_string(&st) {
                                    let speaking = st.state == "playing" || st.state == "loading";
                                    eval_js(&app_cb, &format!("window.ScoopNative && window.ScoopNative.onSpeechStatus({});", json));
                                    eval_js(&app_cb, &format!("window.ScoopNative && window.ScoopNative.onSpeechState({});", speaking));
                                }
                            },
                        );
                    }
                });
            }
        }

        "startWindowDrag" => {
            if let Some(win) = app.get_webview_window("main") {
                let _ = win.start_dragging();
            }
        }

        "windowMinimize" => {
            if let Some(win) = app.get_webview_window("main") {
                let _ = win.minimize();
            }
        }

        "windowToggleMaximize" | "windowDoubleClick" => {
            if let Some(win) = app.get_webview_window("main") {
                if win.is_maximized().unwrap_or(false) {
                    let _ = win.unmaximize();
                } else {
                    let _ = win.maximize();
                }
            }
        }

        "windowClose" => {
            if let Some(win) = app.get_webview_window("main") {
                let _ = win.close();
            }
        }

        _ => {}
    }

    Ok(())
}

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    tauri::Builder::default()
        .plugin(tauri_plugin_opener::init())
        .setup(|app| {
            let res_dir = app
                .path()
                .resource_dir()
                .unwrap_or_else(|_| std::env::current_dir().unwrap_or_default());

            let settings = feed_engine::load_settings();
            app.manage(AppState {
                settings: Mutex::new(settings),
                latest_items: Mutex::new(Vec::new()),
                latest_videos: Mutex::new(Vec::new()),
                latest_update: Mutex::new(None),
                is_fetching: Mutex::new(false),
                is_fetching_yt: Mutex::new(false),
                speech: Arc::new(SpeechPlayer::new(res_dir)),
            });

            // Native Windows System Tray
            let show_item = MenuItem::with_id(app, "show", "Open Scoop.ai", true, None::<&str>)?;
            let refresh_item = MenuItem::with_id(app, "refresh", "Refresh All Wires", true, None::<&str>)?;
            let update_item = MenuItem::with_id(app, "updates", "Check for Updates…", true, None::<&str>)?;
            let quit_item = MenuItem::with_id(app, "quit", "Quit Scoop.ai", true, None::<&str>)?;
            let menu = Menu::with_items(app, &[&show_item, &refresh_item, &update_item, &quit_item])?;

            let mut tray_builder = TrayIconBuilder::new()
                .menu(&menu)
                .tooltip("Scoop.ai — AI Filmmaking & Content Creation Hub")
                .on_menu_event(|app, event| match event.id.as_ref() {
                    "show" => {
                        if let Some(win) = app.get_webview_window("main") {
                            let _ = win.show();
                            let _ = win.unminimize();
                            let _ = win.set_focus();
                        }
                    }
                    "refresh" => {
                        trigger_feed_refresh(app.clone());
                        trigger_youtube_refresh(app.clone());
                    }
                    "updates" => {
                        if let Some(win) = app.get_webview_window("main") {
                            let _ = win.show();
                            let _ = win.set_focus();
                        }
                        trigger_update_check(app.clone(), false);
                    }
                    "quit" => {
                        app.exit(0);
                    }
                    _ => {}
                })
                .on_tray_icon_event(|tray, event| {
                    if let TrayIconEvent::Click {
                        button: MouseButton::Left,
                        button_state: MouseButtonState::Up,
                        ..
                    } = event
                    {
                        let app = tray.app_handle();
                        if let Some(win) = app.get_webview_window("main") {
                            let _ = win.show();
                            let _ = win.unminimize();
                            let _ = win.set_focus();
                        }
                    }
                });

            if let Some(icon) = app.default_window_icon() {
                tray_builder = tray_builder.icon(icon.clone());
            }
            let _ = tray_builder.build(app);

            // Silent update check 5 seconds after launch + every 4 hours
            let handle = app.handle().clone();
            tauri::async_runtime::spawn(async move {
                tokio::time::sleep(std::time::Duration::from_secs(5)).await;
                trigger_update_check(handle.clone(), true);
                let mut interval = tokio::time::interval(std::time::Duration::from_secs(14_400));
                interval.tick().await;
                loop {
                    interval.tick().await;
                    trigger_update_check(handle.clone(), true);
                }
            });

            Ok(())
        })
        .on_window_event(|window, event| {
            // 0.0% idle CPU & GPU pause whenever window loses focus or minimizes!
            if let WindowEvent::Focused(focused) = event {
                if let Some(wv) = window.app_handle().get_webview_window(window.label()) {
                    let _ = wv.eval(&format!(
                        "window.ScoopNative && window.ScoopNative.onWindowActive({});",
                        focused
                    ));
                }
            }
        })
        .invoke_handler(tauri::generate_handler![scoop_action])
        .run(tauri::generate_context!())
        .expect("error while running Scoop.AI");
}
