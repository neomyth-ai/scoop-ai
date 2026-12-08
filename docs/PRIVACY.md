# Privacy Policy — Scoop.ai (created by NeoMyth)

**Last Updated:** 2026

Scoop.ai is a native macOS desktop application created by **NeoMyth** (`https://github.com/neomyth-ai/scoop-ai`).

## 1. Local-First Design
- All live news feeds, GitHub repositories, YouTube channels, and on-device **Kokoro-82M** neural voice synthesis run **directly on your Mac**.
- Optional third-party API keys (such as Gemini or ElevenLabs) are stored **only locally on your Mac** and are never synced to any remote server.

## 2. Optional Google Sign-In & Cloud Sync
- Signing in with Google via Supabase Auth is **100% optional**.
- If you sign in, Scoop.ai receives only your basic Google identity (`email`, `name`, `avatar URL`) to authenticate your session via OAuth 2.0 PKCE.
- Your cloud-synced preferences (saved bookmarks, project folders, director notes, prompt vault recipes, custom feeds, YouTube/Instagram rosters, and watchlist keywords) are stored in a Row-Level-Security-protected Postgres row accessible **only by your authenticated user ID**.
- Authentication tokens are stored securely inside your macOS Keychain.

## 3. Data Deletion & Export
- You can export a complete local JSON backup or sign out and clear Keychain credentials at any time inside **Profile & Cloud Sync**.
- For account deletion requests, open an issue or contact NeoMyth via [github.com/neomyth-ai](https://github.com/neomyth-ai).
