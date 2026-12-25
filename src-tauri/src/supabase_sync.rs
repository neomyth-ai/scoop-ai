use crate::feed_engine::app_data_dir;
use crate::models::{now_unix, AppSettings, UserProfile};
use aes_gcm::{
    aead::{Aead, KeyInit},
    Aes256Gcm, Nonce,
};
use base64::{engine::general_purpose::URL_SAFE_NO_PAD, Engine as _};
use hkdf::Hkdf;
use rand::RngCore;
use reqwest::Client;
use serde::{Deserialize, Serialize};
use sha2::{Digest, Sha256};
use std::collections::HashMap;
use std::fs;
use std::time::Duration;
use tokio::io::{AsyncReadExt, AsyncWriteExt};
use tokio::net::TcpListener;
use tokio::time::timeout;

pub const EMBEDDED_SUPABASE_URL: &str = "https://kzesypyxwlnhcspvqimh.supabase.co";
pub const EMBEDDED_SUPABASE_ANON_KEY: &str = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imt6ZXN5cHl4d2xuaGNzcHZxaW1oIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTY3NDkyMDgsImV4cCI6MjExMjMyNTIwOH0.6lo6rPeOucWr_FQVTaSaGS0h1Xwc8KA_zBhpo2uAZuo";

#[derive(Debug, Clone, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct SupabaseTokens {
    pub access_token: String,
    pub refresh_token: Option<String>,
    pub expires_at: f64,
    #[serde(rename = "userID")]
    pub user_id: String,
    pub email: Option<String>,
    pub display_name: Option<String>,
    #[serde(rename = "avatarURL")]
    pub avatar_url: Option<String>,
}

fn derive_vault_key(purpose: &str) -> [u8; 32] {
    let dir = app_data_dir();
    let salt_path = dir.join(".vault_salt");
    let salt = if let Ok(existing) = fs::read(&salt_path) {
        if existing.len() >= 32 {
            existing
        } else {
            let mut bytes = vec![0u8; 32];
            rand::thread_rng().fill_bytes(&mut bytes);
            let _ = fs::write(&salt_path, &bytes);
            bytes
        }
    } else {
        let mut bytes = vec![0u8; 32];
        rand::thread_rng().fill_bytes(&mut bytes);
        let _ = fs::write(&salt_path, &bytes);
        bytes
    };

    let user = std::env::var("USERNAME")
        .or_else(|_| std::env::var("USER"))
        .unwrap_or_else(|_| "scoop".into());
    let home = dirs::home_dir()
        .map(|p| p.to_string_lossy().into_owned())
        .unwrap_or_default();
    let ikm = format!("ai.neomyth.scoop.vault.v2|{}|{}", user, home);

    let hk = Hkdf::<Sha256>::new(Some(&salt), ikm.as_bytes());
    let mut okm = [0u8; 32];
    let _ = hk.expand(purpose.as_bytes(), &mut okm);
    okm
}

pub fn save_tokens(tokens: &SupabaseTokens) {
    let Ok(plain) = serde_json::to_vec(tokens) else { return };
    let key_bytes = derive_vault_key("supabase_sso");
    let Ok(cipher) = Aes256Gcm::new_from_slice(&key_bytes) else { return };
    let mut nonce_bytes = [0u8; 12];
    rand::thread_rng().fill_bytes(&mut nonce_bytes);
    let nonce = Nonce::from_slice(&nonce_bytes);
    if let Ok(ciphertext) = cipher.encrypt(nonce, plain.as_ref()) {
        let mut combined = Vec::with_capacity(12 + ciphertext.len());
        combined.extend_from_slice(&nonce_bytes);
        combined.extend_from_slice(&ciphertext);
        let _ = fs::write(app_data_dir().join(".vault_supabase_sso.enc"), combined);
    }
}

pub fn load_tokens() -> Option<SupabaseTokens> {
    let data = fs::read(app_data_dir().join(".vault_supabase_sso.enc")).ok()?;
    if data.len() <= 12 {
        return None;
    }
    let key_bytes = derive_vault_key("supabase_sso");
    let cipher = Aes256Gcm::new_from_slice(&key_bytes).ok()?;
    let nonce = Nonce::from_slice(&data[..12]);
    let plain = cipher.decrypt(nonce, &data[12..]).ok()?;
    serde_json::from_slice(&plain).ok()
}

pub fn clear_tokens() {
    let _ = fs::remove_file(app_data_dir().join(".vault_supabase_sso.enc"));
}

pub fn resolve_config(settings: &AppSettings) -> (String, String) {
    let raw_url = settings.supabase_url.as_deref().unwrap_or("").trim();
    let raw_key = settings.supabase_anon_key.as_deref().unwrap_or("").trim();
    let url = if raw_url.is_empty() { EMBEDDED_SUPABASE_URL } else { raw_url };
    let key = if raw_key.is_empty() { EMBEDDED_SUPABASE_ANON_KEY } else { raw_key };
    (url.trim_end_matches('/').to_string(), key.to_string())
}

