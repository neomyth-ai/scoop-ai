<div align="center">
  <img src="docs/assets/logo_s.png" width="110" alt="Scoop.ai 3D Logo" />
  <h1>Scoop.ai</h1>
  <p><strong>The Native macOS Intelligence Hub for AI Filmmakers — created by NeoMyth</strong></p>

  <p>
    <a href="https://github.com/neomyth-ai/scoop-ai/releases/latest">
      <img src="https://img.shields.io/badge/Download-macOS%20Universal%20DMG-FA681E?style=for-the-badge&logo=apple&logoColor=white" alt="Download macOS Universal DMG" />
    </a>
    <img src="https://img.shields.io/badge/macOS-13.0%2B%20(arm64%20%2B%20x86__64)-18181F?style=for-the-badge" alt="macOS 13+" />
    <img src="https://img.shields.io/badge/Voice-Kokoro--82M%20Offline%20Neural-8D6FF7?style=for-the-badge" alt="Offline Neural Voice" />
    <img src="https://img.shields.io/badge/Updates-1--Click%20In--App-16A34A?style=for-the-badge" alt="In-App Auto-Updates" />
    <img src="https://img.shields.io/badge/License-MIT-0EA5E9?style=for-the-badge" alt="MIT License" />
  </p>
</div>

---

<p align="center">
  <img src="docs/assets/AppIconDark.png" width="136" alt="Scoop.ai Dark Mode Icon" />
  &nbsp;&nbsp;&nbsp;&nbsp;
  <img src="docs/assets/AppIconLight.png" width="136" alt="Scoop.ai Light Mode Icon" />
</p>
<p align="center"><sub>Dynamic macOS Dock &amp; App Icons that shift seamlessly across <strong>Dark</strong>, <strong>Light</strong>, and <strong>Auto</strong> modes.</sub></p>

---

## Why Scoop.ai?

**Scoop.ai** turns 19+ live AI filmmaking wires, GitHub video repositories, Hugging Face open-weight drops, YouTube cinema channels, and Instagram Reels into one calm, personal, ultra-fast native macOS Liquid Glass desktop workspace — built in **Swift + AppKit + WebKit** with zero Electron bloat.

### Highlights

- **Personal, Visual-First Home Deck:** Clean single-line greeting with collapsible summary disclosures (**Morning Scoop Brief**, **Watchlist Radar**, **Trending on the Web**, and **Featured Across the Web**) — click any summary heading to explore deeper, backed by live Open Graph photography + contextual cinema artwork across every card.
- **Built-In Offline Human Voice Anchor (Zero API Keys):** Ships with an embedded universal **Kokoro-82M** neural voice engine featuring two natural human voices — **Bella (Female)** and **Michael (Male)** — with gapless background prefetching to read your Morning Brief, Latest 5 Drops, or any open article aloud while you edit.
- **1-Click In-App Auto-Updater:** Checks `github.com/neomyth-ai/scoop-ai` Releases automatically and installs new versions directly inside Scoop.ai with live progress and atomic relaunch — never manually redownload a DMG again.
- **Public Google SSO & Supabase Cloud Sync:** Sign in with Google via OAuth 2.0 PKCE + Supabase Free Tier (`Row Level Security`) to sync your **Saved & Projects** folders, **Director Notes**, **Prompt & ComfyUI Vault**, **Watchlist Radar**, custom feeds, YouTube channels, and Instagram creators across every Mac.
- **AI Filmmaker Power Suite:**
  - **19 Live Parallel Wires** (AI Filmmaking, GitHub Repos, Agent Skills & MCP, Editing & Audio Tools, Hugging Face Models & Papers)
  - **AI Model & Tool Version Radar** (12 core cinema platforms with live matched drop counts)
  - **Prompt & ComfyUI Workflow Vault** (cloud-synced with 1-click copy)
  - **GitHub `README.md` Quick-Preview & `SKILL.md` Safety Inspector**
  - **YouTube AI Cinema Hub** (Top 12 best + 5 latest per channel + in-app Cinema Player)
  - **Instagram AI Filmmaking Reels Hub** (curated pages + `#hashtag` explore + embedded native WebKit stage)
  - **Ad-Free In-App Browser & Clean Focus Reader** (WebKit `WKContentRuleList` ad-blocker)
  - **macOS Menu Bar Quick-Scoop** + **GPU-Lightweight Interactive Mouse-Reactive Background**
- **Dedicated Full-Page Settings, Profile & Spaces Hub (`⌘,`):** Manage your Google Cloud Sync profile, create and organize custom **Spaces** (with one-click **Suggested Space Ideas** and inline `+ New Space` inside any story inspector), switch Light/Dark/Auto themes & live 3D Dock icons, preview Kokoro-82M voices (`▶ Test Voice`), customize live RSS wires, and install in-app updates.
- **Ultra-Low Idle CPU, RAM & Battery Architecture:** Automatically pauses ambient canvas animation, `NSVisualEffectView` blur work, and off-screen DOM bitmaps whenever Scoop.ai is unfocused, minimized, or idle — keeping background CPU near `0%` so it runs all day like butter.
- **Adaptive Liquid Glass Typography:** Bundled offline **Google Sans Flex** body typography + minimal **Geist** headings, 3D colored category vector icons, high-contrast solid bold Spotlight cards, and fluid responsive layouts down to split-screen `760px` width.

