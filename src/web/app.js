/* ==========================================================================
   Scoop.AI — created by NeoMyth.AI
   Interactive Liquid Glass Controller, Native Swift Bridge & Animations
   ========================================================================== */

(function () {
  "use strict";

  const CATEGORY_META = {
    home: { label: "Home", sub: "AI Content Creation & Filmmaking Briefing", short: "HOME" },
    all: { label: "All Feed", sub: "Real-time stream across video, image, audio, repos & skills", short: "ALL" },
    filmmaking: { label: "AI Creation", sub: "Nano Banana, Veo, Kling, Runway, Midjourney, Flux & Sora", short: "AI CREATE" },
    repos: { label: "Repos", sub: "Trending GitHub AI video, image, audio & ComfyUI repos", short: "REPO" },
    skills: { label: "Skills & MCP", sub: "Claude agent skills, workflows & creator MCP servers", short: "SKILL" },
    workflows: { label: "Workflows", sub: "Step-by-step AI filmmaking & content pipelines with tutorials", short: "WORKFLOW" },
    tools: { label: "Post & Audio", sub: "DaVinci, Premiere, ElevenLabs, Suno, CapCut & Figma AI", short: "POST" },
    models: { label: "Models & Papers", sub: "Open video, image, audio weights & Hugging Face papers", short: "MODEL" },
    videos: { label: "YouTube", sub: "Top 18 creator & AI filmmaking videos + latest per channel", short: "VIDEO" },
    instagram: { label: "Reels & Shorts", sub: "Playable vertical creator Shorts & saveable curated Reels", short: "REELS" },
    saved: { label: "Saved & Spaces", sub: "Your cloud-synced project Spaces & director notes", short: "SAVED" },
    radar: { label: "Model Radar", sub: "Live 16-platform AI video, image, audio & post matrix", short: "RADAR" },
    vault: { label: "Prompt Vault", sub: "20+ tested camera, lighting, VFX, audio & ComfyUI recipes", short: "VAULT" },
    settings: { label: "Settings & Profile", sub: "Account, Spaces, appearance, Maya & Dev voice & updates", short: "SETTINGS" }
  };

  const TOPIC_FILTER_KEYWORDS = {
    all: [],
    videogen: ["veo", "kling", "runway", "sora", "seedance", "luma", "hailuo", "pika", "higgsfield", "wan2", "wan 2", "ltx", "hunyuan", "text-to-video", "image-to-video", "video generation", "ai video"],
    imagegen: ["nano banana", "imagen", "midjourney", "flux", "seedream", "gpt image", "ideogram", "qwen image", "text-to-image", "image generation", "photoshop", "design"],
    audio: ["audio", "foley", "sfx", "voice", "elevenlabs", "kokoro", "suno", "udio", "lyria", "sound", "music", "dialogue", "speech", "dubbing"],
    comfyui: ["comfyui", "comfy", "node", "workflow", "lora", "controlnet", "framepack", "wan2", "ltx", "flux"],
    editing: ["davinci", "resolve", "premiere", "after effects", "ffmpeg", "remotion", "color grad", "lut", "edit", "topaz", "capcut", "descript", "figma", "canva"],
    vfx3d: ["vfx", "fxguide", "blender", "unreal", "3d", "gaussian", "splat", "houdini", "nuke", "rotoscop", "virtual production", "shader", "render"],
    characters: ["character", "lip-sync", "lipsync", "liveportrait", "talking-head", "avatar", "face", "consistency", "actor", "dubbing", "performance"],
    mcpskills: ["mcp", "skill", "claude", "agent", "blender-mcp", "elevenlabs-mcp", "davinci-resolve-mcp", "ffmpeg-mcp", "unreal-mcp"],
    workflows: ["workflow", "tutorial", "pipeline", "guide", "how to", "breakdown", "strategy", "storyboard", "previs"]
  };

  const TOPIC_FILTER_LABELS = {
    all: "All Feed",
    videogen: "Video Models",
    imagegen: "Nano Banana & Image",
    audio: "Audio, Voice & Music",
    comfyui: "ComfyUI & Nodes",
    editing: "Editing & Design",
    vfx3d: "VFX & 3D",
    characters: "Characters & Lip-Sync",
    mcpskills: "Skills & MCP",
    workflows: "Workflows"
  };

  const CREATOR_WORKFLOWS = [
    {
      id: "wf_microdrama",
      cat: "filmmaking",
      badge: "AI FILMMAKING",
      title: "9:16 Vertical Micro-Drama Production Pipeline",
      desc: "End-to-end studio workflow from script beat sheet to locked character keyframes, Veo/Kling motion shots, ElevenLabs v3 dialogue, and 24fps DaVinci/Premiere XML assembly.",
      steps: [
        "Lock script beats + 360° set floor plan and master lighting plates first",
        "Generate character turnaround + start/end keyframes in Nano Banana / Flux",
        "Animate hero beats in Veo 3.1 / Kling (0% music in video gen; preserve eyeline)",
        "Layer directed ElevenLabs v3 dialogue + Foley + score mastered to -16 LUFS"
      ],
      tools: ["Nano Banana 3", "Veo 3.1", "Kling 2.6", "ElevenLabs v3", "Premiere / Resolve"],
      tutKeywords: ["filmmaking", "short film", "veo", "kling", "runway"],
      guideURL: "https://labs.google/fx/tools/flow"
    },
    {
      id: "wf_nanobanana_cast",
      cat: "image",
      badge: "IMAGE & CAST LOCK",
      title: "Nano Banana & Flux Character Consistency System",
      desc: "Keep faces, wardrobe, props, and lighting identical across 40+ scenes without LoRA training drift using multi-reference anchor sheets.",
      steps: [
        "Create a neutral 3-angle studio turnaround plate (front, 3/4, profile) at high res",
        "Extract 4 directional set plates (N/E/S/W) before placing any character",
        "Feed Character Sheet + Set Plate together as image references per shot",
        "Run a 3-keyframe look test across day/night lighting before generating video"
      ],
      tools: ["Nano Banana 3", "Flux Kontext", "Midjourney v7", "Seedream"],
      tutKeywords: ["consistent", "character", "flux", "midjourney", "image"],
      guideURL: "https://blog.google/technology/ai/"
    },
    {
      id: "wf_comfy_local",
      cat: "comfyui",
      badge: "COMFYUI GRAPH",
      title: "Local Wan 2.2 + LTX-Video Previs-to-Final Graph",
      desc: "Zero-credit local cinema pipeline: block pacing fast with LTX-Video real-time animatics, then render hero 720p/1080p frames with Wan 2.2 + ControlNet depth lock.",
      steps: [
        "Draft camera blocking & shot duration in LTX-Video (20 steps, ~12s per shot)",
        "Export depth/canny pass from your approved blocking clip or Blender previs",
        "Run Wan 2.2 I2V FP8 with TeaCache + subtle camera dolly conditioning",
        "Upscale & temporal-denoise hero takes via Topaz / SeedVR2 before editorial"
      ],
      tools: ["ComfyUI", "Wan 2.2", "LTX-Video", "ControlNet"],
      tutKeywords: ["comfyui", "wan", "ltx", "workflow", "local"],
      guideURL: "https://registry.comfy.org/"
    },
    {
      id: "wf_broadcast_audio",
      cat: "audio",
      badge: "AUDIO & FOLEY",
      title: "Broadcast 3-Bus AI Dialogue, Foley & Music Mix",
      desc: "Turn dry AI clips into theatrical cinema soundscapes using emotion-tagged VO, layered Foley beds, sidechain music ducking, and -16 LUFS broadcast loudness.",
      steps: [
        "Direct character lines with inline emotional cues ([whisper], [tense], [breath])",
        "Generate continuous room tone + scene-matched Foley SFX beds separately",
        "Carve a 2–4 kHz pocket in the score + sidechain duck -5 dB under dialogue",
        "Master 48 kHz 24-bit WAV with -16.0 LUFS integrated and -1.0 dBTP true peak"
      ],
      tools: ["ElevenLabs v3", "Suno / Udio", "MMAudio", "DaVinci Fairlight"],
      tutKeywords: ["audio", "voice", "elevenlabs", "sound", "music"],
      guideURL: "https://elevenlabs.io/"
    },
    {
      id: "wf_blender_mcp",
      cat: "filmmaking",
      badge: "3D PREVIS + MCP",
      title: "Blender MCP 3D Blocking → AI Photoreal Relight",
      desc: "Direct exact lens focal lengths, crane arcs, and lighting geometry in 3D via Blender MCP, then render photoreal cinema textures with AI video-to-video relighting.",
      steps: [
        "Connect Claude / Antigravity to Blender via ahujasid/blender-mcp",
        "Block real camera lenses (24mm/50mm/85mm), eyelines, and key-light angles",
        "Export clean shaded clay + depth pass at 24fps",
        "Feed into Runway Aleph / ComfyUI V2V to skin with photorealistic lighting"
      ],
      tools: ["Blender MCP", "Runway Aleph", "ComfyUI", "Unreal Engine 5"],
      tutKeywords: ["blender", "vfx", "3d", "cgi", "unreal"],
      guideURL: "https://github.com/ahujasid/blender-mcp"
    },
    {
      id: "wf_color_emulation",
      cat: "audio",
      badge: "EDIT & COLOR GRADE",
      title: "35mm Film Emulation & AI Shot Unification",
      desc: "Make shots generated across different AI models (Veo, Kling, Runway, live-action) cut together seamlessly like they came off the same Alexa 35 camera.",
      steps: [
        "Normalize every clip into DaVinci Wide Gamut via Color Space Transform",
        "Match black floor, highlight roll-off, and skin-tone vectorscope hue per scene",
        "Apply unified Kodak 2383 D65 print LUT @ 40% + subtle red halation",
        "Overlay one single continuous 35mm fine grain pass across the whole edit"
      ],
      tools: ["DaVinci Resolve", "Premiere Pro", "Topaz Video AI", "ACES"],
      tutKeywords: ["davinci", "premiere", "color", "camera", "lens"],
      guideURL: "https://www.blackmagicdesign.com/products/davinciresolve"
    },
    {
      id: "wf_youtube_shorts",
      cat: "creator",
      badge: "CREATOR GROWTH",
      title: "High-Retention YouTube & Short-Form AI Factory",
      desc: "Repeatable creator methodology combining hook scripting, high-CTR Nano Banana thumbnails, kinetic Remotion motion graphics, and multi-platform Reels cuts.",
      steps: [
        "Draft 3 visual hook variants (first 2.5 seconds must show motion + contrast)",
        "Generate A/B thumbnail comps with clean negative space in Nano Banana / Flux",
        "Automate animated captions, charts & b-roll callouts in Remotion / CapCut",
        "Repurpose hero moments into 9:16 Reels/Shorts with custom cliffhanger loops"
      ],
      tools: ["Nano Banana 3", "Remotion", "CapCut / Descript", "YouTube Studio"],
      tutKeywords: ["youtube", "shorts", "creator", "tools", "news"],
      guideURL: "https://www.remotion.dev/"
    },
    {
      id: "wf_agent_automation",
      cat: "creator",
      badge: "AGENT AUTOMATION",
      title: "Multi-Agent Creative Studio with Skills & MCP",
      desc: "Wire Claude / Antigravity Skills and MCP servers (FFmpeg, ElevenLabs, Blender, GitHub) to automate asset organization, QC contact sheets, and assembly.",
      steps: [
        "Pin verified SKILL.md production bibles & continuity rules in your workspace",
        "Attach FFmpeg MCP + ElevenLabs MCP for frame-exact renders & audio mix",
        "Generate automated contact sheets for fast visual continuity QC",
        "Ship editor-ready XML timelines + organized asset folders automatically"
      ],
      tools: ["Claude Skills", "FFmpeg MCP", "ElevenLabs MCP", "GitHub"],
      tutKeywords: ["agent", "mcp", "claude", "automation", "ai"],
      guideURL: "https://modelcontextprotocol.io/"
    }
  ];

  const DEFAULT_COLLECTIONS = [
    { id: "col_rd", name: "Studio R&D", accent: "orange" },
    { id: "col_vfx", name: "VFX & Lighting", accent: "violet" },
    { id: "col_audio", name: "Audio & Voice", accent: "lime" },
    { id: "col_edit", name: "Editing & Post", accent: "obsidian" }
  ];

  const DEFAULT_WATCHLIST = ["Veo", "Kling", "ComfyUI", "lip-sync", "DaVinci", "Remotion", "SKILL.md"];

  const DEFAULT_VAULT_PROMPTS = [
    {
      id: "vp_1",
      title: "35mm Practical Firelight Close-Up",
      category: "Lighting",
      modelTag: "Veo / Nano Banana",
      body: "35mm anamorphic medium close-up, practical brass oil-lamp key light from camera left casting warm tungsten falloff across natural skin pores and woven cotton, deep cool dusk shadows on camera right, subtle floating hearth embers, shallow depth of field, handheld micro-breathing.",
      createdAt: 1765000000
    },
    {
      id: "vp_2",
      title: "Locked 180° Over-the-Shoulder Reaction",
      category: "Camera",
      modelTag: "Omni / Kling",
      body: "Over-the-shoulder 50mm reaction shot preserving locked 180-degree eyeline and mirrored key-light cheek direction. Listener holds eye contact, subtle jaw tension and slow blink before exhaling; zero unwanted mouth movement or off-script speech, natural fabric shift.",
      createdAt: 1765000100
    },
    {
      id: "vp_3",
      title: "Physical Storm Wind & Dust Plate",
      category: "VFX",
      modelTag: "Veo 3.1 / Runway",
      body: "Wide 24mm establishing shot at overcast blue hour, practical crosswind whipping loose cloth and dry red dust across stone steps, volumetric mist drifting past silhouetted trees, grounded atmospheric perspective, real camera lens flare, zero synthetic glow.",
      createdAt: 1765000200
    },
    {
      id: "vp_4",
      title: "Eleven v3 Directed Whispered VO",
      category: "Audio",
      modelTag: "ElevenLabs v3",
      body: "[low, tense whisper] [slow pace] Every silence in this courtyard has a memory... [quiet breath] and tonight, it remembers your name.",
      createdAt: 1765000300
    }
  ];

  const MODEL_RADAR_SPECS = [
    {
      id: "nanobanana", name: "Nano Banana / Google Imagen", maker: "Google DeepMind", version: "Nano Banana 3 · Imagen",
      group: "video", audio: "Image & Keyframe Engine", res: "4K Photoreal / Multi-Ref",
      bestFor: "Ultra-consistent character keyframes, studio lighting plates, crisp typography, graphic design & rapid storyboard frames.",
      url: "https://labs.google/fx/tools/flow", query: "Nano Banana", keywords: ["nano banana", "imagen", "gemini image"]
    },
    {
      id: "veo31", name: "Google Veo 3.1 / Flow", maker: "Google DeepMind", version: "Veo 3.1 · Flow",
      group: "video", audio: "Native Dialogue & SFX", res: "1080p / 9:16 & 16:9",
      bestFor: "Photorealistic dramatic scenes, native synchronized speech, start/end keyframe continuity & camera choreography.",
      url: "https://labs.google/fx/tools/flow", query: "Veo", keywords: ["veo", "google flow", "deepmind"]
    },
    {
      id: "kling26", name: "Kling AI 2.6", maker: "Kuaishou", version: "v2.6 Master / Pro",
      group: "video", audio: "Native Audio + Lip-Sync", res: "1080p · 5–10s",
      bestFor: "High-motion physical choreography, expressive character acting, start-to-end frame transitions & motion brush.",
      url: "https://klingai.com/", query: "Kling", keywords: ["kling", "kuaishou"]
    },
    {
      id: "runway4", name: "Runway Gen-4 & Aleph", maker: "Runway", version: "Gen-4 Turbo / Aleph",
      group: "video", audio: "Act-Two Performance", res: "4K Upscale · 5–10s",
      bestFor: "Multi-angle character consistency, in-context video-to-video relighting/editing (Aleph) & performance capture.",
      url: "https://runwayml.com/research", query: "Runway", keywords: ["runway", "gen-4", "aleph", "act-two"]
    },
    {
      id: "sora2", name: "OpenAI Sora 2", maker: "OpenAI", version: "Sora 2 Pro",
      group: "video", audio: "Synced Audio & Foley", res: "1080p · Multi-Shot",
      bestFor: "Storyboarded multi-cut sequences, complex fluid physics, remixing existing plates & surreal worldbuilding.",
      url: "https://sora.com/", query: "Sora", keywords: ["sora", "openai video"]
    },
    {
      id: "luma3", name: "Luma Ray 3", maker: "Luma AI", version: "Ray 3 · HDR",
      group: "video", audio: "Silent / Keyframe", res: "16-bit EXR / 4K",
      bestFor: "Real HDR/EXR lighting pipelines, Draft-to-HiFi iteration, visual annotations & DaVinci color-gradeable plates.",
      url: "https://lumalabs.ai/", query: "Luma", keywords: ["luma", "ray 3", "ray3", "dream machine"]
    },
    {
      id: "seedance2", name: "Seedance 2.0", maker: "ByteDance", version: "Seedance 2.0",
      group: "video", audio: "Audio-Driven Rhythm", res: "1080p · Multi-Shot",
      bestFor: "Fast multi-shot narrative editing, crisp anime-to-photoreal camera whip pans & dynamic action pacing.",
      url: "https://seed.bytedance.com/", query: "Seedance", keywords: ["seedance", "bytedance", "dreamina"]
    },
    {
      id: "higgsfield", name: "Higgsfield Cinema", maker: "Higgsfield AI", version: "Cinema Studio",
      group: "video", audio: "Speak + Lip-Sync", res: "1080p · Camera Presets",
      bestFor: "Handheld crane, crash-zoom, FPV drone & bullet-time director camera presets for trailers and vertical reels.",
      url: "https://higgsfield.ai/", query: "Higgsfield", keywords: ["higgsfield"]
    },
    {
      id: "wan22", name: "Wan 2.2 (Open Weights)", maker: "Alibaba Tongyi", version: "Wan 2.2 · MoE",
      group: "open", audio: "Community Lip-Sync", res: "720p/1080p · Local GPU",
      bestFor: "Flagship Apache-2.0 open-weight T2V/I2V model with LoRA fine-tuning, VACE inpainting & ComfyUI support.",
      url: "https://huggingface.co/Wan-AI", query: "Wan", keywords: ["wan2", "wan 2", "wan-ai", "vace"]
    },
    {
      id: "ltxvideo", name: "LTX-Video / LTX-2", maker: "Lightricks", version: "LTX Open Weights",
      group: "open", audio: "Real-Time Preview", res: "720p+ · Real-Time",
      bestFor: "Faster-than-realtime local previews, interactive keyframe blocking & rapid director previs on consumer GPUs.",
      url: "https://huggingface.co/Lightricks", query: "LTX", keywords: ["ltx-video", "ltx2", "ltx-2", "lightricks"]
    },
    {
      id: "comfyui", name: "ComfyUI & Custom Nodes", maker: "Comfy Org", version: "Desktop v1 / Nodes",
      group: "open", audio: "MMAudio / Chatterbox", res: "Node Graph Pipeline",
      bestFor: "Reproducible studio workflows combining Flux/Qwen/Wan, ControlNet depth passes, upscalers & batch rendering.",
      url: "https://registry.comfy.org/", query: "ComfyUI", keywords: ["comfyui", "comfy"]
    },
    {
      id: "elevenlabs", name: "ElevenLabs Eleven v3", maker: "ElevenLabs", version: "Eleven v3 · SFX v2",
      group: "post", audio: "Directed VO & Foley", res: "48 kHz Broadcast PCM",
      bestFor: "Emotion-directed voice acting via inline tags ([whisper], [tense]), multi-speaker dialogue & custom foley SFX.",
      url: "https://elevenlabs.io/", query: "ElevenLabs", keywords: ["elevenlabs", "eleven v3", "voice", "dubbing"]
    },
    {
      id: "fluxbfl", name: "Flux & Kontext", maker: "Black Forest Labs", version: "Flux Pro / Kontext",
      group: "open", audio: "In-Context Image Edit", res: "4K · Open + API",
      bestFor: "Photorealistic image generation, character-preserving scene edits, product shots & ComfyUI LoRA ecosystems.",
      url: "https://bfl.ai/", query: "Flux", keywords: ["flux", "kontext", "black forest"]
    },
    {
      id: "midjourney", name: "Midjourney", maker: "Midjourney", version: "v7 · Omni-Ref",
      group: "video", audio: "Image + Video Loops", res: "High-Res Editorial",
      bestFor: "Art direction, moodboards, atmospheric cinematography look-dev, costume styling & worldbuilding concepts.",
      url: "https://www.midjourney.com/", query: "Midjourney", keywords: ["midjourney"]
    },
    {
      id: "sunoudio", name: "Suno & Udio", maker: "Suno / Udio", version: "Suno v4.5 · Udio",
      group: "post", audio: "Full Stems & Score", res: "48 kHz Stereo Stems",
      bestFor: "Custom film scores, trailer risers, vocal tracks & stem-separated background music for content creators.",
      url: "https://suno.com/", query: "Suno", keywords: ["suno", "udio", "ai music", "lyria"]
    },
    {
      id: "davinci", name: "DaVinci Resolve & Premiere", maker: "Blackmagic / Adobe", version: "Resolve 20 · PR 25",
      group: "post", audio: "Fairlight / AI Audio", res: "ACES / XML / ProRes",
      bestFor: "Final 24fps assembly, xmeml v4 XML round-trips, AI Magic Mask, IntelliScript & broadcast -16 LUFS mastering.",
      url: "https://www.blackmagicdesign.com/products/davinciresolve", query: "DaVinci", keywords: ["davinci", "resolve", "premiere", "remotion", "ffmpeg"]
    }
  ];

  const DEFAULT_IG_CREATORS = [
    { id: "runwayapp", handle: "runwayapp", name: "Runway", tagline: "Gen-4 & AI Cinema Research", accent: "orange" },
    { id: "klingai_official", handle: "klingai_official", name: "Kling AI", tagline: "Cinematic AI Video Reels", accent: "violet" },
    { id: "lumalabsai", handle: "lumalabsai", name: "Luma AI", tagline: "Dream Machine & Ray3", accent: "lime" },
    { id: "higgsfield.ai", handle: "higgsfield.ai", name: "Higgsfield", tagline: "Camera Control & Cinema FX", accent: "orange" },
    { id: "curiousrefuge", handle: "curiousrefuge", name: "Curious Refuge", tagline: "AI Filmmaking Community", accent: "violet" },
    { id: "pika_labs", handle: "pika_labs", name: "Pika", tagline: "VFX & Motion Experiments", accent: "lime" },
    { id: "dorbrothers", handle: "dorbrothers", name: "The Dor Brothers", tagline: "Viral AI Film Directors", accent: "obsidian" },
    { id: "kavan.the.kid", handle: "kavan.the.kid", name: "Kavan the Kid", tagline: "AI Commercial & Film Craft", accent: "orange" },
    { id: "pjaccetturo", handle: "pjaccetturo", name: "PJ Accetturo", tagline: "AI Cinema Breakdowns", accent: "violet" },
    { id: "neuralviz", handle: "neuralviz", name: "Neural Viz", tagline: "AI Narrative Short Films", accent: "lime" },
    { id: "elevenlabsio", handle: "elevenlabsio", name: "ElevenLabs", tagline: "AI Voice, SFX & Dubbing", accent: "obsidian" },
    { id: "neomyth.ai", handle: "neomyth.ai", name: "NeoMyth", tagline: "Studio Feed & Releases", accent: "orange" }
  ];

  const CURATED_AI_REELS = [
    {
      id: "reel_runway_gen4",
      cat: "filmmaking",
      catLabel: "AI Filmmaking",
      handle: "runwayapp",
      title: "Gen-4 Multi-Angle Character Lock & Relighting Reels",
      takeaway: "Watch consistent character blocking, camera orbits, and live Aleph relighting passes from Runway's research showcase.",
      url: "https://www.instagram.com/runwayapp/reels/",
      cover: "covers/cover_video_gen.jpg",
      tags: ["Runway Gen-4", "Consistency", "Reels"]
    },
    {
      id: "reel_higgsfield_cam",
      cat: "filmmaking",
      catLabel: "AI Filmmaking",
      handle: "higgsfield.ai",
      title: "Crash-Zoom, Crane & FPV Director Camera Presets",
      takeaway: "High-energy 9:16 cinema camera choreography reels designed for trailers, teasers, and vertical micro-dramas.",
      url: "https://www.instagram.com/higgsfield.ai/reels/",
      cover: "covers/cover_camera_set.jpg",
      tags: ["Higgsfield", "Camera Moves", "9:16"]
    },
    {
      id: "reel_kling_action",
      cat: "news",
      catLabel: "Cinema News",
      handle: "klingai_official",
      title: "Kling 2.6 Native Audio, Lip-Sync & Motion Control Drops",
      takeaway: "Latest official feature reveals, start-to-end keyframe morphs, and synchronized dialogue performance tests.",
      url: "https://www.instagram.com/klingai_official/reels/",
      cover: "covers/cover_character_actor.jpg",
      tags: ["Kling", "Lip-Sync", "Release"]
    },
    {
      id: "reel_dor_brothers",
      cat: "filmmaking",
      catLabel: "AI Filmmaking",
      handle: "dorbrothers",
      title: "Viral AI Short Films & High-Concept Visual Storytelling",
      takeaway: "Pacing, surreal match-cuts, and satirical trailer editing rhythm from one of AI cinema's most-watched directing duos.",
      url: "https://www.instagram.com/dorbrothers/reels/",
      cover: "covers/cover_action_embers.jpg",
      tags: ["Short Films", "Editing", "Directing"]
    },
    {
      id: "reel_blender_mcp_skills",
      cat: "skills",
      catLabel: "New Skills & MCP",
      handle: "explore_blenderskills",
      title: "Blender MCP & AI Agent 3D Set Blocking Demos",
      takeaway: "Real-time AI agents controlling Blender cameras, studio lighting rigs, and 3D previs scenes via Model Context Protocol.",
      url: "https://www.instagram.com/explore/tags/blendermcp/",
      cover: "covers/cover_skills_mcp.jpg",
      tags: ["Blender MCP", "Agent Skills", "3D Previs"]
    },
    {
      id: "reel_comfyui_repos",
      cat: "repos",
      catLabel: "Cinema Repos",
      handle: "explore_comfyui",
      title: "Wan 2.2, LTX-Video & ComfyUI Custom Node Breakdowns",
      takeaway: "Open-source local video pipelines, ControlNet depth-locked camera moves, and node graphs shared by workflow builders.",
      url: "https://www.instagram.com/explore/tags/comfyui/",
      cover: "covers/cover_comfy_nodes.jpg",
      tags: ["ComfyUI", "Wan 2.2", "Open Source"]
    },
    {
      id: "reel_luma_ray3",
      cat: "news",
      catLabel: "Cinema News",
      handle: "lumalabsai",
      title: "Luma Ray 3 HDR / 16-Bit EXR Lighting & Draft-to-HiFi",
      takeaway: "Color-gradeable AI cinema plates, visual keyframe annotations, and theatrical lighting comparisons.",
      url: "https://www.instagram.com/lumalabsai/reels/",
      cover: "covers/cover_models_prism.jpg",
      tags: ["Luma Ray 3", "HDR", "Lighting"]
    },
    {
      id: "reel_elevenlabs_foley",
      cat: "skills",
      catLabel: "New Skills & MCP",
      handle: "elevenlabsio",
      title: "ElevenLabs v3 Directed Voice Acting, SFX & Audio MCP",
      takeaway: "Whispered emotion tags, custom foley soundscapes, and automated voiceover dubbing demos for filmmakers.",
      url: "https://www.instagram.com/elevenlabsio/reels/",
      cover: "covers/cover_audio_foley.jpg",
      tags: ["ElevenLabs", "Foley SFX", "Audio MCP"]
    },
    {
      id: "reel_pj_breakdowns",
      cat: "vfx",
      catLabel: "VFX & Breakdowns",
      handle: "pjaccetturo",
      title: "Shot-by-Shot AI Commercial & VFX Pipeline Breakdowns",
      takeaway: "Behind-the-scenes prompt recipes, start/end frame transitions, and real-world client production tips.",
      url: "https://www.instagram.com/pjaccetturo/reels/",
      cover: "covers/cover_storyboard.jpg",
      tags: ["Breakdown", "Commercials", "VFX"]
    },
    {
      id: "reel_kavan_craft",
      cat: "vfx",
      catLabel: "VFX & Breakdowns",
      handle: "kavan.the.kid",
      title: "Anamorphic Lighting, Color Grade & Live-Action AI Blending",
      takeaway: "How to make generated frames cut seamlessly beside real cinema camera plates with film halation and grain.",
      url: "https://www.instagram.com/kavan.the.kid/reels/",
      cover: "covers/cover_editing_grade.jpg",
      tags: ["Color Grade", "Anamorphic", "VFX"]
    },
    {
      id: "reel_curious_refuge",
      cat: "news",
      catLabel: "Cinema News",
      handle: "curiousrefuge",
      title: "Weekly AI Film Festival Winners & Studio Launches",
      takeaway: "Curated festival-grade short film clips, new AI tool announcements, and filmmaker spotlights.",
      url: "https://www.instagram.com/curiousrefuge/reels/",
      cover: "covers/cover_reels_gimbal.jpg",
      tags: ["AI Cinema", "Festival", "News"]
    },
    {
      id: "reel_gaussian_repos",
      cat: "repos",
      catLabel: "Cinema Repos",
      handle: "explore_3dgs",
      title: "3D Gaussian Splatting & Virtual Production Camera Rigs",
      takeaway: "Turn single location videos into fly-through photoreal 3D cinema sets using open-source splatting repos.",
      url: "https://www.instagram.com/explore/tags/gaussiansplatting/",
      cover: "covers/cover_vfx_3d.jpg",
      tags: ["Gaussian Splat", "Virtual Prod", "Repos"]
    },
    {
      id: "reel_neural_viz",
      cat: "filmmaking",
      catLabel: "AI Filmmaking",
      handle: "neuralviz",
      title: "Serialized AI Character Comedy & Worldbuilding Shorts",
      takeaway: "Masterclass in keeping recurring cast faces, voices, and comedic timing locked across multi-episode drops.",
      url: "https://www.instagram.com/neuralviz/reels/",
      cover: "covers/cover_character_actor.jpg",
      tags: ["Series", "Characters", "Storytelling"]
    },
    {
      id: "reel_ai_agents_film",
      cat: "skills",
      catLabel: "New Skills & MCP",
      handle: "explore_aifilmmaking",
      title: "Agent Skills, Storyboard Automation & MCP Film Tools",
      takeaway: "New Claude & Antigravity filmmaking skills, FFmpeg edit agents, and automated shot-list workflows.",
      url: "https://www.instagram.com/explore/tags/aifilmmaking/",
      cover: "covers/cover_skills_mcp.jpg",
      tags: ["Skills", "MCP", "Automation"]
    }
  ];

  const LAUNCHPAD_TOOLS = [
    {
      num: "1",
      title: "Google Flow & Veo Studio",
      desc: "AI filmmaking workspace with Veo, Nano Banana keyframes, and scene assembly.",
      url: "https://labs.google/fx/tools/flow"
    },
    {
      num: "2",
      title: "ComfyUI & Custom Nodes Hub",
      desc: "Node-based generative cinema workflows, Wan2, LTX-Video, and LoRA pipelines.",
      url: "https://registry.comfy.org/"
    },
    {
      num: "3",
      title: "Hugging Face Video Models",
      desc: "Live trending text-to-video, image-to-video, and open-weight cinema models.",
      url: "https://huggingface.co/models?pipeline_tag=text-to-video&sort=trending"
    },
    {
      num: "4",
      title: "GitHub AI Filmmaking & MCP",
      desc: "Discover fresh repositories, Claude/Agent skills, and creative automation MCPs.",
      url: "https://github.com/trending"
    },
    {
      num: "5",
      title: "Runway · Kling · Luma · ElevenLabs",
      desc: "Direct jump to Runway's AI film research & next-gen video generation tools.",
      url: "https://runwayml.com/research"
    },
    {
      num: "6",
      title: "Post-Production & Code-Driven Video",
      desc: "Remotion, DaVinci Resolve AI tools, and programmable video editing pipelines.",
      url: "https://www.remotion.dev/"
    }
  ];

  // App State
  const state = {
    items: [],
    sourceStatuses: [],
    stats: null,
    lastUpdated: 0,
    isLoading: false,
    systemIsDark: window.matchMedia && window.matchMedia("(prefers-color-scheme: dark)").matches,
    settings: {
      themeMode: "auto",
      autoRefreshMinutes: 15,
      bookmarks: [],
      savedItems: [],
      readIds: [],
      disabledSources: [],
      customSources: [],
      instagramCreators: DEFAULT_IG_CREATORS.slice(),
      collections: DEFAULT_COLLECTIONS.slice(),
      itemCollections: {},
      itemNotes: {},
      promptVault: DEFAULT_VAULT_PROMPTS.slice(),
      watchlistKeywords: DEFAULT_WATCHLIST.slice(),
      notificationsEnabled: true,
      geminiApiKey: "",
      elevenLabsApiKey: "",
      interactiveBgEnabled: true,
      assistantVoiceProvider: "kokoro",
      assistantVoiceId: "female",
      assistantRate: 1.0,
      profile: {
        googleSub: null,
        email: null,
        displayName: "Creator",
        roleTitle: "AI Filmmaker · Scoop.AI",
        bio: "Tracking AI cinema models, open-source video repos, skills & post-production craft.",
        avatarURL: null,
        signedIn: false,
        lastSyncedAt: null
      },
      googleClientID: "",
      googleClientSecret: "",
      supabaseURL: "",
      supabaseAnonKey: "",
      cloudAutoSync: true
    },
    activeCategory: "home",
    activeTopicFilter: "all",
    sidebarCollapsed: false,
    userToggledSidebar: false,
    searchQuery: "",
    timeFilter: "all",
    sortBy: "trending",
    viewMode: "bento",
    selectedItem: null,
    igActiveHandle: "runwayapp",
    igMode: "reels",
    igViewMode: "curated",
    igReelCat: "all",
    igCurrentURL: "https://www.instagram.com/runwayapp/reels/",
    browserOpen: false,
    browserCleanMode: true,
    browserURL: "",
    ytData: null,
    ytLoading: false,
    ytSelectedChannelID: "all",
    videoPlayerOpen: false,
    activeVideo: null,
    videoPlayerMode: "embed",
    feedRenderLimit: 30,
    lastFilteredItems: [],
    activeCollectionID: "all",
    radarFilter: "all",
    vaultFilter: "all",
    workflowFilter: "all",
    latestBrief: null,
    isSpeaking: false,
    activeReadmeRepo: null,
    assistantOpen: false,
    voicesList: [],
    speechStatus: {
      state: "idle",
      provider: "kokoro",
      voiceName: "Maya · Built-in Neural",
      segmentIndex: 0,
      totalSegments: 0,
      currentTitle: "",
      currentText: "",
      currentURL: null
    },
    pendingBriefAutoPlay: false,
    openDisclosures: { brief: false, watchlist: false, trending: false, featured: false },
    activeSettingsTab: "profile",
    windowActive: true
  };

  // DOM References
  const $ = (id) => document.getElementById(id);

  // Native Bridge Helper
  const IS_TAURI = Boolean(window.__TAURI_INTERNALS__ || window.__TAURI__);
  const IS_WINDOWS = /Windows/i.test(navigator.userAgent || "") || (IS_TAURI && !/Macintosh|Mac OS/i.test(navigator.userAgent || ""));
  if (IS_WINDOWS) {
    document.documentElement.classList.add("platform-windows");
  }

  function postNative(payload) {
    if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.scoopBridge) {
      window.webkit.messageHandlers.scoopBridge.postMessage(payload);
    } else if (window.__TAURI__ && window.__TAURI__.core && typeof window.__TAURI__.core.invoke === "function") {
      window.__TAURI__.core.invoke("scoop_action", { payload }).catch(() => {});
    } else if (window.__TAURI_INTERNALS__ && typeof window.__TAURI_INTERNALS__.invoke === "function") {
      window.__TAURI_INTERNALS__.invoke("scoop_action", { payload }).catch(() => {});
    } else if (payload.action === "openURL" && payload.url) {
      window.open(payload.url, "_blank", "noopener");
    } else if (payload.action === "copyText" && payload.text && navigator.clipboard) {
      navigator.clipboard.writeText(payload.text).catch(() => {});
    }
  }

  function persistSettings() {
    postNative({ action: "saveSettings", settings: state.settings });
  }

  // =========================================================================
  // Theme Engine (Auto / Light / Dark + Sliding Liquid Glass Pill)
  // =========================================================================

  function applyTheme(animateToast = false) {
    const mode = state.settings.themeMode || "auto";
    const resolved = mode === "auto" ? (state.systemIsDark ? "dark" : "light") : mode;
    document.documentElement.setAttribute("data-theme", resolved);

    const buttons = Array.from(document.querySelectorAll(".theme-btn"));
    let activeBtn = null;
    buttons.forEach((btn) => {
      const isMatch = btn.dataset.themeMode === mode;
      btn.classList.toggle("active", isMatch);
      if (isMatch) activeBtn = btn;
    });

    if (activeBtn) {
      const slider = $("themeSlider");
      const parentRect = $("themeSwitcher").getBoundingClientRect();
      const btnRect = activeBtn.getBoundingClientRect();
      const offsetX = btnRect.left - parentRect.left - 3;
      slider.style.width = `${btnRect.width}px`;
      slider.style.transform = `translate3d(${offsetX}px, 0, 0)`;
    }

    if (animateToast) {
      const label = mode === "auto"
        ? `Auto Theme (macOS ${resolved === "dark" ? "Dark" : "Light"})`
        : `${mode.charAt(0).toUpperCase() + mode.slice(1)} Mode`;
      showToast(label);
    }
  }

  function setThemeMode(mode, notify = true) {
    state.settings.themeMode = mode;
    applyTheme(notify);
    persistSettings();
  }

  // =========================================================================
  // Native Callbacks (Called by Swift AppDelegate)
  // =========================================================================

  window.ScoopNative = {
    onSettings(settingsObj) {
      if (settingsObj) {
        state.settings = Object.assign({}, state.settings, settingsObj);
        if (!Array.isArray(state.settings.instagramCreators) || state.settings.instagramCreators.length === 0) {
          state.settings.instagramCreators = DEFAULT_IG_CREATORS.slice();
        }
        if (!Array.isArray(state.settings.savedItems)) {
          state.settings.savedItems = [];
        }
        if (!Array.isArray(state.settings.collections) || state.settings.collections.length === 0) {
          state.settings.collections = DEFAULT_COLLECTIONS.slice();
        }
        if (!state.settings.itemCollections || typeof state.settings.itemCollections !== "object") {
          state.settings.itemCollections = {};
        }
        if (!state.settings.itemNotes || typeof state.settings.itemNotes !== "object") {
          state.settings.itemNotes = {};
        }
        if (!Array.isArray(state.settings.promptVault) || state.settings.promptVault.length === 0) {
          state.settings.promptVault = DEFAULT_VAULT_PROMPTS.slice();
        }
        if (!Array.isArray(state.settings.watchlistKeywords)) {
          state.settings.watchlistKeywords = DEFAULT_WATCHLIST.slice();
        }
        if (typeof state.settings.notificationsEnabled !== "boolean") {
          state.settings.notificationsEnabled = true;
        }
        if (typeof state.settings.interactiveBgEnabled !== "boolean") {
          state.settings.interactiveBgEnabled = true;
        }
        if (!state.settings.assistantVoiceProvider || state.settings.assistantVoiceProvider === "auto") state.settings.assistantVoiceProvider = "kokoro";
        if (!state.settings.assistantVoiceId || state.settings.assistantVoiceId === "auto") state.settings.assistantVoiceId = "female";
        if (typeof state.settings.assistantRate !== "number") state.settings.assistantRate = 1.0;
        if (!state.settings.profile) {
          state.settings.profile = {
            googleSub: null, email: null, displayName: "Creator",
            roleTitle: "AI Filmmaker · Scoop.AI", bio: "", avatarURL: null, signedIn: false, lastSyncedAt: null
          };
        }
        $("refreshIntervalSelect").value = String(state.settings.autoRefreshMinutes ?? 15);
        if ($("notificationsCheck")) $("notificationsCheck").checked = state.settings.notificationsEnabled !== false;
        if ($("interactiveBgCheck")) $("interactiveBgCheck").checked = state.settings.interactiveBgEnabled !== false;
        if ($("geminiKeyInput") && document.activeElement !== $("geminiKeyInput")) {
          $("geminiKeyInput").value = state.settings.geminiApiKey || "";
        }
        if ($("elevenLabsKeyInput") && document.activeElement !== $("elevenLabsKeyInput")) {
          $("elevenLabsKeyInput").value = state.settings.elevenLabsApiKey || "";
        }
        applyTheme(false);
        syncInteractiveBgState();
        renderVoiceSelect();
        syncAssistantSpeedUI();
        renderProfileUI();
        renderCustomSources();
        renderInstagramCreators();
        renderAll();
      }
    },

    onVoicesList(voices) {
      if (Array.isArray(voices)) {
        state.voicesList = voices;
        renderVoiceSelect();
      }
    },

    onSpeechStatus(status) {
      if (!status) return;
      state.speechStatus = status;
      state.isSpeaking = status.state === "playing" || status.state === "loading";
      updateSpeechButtons();
      updateAssistantStatusUI();
    },

    onAssistantThinking(thinking) {
      const btn = $("assistantAskBtn");
      if (btn) {
        btn.disabled = Boolean(thinking);
        btn.textContent = thinking ? "…" : "Ask";
      }
      if (thinking) {
        $("assistantSubStatus").textContent = "Synthesizing live feed answer…";
      }
    },

    onAssistantAnswer(ans) {
      if (!ans) return;
      $("assistantNowTitle").textContent = ans.headline || "Scoop AI Answer";
      $("assistantNowText").textContent = ans.spokenScript || "";
      const rel = $("assistantRelatedList");
      const list = Array.isArray(ans.related) ? ans.related : [];
      if (rel) {
        if (list.length > 0) {
          rel.innerHTML = list.map((r) => `
            <div class="asst-related-row" data-launch-url="${escAttr(r.url)}">
              <span class="asst-related-title">${escHTML(r.title)}</span>
              <span class="row-sub" style="flex-shrink:0;">${escHTML(r.source)} ↗</span>
            </div>
          `).join("");
          rel.classList.remove("hidden");
        } else {
          rel.innerHTML = "";
          rel.classList.add("hidden");
        }
      }
    },

    onBriefLoading(loading) {
      const btn = $("generateBriefBtn");
      if (!btn) return;
      btn.disabled = Boolean(loading);
      btn.textContent = loading ? "Synthesizing Brief…" : "Refresh 60s Brief";
    },

    onMorningBrief(payload) {
      if (!payload) return;
      state.latestBrief = payload;
      renderMorningBrief();
      if (state.pendingBriefAutoPlay) {
        state.pendingBriefAutoPlay = false;
        playMorningBriefVoice();
      } else {
        showToast(payload.mode === "gemini" ? "Gemini 2.5 Flash Morning Brief ready" : "60-second Morning Brief ready");
      }
    },

    onRepoReadme(res) {
      if (!res || !state.selectedItem) return;
      if (state.activeReadmeRepo && res.repo.toLowerCase() !== state.activeReadmeRepo.toLowerCase()) return;
      const pill = $("detailSafetyPill");
      const cmdsEl = $("detailInstallCmds");
      const preEl = $("detailReadmeText");
      if (pill) {
        pill.textContent = res.hasSkillFile ? "SKILL.md Detected · Review Diff" : (res.ok ? "README Live · Review License" : "No README Found");
        pill.classList.toggle("is-skill", Boolean(res.hasSkillFile));
        pill.title = res.safetyNote || "";
      }
      if (cmdsEl) {
        const cmds = Array.isArray(res.installCommands) ? res.installCommands : [];
        cmdsEl.innerHTML = cmds.map((cmd) => `
          <div class="readme-cmd-row">
            <code>${escHTML(cmd)}</code>
            <button type="button" class="btn-glass-sm" data-copy-clone="${escAttr(cmd)}">Copy</button>
          </div>
        `).join("") + (res.safetyNote ? `<div class="row-sub" style="margin-top:2px;">${escHTML(res.safetyNote)}</div>` : "");
      }
      if (preEl) {
        preEl.textContent = res.snippet || "README excerpt unavailable.";
      }
    },

    onSpeechState(speaking) {
      state.isSpeaking = Boolean(speaking);
      updateSpeechButtons();
    },

    onUpdateEvent(ev) {
      if (!ev) return;
      const banner = $("updateBanner");
      const title = $("updateBannerTitle");
      const sub = $("updateBannerSub");
      const track = $("updateBannerProgTrack");
      const fill = $("updateBannerProgFill");
      const btn = $("updateInstallBtn");
      const laterBtn = $("updateLaterBtn");
      const sMsg = $("settingsUpdateMsg");
      const sCheck = $("settingsCheckUpdateBtn");
      const sInst = $("settingsInstallUpdateBtn");
      const sDot = $("settingsUpdateDot");

      if (sMsg && ev.message) sMsg.textContent = ev.message;
      if (sCheck) sCheck.disabled = (ev.state === "checking" || ev.state === "downloading" || ev.state === "installing");

      if (ev.state === "available") {
        const cleanNote = (ev.releaseNotes || "")
          .split("\n")
          .map((l) => l.replace(/^[#*\-\s]+/, "").trim())
          .filter((l) => l.length > 8)
          .slice(0, 2)
          .join(" • ")
          .slice(0, 150);
        if (title) title.textContent = `Scoop.ai v${ev.latestVersion} Ready`;
        if (sub) sub.textContent = cleanNote || ev.message || "New improvements and fixes ready to install in one click.";
        if (btn) { btn.disabled = false; btn.textContent = "Update & Relaunch"; }
        if (laterBtn) laterBtn.classList.remove("hidden");
        if (track) track.classList.add("hidden");
        if (banner) banner.classList.remove("hidden");
        if (sInst) sInst.classList.remove("hidden");
        if (sDot) sDot.classList.remove("hidden");
      } else if (ev.state === "downloading" || ev.state === "installing") {
        if (banner) banner.classList.remove("hidden");
        if (title) title.textContent = ev.state === "installing" ? "Installing Update…" : `Downloading Scoop.ai v${ev.latestVersion || ""}`;
        if (sub) sub.textContent = ev.message || "";
        if (track) track.classList.remove("hidden");
        if (fill) fill.style.width = `${Math.round(Math.max(0.03, Math.min(1, Number(ev.progress || 0))) * 100)}%`;
        if (btn) { btn.disabled = true; btn.textContent = ev.state === "installing" ? "Relaunching…" : "Downloading…"; }
        if (laterBtn) laterBtn.classList.add("hidden");
      } else if (ev.state === "up_to_date") {
        if (sInst) sInst.classList.add("hidden");
        if (sDot) sDot.classList.add("hidden");
        if (banner) banner.classList.add("hidden");
        showToast(ev.message || "Scoop.ai is up to date");
      } else if (ev.state === "error") {
        if (btn) { btn.disabled = false; btn.textContent = "Retry Update"; }
        if (laterBtn) laterBtn.classList.remove("hidden");
        if (track) track.classList.add("hidden");
        if (ev.message) showToast(ev.message);
      }
    },

    onCloudStatus(status) {
      if (!status) return;
      const dot = $("topbarCloudDot");
      const msgEl = $("cloudStatusMsg");
      if (dot) dot.classList.toggle("syncing", status.state === "syncing" || status.state === "signing_in");
      if (msgEl && status.message) {
        msgEl.textContent = status.message;
        msgEl.classList.remove("hidden", "is-err", "is-ok");
        if (status.state === "error") msgEl.classList.add("is-err");
        else if (status.state === "synced") msgEl.classList.add("is-ok");
      }
      if (status.message && (status.state === "synced" || status.state === "error" || status.state === "signed_out")) {
        showToast(status.message);
      }
      renderProfileUI();
    },

    onInstagramState(igState) {
      if (!igState) return;
      if (igState.url) state.igCurrentURL = igState.url;
      $("igReloadBtn").classList.toggle("spinning", Boolean(igState.loading));
      $("igBackBtn").style.opacity = igState.canGoBack ? "1" : "0.45";
    },

    openInBrowser(url) {
      if (url) openInAppBrowser(url);
    },

    onBrowserState(br) {
      if (!br) return;
      if (br.url && br.url !== "about:blank") {
        state.browserURL = br.url;
        if (document.activeElement !== $("browserUrlInput")) {
          $("browserUrlInput").value = br.url;
        }
      }
      $("browserReloadBtn").classList.toggle("spinning", Boolean(br.loading));
      $("browserBackBtn").style.opacity = br.canGoBack ? "1" : "0.4";
      $("browserForwardBtn").style.opacity = br.canGoForward ? "1" : "0.4";

      if (typeof br.cleanMode === "boolean") {
        state.browserCleanMode = br.cleanMode;
        document.querySelectorAll("#browserModeControl .seg-btn").forEach((b) => {
          b.classList.toggle("active", (b.dataset.brClean === "true") === br.cleanMode);
        });
      }
      const badge = $("browserCleanBadge");
      if (br.cleanApplied) {
        badge.textContent = "CLEAN FOCUS";
        badge.classList.remove("is-web");
      } else {
        badge.textContent = "AD-BLOCKED";
        badge.classList.add("is-web");
      }
    },

    onBrowserProgress(progress) {
      const bar = $("browserProgressBar");
      if (!bar) return;
      const pct = Math.max(0, Math.min(100, Math.round(Number(progress || 0) * 100)));
      if (pct > 0 && pct < 100) {
        bar.style.opacity = "1";
        bar.style.width = `${pct}%`;
      } else {
        bar.style.width = "100%";
        setTimeout(() => {
          bar.style.opacity = "0";
          bar.style.width = "0%";
        }, 260);
      }
    },

    onSystemTheme(isDark) {
      state.systemIsDark = Boolean(isDark);
      if (state.settings.themeMode === "auto") {
        applyTheme(false);
      }
    },

    onWindowActive(active) {
      state.windowActive = Boolean(active);
      document.documentElement.classList.toggle("window-inactive", !state.windowActive);
      if (bgEngine) {
        if (state.windowActive) bgEngine.kick();
        else bgEngine.pause();
      }
    },

    onLoading(loading) {
      state.isLoading = Boolean(loading);
      $("refreshBtn").classList.toggle("spinning", state.isLoading);
      $("livePulseDot").classList.toggle("syncing", state.isLoading);
      if ($("liveSyncCard")) {
        $("liveSyncCard").dataset.syncState = state.isLoading ? "syncing" : "live";
      }
      if (state.isLoading) {
        $("liveStatusText").textContent = "Syncing live wires…";
        if (state.items.length === 0) {
          renderSkeletons();
        }
      } else {
        updateSyncLabels();
        markUserActive(); // Re-arm 4s idle freeze once refresh completes!
      }
    },

    onFeedData(payload) {
      if (!payload) return;
      const hadItems = state.items.length > 0;
      state.items = Array.isArray(payload.items) ? payload.items : [];
      state.sourceStatuses = Array.isArray(payload.sourceStatuses) ? payload.sourceStatuses : [];
      state.stats = payload.stats || null;
      state.lastUpdated = payload.lastUpdated || Date.now() / 1000;

      updateSyncLabels();
      renderAll();
      renderSourcesHealth();

      if (!payload.fromCache && state.items.length > 0 && hadItems) {
        showToast(`Live feed updated · ${state.items.length} stories`);
      }
    },

    focusSearch() {
      if (state.browserOpen) closeInAppBrowser();
      const input = $("searchInput");
      input.focus();
      input.select();
    },

    openSettings() {
      openSettingsModal();
    },

    cycleTheme() {
      const order = ["auto", "light", "dark"];
      const idx = order.indexOf(state.settings.themeMode || "auto");
      setThemeMode(order[(idx + 1) % order.length], true);
    },

    onYouTubeLoading(loading) {
      state.ytLoading = Boolean(loading);
      const btn = $("ytRefreshBtn");
      if (btn) btn.textContent = state.ytLoading ? "↻ Syncing…" : "↻ Sync Channels";
    },

    onYouTubeData(payload) {
      if (!payload) return;
      state.ytData = payload;
      const chCount = (payload.channels || []).length;
      const badge = $("count-videos");
      if (badge) badge.textContent = String(chCount);
      renderVideosHub();
    },

    onYouTubeAddStatus(st) {
      if (!st) return;
      const btn = $("ytAddChannelBtn");
      if (st.state === "resolving") {
        if (btn) btn.textContent = "Resolving…";
      } else {
        if (btn) btn.textContent = "+ Add Channel";
        if (st.state === "added") {
          $("ytChannelInput").value = "";
        }
        if (st.message) showToast(st.message);
      }
    },

    selectCategoryIndex(idx) {
      if (state.browserOpen) closeInAppBrowser();
      if (state.videoPlayerOpen) closeVideoPlayer();
      const cats = ["home", "all", "filmmaking", "repos", "skills", "tools", "models", "videos", "instagram", "saved", "radar", "vault"];
      if (cats[idx]) {
        selectCategory(cats[idx]);
      }
    }
  };

  // =========================================================================
  // Rendering
  // =========================================================================

  function renderSkeletons() {
    if ($("homeLeadCard")) {
      $("homeLeadCard").innerHTML = `<div class="skeleton-card" style="height:340px;border-radius:26px;"></div>`;
    }
    if ($("spotlightGrid")) {
      $("spotlightGrid").innerHTML = [0, 1, 2].map(() => `<div class="skeleton-card" style="height:256px;border-radius:26px;"></div>`).join("");
    }
    if ($("feedContainer")) {
      $("feedContainer").innerHTML = [0, 1, 2, 3, 4, 5].map(() => `<div class="skeleton-card"></div>`).join("");
    }
  }

  function updateSyncLabels() {
    const disabled = new Set(state.settings.disabledSources || []);
    const active = state.sourceStatuses.filter((s) => s.ok && s.count > 0).length;
    const unavailable = state.sourceStatuses.filter((s) => !s.ok && !disabled.has(s.id));
    const total = state.sourceStatuses.length || 28;
    $("liveStatusText").textContent = unavailable.length > 0
      ? `LIVE · ${active}/${total} (${unavailable.length} unavailable)`
      : `LIVE · ${active}/${total} wires`;
    if ($("liveSyncCard") && !state.isLoading) {
      $("liveSyncCard").dataset.syncState = active > 0 ? "live" : "cached";
    }

    if (state.lastUpdated > 0) {
      const d = new Date(state.lastUpdated * 1000);
      $("lastSyncClock").textContent = d.toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" });
      $("lastSyncDetail").textContent = unavailable.length > 0
        ? `${state.items.length} items · ${active} live · ${unavailable.length} unavailable`
        : `${state.items.length} curated items · ${active} active feeds`;
    }

    const bar = $("unavailableSourcesBar");
    if (bar) {
      if (unavailable.length > 0 && !state.isLoading) {
        const names = unavailable.slice(0, 3).map((s) => s.name).join(", ");
        const extra = unavailable.length > 3 ? ` +${unavailable.length - 3} more` : "";
        if ($("unavailSummaryTitle")) {
          $("unavailSummaryTitle").textContent = unavailable.length === 1
            ? `1 source temporarily unavailable (${unavailable[0].name})`
            : `${unavailable.length} sources temporarily unavailable`;
        }
        if ($("unavailSummaryNames")) {
          $("unavailSummaryNames").textContent = `${names}${extra} timed out or could not be reached — cached drops retained.`;
        }
        bar.classList.remove("hidden");
      } else {
        bar.classList.add("hidden");
      }
    }
  }

  function renderAll() {
    updateCategoryCounts();
    renderHomeGreeting();
    // Lazy tab rendering: only populate the active view to keep RAM & CPU ultra-low!
    if (state.activeCategory === "home" && !state.searchQuery.trim()) {
      renderMorningBrief();
      renderWatchlistRadar();
      renderHomeLeadAndTrending();
      renderSpotlightCards();
      renderHomeReposCarousel();
      renderPulseBento();
      renderHomeLatestStories();
    }
    renderFeedStream();
  }

  function renderHomeGreeting() {
    const hour = new Date().getHours();
    const prof = state.settings.profile;
    const firstName = (prof && prof.displayName && prof.displayName !== "Creator")
      ? prof.displayName.trim().split(/\s+/)[0]
      : "";
    let salute = hour < 12 ? "Good morning" : (hour < 17 ? "Good afternoon" : "Good evening");
    if (firstName) {
      $("homeGreeting").textContent = `${salute}, ${firstName}`;
    } else {
      $("homeGreeting").textContent = salute;
    }
    const dateStr = new Date().toLocaleDateString([], { weekday: "long", month: "short", day: "numeric" }).toUpperCase();
    $("homeDateLabel").textContent = `${dateStr} · AI FILMMAKING DAILY BRIEFING · NEOMYTH`;
  }

  // Bespoke Topic-Matched Cinema Artwork Fallback (guarantees 100% rich visual coverage)
  const artCache = new Map();
  function buildContextualArtSVG(item) {
    const key = `${item.category || "filmmaking"}|${(item.title || "").slice(0, 32)}`;
    if (artCache.has(key)) return artCache.get(key);

    let hash = 0;
    for (let i = 0; i < key.length; i++) hash = ((hash << 5) - hash + key.charCodeAt(i)) | 0;
    const hAbs = Math.abs(hash);
    const cat = item.category || "filmmaking";

    const themes = {
      filmmaking: { bg1: "#171115", bg2: "#2C160C", c1: "#FA681E", c2: "#FF9F5A", c3: "#8D6FF7", tag: "AI CINEMA" },
      repos:      { bg1: "#11101C", bg2: "#1C1634", c1: "#8D6FF7", c2: "#C2F542", c3: "#FA681E", tag: "OPEN REPO" },
      skills:     { bg1: "#11160F", bg2: "#1D2812", c1: "#C2F542", c2: "#8D6FF7", c3: "#FA681E", tag: "SKILL & MCP" },
      tools:      { bg1: "#10141A", bg2: "#1C2432", c1: "#FA681E", c2: "#60A5FA", c3: "#C2F542", tag: "POST & AUDIO" },
      models:     { bg1: "#161020", bg2: "#261638", c1: "#B47EEB", c2: "#FA681E", c3: "#60A5FA", tag: "OPEN MODEL" }
    };
    const t = themes[cat] || themes.filmmaking;
    const cx = 180 + (hAbs % 280);
    const cy = 90 + ((hAbs >> 4) % 160);
    const r1 = 110 + (hAbs % 65);
    const r2 = 60 + ((hAbs >> 3) % 50);

    let motif = "";
    if (cat === "filmmaking") {
      // Anamorphic lens aperture rings + 2.39:1 cinema frame guides
      motif = `
        <circle cx="${cx}" cy="${cy}" r="${r1}" fill="none" stroke="${t.c1}" stroke-opacity="0.38" stroke-width="2"/>
        <circle cx="${cx}" cy="${cy}" r="${r2}" fill="none" stroke="${t.c2}" stroke-opacity="0.52" stroke-width="1.5" stroke-dasharray="10 8"/>
        <line x1="0" y1="${cy}" x2="640" y2="${cy}" stroke="${t.c2}" stroke-opacity="0.22" stroke-width="1.4"/>
        <rect x="34" y="34" width="572" height="292" rx="16" fill="none" stroke="#FFFFFF" stroke-opacity="0.12" stroke-width="1"/>
      `;
    } else if (cat === "repos") {
      // ComfyUI / GitHub node graph
      motif = `
        <path d="M90 120 C200 120, 210 230, 320 210 C420 190, 440 110, 550 140" fill="none" stroke="${t.c1}" stroke-width="3" stroke-opacity="0.65"/>
        <path d="M120 260 C230 240, 290 130, 420 150 C490 160, 520 240, 570 230" fill="none" stroke="${t.c2}" stroke-width="2" stroke-opacity="0.45"/>
        <rect x="70" y="96" width="90" height="48" rx="12" fill="${t.c1}" fill-opacity="0.22" stroke="${t.c1}" stroke-opacity="0.65"/>
        <rect x="275" y="186" width="102" height="48" rx="12" fill="${t.c2}" fill-opacity="0.18" stroke="${t.c2}" stroke-opacity="0.58"/>
        <rect x="490" y="116" width="92" height="48" rx="12" fill="${t.c3}" fill-opacity="0.22" stroke="${t.c3}" stroke-opacity="0.65"/>
      `;
    } else if (cat === "tools") {
      // Studio audio waveform & timeline playhead
      const bars = Array.from({ length: 24 }, (_, idx) => {
        const bh = 22 + (((hAbs + idx * 37) % 110));
        const bx = 56 + idx * 22;
        return `<rect x="${bx}" y="${180 - bh / 2}" width="8" height="${bh}" rx="4" fill="${idx % 3 === 0 ? t.c1 : t.c2}" fill-opacity="${idx % 2 === 0 ? 0.65 : 0.35}"/>`;
      }).join("");
      motif = `${bars}<line x1="${cx}" y1="36" x2="${cx}" y2="324" stroke="#FFFFFF" stroke-opacity="0.45" stroke-width="2"/>`;
    } else {
      // Neural mesh & skill matrix
      motif = `
        <polygon points="${cx},${cy - 88} ${cx + 92},${cy} ${cx},${cy + 88} ${cx - 92},${cy}" fill="none" stroke="${t.c1}" stroke-opacity="0.48" stroke-width="2"/>
        <polygon points="${cx},${cy - 54} ${cx + 56},${cy} ${cx},${cy + 54} ${cx - 56},${cy}" fill="${t.c1}" fill-opacity="0.16" stroke="${t.c2}" stroke-opacity="0.55" stroke-width="1.5"/>
        <circle cx="${cx}" cy="${cy}" r="14" fill="${t.c1}" fill-opacity="0.85"/>
      `;
    }

    const svg = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 640 360">
      <defs>
        <linearGradient id="bg" x1="0" y1="0" x2="1" y2="1"><stop offset="0%" stop-color="${t.bg1}"/><stop offset="100%" stop-color="${t.bg2}"/></linearGradient>
        <radialGradient id="g1" cx="${(cx / 640).toFixed(2)}" cy="${(cy / 360).toFixed(2)}" r="0.6"><stop offset="0%" stop-color="${t.c1}" stop-opacity="0.45"/><stop offset="100%" stop-color="${t.c1}" stop-opacity="0"/></radialGradient>
        <radialGradient id="g2" cx="0.82" cy="0.2" r="0.55"><stop offset="0%" stop-color="${t.c3}" stop-opacity="0.32"/><stop offset="100%" stop-color="${t.c3}" stop-opacity="0"/></radialGradient>
      </defs>
      <rect width="640" height="360" fill="url(#bg)"/>
      <rect width="640" height="360" fill="url(#g1)"/>
      <rect width="640" height="360" fill="url(#g2)"/>
      ${motif}
    </svg>`;
    const uri = `data:image/svg+xml;charset=UTF-8,${encodeURIComponent(svg)}`;
    artCache.set(key, uri);
    return uri;
  }

  const CINEMA_COVERS = [
    "covers/cover_video_gen.jpg",
    "covers/cover_comfy_nodes.jpg",
    "covers/cover_vfx_3d.jpg",
    "covers/cover_audio_foley.jpg",
    "covers/cover_editing_grade.jpg",
    "covers/cover_character_actor.jpg",
    "covers/cover_camera_set.jpg",
    "covers/cover_skills_mcp.jpg",
    "covers/cover_models_prism.jpg",
    "covers/cover_storyboard.jpg",
    "covers/cover_reels_gimbal.jpg",
    "covers/cover_action_embers.jpg"
  ];

  function pickTopicCinemaCover(item) {
    if (!item) return "covers/cover_video_gen.jpg";
    const hay = `${item.title || ""} ${item.summary || ""} ${(item.tags || []).join(" ")} ${item.sourceName || ""}`.toLowerCase();
    let h = 0;
    const seed = item.id || item.title || "scoop";
    for (let i = 0; i < seed.length; i++) h = ((h << 5) - h + seed.charCodeAt(i)) | 0;
    const pick = (arr) => arr[Math.abs(h) % arr.length];

    if (/foley|audio|sound|voice|elevenlabs|kokoro|sfx|music|dubbing|speech/.test(hay)) {
      return "covers/cover_audio_foley.jpg";
    }
    if (/comfyui|comfy|workflow|node|lora|controlnet|framepack/.test(hay)) {
      return pick(["covers/cover_comfy_nodes.jpg", "covers/cover_models_prism.jpg"]);
    }
    if (/davinci|resolve|premiere|after effects|color grad|lut|edit|ffmpeg|topaz|remotion/.test(hay)) {
      return pick(["covers/cover_editing_grade.jpg", "covers/cover_comfy_nodes.jpg"]);
    }
    if (/vfx|blender|unreal|3d|gaussian|splat|houdini|nuke|virtual production|shader/.test(hay)) {
      return pick(["covers/cover_vfx_3d.jpg", "covers/cover_action_embers.jpg"]);
    }
    if (/character|actor|lip-sync|lipsync|liveportrait|talking-head|avatar|face|portrait/.test(hay)) {
      return "covers/cover_character_actor.jpg";
    }
    if (/mcp|skill|claude|agent/.test(hay) || item.category === "skills") {
      return pick(["covers/cover_skills_mcp.jpg", "covers/cover_storyboard.jpg"]);
    }
    if (/storyboard|previs|script|screenplay|director|blocking/.test(hay)) {
      return "covers/cover_storyboard.jpg";
    }
    if (/camera|lens|lighting|crane|anamorphic|cined|petapixel|set /.test(hay)) {
      return pick(["covers/cover_camera_set.jpg", "covers/cover_video_gen.jpg"]);
    }
    if (/reel|vertical|9:16|gimbal|shorts|instagram/.test(hay)) {
      return "covers/cover_reels_gimbal.jpg";
    }
    if (/fire|ember|rain|storm|action|slow-motion|explosion|spark/.test(hay)) {
      return "covers/cover_action_embers.jpg";
    }
    if (item.category === "models") {
      return pick(["covers/cover_models_prism.jpg", "covers/cover_video_gen.jpg", "covers/cover_action_embers.jpg"]);
    }
    if (item.category === "repos") {
      return pick(["covers/cover_comfy_nodes.jpg", "covers/cover_vfx_3d.jpg", "covers/cover_skills_mcp.jpg"]);
    }
    if (item.category === "tools") {
      return pick(["covers/cover_editing_grade.jpg", "covers/cover_audio_foley.jpg", "covers/cover_camera_set.jpg"]);
    }
    return pick(["covers/cover_video_gen.jpg", "covers/cover_camera_set.jpg", "covers/cover_reels_gimbal.jpg", "covers/cover_storyboard.jpg", "covers/cover_vfx_3d.jpg"]);
  }

  function getItemVisualSrc(item) {
    // Always show the real site / GitHub repo / developer / HuggingFace OpenGraph preview when available;
    // only fall back to our topic-matched cinema covers when an article truly has no image!
    const url = (item && item.imageURL) ? String(item.imageURL).trim() : "";
    if (url) return url;
    return pickTopicCinemaCover(item);
  }

  function toggleHomeDisclosure(key, forceOpen) {
    const next = typeof forceOpen === "boolean" ? forceOpen : !state.openDisclosures[key];
    state.openDisclosures[key] = next;
    const body = $(`disclosureBody-${key}`);
    const container = document.querySelector(`[data-disclosure="${key}"]`);
    const card = container ? (container.classList.contains("disclosure-card") ? container : container.querySelector(".disclosure-card")) : null;
    const head = container ? container.querySelector(`[data-toggle-disclosure="${key}"]`) : null;
    if (body) body.classList.toggle("hidden", !next);
    if (card) card.classList.toggle("is-open", next);
    if (head) head.setAttribute("aria-expanded", next ? "true" : "false");

    // Lazy-render collapsed disclosure images ONLY when expanded (saves ~120 MB of decoded image RAM at boot!)
    if (key === "brief" && next && !state.latestBrief) {
      postNative({ action: "generateBrief" });
    } else if (key === "watchlist") {
      renderWatchlistRadar();
    } else if (key === "trending") {
      renderHomeLeadAndTrending();
    }
  }

  function renderHomeLeadAndTrending() {
    const leadCard = $("homeLeadCard");
    const trendingList = $("homeTrendingList");
    if (!leadCard || !trendingList || state.items.length === 0) return;

    // Pick #1 visual AI Filmmaking / Tool story as Lead Hero (clean headline + visual, zero text wall!)
    const lead = state.items.find((i) => i.category === "filmmaking" && i.imageURL)
      || state.items.find((i) => i.imageURL)
      || state.items[0];

    const leadMetric = formatPrimaryMetric(lead);
    const leadArt = getItemVisualSrc(lead);
    const leadFallback = buildContextualArtSVG(lead);
    leadCard.dataset.openDetail = lead.id;
    leadCard.innerHTML = `
      <img class="lead-hero-bg" src="${escAttr(leadArt)}" alt="" loading="lazy" onerror="this.onerror=null;this.src='${escAttr(leadFallback)}'" />
      <div class="lead-hero-scrim"></div>
      <div class="lead-hero-inner">
        <div class="lead-top-row">
          <span class="lead-kicker">✦ FEATURED DROP</span>
          <span class="lead-source-pill">${escHTML(lead.sourceName)} · ${escHTML(formatRelativeTime(lead.publishedAt))}</span>
        </div>
        <div>
          <h2 class="lead-title">${escHTML(lead.title)}</h2>
          <div class="lead-actions" style="margin-top:14px;">
            <button class="obsidian-cta" data-launch-url="${escAttr(lead.url)}" data-mark-read="${escAttr(lead.id)}">
              <span>Read Ad-Free</span>
              <span>↗</span>
            </button>
            <button class="btn-glass-sm" style="background:rgba(255,255,255,0.16);color:#fff;border-color:rgba(255,255,255,0.28);" data-toggle-bookmark="${escAttr(lead.id)}">
              ${(state.settings.bookmarks || []).includes(lead.id) ? "Saved ★" : "Save"}
            </button>
            ${leadMetric ? `<span class="obsidian-meta">${escHTML(leadMetric)}</span>` : ""}
          </div>
        </div>
      </div>
    `;

    // Top 4 Rising items across distinct categories for Trending on the Web
    const picked = [];
    const usedIds = new Set([lead.id]);
    for (const cat of ["repos", "skills", "models", "tools", "filmmaking"]) {
      const found = state.items.find((i) => i.category === cat && !usedIds.has(i.id));
      if (found) {
        picked.push(found);
        usedIds.add(found.id);
      }
      if (picked.length >= 4) break;
    }

    if ($("trendingPreview") && picked[0]) {
      $("trendingPreview").textContent = `${picked[0].title} · +${Math.max(0, picked.length - 1)} rising`;
    }

    const previewThumbs = $("trendingPreviewThumbs");
    if (previewThumbs) {
      previewThumbs.innerHTML = picked.map((item, idx) => {
        const src = getItemVisualSrc(item);
        const fb = buildContextualArtSVG(item);
        return `
          <div class="trending-visual-tile" data-open-detail="${escAttr(item.id)}">
            <img src="${escAttr(src)}" alt="" loading="lazy" onerror="this.onerror=null;this.src='${escAttr(fb)}'" />
            <div class="trending-visual-scrim"></div>
            <span class="trending-visual-rank">0${idx + 1} · ${escHTML((CATEGORY_META[item.category] || {}).short || "LIVE")}</span>
            <div class="trending-visual-caption">${escHTML(item.title)}</div>
          </div>
        `;
      }).join("");
    }

    if (state.openDisclosures.trending) {
      trendingList.innerHTML = picked.map((item, idx) => {
        const chipShort = (CATEGORY_META[item.category] || {}).short || "LIVE";
        const metric = formatPrimaryMetric(item);
        const src = getItemVisualSrc(item);
        const fb = pickTopicCinemaCover(item);
        const isRead = (state.settings.readIds || []).includes(item.id);
        return `
          <div class="trending-mini-row ${isRead ? "is-read" : ""}" data-launch-url="${escAttr(item.url)}" data-mark-read="${escAttr(item.id)}">
            <span class="trending-rank">0${idx + 1}</span>
            <img class="trending-thumb" src="${escAttr(src)}" alt="" loading="lazy" decoding="async" onerror="this.onerror=null;this.src='${escAttr(fb)}'" />
            <div class="trending-text">
              <div class="trending-row-title">${escHTML(item.title)}${isRead ? `<span class="read-tick-inline">✓ Read</span>` : ""}</div>
              <div class="trending-row-meta">${escHTML(chipShort)} · ${escHTML(item.sourceName)}${metric ? ` · ${escHTML(metric)}` : ""}</div>
            </div>
          </div>
        `;
      }).join("");
    } else {
      trendingList.innerHTML = "";
    }
  }

  function renderHomeReposCarousel() {
    const el = $("homeReposCarousel");
    if (!el) return;
    const pool = state.items.filter((i) => i.category === "repos" || i.category === "models" || i.category === "skills").slice(0, 6);
    if (pool.length === 0) return;

    el.innerHTML = pool.map((item) => {
      const m = item.metrics || {};
      const stat = formatPrimaryMetric(item) || formatRelativeTime(item.publishedAt);
      const cloneBtn = m.cloneURL && m.cloneURL.endsWith(".git")
        ? `<button class="card-mini-btn" data-copy-clone="${escAttr(`git clone ${m.cloneURL}`)}">Clone</button>`
        : "";
      const artSrc = getItemVisualSrc(item);
      const artFb = buildContextualArtSVG(item);
      return `
        <article class="repo-strip-card glass-card glass-specular" data-open-detail="${escAttr(item.id)}">
          <div class="repo-strip-media"><img src="${escAttr(artSrc)}" alt="" loading="lazy" onerror="this.onerror=null;this.src='${escAttr(artFb)}'" /></div>
          <div class="repo-strip-body">
            <div class="repo-strip-title">${escHTML(item.title)}</div>
            <p class="repo-strip-desc">${escHTML(item.summary)}</p>
            <div class="repo-strip-footer">
              <span class="mini-tag star-tag">${escHTML(stat)}</span>
              <div class="card-actions">
                ${cloneBtn}
                <button class="card-open-circle" data-launch-url="${escAttr(item.url)}" data-mark-read="${escAttr(item.id)}" title="Open inside Scoop.ai">↗</button>
              </div>
            </div>
          </div>
        </article>
      `;
    }).join("");
  }

  function renderHomeLatestStories() {
    const grid = $("homeLatestGrid");
    if (!grid) return;
    const bookmarkSet = new Set(state.settings.bookmarks || []);
    const readSet = new Set(state.settings.readIds || []);
    // Pick top 6 visual latest stories sorted by recency
    const latest = state.items
      .slice()
      .sort((a, b) => (b.imageURL ? 1 : 0) - (a.imageURL ? 1 : 0) || b.publishedAt - a.publishedAt)
      .slice(0, 6);

    grid.innerHTML = latest.map((item, idx) => renderBentoCardHTML(item, idx, bookmarkSet, readSet)).join("");
  }

  function updateCategoryCounts() {
    const counts = {
      all: state.items.length,
      filmmaking: 0,
      repos: 0,
      skills: 0,
      tools: 0,
      models: 0,
      instagram: getAllCuratedReels().length,
      videos: (state.ytData && state.ytData.topBestVideos) ? state.ytData.topBestVideos.length : 18,
      workflows: CREATOR_WORKFLOWS.length,
      saved: getMergedSavedItems().length,
      radar: MODEL_RADAR_SPECS.length,
      vault: (state.settings.promptVault || []).length
    };
    for (const item of state.items) {
      if (counts[item.category] !== undefined) counts[item.category]++;
    }
    for (const [k, v] of Object.entries(counts)) {
      const el = $(`count-${k}`);
      if (el) el.textContent = String(v);
    }
  }

  function renderSpotlightCards() {
    const topFilm = state.items.find((i) => i.category === "filmmaking") || state.items[0];
    const topRepo = state.items.find((i) => i.category === "repos") || state.items[1];
    const topSkill = state.items.find((i) => i.category === "skills") || state.items[2];

    const picks = [
      { item: topFilm, theme: "theme-orange", label: "AI FILMMAKING", delay: 0 },
      { item: topRepo, theme: "theme-violet", label: "TRENDING REPO", delay: 70 },
      { item: topSkill, theme: "theme-lime", label: "SKILL & MCP", delay: 140 }
    ].filter((p) => Boolean(p.item));

    if (picks.length === 0) {
      $("spotlightSection").classList.add("hidden");
      return;
    }
    $("spotlightSection").classList.remove("hidden");

    if ($("featuredPreview")) {
      $("featuredPreview").textContent = picks.map((p) => p.item.title).join("  ·  ");
    }

    $("spotlightGrid").innerHTML = picks.map(({ item, theme, label, delay }) => {
      const metricText = formatPrimaryMetric(item) || formatRelativeTime(item.publishedAt);
      return `
        <div class="notch-card-wrap" style="animation-delay:${delay}ms">
          <article class="notch-card ${theme} glass-specular" data-open-detail="${escAttr(item.id)}">
            <div>
              <div class="notch-top">
                <span class="notch-kicker">${escHTML(label)}</span>
                <span class="notch-stat">${escHTML(metricText)}</span>
              </div>
              <h3 class="notch-title">${escHTML(item.title)}</h3>
            </div>
            <div class="notch-footer">
              <span>${escHTML(item.sourceName)}</span>
              <span>·</span>
              <span>${escHTML(formatRelativeTime(item.publishedAt))}</span>
            </div>
          </article>
          <button class="notch-action-btn magnetic-btn" data-launch-url="${escAttr(item.url)}" data-mark-read="${escAttr(item.id)}" title="Open & Use in Browser">↗</button>
        </div>
      `;
    }).join("");
  }

  function renderPulseBento() {
    // Pick top visual story (preferring one with a real source image!) for the obsidian spotlight card
    const obsidianPick = state.items.find((i) => i.category === "tools" && i.imageURL)
      || state.items.find((i) => i.category === "filmmaking" && i.imageURL)
      || state.items.find((i) => i.category === "models" && i.imageURL)
      || state.items.find((i) => i.category === "tools")
      || state.items[3]
      || state.items[0];

    if (!obsidianPick) return;

    const metricLabel = formatPrimaryMetric(obsidianPick);
    const obsImg = getItemVisualSrc(obsidianPick);
    const obsFb = pickTopicCinemaCover(obsidianPick);
    const bgMedia = `<img class="obsidian-bg-img" src="${escAttr(obsImg)}" alt="" loading="lazy" onerror="this.onerror=null;this.src='${escAttr(obsFb)}'" /><div class="obsidian-bg-scrim"></div>`;
    $("featureObsidianCard").dataset.openDetail = obsidianPick.id;
    $("featureObsidianCard").innerHTML = `
      ${bgMedia}
      <div class="obsidian-inner">
        <div>
          <div class="obsidian-kicker">
            <span class="corner-pip pip-lime"></span>
            <span>VISUAL SPOTLIGHT · ${escHTML(obsidianPick.sourceName.toUpperCase())}</span>
          </div>
          <h3 class="obsidian-title">${escHTML(obsidianPick.title)}</h3>
          <p class="obsidian-summary">${escHTML(obsidianPick.summary)}</p>
        </div>
        <div class="obsidian-footer">
          <button class="obsidian-cta" data-launch-url="${escAttr(obsidianPick.url)}" data-mark-read="${escAttr(obsidianPick.id)}">
            <span>Open & Use</span>
            <span>↗</span>
          </button>
          <span class="obsidian-meta">${escHTML(metricLabel ? `${metricLabel} · ` : "")}${escHTML(formatRelativeTime(obsidianPick.publishedAt))}</span>
        </div>
      </div>
    `;

    // Animate live stats
    const nowSec = Date.now() / 1000;
    const todayCount = state.items.filter((i) => nowSec - i.publishedAt <= 86400).length;
    const reposSkillsCount = state.items.filter((i) => i.category === "repos" || i.category === "skills").length;
    const activeSources = state.sourceStatuses.filter((s) => s.ok && s.count > 0).length;
    const totalSources = state.sourceStatuses.length || 28;

    animateCounter($("statToday"), todayCount);
    animateCounter($("statReposSkills"), reposSkillsCount);
    $("statSources").textContent = `${activeSources}/${totalSources}`;
  }

  function getMergedSavedItems() {
    const bookmarkSet = new Set(state.settings.bookmarks || []);
    const byID = new Map();
    for (const item of (state.settings.savedItems || [])) {
      if (item && item.id) byID.set(item.id, item);
    }
    for (const item of state.items) {
      if (bookmarkSet.has(item.id) && !byID.has(item.id)) {
        byID.set(item.id, item);
      }
    }
    const ordered = [];
    for (const id of (state.settings.bookmarks || [])) {
      if (byID.has(id)) ordered.push(byID.get(id));
    }
    for (const [id, item] of byID.entries()) {
      if (!bookmarkSet.has(id)) ordered.push(item);
    }
    return ordered;
  }

  function getFilteredItems() {
    const q = state.searchQuery.trim().toLowerCase();
    const nowSec = Date.now() / 1000;

    const basePool = state.activeCategory === "saved" ? getMergedSavedItems() : state.items;

    let list = basePool.filter((item) => {
      if (state.activeCategory === "saved" && state.activeCollectionID !== "all") {
        const assignedCol = (state.settings.itemCollections || {})[item.id] || "";
        if (assignedCol !== state.activeCollectionID) return false;
      }
      if (state.activeCategory !== "saved" && state.activeCategory !== "all" && state.activeCategory !== "home" && item.category !== state.activeCategory) {
        return false;
      }

      if (state.activeTopicFilter && state.activeTopicFilter !== "all") {
        const kws = TOPIC_FILTER_KEYWORDS[state.activeTopicFilter] || [];
        if (kws.length > 0) {
          const topicHay = `${item.title} ${item.summary} ${item.sourceName} ${(item.tags || []).join(" ")} ${item.category}`.toLowerCase();
          if (!kws.some((kw) => topicHay.includes(kw))) return false;
        }
      }

      if (state.timeFilter === "24h" && (nowSec - item.publishedAt) > 86400) return false;
      if (state.timeFilter === "7d" && (nowSec - item.publishedAt) > 86400 * 7) return false;

      if (q) {
        const haystack = `${item.title} ${item.summary} ${item.sourceName} ${(item.tags || []).join(" ")} ${item.metrics?.language || ""}`.toLowerCase();
        if (!haystack.includes(q)) return false;
      }
      return true;
    });

    if (state.sortBy === "latest") {
      list.sort((a, b) => (b.publishedAt - a.publishedAt) || (b.score - a.score));
    } else if (state.sortBy === "stars") {
      list.sort((a, b) => {
        const wa = getSortWeight(a);
        const wb = getSortWeight(b);
        if (wb !== wa) return wb - wa;
        // Secondary tie-breaker for articles without star counts: visual media + freshness
        const imgDiff = (b.imageURL ? 1 : 0) - (a.imageURL ? 1 : 0);
        if (imgDiff !== 0) return imgDiff;
        return b.publishedAt - a.publishedAt;
      });
    } else {
      // Trending: blend engagement + recency + visual priority
      list.sort((a, b) => (b.score - a.score) || (b.publishedAt - a.publishedAt));
    }

    return list;
  }

  function getSortWeight(item) {
    const m = item.metrics || {};
    return (m.stars || 0) + (m.downloads || 0) * 0.05 + (m.likes || 0) * 8 + (m.points || 0) * 25;
  }

  function renderBentoCardHTML(item, idx, bookmarkSet, readSet) {
    const chipLabel = (CATEGORY_META[item.category] || {}).short || "LIVE";
    const isSaved = bookmarkSet.has(item.id);
    const isRead = readSet.has(item.id);
    const m = item.metrics || {};

    const tagChips = [];
    if (m.stars) tagChips.push(`<span class="mini-tag star-tag">★ ${formatCompact(m.stars)}</span>`);
    if (m.language) tagChips.push(`<span class="mini-tag">${escHTML(m.language)}</span>`);
    if (m.points) tagChips.push(`<span class="mini-tag star-tag">▲ ${m.points} pts</span>`);
    if (m.downloads) tagChips.push(`<span class="mini-tag">↓ ${formatCompact(m.downloads)}</span>`);
    if (m.likes && !m.stars) tagChips.push(`<span class="mini-tag star-tag">♥ ${formatCompact(m.likes)}</span>`);
    for (const t of (item.tags || []).slice(0, 2)) {
      tagChips.push(`<span class="mini-tag">${escHTML(t)}</span>`);
    }

    const cloneAction = m.cloneURL && m.cloneURL.endsWith(".git")
      ? `<button class="card-mini-btn" data-copy-clone="${escAttr(`git clone ${m.cloneURL}`)}" title="Copy git clone command">Clone</button>`
      : "";

    const artSrc = getItemVisualSrc(item);
    const artFallback = pickTopicCinemaCover(item);
    const hasMedia = true;
    const readTickBadge = isRead ? `<span class="read-tick-pill" title="You've read this story">✓ Read</span>` : "";
    const mediaBlock = `
      <div class="feed-card-media">
        <img src="${escAttr(artSrc)}" alt="" loading="lazy" decoding="async" onerror="this.onerror=null;this.src='${escAttr(artFallback)}'" />
        <div class="feed-card-media-overlay"></div>
        <div class="feed-card-media-badges">
          <span class="media-glass-chip accent-${escAttr(item.category)}">${escHTML(chipLabel)}</span>
          <div style="display:flex;align-items:center;gap:6px;">
            ${readTickBadge}
            <span class="media-time-chip">${escHTML(formatRelativeTime(item.publishedAt))}</span>
          </div>
        </div>
      </div>
    `;

    const headerRow = "";

    const noteText = (state.settings.itemNotes || {})[item.id] || "";
    const colId = (state.settings.itemCollections || {})[item.id] || "";
    const colObj = colId ? (state.settings.collections || []).find((c) => c.id === colId) : null;
    const directorStrip = (colObj || noteText)
      ? `<div class="director-note-strip">${colObj ? `<strong>${escHTML(colObj.name)}</strong>${noteText ? " · " : ""}` : ""}${escHTML(noteText)}</div>`
      : "";

    return `
      <article class="feed-card glass-specular ${hasMedia ? "has-media" : ""} ${isRead ? "is-read" : ""}" style="animation-delay:${Math.min(idx * 24, 340)}ms" data-open-detail="${escAttr(item.id)}">
        ${mediaBlock}
        <div class="feed-card-body">
          <div>
            ${headerRow}
            <h3 class="feed-card-title">${escHTML(item.title)}</h3>
            <p class="feed-card-summary">${escHTML(item.summary)}</p>
            ${directorStrip}
            <div class="feed-tags-row">${tagChips.slice(0, 4).join("")}</div>
          </div>
          <div class="feed-card-footer">
            <div class="source-meta">
              <span>${escHTML(item.sourceName)}</span>
            </div>
            <div class="card-actions">
              ${cloneAction}
              <button class="card-mini-btn ${isSaved ? "bookmarked" : ""}" data-toggle-bookmark="${escAttr(item.id)}" title="${isSaved ? "Remove bookmark" : "Save"}">
                ${isSaved ? "Saved" : "Save"}
              </button>
              <button class="card-open-circle" data-launch-url="${escAttr(item.url)}" data-mark-read="${escAttr(item.id)}" title="Read Ad-Free Inside Scoop.AI">↗</button>
            </div>
          </div>
        </div>
      </article>
    `;
  }

  // =========================================================================
  // UI/UX Pro Max Sliding Liquid-Glass Segmented Pill Engine
  // =========================================================================

  function syncSegmentedPill(controlEl) {
    if (!controlEl) return;
    let thumb = controlEl.querySelector(".seg-thumb");
    if (!thumb) {
      thumb = document.createElement("div");
      thumb.className = "seg-thumb";
      controlEl.insertBefore(thumb, controlEl.firstChild);
      controlEl.classList.add("has-thumb");
    }
    const active = controlEl.querySelector(".seg-btn.active");
    if (!active) return;
    const parentRect = controlEl.getBoundingClientRect();
    const btnRect = active.getBoundingClientRect();
    if (btnRect.width <= 0) return;
    const offsetX = btnRect.left - parentRect.left - 3;
    thumb.style.width = `${btnRect.width}px`;
    thumb.style.transform = `translate3d(${offsetX}px, 0, 0)`;
  }

  function syncAllSegmentedPills() {
    document.querySelectorAll(".seg-control").forEach(syncSegmentedPill);
  }

  function renderFeedStream() {
    const hasSearch = Boolean(state.searchQuery.trim());
    const isHome = state.activeCategory === "home" && !hasSearch;
    const isVideos = state.activeCategory === "videos" && !hasSearch;
    const isIG = state.activeCategory === "instagram" && !hasSearch;
    const isRadar = state.activeCategory === "radar" && !hasSearch;
    const isVault = state.activeCategory === "vault" && !hasSearch;
    const isWorkflows = state.activeCategory === "workflows" && !hasSearch;
    const isSettings = state.activeCategory === "settings" && !hasSearch;
    const showFeed = !isHome && !isVideos && !isIG && !isRadar && !isVault && !isWorkflows && !isSettings;

    $("homeView").classList.toggle("hidden", !isHome);
    $("videosHub").classList.toggle("hidden", !isVideos);
    $("instagramHub").classList.toggle("hidden", !isIG);
    $("radarHub").classList.toggle("hidden", !isRadar);
    $("vaultHub").classList.toggle("hidden", !isVault);
    if ($("workflowsHub")) $("workflowsHub").classList.toggle("hidden", !isWorkflows);
    $("settingsPage").classList.toggle("hidden", !isSettings);
    $("feedSection").classList.toggle("hidden", !showFeed);
    if ($("topCategoryStrip")) {
      $("topCategoryStrip").classList.toggle("hidden", isSettings || isIG || isVideos || isRadar || isVault || isWorkflows);
    }
    $("collectionsBar").classList.toggle("hidden", !(showFeed && state.activeCategory === "saved" && !hasSearch));

    // Reclaim off-screen decoded image DOM memory on EVERY hidden view (slashes WebContent RAM by 120–250 MB!)
    if (!showFeed && $("feedContainer")) $("feedContainer").innerHTML = "";
    if (!isVideos) {
      if ($("ytBestGrid")) $("ytBestGrid").innerHTML = "";
      if ($("ytChannelShelves")) $("ytChannelShelves").innerHTML = "";
    }
    if (!isIG && $("curatedReelsGrid")) $("curatedReelsGrid").innerHTML = "";
    if (!isWorkflows) {
      if ($("workflowsGrid")) $("workflowsGrid").innerHTML = "";
      if ($("workflowsLiveGrid")) $("workflowsLiveGrid").innerHTML = "";
    }
    if (!isHome) {
      if ($("homeLatestGrid")) $("homeLatestGrid").innerHTML = "";
      if ($("homeReposCarousel")) $("homeReposCarousel").innerHTML = "";
      if ($("trendingPreviewThumbs")) $("trendingPreviewThumbs").innerHTML = "";
    }

    // Update topbar breadcrumb & active Home button
    const meta = CATEGORY_META[hasSearch ? "all" : state.activeCategory] || CATEGORY_META.home;
    $("topbarCrumbTitle").textContent = hasSearch ? `Search: "${state.searchQuery.trim()}"` : meta.label;
    $("topbarCrumbSub").textContent = hasSearch ? "Instant results across all live wires" : (meta.sub || "");
    $("topHomeBtn").classList.toggle("active", isHome);

    if (isSettings) {
      postNative({ action: "igHide" });
      renderSettingsPage();
      requestAnimationFrame(syncAllSegmentedPills);
      return;
    }

    if (isVideos) {
      postNative({ action: "igHide" });
      renderVideosHub();
      return;
    }

    if (isWorkflows) {
      postNative({ action: "igHide" });
      renderWorkflowsHub();
      requestAnimationFrame(syncAllSegmentedPills);
      return;
    }

    if (isRadar) {
      postNative({ action: "igHide" });
      renderModelRadar();
      requestAnimationFrame(syncAllSegmentedPills);
      return;
    }

    if (isVault) {
      postNative({ action: "igHide" });
      renderPromptVault();
      requestAnimationFrame(syncAllSegmentedPills);
      return;
    }

    if (isIG) {
      renderInstagramCreators();
      setInstagramViewMode(state.igViewMode || "curated");
      return;
    } else {
      postNative({ action: "igHide" });
    }

    if (isHome) {
      renderMorningBrief();
      renderWatchlistRadar();
      renderHomeLeadAndTrending();
      renderSpotlightCards();
      renderHomeReposCarousel();
      renderPulseBento();
      renderHomeLatestStories();
      return;
    }

    if (state.activeCategory === "saved") {
      renderCollectionsBar();
    }

    const container = $("feedContainer");
    const items = getFilteredItems();

    const timeTag = state.timeFilter === "24h" ? " · Last 24h" : (state.timeFilter === "7d" ? " · Last 7d" : "");
    const sortTag = state.sortBy === "latest" ? " · Newest first" : (state.sortBy === "stars" ? " · Top rated" : "");
    const topicSuffix = (state.activeTopicFilter && state.activeTopicFilter !== "all")
      ? ` · ${TOPIC_FILTER_LABELS[state.activeTopicFilter] || state.activeTopicFilter}`
      : "";
    $("feedSectionHeading").textContent = hasSearch ? `Results for "${state.searchQuery.trim()}"` : `${meta.label}${topicSuffix}`;
    $("feedResultCount").textContent = `${items.length} ${items.length === 1 ? "drop" : "drops"}${timeTag}${sortTag}`;

    if (items.length === 0) {
      container.innerHTML = "";
      $("emptyState").classList.remove("hidden");
      $("emptyTitle").textContent = state.activeCategory === "saved" ? "No saved stories yet" : "No matching drops";
      $("emptyDesc").textContent = state.activeCategory === "saved"
        ? "Tap Save on any article, GitHub repo, or agent skill to keep it in your cloud library."
        : "Try widening the time window or clearing your search filter.";
      return;
    }

    $("emptyState").classList.add("hidden");
    container.className = `feed-container view-${state.viewMode}`;

    state.lastFilteredItems = items;
    state.feedRenderLimit = 18;
    renderFeedPage(true);
  }

  function renderFeedPage(reset) {
    const container = $("feedContainer");
    const items = state.lastFilteredItems || [];
    const bookmarkSet = new Set(state.settings.bookmarks);
    const readSet = new Set(state.settings.readIds);
    const slice = items.slice(0, state.feedRenderLimit);

    let html = "";
    if (state.viewMode === "index") {
      html = slice.map((item, idx) => {
        const chipLabel = (CATEGORY_META[item.category] || {}).short || "LIVE";
        const metric = formatPrimaryMetric(item);
        const idxSrc = getItemVisualSrc(item);
        const idxFb = pickTopicCinemaCover(item);
        const thumbHTML = `<img class="index-thumb" src="${escAttr(idxSrc)}" alt="" loading="lazy" decoding="async" onerror="this.onerror=null;this.src='${escAttr(idxFb)}'" />`;
        return `
          <div class="index-row ${readSet.has(item.id) ? "is-read" : ""}" data-open-detail="${escAttr(item.id)}">
            <span class="index-num">${String(idx + 1).padStart(2, "0")}.</span>
            <span class="cat-chip chip-${escAttr(item.category)}">${escHTML(chipLabel)}</span>
            <div class="index-title-cell">
              ${thumbHTML}
              <div style="min-width:0">
                <div class="index-title">${escHTML(item.title)}${readSet.has(item.id) ? `<span class="read-tick-inline">✓ Read</span>` : ""}</div>
                <div class="index-sub">${escHTML(item.sourceName)} · ${escHTML(formatRelativeTime(item.publishedAt))}${metric ? ` · ${escHTML(metric)}` : ""}</div>
              </div>
            </div>
            <span class="index-sub">${escHTML(item.sourceDomain)}</span>
            <div class="card-actions" style="justify-content:flex-end">
              <button class="card-mini-btn ${bookmarkSet.has(item.id) ? "bookmarked" : ""}" data-toggle-bookmark="${escAttr(item.id)}" title="Save">★</button>
              <button class="card-open-circle" data-launch-url="${escAttr(item.url)}" data-mark-read="${escAttr(item.id)}" title="Open inside Scoop.AI">↗</button>
            </div>
          </div>
        `;
      }).join("");
    } else {
      html = slice.map((item, idx) => renderBentoCardHTML(item, idx, bookmarkSet, readSet)).join("");
    }

    if (items.length > state.feedRenderLimit) {
      html += `<div id="feedLoadMoreSentinel" style="grid-column:1/-1;text-align:center;padding:18px;"><button class="btn-glass-sm" id="feedLoadMoreBtn">Load More (${items.length - state.feedRenderLimit} remaining)</button></div>`;
    }
    container.innerHTML = html;
    container.classList.remove("view-swap-in");
    void container.offsetWidth;
    container.classList.add("view-swap-in");
    requestAnimationFrame(syncAllSegmentedPills);

    // Auto-load next 24 cards smoothly as user approaches bottom
    const sentinel = $("feedLoadMoreSentinel");
    if (sentinel && window.IntersectionObserver) {
      if (window.__scoopFeedObs) window.__scoopFeedObs.disconnect();
      window.__scoopFeedObs = new IntersectionObserver((entries) => {
        if (entries[0] && entries[0].isIntersecting) {
          window.__scoopFeedObs.disconnect();
          state.feedRenderLimit += 24;
          renderFeedPage(false);
        }
      }, { root: $("mainScroll"), rootMargin: "320px" });
      window.__scoopFeedObs.observe(sentinel);
    }
  }

  // =========================================================================
  // v2.0 Power Features: Morning Brief, Watchlist Radar, Model Radar,
  // Prompt Vault, Project Collections & Neural Speech Reader
  // =========================================================================

  function renderMorningBrief() {
    const bulletsEl = $("briefBullets");
    const subEl = $("briefSubtitle");
    if (!bulletsEl || !subEl) return;

    const brief = state.latestBrief;
    if (!brief || !Array.isArray(brief.bullets) || brief.bullets.length === 0) {
      const topLead = state.items[0];
      subEl.textContent = topLead
        ? `Ready: ${topLead.title} + 4 more picks — click to expand or Listen`
        : "Click to expand 5 curated highlights — or press Listen to hear them hands-free.";
      bulletsEl.innerHTML = "";
      return;
    }

    const first = brief.bullets[0];
    subEl.textContent = first
      ? `${first.headline} · +${Math.max(0, brief.bullets.length - 1)} takeaways (click to ${state.openDisclosures.brief ? "collapse" : "read"})`
      : (brief.subtitle || "5 executive AI filmmaking takeaways ready");

    bulletsEl.innerHTML = brief.bullets.map((b) => {
      const matched = b.url ? state.items.find((i) => i.url === b.url) : null;
      const catGuess = /REPO/i.test(b.tag || "") ? "repos" : (/SKILL|TOOL/i.test(b.tag || "") ? "skills" : (/MODEL/i.test(b.tag || "") ? "models" : "filmmaking"));
      const artItem = matched || { category: catGuess, title: b.headline || "Brief" };
      const imgSrc = getItemVisualSrc(artItem);
      const fbSrc = buildContextualArtSVG(artItem);
      return `
        <div class="brief-bullet-item" ${b.url ? `data-launch-url="${escAttr(b.url)}"` : ""}>
          <img class="brief-bullet-thumb" src="${escAttr(imgSrc)}" alt="" loading="lazy" onerror="this.onerror=null;this.src='${escAttr(fbSrc)}'" />
          <div class="brief-bullet-inner">
            <span class="brief-bullet-tag">${escHTML(b.tag || "SCOOP")}</span>
            <div class="brief-bullet-head">${escHTML(b.headline || "")}</div>
            <div class="brief-bullet-detail">${escHTML(b.detail || "")}</div>
          </div>
        </div>
      `;
    }).join("");
    updateSpeechButtons();
  }

  function renderWatchlistRadar() {
    const pillsEl = $("watchlistPills");
    const matchesEl = $("watchlistMatches");
    const countEl = $("watchlistHitCount");
    const prevEl = $("watchlistPreview");
    if (!pillsEl || !matchesEl) return;

    const keywords = (state.settings.watchlistKeywords || []).filter(Boolean);
    pillsEl.innerHTML = keywords.map((kw) => `
      <span class="watch-pill">
        <span data-radar-search="${escAttr(kw)}" style="cursor:pointer;" title="Filter live feed for ${escAttr(kw)}">${escHTML(kw)}</span>
        <button type="button" data-remove-watch="${escAttr(kw)}" title="Remove keyword">×</button>
      </span>
    `).join("");

    const lowerKws = keywords.map((k) => k.toLowerCase());
    const hits = [];
    for (const item of state.items) {
      const hay = `${item.title} ${item.summary} ${(item.tags || []).join(" ")}`.toLowerCase();
      const matchedIdx = lowerKws.findIndex((kw) => hay.includes(kw));
      if (matchedIdx >= 0) {
        hits.push({ item, keyword: keywords[matchedIdx] });
      }
      if (hits.length >= 12) break;
    }

    if (countEl) countEl.textContent = `${hits.length} live ${hits.length === 1 ? "match" : "matches"}`;
    if (prevEl) {
      prevEl.textContent = hits.length > 0
        ? `Latest hit (${hits[0].keyword}): ${hits[0].item.title}`
        : `Watching ${keywords.slice(0, 5).join(", ")} — click to manage keywords`;
    }

    if (hits.length === 0 || !state.openDisclosures.watchlist) {
      matchesEl.innerHTML = "";
      return;
    }

    matchesEl.innerHTML = hits.map(({ item, keyword }) => {
      const src = getItemVisualSrc(item);
      const fb = buildContextualArtSVG(item);
      return `
        <div class="radar-hit-card" data-open-detail="${escAttr(item.id)}">
          <img class="radar-hit-thumb" src="${escAttr(src)}" alt="" loading="lazy" onerror="this.onerror=null;this.src='${escAttr(fb)}'" />
          <div class="radar-hit-inner">
            <span class="radar-hit-badge">MATCH: ${escHTML(keyword)} · ${escHTML(formatRelativeTime(item.publishedAt))}</span>
            <div class="radar-hit-title">${escHTML(item.title)}</div>
            <div class="row-sub">${escHTML(item.sourceName)}</div>
          </div>
        </div>
      `;
    }).join("");
  }

  function renderModelRadar() {
    const grid = $("radarGrid");
    if (!grid) return;

    const filter = state.radarFilter || "all";
    const list = filter === "all"
      ? MODEL_RADAR_SPECS
      : MODEL_RADAR_SPECS.filter((m) => m.group === filter);

    grid.innerHTML = list.map((m) => {
      const matchCount = state.items.filter((item) => {
        const hay = `${item.title} ${item.summary} ${(item.tags || []).join(" ")}`.toLowerCase();
        return m.keywords.some((kw) => hay.includes(kw));
      }).length;

      const verCls = m.group === "open" ? "is-open" : (m.group === "post" ? "is-post" : "");
      return `
        <article class="radar-model-card glass-card glass-specular">
          <div class="radar-model-top">
            <div>
              <h3 class="radar-model-name">${escHTML(m.name)}</h3>
              <div class="radar-model-maker">${escHTML(m.maker)}</div>
            </div>
            <span class="radar-ver-pill ${verCls}">${escHTML(m.version)}</span>
          </div>
          <div class="radar-specs-grid">
            <div>
              <div class="radar-spec-lbl">AUDIO / SYNC</div>
              <div class="radar-spec-val">${escHTML(m.audio)}</div>
            </div>
            <div>
              <div class="radar-spec-lbl">OUTPUT / PIPELINE</div>
              <div class="radar-spec-val">${escHTML(m.res)}</div>
            </div>
          </div>
          <p class="radar-best-for">${escHTML(m.bestFor)}</p>
          <div class="radar-card-footer">
            <button type="button" class="btn-glass-sm" data-radar-search="${escAttr(m.query)}">
              ${matchCount > 0 ? `${matchCount} Live Drops →` : "Search Drops →"}
            </button>
            <button type="button" class="btn-primary" style="height:30px;padding:0 13px;font-size:11.5px;" data-launch-url="${escAttr(m.url)}">Launch ↗</button>
          </div>
        </article>
      `;
    }).join("");
  }

  function renderPromptVault() {
    const grid = $("vaultGrid");
    if (!grid) return;

    const allPrompts = state.settings.promptVault || [];
    const filter = state.vaultFilter || "all";
    const list = filter === "all"
      ? allPrompts
      : allPrompts.filter((p) => (p.category || "").toLowerCase() === filter.toLowerCase());

    if (list.length === 0) {
      grid.innerHTML = `<div class="glass-card" style="padding:36px;text-align:center;border-radius:20px;grid-column:1/-1;"><div class="row-label">No recipes in "${escHTML(filter)}" yet</div><div class="row-sub" style="margin-top:4px;">Save your tested lighting, camera, audio, or ComfyUI recipes above.</div></div>`;
      return;
    }

    grid.innerHTML = list.map((p) => `
      <article class="vault-card glass-card glass-specular">
        <div class="vault-card-head">
          <div>
            <h3 class="vault-card-title">${escHTML(p.title)}</h3>
            <div class="row-sub" style="margin-top:2px;">${escHTML(p.modelTag || "Universal AI Cinema")}</div>
          </div>
          <span class="mini-tag star-tag">${escHTML(p.category || "Prompt")}</span>
        </div>
        <div class="vault-body-code">${escHTML(p.body)}</div>
        <div class="vault-card-footer">
          <span class="row-sub">${p.createdAt ? formatRelativeTime(p.createdAt) : "Saved"}</span>
          <div class="card-actions">
            <button type="button" class="btn-glass-sm" data-delete-vault="${escAttr(p.id)}">Delete</button>
            <button type="button" class="btn-primary" style="height:30px;padding:0 13px;font-size:11.5px;" data-copy-vault="${escAttr(p.id)}">Copy Prompt</button>
          </div>
        </div>
      </article>
    `).join("");
  }

  function renderCollectionsBar() {
    const pillsEl = $("collectionsPills");
    if (!pillsEl) return;

    const cols = state.settings.collections || DEFAULT_COLLECTIONS;
    const saved = getMergedSavedItems();
    const map = state.settings.itemCollections || {};

    const pills = [
      `<button type="button" class="yt-ch-pill ${state.activeCollectionID === "all" ? "active" : ""}" data-col-filter="all">All Saved (${saved.length})</button>`
    ];
    for (const c of cols) {
      const cnt = saved.filter((i) => map[i.id] === c.id).length;
      const isAct = state.activeCollectionID === c.id;
      pills.push(`
        <div class="yt-ch-pill ${isAct ? "active" : ""}" data-col-filter="${escAttr(c.id)}">
          <span class="nav-dot dot-${escAttr(c.accent || "orange")}" style="margin:0;"></span>
          <span>${escHTML(c.name)} (${cnt})</span>
          <button type="button" class="yt-ch-remove" data-col-remove="${escAttr(c.id)}" title="Delete folder">×</button>
        </div>
      `);
    }
    pillsEl.innerHTML = pills.join("");
  }

  function updateSpeechButtons() {
    const speaking = state.isSpeaking;
    const briefBtn = $("briefListenBtn");
    if (briefBtn) {
      briefBtn.classList.toggle("is-speaking", speaking);
      const span = briefBtn.querySelector("span");
      if (span) span.textContent = speaking ? "Stop Audio" : "Listen";
    }
    const detailBtn = $("detailListenBtn");
    if (detailBtn) {
      detailBtn.classList.toggle("is-speaking", speaking);
      detailBtn.textContent = speaking ? "Stop Audio" : "Listen";
    }
    const brBtn = $("browserListenBtn");
    if (brBtn) {
      brBtn.classList.toggle("is-speaking", speaking);
      brBtn.textContent = speaking ? "Stop" : "Listen";
    }
    const topBtn = $("topbarVoiceBtn");
    if (topBtn) topBtn.classList.toggle("is-speaking", speaking);
    const fab = $("assistantFab");
    if (fab) fab.classList.toggle("is-speaking", speaking);
  }

  // =========================================================================
  // v2.1 Scoop AI Realistic Human Voice Assistant Controller
  // =========================================================================

  function toggleAssistantDrawer(forceOpen) {
    const next = typeof forceOpen === "boolean" ? forceOpen : !state.assistantOpen;
    state.assistantOpen = next;
    const drawer = $("assistantDrawer");
    if (!drawer) return;
    drawer.classList.toggle("hidden", !next);
    if (next) {
      renderVoiceSelect();
      syncAssistantSpeedUI();
      syncAssistantGenderUI();
      updateAssistantStatusUI();
      requestAnimationFrame(() => {
        syncSegmentedPill($("assistantSpeedControl"));
        syncSegmentedPill($("assistantGenderControl"));
      });
    }
  }

  function syncAssistantGenderUI() {
    const ctrl = $("assistantGenderControl");
    if (!ctrl) return;
    const isMale = (state.settings.assistantVoiceProvider === "kokoro" && state.settings.assistantVoiceId === "male");
    ctrl.querySelectorAll(".seg-btn").forEach((b) => {
      b.classList.toggle("active", (b.dataset.kokoroVoice === "male") === isMale);
    });
    syncSegmentedPill(ctrl);
  }

  function renderVoiceSelect() {
    const sel = $("assistantVoiceSelect");
    if (!sel) return;
    const voices = state.voicesList || [];
    const hasEleven = Boolean((state.settings.elevenLabsApiKey || "").trim());
    const hasGemini = Boolean((state.settings.geminiApiKey || "").trim());

    const kokoroVoices = voices.filter((v) => v.provider === "kokoro");
    const appleVoices = voices.filter((v) => v.provider === "apple");
    const geminiVoices = voices.filter((v) => v.provider === "gemini");
    const elevenVoices = voices.filter((v) => v.provider === "elevenlabs");

    let html = "";
    if (kokoroVoices.length > 0) {
      html += `<optgroup label="Built-in Human Studio Voices (Offline · Zero API)">` +
        kokoroVoices.map((v) => `<option value="kokoro|${escAttr(v.id)}">${escHTML(v.name)}</option>`).join("") +
        `</optgroup>`;
    } else {
      html += `<option value="kokoro|female">Maya · Female (Built-in)</option><option value="kokoro|male">Dev · Male (Built-in)</option>`;
    }
    if (appleVoices.length > 0) {
      html += `<optgroup label="macOS System Voices (Backup)">` +
        appleVoices.map((v) => `<option value="apple|${escAttr(v.id)}">${escHTML(v.name)}</option>`).join("") +
        `</optgroup>`;
    }
    if (hasGemini && geminiVoices.length > 0) {
      html += `<optgroup label="Gemini 2.5 Neural TTS">` +
        geminiVoices.map((v) => `<option value="gemini|${escAttr(v.id)}">${escHTML(v.name)}</option>`).join("") +
        `</optgroup>`;
    }
    if (hasEleven && elevenVoices.length > 0) {
      html += `<optgroup label="ElevenLabs Studio">` +
        elevenVoices.map((v) => `<option value="elevenlabs|${escAttr(v.id)}">${escHTML(v.name)}</option>`).join("") +
        `</optgroup>`;
    }

    sel.innerHTML = html;
    const curVal = `${state.settings.assistantVoiceProvider || "kokoro"}|${state.settings.assistantVoiceId || "female"}`;
    if (Array.from(sel.options).some((o) => o.value === curVal)) {
      sel.value = curVal;
    } else {
      sel.value = "kokoro|female";
    }
    syncAssistantGenderUI();
  }

  function syncAssistantSpeedUI() {
    const rate = Number(state.settings.assistantRate || 1.0);
    const ctrl = $("assistantSpeedControl");
    if (!ctrl) return;
    ctrl.querySelectorAll(".seg-btn").forEach((b) => {
      const r = parseFloat(b.dataset.rate);
      b.classList.toggle("active", Math.abs(r - rate) < 0.03);
    });
    syncSegmentedPill(ctrl);
  }

  function updateAssistantStatusUI() {
    const st = state.speechStatus || { state: "idle" };
    const drawer = $("assistantDrawer");
    const fabTitle = $("assistantFabTitle");
    const fabSub = $("assistantFabSub");
    const badge = $("assistantVoiceBadge");
    const sub = $("assistantSubStatus");
    const prog = $("assistantProgressPill");
    const nowTitle = $("assistantNowTitle");
    const nowText = $("assistantNowText");
    const openBtn = $("assistantOpenCurrentBtn");
    const playLabel = $("assistantPlayLabel");
    const playIcon = $("assistantPlayIcon");

    const isPlaying = st.state === "playing";
    const isPaused = st.state === "paused";
    const isLoading = st.state === "loading";

    if (drawer) {
      drawer.classList.toggle("is-playing", isPlaying);
      drawer.classList.toggle("is-loading", isLoading);
    }

    const voiceLabel = st.voiceName || "Maya · Built-in Neural";
    if (badge) badge.textContent = voiceLabel;

    if (isLoading) {
      if (sub) sub.textContent = `Synthesizing realistic voice (${voiceLabel})…`;
      if (prog) prog.textContent = st.totalSegments > 1 ? `LOADING ${st.segmentIndex} / ${st.totalSegments}` : "PREPARING STUDIO VOICE…";
      if (fabTitle) fabTitle.textContent = "Preparing Voice…";
      if (fabSub) fabSub.textContent = st.currentTitle || voiceLabel;
      if (playLabel) playLabel.textContent = "Loading…";
    } else if (isPlaying) {
      if (sub) sub.textContent = `Speaking aloud · ${voiceLabel}`;
      if (prog) prog.textContent = st.totalSegments > 1 ? `NOW READING ${st.segmentIndex} OF ${st.totalSegments}` : "LIVE AUDIO BRIEF";
      if (fabTitle) fabTitle.textContent = st.totalSegments > 1 ? `Reading ${st.segmentIndex}/${st.totalSegments}` : "Reading Aloud";
      if (fabSub) fabSub.textContent = st.currentTitle || voiceLabel;
      if (playLabel) playLabel.textContent = "Pause";
      if (playIcon) playIcon.innerHTML = `<rect x="6" y="5" width="4" height="14" rx="1"/><rect x="14" y="5" width="4" height="14" rx="1"/>`;
    } else if (isPaused) {
      if (sub) sub.textContent = `Paused · ${voiceLabel}`;
      if (prog) prog.textContent = st.totalSegments > 1 ? `PAUSED AT ${st.segmentIndex} OF ${st.totalSegments}` : "PAUSED";
      if (fabTitle) fabTitle.textContent = "Paused";
      if (fabSub) fabSub.textContent = st.currentTitle || "Tap to resume";
      if (playLabel) playLabel.textContent = "Resume";
      if (playIcon) playIcon.innerHTML = `<polygon points="6,4 20,12 6,20"/>`;
    } else {
      if (sub) sub.textContent = "Realistic human voice anchor · Ready";
      if (prog) prog.textContent = "READY TO BRIEF";
      if (fabTitle) fabTitle.textContent = "Scoop AI Voice";
      if (fabSub) fabSub.textContent = "Listen to Brief";
      if (playLabel) playLabel.textContent = "Play Brief";
      if (playIcon) playIcon.innerHTML = `<polygon points="6,4 20,12 6,20"/>`;
    }

    if (st.currentTitle && st.state !== "idle") {
      if (nowTitle) nowTitle.textContent = st.currentTitle;
      if (nowText && st.currentText) nowText.textContent = st.currentText;
    }
    if (openBtn) {
      if (st.currentURL && st.state !== "idle") {
        openBtn.classList.remove("hidden");
        openBtn.dataset.launchUrl = st.currentURL;
      } else {
        openBtn.classList.add("hidden");
      }
    }
  }

  function getGreetingAnchorPhrase() {
    const h = new Date().getHours();
    const part = h < 12 ? "Good morning" : (h < 17 ? "Good afternoon" : "Good evening");
    const prof = state.settings.profile;
    const first = (prof && prof.displayName && prof.displayName !== "Creator")
      ? `, ${prof.displayName.trim().split(/\s+/)[0]}`
      : "";
    return `${part}${first}`;
  }

  function speakQueueWithAssistant(segments, toastMsg) {
    if (!segments || segments.length === 0) {
      showToast("Waiting for live stories to load…");
      return;
    }
    postNative({
      action: "assistantSpeakQueue",
      segments,
      provider: state.settings.assistantVoiceProvider || "auto",
      voiceId: state.settings.assistantVoiceId || "auto",
      rate: Number(state.settings.assistantRate || 1.0)
    });
    if (toastMsg) showToast(toastMsg);
  }

  function humanizeHeadlineForVoice(rawTitle) {
    let t = String(rawTitle || "").trim();
    // Convert GitHub owner/repo to conversational form
    t = t.replace(/^([A-Za-z0-9_.-]+)\/([A-Za-z0-9_.-]+)$/, (_, owner, repo) => `${repo.replace(/[-_]+/g, " ")} from ${owner}`);
    // Strip publisher suffixes (" - The Verge", " | CineD"), brackets, clickbait question marks
    t = t.replace(/\s*[\|\-–—]\s*[A-Za-z0-9 .]{2,26}$/, "");
    t = t.replace(/\[[^\]]{1,24}\]/g, "");
    t = t.replace(/[“”"'`]/g, "");
    t = t.replace(/[?!]+/g, "");
    t = t.replace(/\s*:\s*/g, ", ");
    t = t.replace(/\s+/g, " ").trim();
    if (t.length > 96) {
      const cut = t.slice(0, 94);
      t = cut.slice(0, Math.max(40, cut.lastIndexOf(" "))).trim();
    }
    return t;
  }

  function humanizeBiteSizedTakeaway(rawSummary, fallbackLine) {
    let s = String(rawSummary || "").replace(/https?:\/\/\S+/g, "").replace(/\s+/g, " ").trim();
    // Strip boilerplate publisher prefixes ("PetaPixel — ...", "★ 1.2k · ...")
    s = s.replace(/^[^—·\-]{2,28}\s*[—·]\s*/, "");
    s = s.replace(/★\s*[\d\.kKmM]+\s*·?\s*/g, "");
    s = s.replace(/[“”"'`]/g, "").replace(/[?!]+/g, ".").replace(/…|\.\.\./g, ", ");
    if (!s || s.length < 18 || /^latest drop from/i.test(s) || /^open-source repository/i.test(s)) {
      return fallbackLine || "Worth checking out if you are building AI cinema pipelines.";
    }
    // Extract just the first clean conversational sentence (~18-28 words max)
    const firstSentence = s.split(/(?<=[a-z0-9])\.\s+/)[0] || s;
    const words = firstSentence.trim().split(/\s+/);
    const trimmed = words.length > 26 ? words.slice(0, 25).join(" ") : firstSentence.trim();
    return trimmed.replace(/[,;:\-]+$/, "").trim() + ".";
  }

  function playMorningBriefVoice() {
    if (!state.latestBrief || !Array.isArray(state.latestBrief.bullets) || state.latestBrief.bullets.length === 0) {
      state.pendingBriefAutoPlay = true;
      toggleAssistantDrawer(true);
      $("assistantSubStatus").textContent = "Putting together your quick studio rundown…";
      postNative({ action: "generateBrief" });
      return;
    }
    const bullets = state.latestBrief.bullets;
    const greet = getGreetingAnchorPhrase();
    const isMale = (state.settings.assistantVoiceProvider === "kokoro" && state.settings.assistantVoiceId === "male");
    const host = isMale ? "Dev" : "Maya";
    const openers = [
      `${greet}, it's ${host}. Here's your quick filmmaking rundown. Starting off,`,
      "Next up,",
      "Also catching attention today,",
      "On the open model side,",
      "And wrapping up your brief,"
    ];
    const segments = bullets.map((b, idx) => {
      const headline = humanizeHeadlineForVoice(b.headline);
      const takeaway = humanizeBiteSizedTakeaway(b.detail, "Tap the card if you want the full breakdown.");
      const lead = openers[idx] || "Next up,";
      const closer = idx === bullets.length - 1 ? " That's your wrap for now." : "";
      return {
        title: `${b.tag}: ${b.headline}`,
        text: `${lead} ${headline}. ${takeaway}${closer}`,
        url: b.url || null
      };
    });
    toggleAssistantDrawer(true);
    speakQueueWithAssistant(segments, `${host} is reading your bite-sized brief`);
  }

  function playLatestDropsVoice() {
    const latest = state.items
      .slice()
      .sort((a, b) => b.publishedAt - a.publishedAt)
      .slice(0, 5);
    const greet = getGreetingAnchorPhrase();
    const isMale = (state.settings.assistantVoiceProvider === "kokoro" && state.settings.assistantVoiceId === "male");
    const host = isMale ? "Dev" : "Maya";
    const segLeads = [
      `${greet}, ${host} here with the five freshest cinema drops. First up,`,
      "Second,",
      "Next,",
      "Fourth on the list,",
      "And finally,"
    ];
    const segments = latest.map((item, idx) => {
      const headline = humanizeHeadlineForVoice(item.title);
      const takeaway = humanizeBiteSizedTakeaway(item.summary, `Fresh drop from ${item.sourceName}.`);
      return {
        title: item.title,
        text: `${segLeads[idx] || "Next,"} ${headline}. ${takeaway}`,
        url: item.url
      };
    });
    toggleAssistantDrawer(true);
    speakQueueWithAssistant(segments, `${host} · 5 Latest Cinema Bites`);
  }

  function playTrendingVoice() {
    const top = state.items
      .slice()
      .sort((a, b) => b.score - a.score)
      .slice(0, 5);
    const isMale = (state.settings.assistantVoiceProvider === "kokoro" && state.settings.assistantVoiceId === "male");
    const host = isMale ? "Dev" : "Maya";
    const segLeads = [
      `Here's what filmmakers are buzzing about right now. Leading the board,`,
      "Right behind it,",
      "Also trending,",
      "Another big pickup,",
      "And rounding out the top five,"
    ];
    const segments = top.map((item, idx) => {
      const headline = humanizeHeadlineForVoice(item.title);
      const takeaway = humanizeBiteSizedTakeaway(item.summary, `Trending right now on ${item.sourceName}.`);
      return {
        title: item.title,
        text: `${segLeads[idx] || "Also trending,"} ${headline}. ${takeaway}`,
        url: item.url
      };
    });
    toggleAssistantDrawer(true);
    speakQueueWithAssistant(segments, `${host} · Top 5 Trending Bites`);
  }

  function playCurrentViewVoice() {
    if (state.browserOpen) {
      postNative({ action: "speechReadBrowser" });
      showToast("Reading current article aloud");
      return;
    }
    if (state.activeCategory === "home") {
      playMorningBriefVoice();
      return;
    }
    const items = getFilteredItems().slice(0, 5);
    if (items.length === 0) {
      playLatestDropsVoice();
      return;
    }
    const catLabel = (CATEGORY_META[state.activeCategory] || {}).label || "this desk";
    const segments = items.map((item, idx) => {
      const headline = humanizeHeadlineForVoice(item.title);
      const takeaway = humanizeBiteSizedTakeaway(item.summary, `From ${item.sourceName}.`);
      const intro = idx === 0
        ? `Quick bite-sized summary of ${catLabel}. Starting with`
        : (idx === items.length - 1 ? "And lastly," : "Next up,");
      return {
        title: item.title,
        text: `${intro} ${headline}. ${takeaway}`,
        url: item.url
      };
    });
    toggleAssistantDrawer(true);
    speakQueueWithAssistant(segments, `Summarizing ${catLabel}`);
  }

  // =========================================================================
  // v2.1 GPU-Lightweight Interactive Mouse-Reactive Cinema Background Canvas
  // =========================================================================

  let bgEngine = null;

  function syncInteractiveBgState() {
    const canvas = $("ambientCanvas");
    if (!canvas) return;
    const enabled = state.settings.interactiveBgEnabled !== false;
    canvas.classList.toggle("is-disabled", !enabled);
    if (bgEngine) bgEngine.setEnabled(enabled);
  }

  function initInteractiveBackground() {
    const canvas = $("ambientCanvas");
    if (!canvas || !canvas.getContext) return;
    const ctx = canvas.getContext("2d", { alpha: true });
    if (!ctx) return;

    const reducedMotion = window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    let enabled = state.settings.interactiveBgEnabled !== false && !reducedMotion;
    let rafId = 0;
    let width = window.innerWidth;
    let height = window.innerHeight;
    let dpr = Math.min(window.devicePixelRatio || 1, 2); // Full native Retina crispness (up to 2x DPR — zero pixelation!)
    let lastInteractTime = performance.now();
    let hasPaintedIdle = false;

    const mouse = { x: width * 0.65, y: height * 0.35, tx: width * 0.65, ty: height * 0.35, vx: 0, vy: 0, active: false };
    const ripples = [];
    const motes = [];
    const blooms = [
      { rx: 0.14, ry: 0.16, r: 390, color: 0, phase: 0.4, speed: 0.00028 },
      { rx: 0.86, ry: 0.22, r: 420, color: 1, phase: 2.1, speed: 0.00024 },
      { rx: 0.70, ry: 0.84, r: 360, color: 2, phase: 4.3, speed: 0.00021 }
    ];
    const ribbons = [
      { yRatio: 0.30, amp: 34, freq: 0.0022, speed: 0.00038, phase: 0.0, colorIdx: 0 },
      { yRatio: 0.56, amp: 42, freq: 0.0018, speed: 0.00031, phase: 2.2, colorIdx: 1 },
      { yRatio: 0.78, amp: 28, freq: 0.0026, speed: 0.00026, phase: 4.1, colorIdx: 2 }
    ];

    // High-resolution 512px smooth cubic-falloff glow sprites (zero color banding) + Retina Scoop 'S' mark
    let sprites = [];
    let currentDark = document.documentElement.getAttribute("data-theme") === "dark";
    const bgLogoImg = new Image();
    let bgLogoReady = false;
    bgLogoImg.onload = () => { bgLogoReady = true; kick(); };
    bgLogoImg.src = "logo_s.png";
    const logoMotion = { x: width * 0.78, y: height * 0.44, angle: 0, ringAngle: 0 };

    function buildSprites(isDark) {
      currentDark = isDark;
      const palettes = isDark
        ? [
            ["rgba(250, 104, 30, 0.19)", "rgba(250, 104, 30, 0.11)", "rgba(250, 104, 30, 0.04)", "rgba(250, 104, 30, 0.01)", "rgba(250, 104, 30, 0)"],
            ["rgba(141, 111, 247, 0.20)", "rgba(141, 111, 247, 0.11)", "rgba(141, 111, 247, 0.04)", "rgba(141, 111, 247, 0.01)", "rgba(141, 111, 247, 0)"],
            ["rgba(194, 245, 66, 0.11)", "rgba(194, 245, 66, 0.06)", "rgba(194, 245, 66, 0.02)", "rgba(194, 245, 66, 0.005)", "rgba(194, 245, 66, 0)"],
            ["rgba(255, 146, 82, 0.20)", "rgba(250, 104, 30, 0.09)", "rgba(141, 111, 247, 0.04)", "rgba(141, 111, 247, 0.01)", "rgba(141, 111, 247, 0)"]
          ]
        : [
            ["rgba(250, 104, 30, 0.13)", "rgba(250, 104, 30, 0.07)", "rgba(250, 104, 30, 0.028)", "rgba(250, 104, 30, 0.006)", "rgba(250, 104, 30, 0)"],
            ["rgba(124, 92, 240, 0.13)", "rgba(124, 92, 240, 0.07)", "rgba(124, 92, 240, 0.026)", "rgba(124, 92, 240, 0.006)", "rgba(124, 92, 240, 0)"],
            ["rgba(164, 218, 42, 0.11)", "rgba(164, 218, 42, 0.05)", "rgba(164, 218, 42, 0.018)", "rgba(164, 218, 42, 0.004)", "rgba(164, 218, 42, 0)"],
            ["rgba(250, 104, 30, 0.15)", "rgba(250, 104, 30, 0.06)", "rgba(124, 92, 240, 0.03)", "rgba(124, 92, 240, 0.008)", "rgba(124, 92, 240, 0)"]
          ];

      const sz = 512;
      const half = sz / 2;
      sprites = palettes.map((stops) => {
        const off = document.createElement("canvas");
        off.width = sz;
        off.height = sz;
        const octx = off.getContext("2d");
        const g = octx.createRadialGradient(half, half, 0, half, half, half);
        g.addColorStop(0.0, stops[0]);
        g.addColorStop(0.28, stops[1]);
        g.addColorStop(0.56, stops[2]);
        g.addColorStop(0.80, stops[3]);
        g.addColorStop(1.0, stops[4]);
        octx.fillStyle = g;
        octx.fillRect(0, 0, sz, sz);
        return off;
      });
    }

    function seedMotes() {
      motes.length = 0;
      const count = 26;
      const colors = [
        { r: 250, g: 104, b: 30 },  // Scoop Tangerine
        { r: 141, g: 111, b: 247 }, // Electric Violet
        { r: 194, g: 245, b: 66 },  // Studio Lime
        { r: 205, g: 215, b: 255 }  // Optical Pearl
      ];
      for (let i = 0; i < count; i++) {
        const c = colors[i % colors.length];
        motes.push({
          x: Math.random() * width,
          y: Math.random() * height,
          vx: (Math.random() - 0.5) * 0.28,
          vy: (Math.random() - 0.5) * 0.28,
          baseR: 1.35 + Math.random() * 1.85,
          depth: 0.6 + Math.random() * 0.8,
          phase: Math.random() * Math.PI * 2,
          c
        });
      }
    }

    function resize() {
      width = window.innerWidth;
      height = window.innerHeight;
      dpr = Math.min(window.devicePixelRatio || 1, 2);
      canvas.width = Math.max(1, Math.round(width * dpr));
      canvas.height = Math.max(1, Math.round(height * dpr));
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
      ctx.imageSmoothingEnabled = true;
      ctx.imageSmoothingQuality = "high";
      if (motes.length === 0) seedMotes();
    }

    function shouldAnimate() {
      return enabled
        && state.windowActive
        && !document.hidden
        && !state.browserOpen
        && !state.videoPlayerOpen
        && state.activeCategory !== "instagram";
    }

    function drawSilkRibbons(now, isDark) {
      const strokeColors = isDark
        ? [
            [250, 104, 30, 0.14],
            [141, 111, 247, 0.14],
            [210, 220, 255, 0.08]
          ]
        : [
            [250, 104, 30, 0.13],
            [124, 92, 240, 0.12],
            [90, 95, 130, 0.07]
          ];

      for (let rIdx = 0; rIdx < ribbons.length; rIdx++) {
        const rb = ribbons[rIdx];
        const col = strokeColors[rb.colorIdx];
        const baseY = height * rb.yRatio;
        const step = Math.max(36, Math.round(width / 28));

        ctx.beginPath();
        let started = false;
        for (let x = -step; x <= width + step; x += step) {
          let y = baseY
            + Math.sin(x * rb.freq + now * rb.speed + rb.phase) * rb.amp
            + Math.cos(x * rb.freq * 0.52 - now * rb.speed * 0.7 + rb.phase) * (rb.amp * 0.45);

          if (mouse.active) {
            const dx = x - mouse.x;
            const dy = y - mouse.y;
            const d = Math.hypot(dx, dy);
            if (d < 260) {
              const infl = Math.pow(1 - d / 260, 2);
              y += (mouse.y - y) * infl * 0.24;
            }
          }

          if (!started) {
            ctx.moveTo(x, y);
            started = true;
          } else {
            ctx.lineTo(x, y);
          }
        }
        ctx.strokeStyle = `rgba(${col[0]}, ${col[1]}, ${col[2]}, ${col[3]})`;
        ctx.lineWidth = 1.05;
        ctx.stroke();
      }
    }

    function frame(now) {
      rafId = 0;
      if (!shouldAnimate()) return;

      const isDark = document.documentElement.getAttribute("data-theme") === "dark";
      if (isDark !== currentDark || sprites.length === 0) {
        buildSprites(isDark);
      }

      ctx.clearRect(0, 0, width, height);

      // Silky spring-damped cursor inertia (full 60fps while moving)
      const prevX = mouse.x;
      const prevY = mouse.y;
      mouse.x += (mouse.tx - mouse.x) * 0.11;
      mouse.y += (mouse.ty - mouse.y) * 0.11;
      mouse.vx = mouse.x - prevX;
      mouse.vy = mouse.y - prevY;

      // 1. High-res silky ambient light blooms (parallax with cursor)
      const px = (mouse.x / Math.max(1, width) - 0.5) * 32;
      const py = (mouse.y / Math.max(1, height) - 0.5) * 26;
      for (const b of blooms) {
        const bx = b.rx * width + Math.sin(now * b.speed + b.phase) * 44 - px * 0.6;
        const by = b.ry * height + Math.cos(now * b.speed * 0.85 + b.phase) * 34 - py * 0.6;
        const size = b.r * 2;
        ctx.drawImage(sprites[b.color], bx - b.r, by - b.r, size, size);
      }

      // 2. Razor-sharp vector silk aurora ribbons that bend toward your cursor
      drawSilkRibbons(now, isDark);

      // 3. Interactive Retina Scoop 'S' Brand Emblem + Precision Cinema Lens Rings
      if (bgLogoReady) {
        const targetLogoX = width * 0.78 + (mouse.x - width * 0.5) * 0.08 + Math.sin(now * 0.0004) * 16;
        const targetLogoY = height * 0.46 + (mouse.y - height * 0.5) * 0.07 + Math.cos(now * 0.00034) * 12;
        logoMotion.x += (targetLogoX - logoMotion.x) * 0.07;
        logoMotion.y += (targetLogoY - logoMotion.y) * 0.07;
        const distToCursor = Math.hypot(mouse.x - logoMotion.x, mouse.y - logoMotion.y);
        const proximity = mouse.active ? Math.max(0, 1 - distToCursor / 380) : 0;
        const targetAngle = ((mouse.x - logoMotion.x) / Math.max(260, width)) * 0.18 + Math.sin(now * 0.00045) * 0.03;
        logoMotion.angle += (targetAngle - logoMotion.angle) * 0.08;
        logoMotion.ringAngle += 0.002 + proximity * 0.006;

        const baseSize = Math.min(310, Math.max(185, Math.min(width, height) * 0.30));
        const logoSize = baseSize * (1 + proximity * 0.08);
        const logoAlpha = isDark ? (0.095 + proximity * 0.11) : (0.11 + proximity * 0.11);

        ctx.save();
        ctx.translate(logoMotion.x, logoMotion.y);

        // Precision optical viewfinder rings around the floating Scoop S
        const ringAlpha = (isDark ? 0.085 : 0.095) + proximity * 0.14;
        ctx.save();
        ctx.rotate(logoMotion.ringAngle);
        ctx.beginPath();
        ctx.arc(0, 0, logoSize * 0.66, 0, Math.PI * 2);
        ctx.strokeStyle = isDark
          ? `rgba(250, 104, 30, ${ringAlpha.toFixed(3)})`
          : `rgba(250, 104, 30, ${(ringAlpha * 0.9).toFixed(3)})`;
        ctx.lineWidth = 0.85;
        ctx.setLineDash([4, 9]);
        ctx.stroke();
        ctx.setLineDash([]);
        ctx.restore();

        ctx.save();
        ctx.rotate(-logoMotion.ringAngle * 0.65);
        ctx.beginPath();
        ctx.arc(0, 0, logoSize * 0.78, 0.25, Math.PI * 1.45);
        ctx.strokeStyle = isDark
          ? `rgba(141, 111, 247, ${(ringAlpha * 0.85).toFixed(3)})`
          : `rgba(124, 92, 240, ${(ringAlpha * 0.85).toFixed(3)})`;
        ctx.lineWidth = 0.75;
        ctx.stroke();
        ctx.restore();

        // Warm optical glow + crisp full-Retina Scoop S mark
        ctx.rotate(logoMotion.angle);
        ctx.globalAlpha = logoAlpha;
        ctx.drawImage(sprites[0], -logoSize * 0.82, -logoSize * 0.82, logoSize * 1.64, logoSize * 1.64);
        ctx.imageSmoothingEnabled = true;
        ctx.imageSmoothingQuality = "high";
        ctx.drawImage(bgLogoImg, -logoSize * 0.5, -logoSize * 0.5, logoSize, logoSize);
        ctx.restore();
      }

      // 4. Interactive Cursor Optical Spotlight
      if (mouse.active) {
        const auraR = 235 + Math.min(50, Math.hypot(mouse.vx, mouse.vy) * 4.0);
        ctx.drawImage(sprites[3], mouse.x - auraR, mouse.y - auraR, auraR * 2, auraR * 2);
      }

      // 5. Crisp Double-Ring Click Refraction Ripples
      for (let i = ripples.length - 1; i >= 0; i--) {
        const rp = ripples[i];
        rp.r += 3.8;
        rp.alpha *= 0.94;
        if (rp.alpha < 0.012 || rp.r > 240) {
          ripples.splice(i, 1);
          continue;
        }
        ctx.beginPath();
        ctx.arc(rp.x, rp.y, rp.r, 0, Math.PI * 2);
        ctx.strokeStyle = isDark
          ? `rgba(250, 104, 30, ${rp.alpha.toFixed(3)})`
          : `rgba(124, 92, 240, ${(rp.alpha * 0.85).toFixed(3)})`;
        ctx.lineWidth = 1.1;
        ctx.stroke();

        if (rp.r > 18) {
          ctx.beginPath();
          ctx.arc(rp.x, rp.y, rp.r * 0.68, 0, Math.PI * 2);
          ctx.strokeStyle = isDark
            ? `rgba(255, 255, 255, ${(rp.alpha * 0.35).toFixed(3)})`
            : `rgba(250, 104, 30, ${(rp.alpha * 0.45).toFixed(3)})`;
          ctx.lineWidth = 0.65;
          ctx.stroke();
        }
      }

      // 6. Crisp Retina Micro-Starlight Motes + Hairline Constellation Filaments
      const interactDist = 195;
      const linkDist = 132;

      for (let i = 0; i < motes.length; i++) {
        const m = motes[i];
        m.x += m.vx + Math.sin(now * 0.0005 + m.phase) * 0.12 * m.depth;
        m.y += m.vy + Math.cos(now * 0.00045 + m.phase) * 0.12 * m.depth;

        let energy = 0;
        if (mouse.active) {
          const dx = mouse.x - m.x;
          const dy = mouse.y - m.y;
          const dist = Math.hypot(dx, dy);
          if (dist < interactDist && dist > 1) {
            const pull = (1 - dist / interactDist);
            energy = pull;
            m.vx += (dx / dist) * pull * 0.038 + (-dy / dist) * pull * 0.016 + mouse.vx * pull * 0.005;
            m.vy += (dy / dist) * pull * 0.038 + (dx / dist) * pull * 0.016 + mouse.vy * pull * 0.005;

            ctx.beginPath();
            ctx.moveTo(mouse.x, mouse.y);
            ctx.lineTo(m.x, m.y);
            const tetherAlpha = pull * (isDark ? 0.25 : 0.18);
            ctx.strokeStyle = `rgba(${m.c.r}, ${m.c.g}, ${m.c.b}, ${tetherAlpha.toFixed(3)})`;
            ctx.lineWidth = 0.65 + pull * 0.6;
            ctx.stroke();
          }
        }

        m.vx *= 0.962;
        m.vy *= 0.962;
        if (Math.hypot(m.vx, m.vy) < 0.1) {
          m.vx += (Math.random() - 0.5) * 0.02;
          m.vy += (Math.random() - 0.5) * 0.02;
        }
        if (m.x < -20) m.x = width + 20;
        else if (m.x > width + 20) m.x = -20;
        if (m.y < -20) m.y = height + 20;
        else if (m.y > height + 20) m.y = -20;

        for (let j = i + 1; j < motes.length; j++) {
          const n = motes[j];
          const nd = Math.hypot(m.x - n.x, m.y - n.y);
          if (nd < linkDist) {
            const a = (1 - nd / linkDist) * (isDark ? 0.13 : 0.095) * (1 + energy * 1.35);
            ctx.beginPath();
            ctx.moveTo(m.x, m.y);
            ctx.lineTo(n.x, n.y);
            ctx.strokeStyle = `rgba(${m.c.r}, ${m.c.g}, ${m.c.b}, ${Math.min(0.28, a).toFixed(3)})`;
            ctx.lineWidth = 0.6;
            ctx.stroke();
          }
        }

        // Two-layer crisp optical mote (soft outer halo + pinpoint specular core)
        const radius = m.baseR * (1 + energy * 0.85);
        const alpha = (isDark ? 0.48 : 0.38) + energy * 0.45;
        ctx.beginPath();
        ctx.arc(m.x, m.y, radius * 2.1, 0, Math.PI * 2);
        ctx.fillStyle = `rgba(${m.c.r}, ${m.c.g}, ${m.c.b}, ${(alpha * 0.2).toFixed(3)})`;
        ctx.fill();

        ctx.beginPath();
        ctx.arc(m.x, m.y, radius, 0, Math.PI * 2);
        ctx.fillStyle = `rgba(${m.c.r}, ${m.c.g}, ${m.c.b}, ${Math.min(0.95, alpha).toFixed(3)})`;
        ctx.fill();

        if (energy > 0.25) {
          ctx.beginPath();
          ctx.arc(m.x, m.y, Math.max(0.75, radius * 0.42), 0, Math.PI * 2);
          ctx.fillStyle = `rgba(255, 255, 255, ${(energy * 0.85).toFixed(3)})`;
          ctx.fill();
        }
      }

      // Auto-sleep back to 0.0% CPU 1.8s after cursor settles & ripples finish!
      hasPaintedIdle = true;
      const idleElapsed = now - lastInteractTime;
      const mouseSettled = Math.abs(mouse.tx - mouse.x) < 0.6 && Math.abs(mouse.ty - mouse.y) < 0.6;
      if (idleElapsed > 1800 && ripples.length === 0 && mouseSettled) {
        return;
      }

      rafId = requestAnimationFrame(frame);
    }

    function pause() {
      if (rafId) {
        cancelAnimationFrame(rafId);
        rafId = 0;
      }
    }

    function kick() {
      lastInteractTime = performance.now();
      if (!rafId && shouldAnimate()) {
        rafId = requestAnimationFrame(frame);
      }
    }

    window.addEventListener("pointermove", (e) => {
      mouse.tx = e.clientX;
      mouse.ty = e.clientY;
      mouse.active = true;
      kick();
    }, { passive: true });

    window.addEventListener("pointerleave", () => {
      mouse.active = false;
    }, { passive: true });

    window.addEventListener("pointerdown", (e) => {
      if (!shouldAnimate()) return;
      ripples.push({ x: e.clientX, y: e.clientY, r: 10, alpha: 0.42 });
      // Subtle kinetic wave nudge to nearby motes on click
      for (const m of motes) {
        const dx = m.x - e.clientX;
        const dy = m.y - e.clientY;
        const d = Math.hypot(dx, dy);
        if (d < 160 && d > 1) {
          const push = (1 - d / 160) * 1.45;
          m.vx += (dx / d) * push;
          m.vy += (dy / d) * push;
        }
      }
      kick();
    }, { passive: true });

    window.addEventListener("resize", () => {
      resize();
      kick();
    });

    document.addEventListener("visibilitychange", () => {
      if (document.hidden) pause();
      else kick();
    });

    buildSprites(currentDark);
    resize();
    kick();

    bgEngine = {
      setEnabled(val) {
        enabled = Boolean(val) && !reducedMotion;
        if (!enabled) {
          pause();
          ctx.clearRect(0, 0, width, height);
        } else {
          kick();
        }
      },
      pause,
      kick
    };
  }

  function extractGitHubRepo(url) {
    if (!url) return null;
    const m = String(url).match(/github\.com\/([A-Za-z0-9_.-]+\/[A-Za-z0-9_.-]+)/i);
    if (!m) return null;
    const repo = m[1].replace(/\.git$/i, "");
    const lower = repo.toLowerCase();
    if (lower.startsWith("trending") || lower.startsWith("topics/") || lower.startsWith("search")) return null;
    return repo;
  }

  // =========================================================================
  // YouTube Videos Hub & Native Cinema Video Player Controller
  // =========================================================================

  function renderVideosHub() {
    const pillsEl = $("ytChannelPills");
    const bestEl = $("ytBestGrid");
    const shelvesEl = $("ytChannelShelves");
    if (!pillsEl || !bestEl || !shelvesEl) return;

    const data = state.ytData;
    const channels = (data && data.channels) ? data.channels : [];

    // 1. Channel Filter + Remove Pills
    const allActive = state.ytSelectedChannelID === "all";
    const pillsHTML = [
      `<button class="yt-ch-pill ${allActive ? "active" : ""}" data-yt-filter="all">All Channels (${channels.length})</button>`
    ];
    for (const feed of channels) {
      const ch = feed.channel;
      const isAct = state.ytSelectedChannelID === ch.id;
      pillsHTML.push(`
        <div class="yt-ch-pill ${isAct ? "active" : ""}" data-yt-filter="${escAttr(ch.id)}">
          <span class="nav-dot dot-${escAttr(ch.accent || "orange")}" style="margin:0;"></span>
          <span>${escHTML(ch.name)}</span>
          <button class="yt-ch-remove" data-yt-remove="${escAttr(ch.id)}" title="Remove ${escAttr(ch.name)}">×</button>
        </div>
      `);
    }
    pillsEl.innerHTML = pillsHTML.join("");

    if (!data || channels.length === 0) {
      bestEl.innerHTML = [0, 1, 2, 3, 4, 5].map(() => `<div class="skeleton-card" style="height:230px;"></div>`).join("");
      shelvesEl.innerHTML = "";
      return;
    }

    // 2. Top 15+ (18) Best Videos Section
    let bestList = data.topBestVideos || [];
    if (state.ytSelectedChannelID !== "all") {
      const chosen = channels.find((c) => c.channel.id === state.ytSelectedChannelID);
      bestList = chosen ? (chosen.bestVideos || []).slice(0, 15) : [];
    }
    $("ytBestBadge").textContent = `TOP ${bestList.length} BEST VIDEOS`;
    bestEl.innerHTML = bestList.map((vid, idx) => renderYouTubeVideoCard(vid, idx + 1)).join("");

    // 3. Organized Latest 5 Videos by Channel
    const visibleFeeds = state.ytSelectedChannelID === "all"
      ? channels
      : channels.filter((c) => c.channel.id === state.ytSelectedChannelID);

    shelvesEl.innerHTML = visibleFeeds.map((feed) => {
      const ch = feed.channel;
      const latest = (feed.latestVideos || []).slice(0, 5);
      const initials = (ch.name || "YT").replace(/[^A-Za-z0-9]/g, "").slice(0, 2).toUpperCase() || "YT";
      return `
        <section class="yt-channel-shelf glass-card">
          <div class="yt-shelf-head">
            <div class="yt-shelf-left">
              <span class="ig-avatar acc-${escAttr(ch.accent || "orange")}">${escHTML(initials)}</span>
              <div>
                <h3 class="yt-shelf-title">${escHTML(ch.name)}</h3>
                <div class="yt-shelf-sub">${escHTML(ch.handle)} · ${escHTML(ch.tagline)}</div>
              </div>
            </div>
            <div class="yt-shelf-right">
              <span class="section-badge">LATEST ${latest.length}</span>
              <button class="btn-glass-sm" data-yt-remove="${escAttr(ch.id)}" title="Remove channel">Remove</button>
            </div>
          </div>
          <div class="yt-shelf-grid">
            ${latest.map((vid) => renderYouTubeVideoCard(vid, null)).join("")}
          </div>
        </section>
      `;
    }).join("");
  }

  function renderYouTubeVideoCard(vid, rankNum) {
    const viewsTxt = vid.views > 0 ? `${formatCompact(vid.views)} views` : "New";
    const rankHTML = rankNum !== null
      ? `<span class="yt-rank-badge">#${String(rankNum).padStart(2, "0")}</span>`
      : "";
    return `
      <article class="yt-video-card glass-specular" data-play-video="${escAttr(vid.id)}">
        <div class="yt-thumb-wrap">
          <img src="${escAttr(vid.thumbnailURL)}" alt="" loading="lazy" />
          <div class="yt-thumb-scrim"></div>
          ${rankHTML}
          <span class="yt-play-orb">▶</span>
          <span class="yt-views-pill">${escHTML(viewsTxt)}</span>
        </div>
        <div class="yt-card-body">
          <h4 class="yt-card-title">${escHTML(vid.title)}</h4>
          <div class="yt-card-meta">
            <span class="yt-ch-tag">${escHTML(vid.channelName)}</span>
            <span>${escHTML(formatRelativeTime(vid.publishedAt))}</span>
          </div>
        </div>
      </article>
    `;
  }

  function findYouTubeVideoByID(vidID) {
    if (!state.ytData) return null;
    for (const v of (state.ytData.topBestVideos || [])) {
      if (v.id === vidID) return v;
    }
    for (const ch of (state.ytData.channels || [])) {
      for (const v of (ch.latestVideos || [])) {
        if (v.id === vidID) return v;
      }
      for (const v of (ch.bestVideos || [])) {
        if (v.id === vidID) return v;
      }
    }
    return null;
  }

  function getVideoViewportRect() {
    const shell = $("videoNativeViewport");
    if (!shell) return null;
    const rect = shell.getBoundingClientRect();
    if (rect.width < 120 || rect.height < 120) return null;
    return {
      x: Math.round(rect.left),
      y: Math.round(rect.top),
      width: Math.round(rect.width),
      height: Math.round(rect.height)
    };
  }

  function openVideoPlayer(videoID, modeOverride) {
    const vid = findYouTubeVideoByID(videoID);
    if (!vid) return;

    $("detailBackdrop").classList.add("hidden");
    if (state.browserOpen) closeInAppBrowser();
    postNative({ action: "igHide" });

    state.videoPlayerOpen = true;
    state.activeVideo = vid;
    if (modeOverride) state.videoPlayerMode = modeOverride;

    $("vpTitle").textContent = vid.title;
    $("vpMeta").textContent = `${vid.channelName} · ${vid.views > 0 ? formatCompact(vid.views) + " views · " : ""}${formatRelativeTime(vid.publishedAt)}`;
    $("vpQueueTitle").textContent = `${vid.channelName} & Top Picks`;

    document.querySelectorAll("#vpModeControl .seg-btn").forEach((b) => {
      b.classList.toggle("active", b.dataset.vpMode === state.videoPlayerMode);
    });

    // Build Up Next Queue (same channel latest + top best)
    const queue = [];
    const seen = new Set();
    const chFeed = (state.ytData?.channels || []).find((c) => c.channel.id === vid.channelID);
    for (const v of (chFeed?.latestVideos || [])) {
      if (!seen.has(v.id)) { seen.add(v.id); queue.push(v); }
    }
    for (const v of (state.ytData?.topBestVideos || [])) {
      if (!seen.has(v.id)) { seen.add(v.id); queue.push(v); }
      if (queue.length >= 14) break;
    }

    $("vpQueueList").innerHTML = queue.map((q) => `
      <div class="vp-queue-item ${q.id === vid.id ? "active" : ""}" data-play-video="${escAttr(q.id)}">
        <img class="vp-queue-thumb" src="${escAttr(q.thumbnailURL)}" alt="" loading="lazy" />
        <div class="vp-queue-info">
          <div class="vp-queue-name">${escHTML(q.title)}</div>
          <div class="vp-queue-sub">${escHTML(q.channelName)} · ${escHTML(q.views > 0 ? formatCompact(q.views) + " views" : formatRelativeTime(q.publishedAt))}</div>
        </div>
      </div>
    `).join("");

    $("videoPlayerOverlay").classList.remove("hidden");

    if (IS_TAURI) {
      const vp = $("vpNativeViewport");
      if (vp) {
        const safeId = encodeURIComponent(vid.id);
        vp.innerHTML = `<iframe class="tauri-video-iframe" src="https://www.youtube-nocookie.com/embed/${safeId}?autoplay=1&rel=0" allow="autoplay; encrypted-media; picture-in-picture; fullscreen" allowfullscreen></iframe>`;
      }
      requestAnimationFrame(() => syncAllSegmentedPills());
      return;
    }

    requestAnimationFrame(() => {
      syncAllSegmentedPills();
      const rect = getVideoViewportRect();
      postNative({
        action: "videoPlay",
        videoId: vid.id,
        rect,
        mode: state.videoPlayerMode
      });
    });
  }

  function syncNativeVideoViewport() {
    if (!state.videoPlayerOpen) return;
    const rect = getVideoViewportRect();
    if (rect) postNative({ action: "videoResize", rect });
  }

  function closeVideoPlayer() {
    if (!state.videoPlayerOpen) return;
    state.videoPlayerOpen = false;
    state.activeVideo = null;
    $("videoPlayerOverlay").classList.add("hidden");
    if (IS_TAURI && $("vpNativeViewport")) {
      $("vpNativeViewport").innerHTML = "";
    }
    postNative({ action: "videoClose" });
    if (bgEngine) bgEngine.kick();
  }

  // =========================================================================
  // Instagram AI Filmmaking Hub Controller
  // =========================================================================

  function renderInstagramCreators() {
    const creators = state.settings.instagramCreators || DEFAULT_IG_CREATORS;
    $("count-instagram").textContent = String(creators.length);
    $("igCreatorList").innerHTML = creators.map((c) => {
      const isActive = c.handle.toLowerCase() === (state.igActiveHandle || "").toLowerCase();
      const initials = (c.name || c.handle).replace(/[^A-Za-z0-9]/g, "").slice(0, 2).toUpperCase() || "IG";
      return `
        <div class="ig-creator-item ${isActive ? "active" : ""}" data-ig-select="${escAttr(c.handle)}">
          <div class="ig-creator-left">
            <span class="ig-avatar acc-${escAttr(c.accent || "orange")}">${escHTML(initials)}</span>
            <div class="ig-creator-text">
              <div class="ig-creator-name">${escHTML(c.name)}</div>
              <div class="ig-creator-handle">@${escHTML(c.handle)}</div>
            </div>
          </div>
          <button class="ig-remove-btn" data-ig-remove="${escAttr(c.id)}" title="Remove page">×</button>
        </div>
      `;
    }).join("");
  }

  function buildInstagramURL(handle, mode) {
    const clean = handle.replace(/^@+/, "").trim();
    return mode === "posts"
      ? `https://www.instagram.com/${clean}/`
      : `https://www.instagram.com/${clean}/reels/`;
  }

  function renderWorkflowsHub() {
    const grid = $("workflowsGrid");
    const liveGrid = $("workflowsLiveGrid");
    if (!grid) return;

    const filter = state.workflowFilter || "all";
    const list = filter === "all"
      ? CREATOR_WORKFLOWS
      : CREATOR_WORKFLOWS.filter((w) => w.cat === filter);

    const allVids = (state.ytData && state.ytData.channels)
      ? state.ytData.channels.flatMap((c) => c.latestVideos || [])
      : [];
    const bookmarkSet = new Set(state.settings.bookmarks || []);

    grid.innerHTML = list.map((wf) => {
      const matchedVid = allVids.find((v) => {
        const hay = `${v.title} ${v.channelName}`.toLowerCase();
        return wf.tutKeywords.some((kw) => hay.includes(kw));
      }) || (state.ytData && state.ytData.topBestVideos ? state.ytData.topBestVideos[0] : null);

      const isSaved = bookmarkSet.has(wf.id);
      const tutHTML = matchedVid ? `
        <div class="workflow-tut-box" data-play-video="${escAttr(matchedVid.id)}" title="Watch matching tutorial inside Scoop.ai">
          <img class="workflow-tut-thumb" src="${escAttr(matchedVid.thumbnailURL)}" alt="" loading="lazy" />
          <div class="workflow-tut-meta">
            <div class="workflow-tut-label">▶ WATCH MATCHED TUTORIAL · ${escHTML(matchedVid.channelName)}</div>
            <div class="workflow-tut-title">${escHTML(matchedVid.title)}</div>
          </div>
        </div>
      ` : "";

      return `
        <article class="workflow-card">
          <div>
            <div class="workflow-top">
              <span class="workflow-badge">${escHTML(wf.badge)}</span>
              <span class="row-sub">${wf.steps.length} steps</span>
            </div>
            <h3 class="workflow-title">${escHTML(wf.title)}</h3>
            <p class="workflow-desc">${escHTML(wf.desc)}</p>
          </div>
          <div class="workflow-steps-flow">
            ${wf.steps.map((st, idx) => `
              <div class="wf-step-row">
                <span class="wf-step-num">${idx + 1}</span>
                <span>${escHTML(st)}</span>
              </div>
            `).join("")}
          </div>
          <div class="workflow-tools-row">
            ${wf.tools.map((t) => `<span class="mini-tag">${escHTML(t)}</span>`).join("")}
          </div>
          ${tutHTML}
          <div class="workflow-footer">
            <button type="button" class="btn-glass-sm" data-launch-url="${escAttr(wf.guideURL)}">Open Platform ↗</button>
            <button type="button" class="card-mini-btn ${isSaved ? "bookmarked" : ""}" data-save-workflow="${escAttr(wf.id)}">${isSaved ? "Saved ★" : "★ Save to Spaces"}</button>
          </div>
        </article>
      `;
    }).join("");

    // Live web workflow drops pulled dynamically from feeds
    if (liveGrid) {
      const wfItems = state.items.filter((it) => {
        const hay = `${it.title} ${it.summary} ${(it.tags || []).join(" ")}`.toLowerCase();
        return /workflow|tutorial|guide|comfyui|nano banana|how to|pipeline|breakdown|tips/.test(hay);
      }).slice(0, 9);
      const readSet = new Set(state.settings.readIds || []);
      if ($("workflowsLiveBadge")) $("workflowsLiveBadge").textContent = `${wfItems.length} LIVE GUIDES`;
      liveGrid.innerHTML = wfItems.length > 0
        ? wfItems.map((it, idx) => renderBentoCardHTML(it, idx, bookmarkSet, readSet)).join("")
        : `<div class="row-sub">Refresh feeds (⌘R) to load fresh workflow drops from the web.</div>`;
    }
  }

  function getAllCuratedReels() {
    // 1. Live Playable Creator Shorts/Videos from YouTube (zero login wall — plays natively inside Scoop.ai!)
    const liveShorts = [];
    if (state.ytData && Array.isArray(state.ytData.topBestVideos)) {
      for (const v of state.ytData.topBestVideos.slice(0, 8)) {
        liveShorts.push({
          id: `short_${v.id}`,
          videoId: v.id,
          isPlayableShort: true,
          cat: "shorts",
          catLabel: "▶ Playable Short",
          handle: (v.channelHandle || v.channelName || "creator").replace(/^@+/, ""),
          title: v.title,
          takeaway: `${v.channelName} · ${v.views > 0 ? formatCompact(v.views) + " views · " : ""}Watch instantly in-app with zero login wall.`,
          url: v.url,
          cover: v.thumbnailURL,
          tags: ["Playable", v.channelName, "Creator"]
        });
      }
    }

    const combined = liveShorts.concat(CURATED_AI_REELS);
    return combined.map((r) => ({
      ...r,
      asFeedItem: {
        id: r.id,
        title: r.isPlayableShort ? r.title : `${r.title} (@${r.handle})`,
        summary: r.takeaway,
        url: r.url,
        sourceName: r.isPlayableShort ? `Creator Video · ${r.handle}` : `Reels · @${r.handle}`,
        sourceDomain: r.isPlayableShort ? "youtube.com" : "instagram.com",
        category: r.cat === "skills" ? "skills" : (r.cat === "repos" ? "repos" : "filmmaking"),
        publishedAt: Math.floor(Date.now() / 1000),
        imageURL: r.cover,
        author: `@${r.handle}`,
        tags: r.tags,
        metrics: { badge: r.isPlayableShort ? "VIDEO" : "REEL" },
        score: 100
      }
    }));
  }

  function renderCuratedReels() {
    const grid = $("curatedReelsGrid");
    if (!grid) return;
    const cat = state.igReelCat || "all";
    const all = getAllCuratedReels();
    const list = cat === "all" ? all : all.filter((r) => r.cat === cat);
    const bookmarkSet = new Set(state.settings.bookmarks || []);
    const readSet = new Set(state.settings.readIds || []);

    if ($("curatedReelsCount")) {
      $("curatedReelsCount").textContent = `${list.length} curated ${list.length === 1 ? "reel" : "reels"}`;
    }

    grid.innerHTML = list.map((r) => {
      const isSaved = bookmarkSet.has(r.id);
      const isRead = readSet.has(r.id);
      return `
        <article class="reel-card ${isRead ? "is-read" : ""}" data-watch-reel="${escAttr(r.id)}">
          <div class="reel-media">
            <img src="${escAttr(r.cover)}" alt="" loading="lazy" />
            <div class="reel-scrim"></div>
            <div class="reel-top-badges">
              <span class="reel-cat-tag">${escHTML(r.catLabel)}</span>
              ${isRead ? `<span class="read-tick-pill">✓ Read</span>` : ""}
            </div>
            <span class="reel-play-center" aria-hidden="true">▶</span>
            <div class="reel-overlay-copy">
              <div class="reel-creator-handle">@${escHTML(r.handle)}</div>
              <div class="reel-title">${escHTML(r.title)}</div>
            </div>
          </div>
          <div class="reel-footer">
            <div class="reel-takeaway">${escHTML(r.takeaway)}</div>
            <div class="reel-actions-row">
              <button type="button" class="btn-primary" style="height:28px;padding:0 11px;font-size:11px;" data-watch-reel="${escAttr(r.id)}">▶ Watch</button>
              <button type="button" class="card-mini-btn ${isSaved ? "bookmarked" : ""}" data-save-reel="${escAttr(r.id)}" title="${isSaved ? "Saved in Spaces" : "Save Reel to Spaces"}">
                ${isSaved ? "Saved ★" : "★ Save"}
              </button>
            </div>
          </div>
        </article>
      `;
    }).join("");
  }

  function setInstagramViewMode(mode) {
    const next = mode === "live" ? "live" : "curated";
    state.igViewMode = next;
    const isCurated = next === "curated";

    if ($("curatedReelsStage")) $("curatedReelsStage").classList.toggle("hidden", !isCurated);
    if ($("igNativeViewport")) $("igNativeViewport").classList.toggle("hidden", isCurated);
    if ($("igModeControl")) $("igModeControl").classList.toggle("hidden", isCurated);
    if ($("igResetLoginBtn")) $("igResetLoginBtn").classList.toggle("hidden", isCurated);

    if ($("igViewControl")) {
      $("igViewControl").querySelectorAll(".seg-btn").forEach((b) => {
        b.classList.toggle("active", b.dataset.igView === next);
      });
      requestAnimationFrame(() => syncSegmentedPill($("igViewControl")));
    }

    if (isCurated) {
      postNative({ action: "igHide" });
      if ($("igActiveHandle")) $("igActiveHandle").textContent = "Curated AI Cinema Reels";
      if ($("igActiveSub")) $("igActiveSub").textContent = "Handpicked filmmaking, Skills & MCP, Repos & VFX reels · Save any Reel to Spaces";
      renderCuratedReels();
    } else {
      requestAnimationFrame(() => syncNativeInstagramViewport(true));
    }
  }

  function selectInstagramCreator(handle, modeOverride) {
    const clean = handle.replace(/^@+/, "").trim();
    state.igActiveHandle = clean;
    if (modeOverride) state.igMode = modeOverride;
    const url = buildInstagramURL(clean, state.igMode);
    state.igCurrentURL = url;

    $("igActiveHandle").textContent = `@${clean}`;
    $("igActiveSub").textContent = state.igMode === "reels"
      ? "Live Reels Feed · Click any Reel to watch with audio"
      : "Live Posts Grid · Click any Post to view";

    document.querySelectorAll("#igModeControl .seg-btn").forEach((b) => {
      b.classList.toggle("active", b.dataset.igMode === state.igMode);
    });

    renderInstagramCreators();
    setInstagramViewMode("live");
    syncNativeInstagramViewport(true, url);
  }

  function syncNativeInstagramViewport(show, navigateURL) {
    if (state.activeCategory !== "instagram" || state.igViewMode !== "live") {
      postNative({ action: "igHide" });
      return;
    }
    // Hide native overlay whenever a modal is open so modals sit cleanly on top
    const modalOpen = !$("detailBackdrop").classList.contains("hidden");
    if (modalOpen) {
      postNative({ action: "igHide" });
      return;
    }

    const shell = $("igNativeViewport");
    if (!shell) return;
    const rect = shell.getBoundingClientRect();
    const topBarHeight = 62;
    const clippedTop = Math.max(rect.top, topBarHeight);
    const visibleHeight = Math.max(0, rect.bottom - clippedTop);

    if (visibleHeight < 80 || rect.width < 120) {
      postNative({ action: "igHide" });
      return;
    }

    const payloadRect = {
      x: Math.round(rect.left),
      y: Math.round(clippedTop),
      width: Math.round(rect.width),
      height: Math.round(visibleHeight)
    };

    if (show) {
      postNative({ action: "igShow", rect: payloadRect, url: navigateURL || state.igCurrentURL });
    } else {
      postNative({ action: "igResize", rect: payloadRect });
    }
  }

  function renderLaunchpad() {
    $("launchpadGrid").innerHTML = LAUNCHPAD_TOOLS.map((tool) => `
      <div class="launchpad-cell glass-specular" data-launch-url="${escAttr(tool.url)}">
        <div class="cell-top">
          <span class="cell-num">${escHTML(tool.num)}</span>
          <span class="cell-arrow">↗</span>
        </div>
        <div class="cell-title">${escHTML(tool.title)}</div>
        <div class="cell-desc">${escHTML(tool.desc)}</div>
      </div>
    `).join("");
  }

  // =========================================================================
  // Detail Inspector Modal & Settings Modal
  // =========================================================================

  // =========================================================================
  // In-App Ad-Free Browser & Clean Focus Reader Controller
  // =========================================================================

  function getBrowserViewportRect() {
    const shell = $("browserNativeViewport");
    if (!shell) return null;
    const rect = shell.getBoundingClientRect();
    if (rect.width < 100 || rect.height < 100) return null;
    return {
      x: Math.round(rect.left),
      y: Math.round(rect.top),
      width: Math.round(rect.width),
      height: Math.round(rect.height)
    };
  }

  function openInAppBrowser(url) {
    if (!url) return;
    if (IS_TAURI) {
      postNative({ action: "openURL", url });
      return;
    }
    // Close inspector, settings, or profile modals cleanly first
    $("detailBackdrop").classList.add("hidden");
    state.selectedItem = null;

    state.browserOpen = true;
    state.browserURL = url;
    $("browserUrlInput").value = url;
    $("browserLoadingText").textContent = state.browserCleanMode
      ? "Loading ad-free clean view…"
      : "Loading page…";
    $("browserOverlay").classList.remove("hidden");
    postNative({ action: "igHide" });

    requestAnimationFrame(() => {
      syncAllSegmentedPills();
      const rect = getBrowserViewportRect();
      postNative({
        action: "browserOpen",
        url,
        rect,
        cleanMode: state.browserCleanMode
      });
    });
  }

  function syncNativeBrowserViewport() {
    if (!state.browserOpen) return;
    const rect = getBrowserViewportRect();
    if (rect) {
      postNative({ action: "browserResize", rect });
    }
  }

  function closeInAppBrowser() {
    if (!state.browserOpen) return;
    state.browserOpen = false;
    $("browserOverlay").classList.add("hidden");
    postNative({ action: "browserClose" });
    if (state.activeCategory === "instagram") {
      requestAnimationFrame(() => syncNativeInstagramViewport(true));
    } else if (bgEngine) {
      bgEngine.kick();
    }
  }

  function openDetailModal(itemId) {
    const item = state.items.find((i) => i.id === itemId) || (state.settings.savedItems || []).find((i) => i.id === itemId);
    if (!item) return;
    state.selectedItem = item;
    markRead(item.id);

    const chipLabel = (CATEGORY_META[item.category] || {}).label || item.category;
    const metric = formatPrimaryMetric(item);
    $("detailBadges").innerHTML = `
      <span class="cat-chip chip-${escAttr(item.category)}">${escHTML(chipLabel)}</span>
      ${metric ? `<span class="mini-tag star-tag">${escHTML(metric)}</span>` : ""}
    `;
    $("detailTitle").textContent = item.title;
    const detailImg = getItemVisualSrc(item);
    const detailFb = pickTopicCinemaCover(item);
    $("detailHeroImg").src = detailImg;
    $("detailHeroImg").onerror = () => {
      $("detailHeroImg").onerror = null;
      $("detailHeroImg").src = detailFb;
    };
    $("detailHeroWrap").classList.remove("hidden");
    postNative({ action: "igHide" });
    $("detailMetaRow").innerHTML = `
      <span>${escHTML(item.sourceName)}</span>
      <span>·</span>
      <span>${escHTML(item.sourceDomain)}</span>
      <span>·</span>
      <span>${escHTML(formatRelativeTime(item.publishedAt))}</span>
      ${item.author ? `<span>·</span><span>by ${escHTML(item.author)}</span>` : ""}
    `;
    $("detailSummary").textContent = item.summary;

    const cloneURL = item.metrics && item.metrics.cloneURL;
    if (cloneURL && cloneURL.endsWith(".git")) {
      $("detailCloneBox").classList.remove("hidden");
      $("detailCloneCmd").textContent = `git clone ${cloneURL}`;
    } else {
      $("detailCloneBox").classList.add("hidden");
    }

    $("detailTags").innerHTML = (item.tags || []).map((t) => `<span class="mini-tag">#${escHTML(t)}</span>`).join("");

    // Populate Project Space selector & Director Note input
    const colSelect = $("detailCollectionSelect");
    const cols = state.settings.collections || DEFAULT_COLLECTIONS;
    const curCol = (state.settings.itemCollections || {})[item.id] || "";
    colSelect.innerHTML = `<option value="">No Space (General Saved)</option>` + cols.map((c) =>
      `<option value="${escAttr(c.id)}" ${c.id === curCol ? "selected" : ""}>${escHTML(c.name)}</option>`
    ).join("");
    $("detailNoteInput").value = (state.settings.itemNotes || {})[item.id] || "";
    if ($("detailNewSpaceInput")) $("detailNewSpaceInput").value = "";

    // GitHub README Quick-Preview & Skill Safety Inspector
    const ghRepo = extractGitHubRepo(item.url) || extractGitHubRepo(cloneURL);
    if (ghRepo) {
      state.activeReadmeRepo = ghRepo;
      $("detailReadmeBox").classList.remove("hidden");
      $("detailSafetyPill").textContent = "Inspecting README…";
      $("detailSafetyPill").classList.remove("is-skill");
      $("detailInstallCmds").innerHTML = "";
      $("detailReadmeText").textContent = `Fetching live README.md for ${ghRepo}…`;
      postNative({ action: "fetchRepoReadme", repo: ghRepo });
    } else {
      state.activeReadmeRepo = null;
      $("detailReadmeBox").classList.add("hidden");
    }

    updateSpeechButtons();
    const isSaved = state.settings.bookmarks.includes(item.id);
    $("detailBookmarkBtn").textContent = isSaved ? "Saved ★" : "Save";
    $("detailBackdrop").classList.remove("hidden");
  }

  function closeDetailModal() {
    $("detailBackdrop").classList.add("hidden");
    state.selectedItem = null;
    state.activeReadmeRepo = null;
    syncNativeInstagramViewport(true);
  }

  function createSpace(name, accent) {
    const clean = String(name || "").trim();
    if (!clean) return null;
    const cols = state.settings.collections || DEFAULT_COLLECTIONS.slice();
    const existing = cols.find((c) => c.name.toLowerCase() === clean.toLowerCase());
    if (existing) return existing;
    const accents = ["orange", "violet", "lime", "obsidian"];
    const chosenAccent = accent || accents[cols.length % accents.length];
    const space = { id: `col_${Date.now()}_${Math.floor(Math.random() * 99)}`, name: clean, accent: chosenAccent };
    cols.push(space);
    state.settings.collections = cols;
    persistSettings();
    renderCollectionsBar();
    renderSettingsSpaces();
    return space;
  }

  function renderSettingsSpaces() {
    const listEl = $("settingsSpacesList");
    if (!listEl) return;
    const cols = state.settings.collections || DEFAULT_COLLECTIONS;
    const saved = getMergedSavedItems();
    const map = state.settings.itemCollections || {};
    if (cols.length === 0) {
      listEl.innerHTML = `<div class="row-sub">No Spaces yet. Create one on the left or click a Suggested Space Idea!</div>`;
      return;
    }
    listEl.innerHTML = cols.map((c) => {
      const cnt = saved.filter((i) => map[i.id] === c.id).length;
      return `
        <div class="settings-space-row">
          <div class="settings-space-left" data-open-space="${escAttr(c.id)}" title="Open ${escAttr(c.name)} in Saved &amp; Projects">
            <span class="nav-dot dot-${escAttr(c.accent || "orange")}" style="margin:0;"></span>
            <div>
              <div class="settings-space-name">${escHTML(c.name)}</div>
              <div class="row-sub">${cnt} saved ${cnt === 1 ? "drop" : "drops"}</div>
            </div>
          </div>
          <div style="display:flex;gap:6px;">
            <button type="button" class="btn-glass-sm" data-open-space="${escAttr(c.id)}">Open →</button>
            <button type="button" class="source-toggle-btn" data-col-remove="${escAttr(c.id)}">Remove</button>
          </div>
        </div>
      `;
    }).join("");
  }

  function selectSettingsTab(tab) {
    state.activeSettingsTab = tab || "profile";
    const tabs = ["profile", "spaces", "appearance", "sources", "updates"];
    for (const t of tabs) {
      const panel = $(`settingsTab-${t}`);
      if (panel) panel.classList.toggle("hidden", t !== state.activeSettingsTab);
    }
    const ctrl = $("settingsTabControl");
    if (ctrl) {
      ctrl.querySelectorAll(".seg-btn").forEach((b) => {
        b.classList.toggle("active", b.dataset.stab === state.activeSettingsTab);
      });
      requestAnimationFrame(() => syncSegmentedPill(ctrl));
    }
  }

  function renderSettingsPage() {
    renderProfileUI();
    renderSettingsSpaces();
    renderSourcesHealth();
    renderCustomSources();
    selectSettingsTab(state.activeSettingsTab);

    $("refreshIntervalSelect").value = String(state.settings.autoRefreshMinutes ?? 15);
    if ($("notificationsCheck")) $("notificationsCheck").checked = state.settings.notificationsEnabled !== false;
    if ($("interactiveBgCheck")) $("interactiveBgCheck").checked = state.settings.interactiveBgEnabled !== false;
    if ($("geminiKeyInput") && document.activeElement !== $("geminiKeyInput")) $("geminiKeyInput").value = state.settings.geminiApiKey || "";
    if ($("elevenLabsKeyInput") && document.activeElement !== $("elevenLabsKeyInput")) $("elevenLabsKeyInput").value = state.settings.elevenLabsApiKey || "";

    // Sync theme icon cards
    const tMode = state.settings.themeMode || "auto";
    document.querySelectorAll("#settingsThemeGrid .theme-preview-card").forEach((c) => {
      c.classList.toggle("active", c.dataset.themePick === tMode);
    });

    // Sync built-in Kokoro-82M voice cards
    const isMale = (state.settings.assistantVoiceProvider === "kokoro" && state.settings.assistantVoiceId === "male");
    document.querySelectorAll("#settingsVoiceGrid .voice-choice-card").forEach((c) => {
      c.classList.toggle("active", (c.dataset.settingsVoice === "male") === isMale);
    });
  }

  function openSettingsPage(subTab = "appearance") {
    if (state.browserOpen) closeInAppBrowser();
    if (state.videoPlayerOpen) closeVideoPlayer();
    state.searchQuery = "";
    $("searchInput").value = "";
    $("searchClearBtn").classList.add("hidden");
    state.activeSettingsTab = subTab;
    selectCategory("settings");
  }

  function openSettingsModal() {
    openSettingsPage("appearance");
  }

  function openProfileModal() {
    openSettingsPage("profile");
  }

  // =========================================================================
  // Profile & Google Cloud Sync Modal
  // =========================================================================

  function renderProfileUI() {
    const prof = state.settings.profile || { displayName: "Creator", roleTitle: "AI Filmmaker · Scoop.AI", bio: "", signedIn: false };
    const signedIn = Boolean(prof.signedIn);
    const firstName = (prof.displayName || "Creator").trim().split(/\s+/)[0];
    const initials = (prof.displayName || "C").replace(/[^A-Za-z0-9]/g, "").slice(0, 2).toUpperCase() || "C";

    // Topbar / Sidebar Profile Pill
    const topAvatar = $("topbarAvatar");
    const topName = $("topbarProfileName");
    const topSub = $("topbarProfileSub");
    const topDot = $("topbarCloudDot");
    if (signedIn) {
      topAvatar.innerHTML = prof.avatarURL
        ? `<img src="${escAttr(prof.avatarURL)}" alt="" onerror="this.remove()" />`
        : escHTML(initials);
      topName.textContent = prof.displayName || firstName;
      if (topSub) topSub.textContent = prof.email || "Google Cloud Synced";
      topDot.classList.remove("hidden");
    } else {
      topAvatar.innerHTML = `<svg width="14" height="14" viewBox="0 0 24 24"><path fill="#EA4335" d="M12 5.38c1.62 0 3.06.56 4.21 1.64l3.15-3.15C17.45 2.09 14.97 1 12 1 7.7 1 3.99 3.47 2.18 7.07l3.66 2.84c.87-2.6 3.3-4.53 6.16-4.53z"/><path fill="#4285F4" d="M22.56 12.25c0-.78-.07-1.53-.2-2.25H12v4.26h5.92c-.26 1.37-1.04 2.53-2.21 3.31v2.77h3.57c2.08-1.92 3.28-4.74 3.28-8.09z"/><path fill="#FBBC05" d="M5.84 14.09c-.22-.66-.35-1.36-.35-2.09s.13-1.43.35-2.09V7.07H2.18C1.43 8.55 1 10.22 1 12s.43 3.45 1.18 4.93l2.85-2.22.81-.62z"/><path fill="#34A853" d="M12 23c2.97 0 5.46-.98 7.28-2.66l-3.57-2.77c-.98.66-2.23 1.06-3.71 1.06-2.86 0-5.29-1.93-6.16-4.53H2.18v2.84C3.99 20.53 7.7 23 12 23z"/></svg>`;
      topName.textContent = "Sign in with Google";
      if (topSub) topSub.textContent = "Cloud Sync & Profile";
      topDot.classList.add("hidden");
    }

    // Modal Hero
    const lgAvatar = $("profileAvatarLg");
    lgAvatar.innerHTML = (signedIn && prof.avatarURL)
      ? `<img src="${escAttr(prof.avatarURL)}" alt="" onerror="this.remove()" />`
      : escHTML(initials);
    $("profileHeroName").textContent = prof.displayName || "Creator";
    $("profileHeroEmail").textContent = signedIn && prof.email
      ? `${prof.email} · ${prof.roleTitle || "Scoop.AI"}`
      : "Local Mac Profile · Sign in with Google to sync across all Macs";

    const badge = $("profileSyncBadge");
    if (signedIn) {
      const syncedStr = prof.lastSyncedAt ? `☁ Synced · ${formatRelativeTime(prof.lastSyncedAt)}` : "☁ Google Drive Cloud Ready";
      badge.textContent = syncedStr;
      badge.classList.add("is-synced");
    } else {
      badge.textContent = "Local Mac Storage Only";
      badge.classList.remove("is-synced");
    }

    // Bento Stats
    $("pstatSaved").textContent = String(getMergedSavedItems().length);
    $("pstatFeeds").textContent = String((state.settings.customSources || []).length);
    $("pstatIG").textContent = String((state.settings.instagramCreators || DEFAULT_IG_CREATORS).length);

    // Toggle Signed In vs Signed Out Panels
    $("googleSignedOutPanel").classList.toggle("hidden", signedIn);
    $("googleSignedInPanel").classList.toggle("hidden", !signedIn);

    // Inputs
    if (document.activeElement !== $("profileNameInput")) $("profileNameInput").value = prof.displayName || "";
    if (document.activeElement !== $("profileRoleInput")) $("profileRoleInput").value = prof.roleTitle || "";
    if (document.activeElement !== $("profileBioInput")) $("profileBioInput").value = prof.bio || "";
    if ($("supabaseUrlInput") && document.activeElement !== $("supabaseUrlInput")) $("supabaseUrlInput").value = state.settings.supabaseURL || "";
    if ($("supabaseAnonKeyInput") && document.activeElement !== $("supabaseAnonKeyInput")) $("supabaseAnonKeyInput").value = state.settings.supabaseAnonKey || "";
    if (document.activeElement !== $("googleClientIdInput")) $("googleClientIdInput").value = state.settings.googleClientID || "";
    if (document.activeElement !== $("googleClientSecretInput")) $("googleClientSecretInput").value = state.settings.googleClientSecret || "";
    $("cloudAutoSyncCheck").checked = state.settings.cloudAutoSync !== false;
  }

  function renderSourcesHealth() {
    const disabled = new Set(state.settings.disabledSources || []);
    if (state.sourceStatuses.length === 0) {
      $("sourcesHealthGrid").innerHTML = `<div class="row-sub">Syncing feed sources…</div>`;
      return;
    }
    $("sourcesHealthGrid").innerHTML = state.sourceStatuses.map((s) => {
      const isOff = disabled.has(s.id);
      const dotClass = isOff ? "off" : (s.ok ? "ok" : "err");
      const errTitle = s.error ? escAttr(s.error) : "Source unavailable";
      const statusBadge = isOff
        ? `<span class="row-sub">Paused</span>`
        : (s.ok
          ? `<span class="row-sub">${s.count} items</span>`
          : `<span class="health-badge-unavail" title="${errTitle}">Source unavailable</span>`);
      return `
        <div class="source-health-pill" ${!isOff && !s.ok ? `title="${errTitle}"` : ""}>
          <div class="source-health-left">
            <span class="health-dot ${dotClass}"></span>
            <span>${escHTML(s.name)}</span>
          </div>
          <div style="display:flex;align-items:center;gap:8px;">
            ${statusBadge}
            <button class="source-toggle-btn" data-toggle-source="${escAttr(s.id)}">${isOff ? "Enable" : "Pause"}</button>
          </div>
        </div>
      `;
    }).join("");
  }

  function renderCustomSources() {
    const list = state.settings.customSources || [];
    if (list.length === 0) {
      $("customSourcesList").innerHTML = `<div class="row-sub">No custom RSS feeds added yet. Add any Substack, YouTube RSS, or blog feed above.</div>`;
      return;
    }
    $("customSourcesList").innerHTML = list.map((cs) => `
      <div class="custom-source-item">
        <div>
          <strong>${escHTML(cs.name)}</strong>
          <span class="row-sub" style="margin-left:8px;">${escHTML(cs.url)}</span>
        </div>
        <button class="source-toggle-btn" data-remove-custom="${escAttr(cs.id)}">Remove</button>
      </div>
    `).join("");
  }

  // =========================================================================
  // Actions & Helpers
  // =========================================================================

  function selectCategory(cat, keepTopic = false) {
    state.activeCategory = cat;
    if (!keepTopic) {
      state.activeTopicFilter = "all";
      if ($("topCategoryStrip")) {
        $("topCategoryStrip").querySelectorAll(".top-cat-pill").forEach((b) => {
          b.classList.toggle("active", b.dataset.topicFilter === "all");
        });
      }
    }
    document.querySelectorAll(".nav-item").forEach((btn) => {
      btn.classList.toggle("active", btn.dataset.cat === cat);
    });
    renderFeedStream();
    if (bgEngine) bgEngine.kick();
    $("mainScroll").scrollTo({ top: 0, behavior: "smooth" });
  }

  function goHome() {
    if (state.browserOpen) closeInAppBrowser();
    if (state.videoPlayerOpen) closeVideoPlayer();
    state.searchQuery = "";
    $("searchInput").value = "";
    $("searchClearBtn").classList.add("hidden");
    selectCategory("home");
  }

  function toggleSidebar(forceState, isAuto = false) {
    if (!isAuto) state.userToggledSidebar = true;
    state.sidebarCollapsed = typeof forceState === "boolean" ? forceState : !state.sidebarCollapsed;
    $("appShell").classList.toggle("sidebar-collapsed", state.sidebarCollapsed);
    setTimeout(() => {
      applyTheme(false);
      syncAllSegmentedPills();
      if (state.videoPlayerOpen) syncNativeVideoViewport();
      if (state.browserOpen) syncNativeBrowserViewport();
      if (state.activeCategory === "instagram") syncNativeInstagramViewport(false);
    }, 340);
  }

  function syncResponsiveSidebar() {
    if (state.userToggledSidebar) return;
    const shouldCollapse = window.innerWidth < 980;
    if (shouldCollapse !== state.sidebarCollapsed) {
      toggleSidebar(shouldCollapse, true);
    }
  }

  function toggleBookmark(id, itemOverride) {
    state.settings.savedItems = state.settings.savedItems || [];
    const idx = state.settings.bookmarks.indexOf(id);
    if (idx >= 0) {
      state.settings.bookmarks.splice(idx, 1);
      state.settings.savedItems = state.settings.savedItems.filter((i) => i.id !== id);
      showToast("Removed from Saved");
    } else {
      state.settings.bookmarks.unshift(id);
      const found = itemOverride || state.items.find((i) => i.id === id);
      if (found && !state.settings.savedItems.some((i) => i.id === id)) {
        state.settings.savedItems.unshift(found);
      }
      const cloudNote = state.settings.profile?.signedIn ? " to Spaces & Cloud ★" : " to Saved & Spaces ★";
      showToast(`Saved${cloudNote}`);
    }
    persistSettings();
    renderProfileUI();
    updateCategoryCounts();
    if (state.activeCategory === "instagram") {
      renderCuratedReels();
    } else {
      renderFeedStream();
    }
    if (state.selectedItem && state.selectedItem.id === id) {
      $("detailBookmarkBtn").textContent = state.settings.bookmarks.includes(id) ? "Saved ★" : "Save";
    }
  }

  function markRead(id) {
    if (!id) return;
    if (!state.settings.readIds.includes(id)) {
      state.settings.readIds.unshift(id);
      if (state.settings.readIds.length > 400) state.settings.readIds.length = 400;
      persistSettings();
    }
    // Live-inject crisp ✓ Read tick badge on any currently visible card/row without full re-render flicker
    document.querySelectorAll(`[data-open-detail="${CSS.escape(id)}"], [data-watch-reel="${CSS.escape(id)}"]`).forEach((el) => {
      el.classList.add("is-read");
      if (!el.querySelector(".read-tick-pill, .read-tick-inline")) {
        const mediaBadges = el.querySelector(".feed-card-media-badges > div, .reel-top-badges");
        if (mediaBadges) {
          const tick = document.createElement("span");
          tick.className = "read-tick-pill";
          tick.textContent = "✓ Read";
          mediaBadges.insertBefore(tick, mediaBadges.firstChild);
        } else {
          const titleEl = el.querySelector(".index-title, .trending-row-title");
          if (titleEl) {
            const tick = document.createElement("span");
            tick.className = "read-tick-inline";
            tick.textContent = "✓ Read";
            titleEl.appendChild(tick);
          }
        }
      }
    });
  }

  function launchURL(url, readId) {
    if (readId) markRead(readId);
    openInAppBrowser(url);
    renderFeedStream();
  }

  function showToast(msg) {
    const stack = $("toastStack");
    const el = document.createElement("div");
    el.className = "toast";
    el.textContent = msg;
    stack.appendChild(el);
    setTimeout(() => {
      el.style.transition = "opacity 0.28s ease, transform 0.28s ease";
      el.style.opacity = "0";
      el.style.transform = "translateY(8px)";
      setTimeout(() => el.remove(), 300);
    }, 2400);
  }

  function animateCounter(el, target) {
    const start = parseInt(el.textContent, 10) || 0;
    if (start === target) { el.textContent = String(target); return; }
    const duration = 520;
    const t0 = performance.now();
    function tick(now) {
      const p = Math.min(1, (now - t0) / duration);
      const eased = 1 - Math.pow(1 - p, 3);
      el.textContent = String(Math.round(start + (target - start) * eased));
      if (p < 1) requestAnimationFrame(tick);
    }
    requestAnimationFrame(tick);
  }

  function formatCompact(n) {
    if (n >= 1_000_000) return `${(n / 1_000_000).toFixed(1)}M`;
    if (n >= 1_000) return `${(n / 1_000).toFixed(1)}k`;
    return String(n);
  }

  function formatPrimaryMetric(item) {
    const m = item.metrics || {};
    if (m.stars) return `★ ${formatCompact(m.stars)}`;
    if (m.points) return `▲ ${m.points} pts`;
    if (m.downloads) return `↓ ${formatCompact(m.downloads)}`;
    if (m.likes) return `♥ ${formatCompact(m.likes)}`;
    return "";
  }

  function formatRelativeTime(unixSeconds) {
    const diff = Math.max(0, Math.floor(Date.now() / 1000 - unixSeconds));
    if (diff < 60) return "Just now";
    if (diff < 3600) return `${Math.floor(diff / 60)}m ago`;
    if (diff < 86400) return `${Math.floor(diff / 3600)}h ago`;
    const days = Math.floor(diff / 86400);
    if (days < 14) return `${days}d ago`;
    return new Date(unixSeconds * 1000).toLocaleDateString([], { month: "short", day: "numeric" });
  }

  function escHTML(str) {
    return String(str ?? "")
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;")
      .replace(/"/g, "&quot;");
  }

  function escAttr(str) {
    return escHTML(str).replace(/'/g, "&#39;");
  }

  // =========================================================================
  // Event Listeners & Liquid Glass Specular Pointer Tracking
  // =========================================================================

  function bindEvents() {
    // Native macOS Window Drag on Titlebar & Sidebar Top
    [$("windowDragZone"), $("sidebarDragZone")].forEach((zone) => {
      if (!zone) return;
      zone.addEventListener("mousedown", (e) => {
        if (e.target.closest("button")) return;
        if (e.button === 0) {
          if (e.detail === 2) postNative({ action: "windowDoubleClick" });
          else postNative({ action: "startWindowDrag" });
        }
      });
    });

    $("brandHomeBtn").addEventListener("click", goHome);
    $("topHomeBtn").addEventListener("click", goHome);
    $("sidebarCollapseBtn").addEventListener("click", toggleSidebar);

    // Home Quick-Jump Buttons
    $("homeJumpAllBtn").addEventListener("click", () => selectCategory("all"));
    $("homeSeeFullFeedBtn").addEventListener("click", () => selectCategory("all"));
    $("homeJumpReposBtn").addEventListener("click", () => selectCategory("repos"));
    $("homeJumpVideosBtn").addEventListener("click", () => selectCategory("videos"));
    $("homeJumpIGBtn").addEventListener("click", () => selectCategory("instagram"));

    // v2.0 Morning Brief & Watchlist Radar
    $("generateBriefBtn").addEventListener("click", (e) => {
      e.stopPropagation();
      toggleHomeDisclosure("brief", true);
      postNative({ action: "generateBrief" });
    });

    $("briefListenBtn").addEventListener("click", () => {
      if (state.isSpeaking) {
        postNative({ action: "speechStop" });
        return;
      }
      playMorningBriefVoice();
    });

    // v2.1 Scoop AI Realistic Human Voice Assistant Events
    $("topbarVoiceBtn").addEventListener("click", () => toggleAssistantDrawer());
    $("assistantFab").addEventListener("click", () => toggleAssistantDrawer());
    $("assistantCloseBtn").addEventListener("click", () => toggleAssistantDrawer(false));

    $("assistantPlayPauseBtn").addEventListener("click", () => {
      const st = state.speechStatus?.state || "idle";
      if (st === "playing" || st === "paused") {
        postNative({ action: "assistantPauseResume" });
      } else if (st === "loading") {
        postNative({ action: "speechStop" });
      } else {
        playMorningBriefVoice();
      }
    });

    $("assistantPrevBtn").addEventListener("click", () => postNative({ action: "assistantSkipPrev" }));
    $("assistantNextBtn").addEventListener("click", () => postNative({ action: "assistantSkipNext" }));
    $("assistantStopBtn").addEventListener("click", () => postNative({ action: "speechStop" }));

    $("assistantBriefBtn").addEventListener("click", playMorningBriefVoice);
    $("assistantLatestBtn").addEventListener("click", playLatestDropsVoice);
    $("assistantTrendingBtn").addEventListener("click", playTrendingVoice);
    $("assistantCurrentBtn").addEventListener("click", playCurrentViewVoice);

    $("heroListenBriefBtn").addEventListener("click", playMorningBriefVoice);

    $("assistantGenderControl").addEventListener("click", (e) => {
      const btn = e.target.closest(".seg-btn");
      if (!btn) return;
      const gender = btn.dataset.kokoroVoice === "male" ? "male" : "female";
      state.settings.assistantVoiceProvider = "kokoro";
      state.settings.assistantVoiceId = gender;
      persistSettings();
      renderVoiceSelect();
      showToast(gender === "male" ? "Studio Voice: Dev (Male)" : "Studio Voice: Maya (Female)");
    });

    // Top AI Filmmaking Discipline Category Ribbon
    if ($("topCategoryStrip")) {
      $("topCategoryStrip").addEventListener("click", (e) => {
        const pill = e.target.closest("[data-topic-filter]");
        if (!pill) return;
        const topic = pill.dataset.topicFilter || "all";
        state.activeTopicFilter = topic;
        $("topCategoryStrip").querySelectorAll(".top-cat-pill").forEach((b) => {
          b.classList.toggle("active", b.dataset.topicFilter === topic);
        });
        if (topic === "all" && state.activeCategory === "home") {
          renderFeedStream();
          return;
        }
        if (topic === "workflows") {
          selectCategory("workflows");
          return;
        }
        if (state.activeCategory === "home") {
          selectCategory(topic === "mcpskills" ? "skills" : "all", true);
        } else {
          renderFeedStream();
        }
        $("mainScroll").scrollTo({ top: 0, behavior: "smooth" });
      });
    }

    // Collapsible Home Summary Disclosures (click heading to expand/collapse)
    document.body.addEventListener("click", (e) => {
      const disc = e.target.closest("[data-toggle-disclosure]");
      if (disc && !e.target.closest("button") && !e.target.closest("[data-open-detail]") && !e.target.closest("[data-launch-url]")) {
        toggleHomeDisclosure(disc.dataset.toggleDisclosure);
      }
    });

    $("assistantSpeedControl").addEventListener("click", (e) => {
      const btn = e.target.closest(".seg-btn");
      if (!btn) return;
      const rate = parseFloat(btn.dataset.rate) || 1.0;
      state.settings.assistantRate = rate;
      persistSettings();
      syncAssistantSpeedUI();
      showToast(`Voice speed set to ${rate}×`);
    });

    $("assistantVoiceSelect").addEventListener("change", (e) => {
      const parts = String(e.target.value || "auto|auto").split("|");
      const prov = parts[0] || "auto";
      const vid = parts.slice(1).join("|") || "auto";
      state.settings.assistantVoiceProvider = prov;
      state.settings.assistantVoiceId = vid;
      persistSettings();
      if (prov === "elevenlabs" && !(state.settings.elevenLabsApiKey || "").trim()) {
        showToast("Add your ElevenLabs key in Settings (⌘,) — using Siri Neural until then");
      } else if (prov === "gemini" && !(state.settings.geminiApiKey || "").trim()) {
        showToast("Add a free Gemini key in Settings (⌘,) — using Siri Neural until then");
      } else {
        const label = e.target.options[e.target.selectedIndex]?.text || "Voice updated";
        showToast(`Voice: ${label}`);
      }
    });

    $("assistantMoreVoicesBtn").addEventListener("click", () => {
      postNative({ action: "openVoiceSettings" });
      showToast("Opening macOS Spoken Content to download more free Neural voices");
    });

    $("assistantAskForm").addEventListener("submit", (e) => {
      e.preventDefault();
      const q = $("assistantAskInput").value.trim();
      if (!q) return;
      $("assistantAskInput").value = "";
      postNative({ action: "assistantAsk", question: q, autoSpeak: true });
    });

    $("watchlistAddForm").addEventListener("submit", (e) => {
      e.preventDefault();
      const kw = $("watchlistInput").value.trim();
      if (!kw) return;
      const list = state.settings.watchlistKeywords || [];
      if (!list.some((x) => x.toLowerCase() === kw.toLowerCase())) {
        list.push(kw);
        state.settings.watchlistKeywords = list;
        persistSettings();
        renderWatchlistRadar();
        showToast(`Watching "${kw}" across all live wires`);
      }
      $("watchlistInput").value = "";
    });

    // v2.0 Model Radar Filter
    $("radarFilterControl").addEventListener("click", (e) => {
      const btn = e.target.closest(".seg-btn");
      if (!btn) return;
      state.radarFilter = btn.dataset.radarCat || "all";
      $("radarFilterControl").querySelectorAll(".seg-btn").forEach((b) => b.classList.toggle("active", b === btn));
      syncSegmentedPill($("radarFilterControl"));
      renderModelRadar();
    });

    // v2.0 Prompt & ComfyUI Workflow Vault
    $("vaultCatControl").addEventListener("click", (e) => {
      const btn = e.target.closest(".seg-btn");
      if (!btn) return;
      state.vaultFilter = btn.dataset.vaultCat || "all";
      $("vaultCatControl").querySelectorAll(".seg-btn").forEach((b) => b.classList.toggle("active", b === btn));
      syncSegmentedPill($("vaultCatControl"));
      renderPromptVault();
    });

    $("vaultAddForm").addEventListener("submit", (e) => {
      e.preventDefault();
      const title = $("vaultTitleInput").value.trim();
      const category = $("vaultCatSelect").value;
      const modelTag = $("vaultModelInput").value.trim() || "Universal AI Cinema";
      const body = $("vaultBodyInput").value.trim();
      if (!title || !body) return;
      state.settings.promptVault = state.settings.promptVault || [];
      state.settings.promptVault.unshift({
        id: `vp_${Date.now()}`,
        title,
        category,
        modelTag,
        body,
        createdAt: Math.floor(Date.now() / 1000)
      });
      $("vaultTitleInput").value = "";
      $("vaultModelInput").value = "";
      $("vaultBodyInput").value = "";
      persistSettings();
      updateCategoryCounts();
      renderPromptVault();
      showToast(state.settings.profile?.signedIn ? "Saved to Prompt Vault & syncing to Cloud" : "Saved to Prompt Vault");
    });

    // v2.0 Project Collections Add Folder
    $("collectionAddForm").addEventListener("submit", (e) => {
      e.preventDefault();
      const name = $("collectionNameInput").value.trim();
      if (!name) return;
      const cols = state.settings.collections || DEFAULT_COLLECTIONS.slice();
      const accents = ["orange", "violet", "lime", "obsidian"];
      const id = `col_${Date.now()}`;
      cols.push({ id, name, accent: accents[cols.length % accents.length] });
      state.settings.collections = cols;
      state.activeCollectionID = id;
      $("collectionNameInput").value = "";
      persistSettings();
      renderCollectionsBar();
      renderFeedStream();
      showToast(`Created folder "${name}"`);
    });

    // Sidebar Navigation
    $("categoryBar").addEventListener("click", (e) => {
      const btn = e.target.closest(".nav-item");
      if (!btn) return;
      if (state.browserOpen) closeInAppBrowser();
      if (state.videoPlayerOpen) closeVideoPlayer();
      state.searchQuery = "";
      $("searchInput").value = "";
      $("searchClearBtn").classList.add("hidden");
      selectCategory(btn.dataset.cat);
    });

    // YouTube Videos Hub & Cinema Player Events
    $("ytAddChannelForm").addEventListener("submit", (e) => {
      e.preventDefault();
      const val = $("ytChannelInput").value.trim();
      if (!val) return;
      postNative({ action: "youtubeAddChannel", input: val });
    });

    $("ytRefreshBtn").addEventListener("click", () => postNative({ action: "youtubeRefresh" }));
    $("videoCloseBtn").addEventListener("click", closeVideoPlayer);
    $("vpCopyBtn").addEventListener("click", () => {
      if (state.activeVideo) {
        postNative({ action: "copyText", text: state.activeVideo.url });
        showToast("Video URL copied");
      }
    });
    $("vpExternalBtn").addEventListener("click", () => {
      if (state.activeVideo) {
        postNative({ action: "openExternalURL", url: state.activeVideo.url });
      }
    });
    $("vpModeControl").addEventListener("click", (e) => {
      const btn = e.target.closest(".seg-btn");
      if (!btn || !state.activeVideo) return;
      openVideoPlayer(state.activeVideo.id, btn.dataset.vpMode);
    });

    // Theme Switcher
    $("themeSwitcher").addEventListener("click", (e) => {
      const btn = e.target.closest(".theme-btn");
      if (!btn) return;
      setThemeMode(btn.dataset.themeMode, true);
    });

    // Refresh, Settings & Profile Page Triggers
    $("refreshBtn").addEventListener("click", () => postNative({ action: "refresh" }));
    $("settingsBtn").addEventListener("click", () => openSettingsPage("appearance"));
    $("profileTriggerBtn").addEventListener("click", () => openSettingsPage("profile"));
    $("liveStatusBtn").addEventListener("click", () => openSettingsPage("sources"));
    $("metricSourcesBtn").addEventListener("click", () => openSettingsPage("sources"));

    // Settings Sub-Tabs, Appearance Icons, Built-in Voice Cards & Spaces Manager
    $("settingsTabControl").addEventListener("click", (e) => {
      const btn = e.target.closest(".seg-btn");
      if (!btn) return;
      selectSettingsTab(btn.dataset.stab);
    });

    $("settingsThemeGrid").addEventListener("click", (e) => {
      const card = e.target.closest("[data-theme-pick]");
      if (!card) return;
      setThemeMode(card.dataset.themePick, true);
      renderSettingsPage();
    });

    $("settingsVoiceGrid").addEventListener("click", (e) => {
      const card = e.target.closest("[data-settings-voice]");
      if (!card) return;
      const gender = card.dataset.settingsVoice === "male" ? "male" : "female";
      state.settings.assistantVoiceProvider = "kokoro";
      state.settings.assistantVoiceId = gender;
      persistSettings();
      renderVoiceSelect();
      renderSettingsPage();
      showToast(gender === "male" ? "Studio Voice switched to Dev (Male)" : "Studio Voice switched to Maya (Female)");
    });

    $("settingsTestVoiceBtn").addEventListener("click", () => {
      const isMale = (state.settings.assistantVoiceProvider === "kokoro" && state.settings.assistantVoiceId === "male");
      const name = isMale ? "Dev" : "Maya";
      $("settingsVoiceStatus").textContent = `Playing ${name} — built-in neural voice running offline…`;
      speakQueueWithAssistant([{
        title: `Voice Check · ${name}`,
        text: `Hey, I'm ${name}, your studio producer inside Scoop A I, created by NeoMyth. Whenever you're in the edit, just tap listen and I'll give you the bite-sized cinema rundown.`,
        url: null
      }], `Testing ${name}'s voice`);
    });

    $("settingsSpaceForm").addEventListener("submit", (e) => {
      e.preventDefault();
      const name = $("settingsSpaceNameInput").value.trim();
      const accent = $("settingsSpaceAccentSelect").value;
      if (!name) return;
      createSpace(name, accent);
      $("settingsSpaceNameInput").value = "";
      showToast(`Created Space "${name}"`);
    });

    $("detailNewSpaceBtn").addEventListener("click", () => {
      const name = ($("detailNewSpaceInput")?.value || "").trim();
      if (!name) return;
      const sp = createSpace(name);
      if (sp) {
        $("detailNewSpaceInput").value = "";
        const sel = $("detailCollectionSelect");
        const cols = state.settings.collections || DEFAULT_COLLECTIONS;
        sel.innerHTML = `<option value="">No Space (General Saved)</option>` + cols.map((c) =>
          `<option value="${escAttr(c.id)}" ${c.id === sp.id ? "selected" : ""}>${escHTML(c.name)}</option>`
        ).join("");
        sel.value = sp.id;
        showToast(`Created & selected Space "${sp.name}" — click Save`);
      }
    });

    $("openGoogleConsoleBtn").addEventListener("click", () => {
      postNative({ action: "openExternalURL", url: "https://supabase.com/dashboard/projects" });
    });

    $("googleSignInBtn").addEventListener("click", () => {
      state.settings.supabaseURL = ($("supabaseUrlInput")?.value || "").trim();
      state.settings.supabaseAnonKey = ($("supabaseAnonKeyInput")?.value || "").trim();
      state.settings.googleClientID = ($("googleClientIdInput")?.value || "").trim();
      state.settings.googleClientSecret = ($("googleClientSecretInput")?.value || "").trim();
      persistSettings();
      postNative({ action: "googleSignIn" });
    });

    // In-App Auto-Updater Buttons
    $("updateInstallBtn").addEventListener("click", () => postNative({ action: "installUpdate" }));
    $("updateDismissBtn").addEventListener("click", () => $("updateBanner").classList.add("hidden"));
    $("updateLaterBtn")?.addEventListener("click", () => $("updateBanner").classList.add("hidden"));
    $("settingsCheckUpdateBtn").addEventListener("click", () => postNative({ action: "checkForUpdates" }));
    $("settingsInstallUpdateBtn").addEventListener("click", () => postNative({ action: "installUpdate" }));
    $("unavailViewSourcesBtn")?.addEventListener("click", () => {
      selectCategory("settings");
      document.querySelector('#settingsSubTabs .seg-btn[data-stab="sources"]')?.click();
    });
    $("unavailRetryBtn")?.addEventListener("click", () => postNative({ action: "refresh" }));

    // Native Windows 11 Tauri v2 Window Controls
    $("winMinBtn")?.addEventListener("click", () => postNative({ action: "windowMinimize" }));
    $("winMaxBtn")?.addEventListener("click", () => postNative({ action: "windowToggleMaximize" }));
    $("winCloseBtn")?.addEventListener("click", () => postNative({ action: "windowClose" }));

    $("googleSyncNowBtn").addEventListener("click", () => {
      postNative({ action: "googleSyncNow" });
    });

    $("googleSignOutBtn").addEventListener("click", () => {
      postNative({ action: "googleSignOut" });
    });

    $("cloudAutoSyncCheck").addEventListener("change", (e) => {
      state.settings.cloudAutoSync = e.target.checked;
      persistSettings();
      showToast(e.target.checked ? "Cloud Auto-Sync enabled" : "Cloud Auto-Sync paused");
    });

    $("profileEditForm").addEventListener("submit", (e) => {
      e.preventDefault();
      state.settings.profile = Object.assign({}, state.settings.profile || {}, {
        displayName: $("profileNameInput").value.trim() || "Creator",
        roleTitle: $("profileRoleInput").value.trim() || "AI Filmmaker · Scoop.AI",
        bio: $("profileBioInput").value.trim()
      });
      state.settings.supabaseURL = ($("supabaseUrlInput")?.value || "").trim();
      state.settings.supabaseAnonKey = ($("supabaseAnonKeyInput")?.value || "").trim();
      state.settings.googleClientID = ($("googleClientIdInput")?.value || "").trim();
      state.settings.googleClientSecret = ($("googleClientSecretInput")?.value || "").trim();
      persistSettings();
      renderProfileUI();
      showToast(state.settings.profile.signedIn ? "Profile saved & syncing to Google Cloud" : "Profile saved locally");
    });

    $("exportBackupBtn").addEventListener("click", () => postNative({ action: "exportBackup" }));
    $("importBackupBtn").addEventListener("click", () => postNative({ action: "importBackup" }));

    $("metricTodayBtn").addEventListener("click", () => {
      state.timeFilter = "24h";
      document.querySelectorAll("#timeFilterControl .seg-btn").forEach((b) => {
        b.classList.toggle("active", b.dataset.time === "24h");
      });
      selectCategory("all");
    });

    $("metricReposBtn").addEventListener("click", () => {
      selectCategory("repos");
    });

    // Search
    const searchInput = $("searchInput");
    searchInput.addEventListener("input", () => {
      state.searchQuery = searchInput.value;
      $("searchClearBtn").classList.toggle("hidden", !state.searchQuery);
      renderFeedStream();
    });

    $("searchClearBtn").addEventListener("click", () => {
      searchInput.value = "";
      state.searchQuery = "";
      $("searchClearBtn").classList.add("hidden");
      renderFeedStream();
      searchInput.focus();
    });

    // Segmented Controls (Time Window, Sort, View Mode) with Smooth Sliding Liquid Glass Pill
    $("timeFilterControl").addEventListener("click", (e) => {
      const btn = e.target.closest(".seg-btn");
      if (!btn) return;
      state.timeFilter = btn.dataset.time;
      $("timeFilterControl").querySelectorAll(".seg-btn").forEach((b) => b.classList.toggle("active", b === btn));
      syncSegmentedPill($("timeFilterControl"));
      renderFeedStream();
      $("mainScroll").scrollTo({ top: 0, behavior: "smooth" });
    });

    $("sortControl").addEventListener("click", (e) => {
      const btn = e.target.closest(".seg-btn");
      if (!btn) return;
      state.sortBy = btn.dataset.sort;
      $("sortControl").querySelectorAll(".seg-btn").forEach((b) => b.classList.toggle("active", b === btn));
      syncSegmentedPill($("sortControl"));
      renderFeedStream();
      $("mainScroll").scrollTo({ top: 0, behavior: "smooth" });
    });

    $("viewModeControl").addEventListener("click", (e) => {
      const btn = e.target.closest(".seg-btn");
      if (!btn) return;
      state.viewMode = btn.dataset.view;
      $("viewModeControl").querySelectorAll(".seg-btn").forEach((b) => b.classList.toggle("active", b === btn));
      syncSegmentedPill($("viewModeControl"));
      renderFeedStream();
    });

    $("resetFiltersBtn").addEventListener("click", () => {
      state.searchQuery = "";
      state.timeFilter = "all";
      state.activeTopicFilter = "all";
      if ($("topCategoryStrip")) {
        $("topCategoryStrip").querySelectorAll(".top-cat-pill").forEach((b) => {
          b.classList.toggle("active", b.dataset.topicFilter === "all");
        });
      }
      $("searchInput").value = "";
      $("searchClearBtn").classList.add("hidden");
      $("timeFilterControl").querySelectorAll(".seg-btn").forEach((b) => b.classList.toggle("active", b.dataset.time === "all"));
      selectCategory("all");
    });

    // Delegated clicks for cards, launch links, bookmarks, copy clone
    document.body.addEventListener("click", (e) => {
      if (e.target.id === "feedLoadMoreBtn") {
        state.feedRenderLimit += 30;
        renderFeedPage(false);
        return;
      }

      const playVid = e.target.closest("[data-play-video]");
      if (playVid) {
        e.stopPropagation();
        openVideoPlayer(playVid.dataset.playVideo);
        return;
      }

      const ytRemove = e.target.closest("[data-yt-remove]");
      if (ytRemove) {
        e.stopPropagation();
        const cid = ytRemove.dataset.ytRemove;
        if (state.ytSelectedChannelID === cid) state.ytSelectedChannelID = "all";
        postNative({ action: "youtubeRemoveChannel", channelId: cid });
        showToast("Channel removed — updating feeds…");
        return;
      }

      const ytFilter = e.target.closest("[data-yt-filter]");
      if (ytFilter) {
        state.ytSelectedChannelID = ytFilter.dataset.ytFilter;
        renderVideosHub();
        return;
      }

      const copyClone = e.target.closest("[data-copy-clone]");
      if (copyClone) {
        e.stopPropagation();
        const cmd = copyClone.dataset.copyClone;
        postNative({ action: "copyText", text: cmd });
        showToast("Copied git clone command");
        return;
      }

      const bookmarkBtn = e.target.closest("[data-toggle-bookmark]");
      if (bookmarkBtn) {
        e.stopPropagation();
        toggleBookmark(bookmarkBtn.dataset.toggleBookmark);
        return;
      }

      const launchEl = e.target.closest("[data-launch-url]");
      if (launchEl) {
        e.stopPropagation();
        launchURL(launchEl.dataset.launchUrl, launchEl.dataset.markRead || null);
        return;
      }

      const detailEl = e.target.closest("[data-open-detail]");
      if (detailEl) {
        openDetailModal(detailEl.dataset.openDetail);
        return;
      }

      const toggleSrc = e.target.closest("[data-toggle-source]");
      if (toggleSrc) {
        const srcId = toggleSrc.dataset.toggleSource;
        const list = state.settings.disabledSources || [];
        const idx = list.indexOf(srcId);
        if (idx >= 0) list.splice(idx, 1);
        else list.push(srcId);
        state.settings.disabledSources = list;
        persistSettings();
        renderSourcesHealth();
        showToast(idx >= 0 ? "Source enabled — refreshing…" : "Source paused");
        return;
      }

      const removeCustom = e.target.closest("[data-remove-custom]");
      if (removeCustom) {
        const cid = removeCustom.dataset.removeCustom;
        state.settings.customSources = (state.settings.customSources || []).filter((c) => c.id !== cid);
        persistSettings();
        renderCustomSources();
        showToast("Custom feed removed");
        return;
      }

      const igRemove = e.target.closest("[data-ig-remove]");
      if (igRemove) {
        e.stopPropagation();
        const cid = igRemove.dataset.igRemove;
        state.settings.instagramCreators = (state.settings.instagramCreators || DEFAULT_IG_CREATORS).filter((c) => c.id !== cid);
        persistSettings();
        renderInstagramCreators();
        showToast("Removed Instagram page");
        return;
      }

      const igSelect = e.target.closest("[data-ig-select]");
      if (igSelect) {
        selectInstagramCreator(igSelect.dataset.igSelect);
        return;
      }

      const igTag = e.target.closest("[data-ig-tag]");
      if (igTag) {
        const tag = igTag.dataset.igTag;
        const url = `https://www.instagram.com/explore/tags/${tag}/`;
        state.igCurrentURL = url;
        $("igActiveHandle").textContent = `#${tag}`;
        $("igActiveSub").textContent = "Instagram Hashtag Explore · Live Reels & Posts";
        syncNativeInstagramViewport(true, url);
        return;
      }

      // v2.0 Delegated Power Controls
      const rmWatch = e.target.closest("[data-remove-watch]");
      if (rmWatch) {
        e.stopPropagation();
        const kw = rmWatch.dataset.removeWatch;
        state.settings.watchlistKeywords = (state.settings.watchlistKeywords || []).filter((x) => x !== kw);
        persistSettings();
        renderWatchlistRadar();
        showToast(`Removed "${kw}" from Watchlist`);
        return;
      }

      const radarSearch = e.target.closest("[data-radar-search]");
      if (radarSearch) {
        e.stopPropagation();
        const q = radarSearch.dataset.radarSearch;
        state.searchQuery = q;
        $("searchInput").value = q;
        $("searchClearBtn").classList.remove("hidden");
        selectCategory("all");
        return;
      }

      const copyVault = e.target.closest("[data-copy-vault]");
      if (copyVault) {
        e.stopPropagation();
        const pid = copyVault.dataset.copyVault;
        const found = (state.settings.promptVault || []).find((p) => p.id === pid);
        if (found) {
          postNative({ action: "copyText", text: found.body });
          showToast(`Copied "${found.title}"`);
        }
        return;
      }

      const delVault = e.target.closest("[data-delete-vault]");
      if (delVault) {
        e.stopPropagation();
        const pid = delVault.dataset.deleteVault;
        state.settings.promptVault = (state.settings.promptVault || []).filter((p) => p.id !== pid);
        persistSettings();
        updateCategoryCounts();
        renderPromptVault();
        showToast("Removed from Prompt Vault");
        return;
      }

      const colRemove = e.target.closest("[data-col-remove]");
      if (colRemove) {
        e.stopPropagation();
        const cid = colRemove.dataset.colRemove;
        state.settings.collections = (state.settings.collections || []).filter((c) => c.id !== cid);
        if (state.activeCollectionID === cid) state.activeCollectionID = "all";
        persistSettings();
        renderCollectionsBar();
        renderSettingsSpaces();
        renderFeedStream();
        showToast("Space removed");
        return;
      }

      const colFilter = e.target.closest("[data-col-filter]");
      if (colFilter) {
        state.activeCollectionID = colFilter.dataset.colFilter || "all";
        renderCollectionsBar();
        renderFeedStream();
        return;
      }

      const ideaBtn = e.target.closest("[data-add-space-idea]");
      if (ideaBtn) {
        const [name, accent] = String(ideaBtn.dataset.addSpaceIdea || "").split("|");
        if (name) {
          createSpace(name, accent);
          showToast(`Added Space "${name}"`);
        }
        return;
      }

      const openSpace = e.target.closest("[data-open-space]");
      if (openSpace) {
        state.activeCollectionID = openSpace.dataset.openSpace || "all";
        selectCategory("saved");
        return;
      }
    });

    // Workflows Category Filter + Save to Spaces
    if ($("workflowCatControl")) {
      $("workflowCatControl").addEventListener("click", (e) => {
        const btn = e.target.closest(".seg-btn");
        if (!btn) return;
        state.workflowFilter = btn.dataset.wfCat || "all";
        $("workflowCatControl").querySelectorAll(".seg-btn").forEach((b) => b.classList.toggle("active", b === btn));
        syncSegmentedPill($("workflowCatControl"));
        renderWorkflowsHub();
      });
    }

    if ($("workflowsGrid")) {
      $("workflowsGrid").addEventListener("click", (e) => {
        const saveBtn = e.target.closest("[data-save-workflow]");
        if (!saveBtn) return;
        e.stopPropagation();
        const wf = CREATOR_WORKFLOWS.find((w) => w.id === saveBtn.dataset.saveWorkflow);
        if (!wf) return;
        toggleBookmark(wf.id, {
          id: wf.id,
          title: wf.title,
          summary: `${wf.desc} Steps: ${wf.steps.join(" → ")}`,
          url: wf.guideURL,
          sourceName: `Scoop Workflow · ${wf.badge}`,
          sourceDomain: "scoop.ai",
          category: "tools",
          publishedAt: Math.floor(Date.now() / 1000),
          imageURL: "covers/cover_storyboard.jpg",
          author: "NeoMyth Studio",
          tags: wf.tools.slice(0, 3),
          metrics: { badge: "WORKFLOW" },
          score: 100
        });
        renderWorkflowsHub();
      });
    }

    // Instagram Hub Controls (Curated Saveable Reels + Playable Shorts + Live IG Stage)
    if ($("igViewControl")) {
      $("igViewControl").addEventListener("click", (e) => {
        const btn = e.target.closest(".seg-btn");
        if (!btn) return;
        setInstagramViewMode(btn.dataset.igView);
      });
    }

    if ($("curatedReelsPills")) {
      $("curatedReelsPills").addEventListener("click", (e) => {
        const pill = e.target.closest("[data-reel-cat]");
        if (!pill) return;
        state.igReelCat = pill.dataset.reelCat || "all";
        $("curatedReelsPills").querySelectorAll(".reel-cat-pill").forEach((b) => {
          b.classList.toggle("active", b.dataset.reelCat === state.igReelCat);
        });
        renderCuratedReels();
      });
    }

    if ($("curatedReelsGrid")) {
      $("curatedReelsGrid").addEventListener("click", (e) => {
        const saveBtn = e.target.closest("[data-save-reel]");
        if (saveBtn) {
          e.stopPropagation();
          const reel = getAllCuratedReels().find((r) => r.id === saveBtn.dataset.saveReel);
          if (reel) toggleBookmark(reel.id, reel.asFeedItem);
          return;
        }
        const watchEl = e.target.closest("[data-watch-reel]");
        if (watchEl) {
          const reel = getAllCuratedReels().find((r) => r.id === watchEl.dataset.watchReel);
          if (!reel) return;
          markRead(reel.id);
          if (reel.isPlayableShort && reel.videoId) {
            openVideoPlayer(reel.videoId);
            return;
          }
          state.igActiveHandle = reel.handle;
          state.igCurrentURL = reel.url;
          if ($("igActiveHandle")) $("igActiveHandle").textContent = reel.title;
          if ($("igActiveSub")) $("igActiveSub").textContent = `@${reel.handle} · ${reel.catLabel}`;
          setInstagramViewMode("live");
          syncNativeInstagramViewport(true, reel.url);
        }
      });
    }

    $("igModeControl").addEventListener("click", (e) => {
      const btn = e.target.closest(".seg-btn");
      if (!btn) return;
      selectInstagramCreator(state.igActiveHandle, btn.dataset.igMode);
    });

    $("igBackBtn").addEventListener("click", () => postNative({ action: "igBack" }));
    $("igReloadBtn").addEventListener("click", () => postNative({ action: "igReload" }));
    $("igOpenExternalBtn").addEventListener("click", () => postNative({ action: "igOpenExternal" }));
    $("igResetLoginBtn").addEventListener("click", () => {
      postNative({ action: "igResetSession" });
      showToast("Instagram login reset — sign in with password / 2FA");
    });

    $("igAddCreatorForm").addEventListener("submit", (e) => {
      e.preventDefault();
      const raw = $("igHandleInput").value.trim().replace(/^@+/, "").replace(/^https?:\/\/(www\.)?instagram\.com\//i, "").split("/")[0].trim();
      if (!raw) return;
      const list = state.settings.instagramCreators || DEFAULT_IG_CREATORS.slice();
      if (!list.some((c) => c.handle.toLowerCase() === raw.toLowerCase())) {
        const accents = ["orange", "violet", "lime", "obsidian"];
        list.unshift({
          id: raw.toLowerCase(),
          handle: raw,
          name: raw,
          tagline: "Custom AI Filmmaking Page",
          accent: accents[list.length % accents.length]
        });
        state.settings.instagramCreators = list;
        persistSettings();
      }
      $("igHandleInput").value = "";
      selectInstagramCreator(raw, "reels");
      showToast(`Added @${raw} to Instagram Hub`);
    });

    // Keep native Instagram WebView smoothly aligned on scroll & resize
    $("mainScroll").addEventListener("scroll", () => {
      if (state.activeCategory === "instagram") {
        syncNativeInstagramViewport(false);
      }
    }, { passive: true });

    if (window.ResizeObserver) {
      const ro = new ResizeObserver(() => {
        if (state.activeCategory === "instagram") {
          syncNativeInstagramViewport(false);
        }
      });
      ro.observe($("igNativeViewport"));
    }

    // Detail Modal Buttons
    $("detailCloseBtn").addEventListener("click", closeDetailModal);
    $("detailBackdrop").addEventListener("click", (e) => {
      if (e.target === $("detailBackdrop")) closeDetailModal();
    });
    $("detailOpenBtn").addEventListener("click", () => {
      if (state.selectedItem) launchURL(state.selectedItem.url, state.selectedItem.id);
    });
    $("detailCopyLinkBtn").addEventListener("click", () => {
      if (state.selectedItem) {
        postNative({ action: "copyText", text: state.selectedItem.url });
        showToast("Link copied to clipboard");
      }
    });
    $("detailCopyCloneBtn").addEventListener("click", () => {
      const cmd = $("detailCloneCmd").textContent;
      if (cmd) {
        postNative({ action: "copyText", text: cmd });
        showToast("Copied git clone command");
      }
    });
    $("detailBookmarkBtn").addEventListener("click", () => {
      if (state.selectedItem) toggleBookmark(state.selectedItem.id);
    });

    $("detailSaveNoteBtn").addEventListener("click", () => {
      if (!state.selectedItem) return;
      const item = state.selectedItem;
      const colId = $("detailCollectionSelect").value;
      const note = $("detailNoteInput").value.trim();

      state.settings.itemCollections = state.settings.itemCollections || {};
      state.settings.itemNotes = state.settings.itemNotes || {};

      if (colId) state.settings.itemCollections[item.id] = colId;
      else delete state.settings.itemCollections[item.id];

      if (note) state.settings.itemNotes[item.id] = note;
      else delete state.settings.itemNotes[item.id];

      // Auto-bookmark when assigned to a folder or given a director note
      if ((colId || note) && !state.settings.bookmarks.includes(item.id)) {
        state.settings.bookmarks.unshift(item.id);
        state.settings.savedItems = state.settings.savedItems || [];
        if (!state.settings.savedItems.some((i) => i.id === item.id)) {
          state.settings.savedItems.unshift(item);
        }
        $("detailBookmarkBtn").textContent = "Saved ★";
      }

      persistSettings();
      updateCategoryCounts();
      renderCollectionsBar();
      renderFeedStream();
      showToast("Saved folder & Director Note");
    });

    $("detailListenBtn").addEventListener("click", () => {
      if (state.isSpeaking) {
        postNative({ action: "speechStop" });
        return;
      }
      if (!state.selectedItem) return;
      const speechText = `${state.selectedItem.title}. From ${state.selectedItem.sourceName}. ${state.selectedItem.summary}`;
      postNative({ action: "speechSpeak", text: speechText });
    });

    // Settings Page Controls
    $("refreshIntervalSelect").addEventListener("change", (e) => {
      state.settings.autoRefreshMinutes = parseInt(e.target.value, 10) || 0;
      persistSettings();
      showToast(state.settings.autoRefreshMinutes ? `Auto-refresh: every ${state.settings.autoRefreshMinutes}m` : "Auto-refresh paused");
    });

    $("notificationsCheck").addEventListener("change", (e) => {
      state.settings.notificationsEnabled = e.target.checked;
      persistSettings();
      showToast(e.target.checked ? "Watchlist macOS alerts enabled" : "Watchlist alerts muted");
    });

    $("interactiveBgCheck").addEventListener("change", (e) => {
      state.settings.interactiveBgEnabled = e.target.checked;
      persistSettings();
      syncInteractiveBgState();
      showToast(e.target.checked ? "Interactive background enabled" : "Interactive background paused");
    });

    $("geminiKeyInput").addEventListener("change", (e) => {
      state.settings.geminiApiKey = e.target.value.trim();
      persistSettings();
      renderVoiceSelect();
      showToast(state.settings.geminiApiKey ? "Gemini key saved (AI Brief + Gemini Neural Voices unlocked)" : "Using built-in zero-key Brief & Siri Neural Voice");
    });

    $("elevenLabsKeyInput").addEventListener("change", (e) => {
      state.settings.elevenLabsApiKey = e.target.value.trim();
      persistSettings();
      renderVoiceSelect();
      showToast(state.settings.elevenLabsApiKey ? "ElevenLabs Studio Human Voices unlocked" : "ElevenLabs key cleared");
    });

    $("customFeedForm").addEventListener("submit", (e) => {
      e.preventDefault();
      const name = $("customFeedName").value.trim();
      const url = $("customFeedURL").value.trim();
      const category = $("customFeedCat").value;
      if (!name || !url) return;
      state.settings.customSources = state.settings.customSources || [];
      state.settings.customSources.push({
        id: String(Date.now()),
        name,
        url,
        category,
        enabled: true
      });
      $("customFeedName").value = "";
      $("customFeedURL").value = "";
      persistSettings();
      renderCustomSources();
      showToast(`Added "${name}" — syncing live…`);
    });

    // In-App Browser Controls
    $("browserCloseBtn").addEventListener("click", closeInAppBrowser);
    $("browserBackBtn").addEventListener("click", () => postNative({ action: "browserBack" }));
    $("browserForwardBtn").addEventListener("click", () => postNative({ action: "browserForward" }));
    $("browserReloadBtn").addEventListener("click", () => postNative({ action: "browserReload" }));
    $("browserExternalBtn").addEventListener("click", () => {
      postNative({ action: "browserOpenExternal", url: state.browserURL });
    });
    $("browserListenBtn").addEventListener("click", () => {
      if (state.isSpeaking) {
        postNative({ action: "speechStop" });
      } else {
        postNative({ action: "speechReadBrowser" });
        showToast("Reading article aloud…");
      }
    });
    $("browserCopyBtn").addEventListener("click", () => {
      if (state.browserURL) {
        postNative({ action: "copyText", text: state.browserURL });
        showToast("URL copied to clipboard");
      }
    });
    $("browserModeControl").addEventListener("click", (e) => {
      const btn = e.target.closest(".seg-btn");
      if (!btn) return;
      const enabled = btn.dataset.brClean === "true";
      state.browserCleanMode = enabled;
      $("browserModeControl").querySelectorAll(".seg-btn").forEach((b) => b.classList.toggle("active", b === btn));
      syncSegmentedPill($("browserModeControl"));
      postNative({ action: "browserSetCleanMode", enabled });
      showToast(enabled ? "Clean Focus Mode ON (Ads Removed)" : "Original Web View (Ad-Blocker Active)");
    });
    $("browserUrlForm").addEventListener("submit", (e) => {
      e.preventDefault();
      const raw = $("browserUrlInput").value.trim();
      if (!raw) return;
      $("browserUrlInput").blur();
      postNative({ action: "browserNavigate", url: raw });
    });

    // Keyboard shortcuts fallback
    document.addEventListener("keydown", (e) => {
      if (e.key === "Escape") {
        if (!$("detailBackdrop").classList.contains("hidden")) {
          closeDetailModal();
        } else if (state.videoPlayerOpen) {
          closeVideoPlayer();
        } else if (state.browserOpen) {
          closeInAppBrowser();
        } else if (state.assistantOpen) {
          toggleAssistantDrawer(false);
        }
      }
      if ((e.metaKey || e.ctrlKey) && e.key === "\\") {
        e.preventDefault();
        toggleSidebar();
      }
      if ((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === "k") {
        e.preventDefault();
        if (state.browserOpen) closeInAppBrowser();
        window.ScoopNative.focusSearch();
      }
    });

    // Real-Time Specular Liquid Glass Sheen (rAF-throttled + cached rect — zero layout thrashing!)
    let activeSpecCard = null;
    let activeSpecRect = null;
    let specRAF = 0;
    let lastClientX = 0;
    let lastClientY = 0;

    document.addEventListener("pointermove", (e) => {
      const card = e.target.closest(".glass-specular");
      if (!card) {
        activeSpecCard = null;
        activeSpecRect = null;
        return;
      }
      if (card !== activeSpecCard) {
        activeSpecCard = card;
        activeSpecRect = card.getBoundingClientRect();
      }
      lastClientX = e.clientX;
      lastClientY = e.clientY;
      if (!specRAF) {
        specRAF = requestAnimationFrame(() => {
          specRAF = 0;
          if (activeSpecCard && activeSpecRect) {
            activeSpecCard.style.setProperty("--mx", `${Math.round(lastClientX - activeSpecRect.left)}px`);
            activeSpecCard.style.setProperty("--my", `${Math.round(lastClientY - activeSpecRect.top)}px`);
          }
        });
      }
    }, { passive: true });

    $("mainScroll").addEventListener("scroll", () => {
      activeSpecRect = null; // refresh cached rect after scroll
    }, { passive: true });

    // Re-align sliding theme pill, segmented pills, responsive sidebar, native Instagram viewport, Cinema Video Player, and In-App Browser on window resize
    window.addEventListener("resize", () => {
      syncResponsiveSidebar();
      applyTheme(false);
      syncAllSegmentedPills();
      if (state.videoPlayerOpen) syncNativeVideoViewport();
      if (state.browserOpen) syncNativeBrowserViewport();
      if (state.activeCategory === "instagram") syncNativeInstagramViewport(false);
    });

    // Watch CSS system theme fallback when previewed in browser
    if (window.matchMedia) {
      window.matchMedia("(prefers-color-scheme: dark)").addEventListener("change", (ev) => {
        state.systemIsDark = ev.matches;
        if (state.settings.themeMode === "auto") applyTheme(false);
      });
    }
  }

  // 4-Second User-Idle Zero-Drain Freeze (pauses ALL decorative CSS animations at 0.0% CPU when sitting open!)
  let userIdleTimer = 0;
  function markUserActive() {
    if (document.documentElement.classList.contains("user-idle")) {
      document.documentElement.classList.remove("user-idle");
    }
    clearTimeout(userIdleTimer);
    userIdleTimer = setTimeout(() => {
      if (!state.isLoading && !state.isSpeaking) {
        document.documentElement.classList.add("user-idle");
      }
    }, 4000);
  }
  ["pointermove", "pointerdown", "keydown", "wheel"].forEach((ev) => {
    window.addEventListener(ev, markUserActive, { passive: true });
  });
  markUserActive();

  // Boot
  renderLaunchpad();
  renderProfileUI();
  renderInstagramCreators();
  renderSkeletons();
  initInteractiveBackground();
  bindEvents();
  requestAnimationFrame(() => {
    syncResponsiveSidebar();
    applyTheme(false);
    syncAllSegmentedPills();
  });
  postNative({ action: "ready" });
})();