fn generate_pkce() -> (String, String) {
    let mut bytes = [0u8; 32];
    rand::thread_rng().fill_bytes(&mut bytes);
    let verifier = URL_SAFE_NO_PAD.encode(bytes);
    let mut hasher = Sha256::new();
    hasher.update(verifier.as_bytes());
    let challenge = URL_SAFE_NO_PAD.encode(hasher.finalize());
    (verifier, challenge)
}

#[derive(Deserialize)]
struct AuthResp {
    access_token: String,
    refresh_token: Option<String>,
    expires_in: Option<f64>,
    user: Option<AuthUser>,
}

#[derive(Deserialize)]
struct AuthUser {
    id: String,
    email: Option<String>,
    user_metadata: Option<serde_json::Value>,
}

pub async fn sign_in_with_google<F>(settings: &AppSettings, open_url: F) -> Result<UserProfile, String>
where
    F: FnOnce(&str),
{
    let (sb_url, anon_key) = resolve_config(settings);
    let (verifier, challenge) = generate_pkce();

    let listener = TcpListener::bind("127.0.0.1:0")
        .await
        .map_err(|e| format!("Failed to start local OAuth callback listener: {}", e))?;
    let port = listener
        .local_addr()
        .map_err(|e| e.to_string())?
        .port();

    let redirect_uri = format!("http://127.0.0.1:{}/callback", port);
    let auth_url = format!(
        "{}/auth/v1/authorize?provider=google&redirect_to={}&code_challenge={}&code_challenge_method=s256&access_type=offline&prompt=select_account",
        sb_url,
        urlencoding::encode(&redirect_uri),
        urlencoding::encode(&challenge)
    );

    open_url(&auth_url);

    let (mut stream, _) = timeout(Duration::from_secs(180), listener.accept())
        .await
        .map_err(|_| "Sign-in timed out after 3 minutes.".to_string())?
        .map_err(|e| e.to_string())?;

    let mut req_buf = vec![0u8; 4096];
    let n = stream.read(&mut req_buf).await.unwrap_or(0);
    let req_str = String::from_utf8_lossy(&req_buf[..n]);
    let query_params = parse_http_query(&req_str);

    let html_resp = "HTTP/1.1 200 OK\r\nContent-Type: text/html; charset=utf-8\r\nConnection: close\r\n\r\n\
        <!doctype html><html><body style='background:#0d0d12;color:#fff;font-family:system-ui;display:flex;align-items:center;justify-content:center;height:100vh;margin:0'>\
        <div style='text-align:center'><h2>Signed in to Scoop.ai</h2><p style='opacity:.75'>You can close this tab and return to Scoop.ai.</p></div></body></html>";
    let _ = stream.write_all(html_resp.as_bytes()).await;

    if let Some(err) = query_params.get("error_description").or_else(|| query_params.get("error")) {
        return Err(format!("Google SSO error: {}", err));
    }
    let code = query_params
        .get("code")
        .cloned()
        .ok_or_else(|| "Google sign-in was cancelled.".to_string())?;

    let client = Client::builder()
        .timeout(Duration::from_secs(20))
        .build()
        .unwrap_or_else(|_| Client::new());

    let token_resp = client
        .post(format!("{}/auth/v1/token?grant_type=pkce", sb_url))
        .header("apikey", &anon_key)
        .json(&serde_json::json!({
            "auth_code": code,
            "code_verifier": verifier
        }))
        .send()
        .await
        .map_err(|e| format!("Token exchange failed: {}", e))?;

    if !token_resp.status().is_success() {
        let msg = token_resp.text().await.unwrap_or_default();
        return Err(format!("Supabase auth failed: {}", msg.chars().take(200).collect::<String>()));
    }

    let decoded: AuthResp = token_resp.json().await.map_err(|e| e.to_string())?;
    let meta = decoded.user.as_ref().and_then(|u| u.user_metadata.as_ref());
    let full_name = meta
        .and_then(|m| m.get("full_name").or_else(|| m.get("name")))
        .and_then(|v| v.as_str())
        .map(|s| s.to_string());
    let avatar = meta
        .and_then(|m| m.get("avatar_url").or_else(|| m.get("picture")))
        .and_then(|v| v.as_str())
        .map(|s| s.to_string());

    let email = decoded.user.as_ref().and_then(|u| u.email.clone());
    let user_id = decoded
        .user
        .as_ref()
        .map(|u| u.id.clone())
        .unwrap_or_else(|| uuid::Uuid::new_v4().to_string());

    let tokens = SupabaseTokens {
        access_token: decoded.access_token,
        refresh_token: decoded.refresh_token,
        expires_at: now_unix() + decoded.expires_in.unwrap_or(3600.0) - 60.0,
        user_id: user_id.clone(),
        email: email.clone(),
        display_name: full_name.clone(),
        avatar_url: avatar.clone(),
    };
    save_tokens(&tokens);

    let prev = settings.profile.clone().unwrap_or_default();
    Ok(UserProfile {
        google_sub: Some(user_id),
        email: email.clone(),
        display_name: full_name
            .or_else(|| email.as_deref().and_then(|e| e.split('@').next()).map(|s| s.to_string()))
            .unwrap_or(prev.display_name),
        role_title: prev.role_title,
        bio: prev.bio,
        avatar_url: avatar,
        signed_in: true,
        last_synced_at: Some(now_unix()),
    })
}

