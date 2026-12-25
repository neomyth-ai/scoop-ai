use crate::models::UpdateProgressEvent;
use reqwest::Client;
use serde::Deserialize;
use std::fs;
use std::process::Command;
use std::time::Duration;

pub const GITHUB_OWNER: &str = "neomyth-ai";
pub const GITHUB_REPO: &str = "scoop-ai";
pub const CURRENT_VERSION: &str = env!("CARGO_PKG_VERSION");

#[derive(Debug, Clone)]
pub struct UpdateCheckResult {
    pub available: bool,
    pub latest_version: String,
    pub release_notes: String,
    pub release_url: String,
    pub download_url: Option<String>,
    pub asset_name: Option<String>,
    pub error: Option<String>,
}

#[derive(Deserialize)]
struct GhRelease {
    tag_name: String,
    body: Option<String>,
    html_url: String,
    assets: Vec<GhAsset>,
}

#[derive(Deserialize)]
struct GhAsset {
    name: String,
    browser_download_url: String,
}

fn is_newer(latest: &str, current: &str) -> bool {
    let parse = |s: &str| -> Vec<u32> {
        s.trim_start_matches('v')
            .split('.')
            .filter_map(|p| p.parse::<u32>().ok())
            .collect()
    };
    let a = parse(latest);
    let b = parse(current);
    let len = a.len().max(b.len());
    for i in 0..len {
        let va = *a.get(i).unwrap_or(&0);
        let vb = *b.get(i).unwrap_or(&0);
        if va != vb {
            return va > vb;
        }
    }
    false
}

pub async fn check_latest_release() -> UpdateCheckResult {
    let fallback_url = format!("https://github.com/{}/{}/releases", GITHUB_OWNER, GITHUB_REPO);
    let client = Client::builder()
        .timeout(Duration::from_secs(12))
        .user_agent(format!("Scoop.ai/{} (Windows; NeoMyth)", CURRENT_VERSION))
        .build()
        .unwrap_or_else(|_| Client::new());

    let url = format!(
        "https://api.github.com/repos/{}/{}/releases/latest",
        GITHUB_OWNER, GITHUB_REPO
    );
    let resp = match client
        .get(&url)
        .header("Accept", "application/vnd.github+json")
        .send()
        .await
    {
        Ok(r) => r,
        Err(e) => {
            return UpdateCheckResult {
                available: false,
                latest_version: CURRENT_VERSION.into(),
                release_notes: String::new(),
                release_url: fallback_url,
                download_url: None,
                asset_name: None,
                error: Some(format!("Could not check GitHub Releases: {}", e)),
            }
        }
    };

    if !resp.status().is_success() {
        return UpdateCheckResult {
            available: false,
            latest_version: CURRENT_VERSION.into(),
            release_notes: String::new(),
            release_url: fallback_url,
            download_url: None,
            asset_name: None,
            error: Some(format!("GitHub returned HTTP {}", resp.status().as_u16())),
        };
    }

    let rel: GhRelease = match resp.json().await {
        Ok(v) => v,
        Err(e) => {
            return UpdateCheckResult {
                available: false,
                latest_version: CURRENT_VERSION.into(),
                release_notes: String::new(),
                release_url: fallback_url,
                download_url: None,
                asset_name: None,
                error: Some(format!("Invalid release payload: {}", e)),
            }
        }
    };

    let latest = rel.tag_name.trim_start_matches('v').to_string();
    let available = is_newer(&latest, CURRENT_VERSION);

    // Prefer Windows NSIS Setup .exe, fallback to .msi
    let chosen = rel
        .assets
        .iter()
        .find(|a| a.name.to_lowercase().ends_with("-setup.exe") || a.name.to_lowercase().ends_with(".exe"))
        .or_else(|| rel.assets.iter().find(|a| a.name.to_lowercase().ends_with(".msi")));

    UpdateCheckResult {
        available,
        latest_version: latest,
        release_notes: rel.body.unwrap_or_default(),
        release_url: rel.html_url,
        download_url: chosen.map(|a| a.browser_download_url.clone()),
        asset_name: chosen.map(|a| a.name.clone()),
        error: None,
    }
}

pub async fn download_and_launch_installer<F>(res: &UpdateCheckResult, emit: F) -> Result<(), String>
where
    F: Fn(UpdateProgressEvent),
{
    let dl_url = res
        .download_url
        .as_deref()
        .ok_or_else(|| "No Windows installer found in the latest GitHub release.".to_string())?;
    let name = res
        .asset_name
        .as_deref()
        .unwrap_or("Scoop.AI-Setup.exe");

    emit(UpdateProgressEvent {
        state: "downloading".into(),
        progress: 0.12,
        message: format!("Downloading {}…", name),
        latest_version: Some(res.latest_version.clone()),
        release_notes: Some(res.release_notes.clone()),
        release_url: Some(res.release_url.clone()),
    });

    let client = Client::builder()
        .timeout(Duration::from_secs(300))
        .user_agent(format!("Scoop.ai/{} (Windows; NeoMyth)", CURRENT_VERSION))
        .build()
        .unwrap_or_else(|_| Client::new());

    let resp = client.get(dl_url).send().await.map_err(|e| e.to_string())?;
    if !resp.status().is_success() {
        return Err(format!("Download failed (HTTP {})", resp.status().as_u16()));
    }
    let bytes = resp.bytes().await.map_err(|e| e.to_string())?;

    let target = std::env::temp_dir().join(name);
    fs::write(&target, &bytes).map_err(|e| e.to_string())?;

    emit(UpdateProgressEvent {
        state: "installing".into(),
        progress: 0.95,
        message: format!("Launching Scoop.ai v{} installer…", res.latest_version),
        latest_version: Some(res.latest_version.clone()),
        release_notes: Some(res.release_notes.clone()),
        release_url: Some(res.release_url.clone()),
    });

    #[cfg(target_os = "windows")]
    {
        if name.to_lowercase().ends_with(".msi") {
            Command::new("msiexec")
                .args(["/i", &target.to_string_lossy()])
                .spawn()
                .map_err(|e| e.to_string())?;
        } else {
            Command::new(&target)
                .spawn()
                .map_err(|e| e.to_string())?;
        }
    }

    #[cfg(not(target_os = "windows"))]
    {
        let _ = Command::new("echo").arg(&target).status();
    }

    Ok(())
}