---

## Install on Any Mac (Apple Silicon & Intel)

1. Download **`Scoop.AI.dmg`** from the [Latest GitHub Release](https://github.com/neomyth-ai/scoop-ai/releases/latest).
2. Drag **`Scoop.AI.app`** into **`Applications`**.
3. Open **Scoop.ai** from Applications or Spotlight (`⌘ Space`).
   - *First launch (ad-hoc signed):* Right-click **`Scoop.AI.app` → Open** once (or approve in *System Settings → Privacy & Security*).
4. **Future Updates:** Scoop.ai automatically notifies you in-app whenever a new version ships — click **Update & Relaunch** (or **Scoop.ai → Check for Updates…**).

---

## Architecture

```text
scoop-ai/
├── src/
│   ├── swift/
│   │   ├── main.swift              # Native AppKit menu bar & app entrypoint
│   │   ├── AppDelegate.swift       # Liquid Glass window, dynamic Light/Dark icons, JS bridge
│   │   ├── FeedEngine.swift        # 19 parallel live wires + cached OG image enrichment
│   │   ├── YouTubeEngine.swift     # YouTube RSS + live @handle resolver
│   │   ├── ReaderEngine.swift      # WebKit ad-blocker + Clean Focus Mode reader
│   │   ├── PowerTools.swift        # Kokoro-82M offline TTS (Male/Female), Morning Brief, README inspector
│   │   ├── AutoUpdater.swift       # GitHub Releases 1-click in-app updater & atomic relaunch
│   │   ├── SupabaseSync.swift      # Public Google SSO (PKCE) + Supabase Postgres 2-way sync
│   │   ├── GoogleCloudSync.swift   # Optional direct Google Drive AppData fallback
│   │   └── Models.swift            # Shared Codable data models
│   ├── web/
│   │   ├── index.html              # Collapsible visual Home, 3D colored category icons, hubs
│   │   ├── styles.css              # Liquid Glass design system + adaptive responsive breakpoints
│   │   ├── app.js                  # Interactive canvas, AI Voice controller, state & views
│   │   ├── fonts/                  # Locally bundled Google Sans Flex & Geist (.woff2)
│   │   └── logo_s.png              # 3D glossy tangerine 'S' brand mark
│   ├── assets/                     # Master transparent 3D logo + Light/Dark 1024px icons
│   ├── build.sh                    # Universal (arm64 + x86_64) compiler, bundler & signer
│   ├── package_dmg.sh              # Styled universal macOS DMG packager
│   ├── download_tts.sh             # Fetches Kokoro-82M int8 + universal sherpa-onnx runtime
│   └── release.sh                  # Builds DMG + Auto-Update ZIP & publishes GitHub Release
└── docs/
    ├── supabase_schema.sql         # 1-click Postgres + Row-Level Security setup for Cloud Sync
    ├── PRIVACY.md                  # Privacy policy for Google SSO
    └── assets/                     # README icons & previews
```

---

## Enable Public Google SSO (Supabase Free Tier — 2 Minutes)

Scoop.ai uses **Supabase Free Tier** (up to **50,000 Monthly Active Users** free) for instant public Google Sign-In and cloud sync with Row-Level Security:

1. Create a free project at [supabase.com](https://supabase.com).
2. Open **SQL Editor → New Query** and run [`docs/supabase_schema.sql`](docs/supabase_schema.sql).
3. Go to **Authentication → Providers → Google**, enable Google, and add `http://127.0.0.1:*/callback` under **Authentication → URL Configuration → Redirect URLs**.
4. Paste your **Project URL** and **Public Anon Key** into Scoop.ai's **Profile & Cloud Sync** modal — or embed them in `SupabaseCloudSync.embeddedProjectURL` / `embeddedAnonKey` inside [`src/swift/SupabaseSync.swift`](src/swift/SupabaseSync.swift) before building your public release so every user gets instant 1-click Google Sign-In.

---

## Build From Source

Requires macOS 13+ with Xcode Command Line Tools (`xcode-select --install`):

```bash
git clone https://github.com/neomyth-ai/scoop-ai.git
cd scoop-ai

# 1. Download the offline Kokoro-82M neural voice model + universal runtime (~140 MB)
./src/download_tts.sh

# 2. Build universal Scoop.AI.app, Scoop.AI.dmg, and Scoop.AI.app.zip
./src/release.sh
```

---

## Keyboard Shortcuts

| Shortcut | Action |
|---|---|
| `⌘1` – `⌘0` | Switch categories (Home, All Feed, AI Film, Repos, Skills, Tools, Models, YouTube, Instagram, Saved) |
| `⌘K` | Instant live search |
| `⌘\` | Collapse / expand sidebar |
| `⌘R` | Refresh all live wires |
| `⌘⇧D` | Cycle theme & live Dock icon (Auto / Light / Dark) |
| `⌘,` | Settings, Sources & In-App Software Updates |
| `Esc` | Close active overlay or drawer |

---

<p align="center">
  Created with craft by <strong>NeoMyth</strong> · <a href="docs/PRIVACY.md">Privacy Policy</a> · <a href="LICENSE">MIT License</a>
</p>