async fn valid_tokens(client: &Client, sb_url: &str, anon_key: &str) -> Result<SupabaseTokens, String> {
    let cur = load_tokens().ok_or_else(|| "Not signed in to Scoop.ai Cloud.".to_string())?;
    if now_unix() < cur.expires_at {
        return Ok(cur);
    }
    let refresh = cur
        .refresh_token
        .clone()
        .ok_or_else(|| "Session expired. Please sign in again.".to_string())?;

    let resp = client
        .post(format!("{}/auth/v1/token?grant_type=refresh_token", sb_url))
        .header("apikey", anon_key)
        .json(&serde_json::json!({ "refresh_token": refresh }))
        .send()
        .await
        .map_err(|e| e.to_string())?;

    if !resp.status().is_success() {
        return Err("Session refresh failed. Please sign in again.".into());
    }
    let decoded: AuthResp = resp.json().await.map_err(|e| e.to_string())?;
    let updated = SupabaseTokens {
        access_token: decoded.access_token,
        refresh_token: decoded.refresh_token.or(cur.refresh_token),
        expires_at: now_unix() + decoded.expires_in.unwrap_or(3600.0) - 60.0,
        user_id: cur.user_id,
        email: cur.email,
        display_name: cur.display_name,
        avatar_url: cur.avatar_url,
    };
    save_tokens(&updated);
    Ok(updated)
}

pub async fn sync_settings(local: &AppSettings) -> Result<AppSettings, String> {
    let (sb_url, anon_key) = resolve_config(local);
    let client = Client::builder()
        .timeout(Duration::from_secs(20))
        .build()
        .unwrap_or_else(|_| Client::new());

    let tokens = valid_tokens(&client, &sb_url, &anon_key).await?;

    // Push latest local state cleanly via PostgREST upsert (protected by RLS auth.uid() = user_id)
    let mut merged = local.clone();
    if let Some(ref mut p) = merged.profile {
        p.last_synced_at = Some(now_unix());
    }

    let state_json = serde_json::json!({
        "schemaVersion": 2,
        "updatedAt": now_unix(),
        "profile": merged.profile,
        "themeMode": merged.theme_mode,
        "autoRefreshMinutes": merged.auto_refresh_minutes,
        "bookmarks": merged.bookmarks,
        "savedItems": merged.saved_items.clone().unwrap_or_default(),
        "customSources": merged.custom_sources,
        "disabledSources": merged.disabled_sources,
        "instagramCreators": merged.instagram_creators.clone().unwrap_or_default(),
        "youtubeChannels": merged.youtube_channels.clone().unwrap_or_default(),
        "collections": merged.collections.clone().unwrap_or_default(),
        "itemCollections": merged.item_collections.clone().unwrap_or_default(),
        "itemNotes": merged.item_notes.clone().unwrap_or_default(),
        "promptVault": merged.prompt_vault.clone().unwrap_or_default(),
        "watchlistKeywords": merged.watchlist_keywords.clone().unwrap_or_default()
    });

    let upsert_resp = client
        .post(format!("{}/rest/v1/scoop_user_state?on_conflict=user_id", sb_url))
        .header("apikey", &anon_key)
        .header("Authorization", format!("Bearer {}", tokens.access_token))
        .header("Prefer", "resolution=merge-duplicates,return=minimal")
        .json(&serde_json::json!({
            "user_id": tokens.user_id,
            "state": state_json
        }))
        .send()
        .await
        .map_err(|e| format!("Cloud sync error: {}", e))?;

    if !upsert_resp.status().is_success() {
        return Err(format!("Cloud sync HTTP {}", upsert_resp.status().as_u16()));
    }

    Ok(merged)
}

fn parse_http_query(raw: &str) -> HashMap<String, String> {
    let mut map = HashMap::new();
    let Some(first_line) = raw.lines().next() else { return map };
    let Some(path) = first_line.split_whitespace().nth(1) else { return map };
    let Some(query) = path.split('?').nth(1) else { return map };
    for pair in query.split('&') {
        let mut parts = pair.splitn(2, '=');
        if let (Some(k), Some(v)) = (parts.next(), parts.next()) {
            let dk = urlencoding::decode(k).map(|s| s.into_owned()).unwrap_or_else(|_| k.into());
            let dv = urlencoding::decode(v).map(|s| s.into_owned()).unwrap_or_else(|_| v.into());
            map.insert(dk, dv);
        }
    }
    map
}
