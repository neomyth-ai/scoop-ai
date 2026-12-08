import AVFoundation
import Foundation
import UserNotifications

// MARK: - GitHub README Preview & Skill Safety Inspector

struct RepoReadmeResult: Codable, Sendable {
    let repo: String
    let ok: Bool
    let snippet: String
    let installCommands: [String]
    let hasSkillFile: Bool
    let safetyNote: String
}

struct MorningBriefBullet: Codable, Sendable {
    let tag: String
    let headline: String
    let detail: String
    let url: String?
}

struct MorningBriefPayload: Codable, Sendable {
    let mode: String // "gemini" or "smart"
    let generatedAt: Double
    let subtitle: String
    let bullets: [MorningBriefBullet]
}

final class PowerToolsEngine: @unchecked Sendable {
    private let session: URLSession

    init() {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 14
        cfg.timeoutIntervalForResource = 22
        cfg.httpAdditionalHeaders = [
            "User-Agent": "Scoop.AI/2.0 (macOS; NeoMyth.AI)"
        ]
        self.session = URLSession(configuration: cfg)
    }

    // MARK: - 1. GitHub README.md + Auto Install Detector + Skill Safety Check

    func fetchRepoReadme(repoFullName: String) async -> RepoReadmeResult {
        let cleanRepo = repoFullName
            .replacingOccurrences(of: "https://github.com/", with: "")
            .replacingOccurrences(of: ".git", with: "")
            .trimmingCharacters(in: CharacterSet(charactersIn: "/ "))

        let candidates = [
            "https://raw.githubusercontent.com/\(cleanRepo)/HEAD/README.md",
            "https://raw.githubusercontent.com/\(cleanRepo)/main/README.md",
            "https://raw.githubusercontent.com/\(cleanRepo)/master/README.md"
        ]

        var rawMarkdown: String?
        for urlStr in candidates {
            guard let url = URL(string: urlStr) else { continue }
            if let (data, resp) = try? await session.data(from: url),
               let http = resp as? HTTPURLResponse, http.statusCode == 200,
               let text = String(data: data, encoding: .utf8), !text.isEmpty {
                rawMarkdown = text
                break
            }
        }

        // Quick check if repo includes SKILL.md
        var hasSkill = cleanRepo.lowercased().contains("skill")
        if !hasSkill, let skillURL = URL(string: "https://raw.githubusercontent.com/\(cleanRepo)/HEAD/SKILL.md") {
            var headReq = URLRequest(url: skillURL)
            headReq.httpMethod = "HEAD"
            if let (_, resp) = try? await session.data(for: headReq),
               let http = resp as? HTTPURLResponse, http.statusCode == 200 {
                hasSkill = true
            }
        }

        guard let md = rawMarkdown else {
            return RepoReadmeResult(
                repo: cleanRepo,
                ok: false,
                snippet: "README.md not found on default branch. Open the repo directly inside Scoop.AI to inspect files.",
                installCommands: ["git clone https://github.com/\(cleanRepo).git"],
                hasSkillFile: hasSkill,
                safetyNote: hasSkill ? "Skill repo detected — review SKILL.md & scripts before pinning." : "Open-source repo — review license & dependencies before running."
            )
        }

        // Extract install commands (pip, uv, npm, npx, brew, git clone, docker)
        var commands: [String] = []
        let lines = md.components(separatedBy: .newlines)
        let prefixes = ["pip install ", "pip3 install ", "uv pip install ", "npm install ", "npm i ", "npx ", "pnpm add ", "brew install ", "git clone "]
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: "$ ", with: "")
            let lower = trimmed.lowercased()
            if prefixes.contains(where: { lower.hasPrefix($0) }) && trimmed.count <= 140 {
                if !commands.contains(trimmed) {
                    commands.append(trimmed)
                }
            }
            if commands.count >= 4 { break }
        }
        let defaultClone = "git clone https://github.com/\(cleanRepo).git"
        if !commands.contains(where: { $0.lowercased().hasPrefix("git clone") }) {
            commands.insert(defaultClone, at: 0)
        }

        // Produce clean readable README excerpt (strip badge HTML/images & huge tables)
        var cleaned = md
        if let rxImg = try? NSRegularExpression(pattern: #"!\[[^\]]*\]\([^\)]+\)"#) {
            cleaned = rxImg.stringByReplacingMatches(in: cleaned, range: NSRange(cleaned.startIndex..., in: cleaned), withTemplate: "")
        }
        if let rxBadge = try? NSRegularExpression(pattern: #"<[^>]+>"#) {
            cleaned = rxBadge.stringByReplacingMatches(in: cleaned, range: NSRange(cleaned.startIndex..., in: cleaned), withTemplate: "")
        }
        if let rxBlank = try? NSRegularExpression(pattern: #"\n{3,}"#) {
            cleaned = rxBlank.stringByReplacingMatches(in: cleaned, range: NSRange(cleaned.startIndex..., in: cleaned), withTemplate: "\n\n")
        }
        cleaned = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.count > 2200 {
            cleaned = String(cleaned.prefix(2200)) + "\n…"
        }

        let safety = hasSkill
            ? "SKILL.md / Agent Skill detected — inspect scripts & diff before installing into your live skills folder."
            : "Verify repo license, Python/Node dependencies, and model weights before production use."

        return RepoReadmeResult(
            repo: cleanRepo,
            ok: true,
            snippet: cleaned,
            installCommands: Array(commands.prefix(4)),
            hasSkillFile: hasSkill,
            safetyNote: safety
        )
    }

    // MARK: - 2. 60-Second Executive Morning Brief (Gemini AI + Instant Zero-Key Fallback)

    func generateMorningBrief(items: [FeedItem], videos: [YouTubeVideo], keywords: [String], geminiApiKey: String?) async -> MorningBriefPayload {
        let trimmedKey = (geminiApiKey ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedKey.isEmpty,
           let aiBrief = await generateGeminiBrief(items: items, videos: videos, keywords: keywords, apiKey: trimmedKey) {
            return aiBrief
        }
        return buildInstantSmartBrief(items: items, videos: videos, keywords: keywords)
    }

    private func buildInstantSmartBrief(items: [FeedItem], videos: [YouTubeVideo], keywords: [String]) -> MorningBriefPayload {
        var bullets: [MorningBriefBullet] = []

        func biteSizeDetail(_ raw: String, fallback: String) -> String {
            var s = raw
                .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if s.isEmpty { return fallback }
            // Keep just the first crisp, natural sentence (~125 chars max) — never an awkward mid-word cut!
            if let dotRange = s.range(of: #"(?<=[a-z0-9])[\.\!\?](?=\s|$)"#, options: .regularExpression),
               s.distance(from: s.startIndex, to: dotRange.upperBound) >= 35,
               s.distance(from: s.startIndex, to: dotRange.upperBound) <= 145 {
                return String(s[..<dotRange.upperBound])
            }
            if s.count > 135 {
                let prefix = String(s.prefix(132))
                if let lastSpace = prefix.lastIndex(of: " ") {
                    return String(prefix[..<lastSpace]).trimmingCharacters(in: CharacterSet(charactersIn: " ,;:-")) + "."
                }
                return prefix + "."
            }
            return s.hasSuffix(".") || s.hasSuffix("!") || s.hasSuffix("?") ? s : s + "."
        }

        if let film = items.first(where: { $0.category == .filmmaking }) {
            bullets.append(MorningBriefBullet(
                tag: "AI CINEMA",
                headline: film.title,
                detail: biteSizeDetail(film.summary, fallback: "Fresh filmmaking story out of \(film.sourceName) worth a quick look before your next shoot."),
                url: film.url
            ))
        }
        if let repo = items.first(where: { $0.category == .repos }) {
            bullets.append(MorningBriefBullet(
                tag: "CINEMA REPO",
                headline: repo.title,
                detail: biteSizeDetail(repo.summary, fallback: "Trending open-source filmmaking repository gaining traction on GitHub."),
                url: repo.url
            ))
        }
        if let skill = items.first(where: { $0.category == .skills || $0.category == .tools }) {
            bullets.append(MorningBriefBullet(
                tag: "SKILL & MCP",
                headline: skill.title,
                detail: biteSizeDetail(skill.summary, fallback: "New filmmaking agent skill and post-production workflow tool from \(skill.sourceName)."),
                url: skill.url
            ))
        }
        if let model = items.first(where: { $0.category == .models }) {
            bullets.append(MorningBriefBullet(
                tag: "OPEN MODEL",
                headline: model.title,
                detail: biteSizeDetail(model.summary, fallback: "Fresh open-weight cinema model trending on Hugging Face for local video or audio pipelines."),
                url: model.url
            ))
        }
        if let vid = videos.first {
            bullets.append(MorningBriefBullet(
                tag: "ON SCREEN",
                headline: vid.title,
                detail: "\(vid.channelName) just dropped a new breakdown that's catching fire with AI filmmakers.",
                url: vid.url
            ))
        }

        let kwHits = items.filter { item in
            let hay = (item.title + " " + item.summary).lowercased()
            return keywords.contains { !($0.isEmpty) && hay.contains($0.lowercased()) }
        }.count

        return MorningBriefPayload(
            mode: "smart",
            generatedAt: Date().timeIntervalSince1970,
            subtitle: "Bite-sized director's rundown from \(items.count) AI cinema drops · \(kwHits) Watchlist hits",
            bullets: bullets
        )
    }

    private struct GeminiResp: Decodable {
        struct Candidate: Decodable {
            struct Content: Decodable {
                struct Part: Decodable { let text: String? }
                let parts: [Part]?
            }
            let content: Content?
        }
        let candidates: [Candidate]?
    }

    private func generateGeminiBrief(items: [FeedItem], videos: [YouTubeVideo], keywords: [String], apiKey: String) async -> MorningBriefPayload? {
        guard let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=\(apiKey)") else {
            return nil
        }

        let topLines = items.prefix(24).map { "[\($0.category.rawValue)] \($0.title) (\($0.sourceName)) URL:\($0.url)" }.joined(separator: "\n")
        let vidLines = videos.prefix(6).map { "[youtube] \($0.title) (\($0.channelName), \($0.views) views) URL:\($0.url)" }.joined(separator: "\n")
        let kwList = keywords.joined(separator: ", ")

        let prompt = """
        You are a warm, sharp creative producer chatting with an AI film director over morning coffee.
        Watchlist focus: \(kwList)
        From today's AI filmmaking drops below, write a STRICT JSON array of 5 bite-sized, conversational takeaways (never robotic, no clickbait punctuation or question marks, written to sound natural when spoken aloud):
        [{"tag":"AI CINEMA|CINEMA REPO|SKILL & MCP|OPEN MODEL|ON SCREEN","headline":"clean short takeaway title","detail":"1 short conversational sentence explaining why a filmmaker should care right now","url":"exact URL from list"}]
        Return ONLY valid JSON array, no markdown fences.

        LIVE DROPS:
        \(topLines)
        \(vidLines)
        """

        let bodyObj: [String: Any] = [
            "contents": [["parts": [["text": prompt]]]],
            "generationConfig": ["temperature": 0.3, "responseMimeType": "application/json"]
        ]
        guard let bodyData = try? JSONSerialization.data(withJSONObject: bodyObj) else { return nil }

        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = bodyData

        guard let (data, resp) = try? await session.data(for: req),
              let http = resp as? HTTPURLResponse, http.statusCode == 200,
              let decoded = try? JSONDecoder().decode(GeminiResp.self, from: data),
              let text = decoded.candidates?.first?.content?.parts?.first?.text,
              let jsonData = text.data(using: .utf8),
              let bullets = try? JSONDecoder().decode([MorningBriefBullet].self, from: jsonData),
              !bullets.isEmpty else {
            return nil
        }

        return MorningBriefPayload(
            mode: "gemini",
            generatedAt: Date().timeIntervalSince1970,
            subtitle: "Gemini 2.5 Flash Executive Brief · distilled from \(items.count) live drops & top videos",
            bullets: Array(bullets.prefix(5))
        )
    }

    // MARK: - 2B. AI Voice Assistant Q&A Over Live Feed

    struct AssistantRelatedItem: Codable, Sendable {
        let title: String
        let source: String
        let url: String
    }

    struct AssistantAnswer: Codable, Sendable {
        let question: String
        let headline: String
        let spokenScript: String
        let mode: String // "gemini" or "smart"
        let related: [AssistantRelatedItem]
    }

    func askAssistant(question: String, items: [FeedItem], videos: [YouTubeVideo], keywords: [String], geminiApiKey: String?) async -> AssistantAnswer {
        let q = question.trimmingCharacters(in: .whitespacesAndNewlines)
        let tokens = q.lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count >= 2 && !["what", "whats", "the", "for", "with", "about", "read", "tell", "give", "today", "latest", "news", "from", "this", "that", "have", "show", "some", "best", "any"].contains($0) }

        // Rank matching live items
        let scored: [(FeedItem, Int)] = items.map { item in
            let hay = (item.title + " " + item.summary + " " + item.sourceName + " " + item.tags.joined(separator: " ")).lowercased()
            var score = 0
            for tok in tokens {
                if item.title.lowercased().contains(tok) { score += 5 }
                else if hay.contains(tok) { score += 2 }
            }
            return (item, score)
        }
        let matchedItems = scored.filter { $0.1 > 0 }.sorted { $0.1 > $1.1 }.prefix(6).map { $0.0 }
        let contextItems = matchedItems.isEmpty ? Array(items.prefix(8)) : Array(matchedItems)

        let trimmedKey = (geminiApiKey ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedKey.isEmpty,
           let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=\(trimmedKey)") {
            let feedContext = contextItems.map { "[\($0.category.rawValue)] \($0.title) (\($0.sourceName)): \(String($0.summary.prefix(160)))" }.joined(separator: "\n")
            let vidContext = videos.prefix(4).map { "[youtube] \($0.title) by \($0.channelName)" }.joined(separator: "\n")
            let prompt = """
            You are Scoop, a warm, sharp, conversational AI filmmaking studio assistant briefing a director out loud.
            Answer the user's question in 3 to 5 crisp, natural spoken sentences (no markdown bullets, no asterisks, no URLs, ready to be read aloud by a human voice actor).
            Question: \(q)
            Live Feed Context:
            \(feedContext)
            \(vidContext)
            """
            let bodyObj: [String: Any] = [
                "contents": [["parts": [["text": prompt]]]],
                "generationConfig": ["temperature": 0.45]
            ]
            if let bodyData = try? JSONSerialization.data(withJSONObject: bodyObj) {
                var req = URLRequest(url: url)
                req.httpMethod = "POST"
                req.setValue("application/json", forHTTPHeaderField: "Content-Type")
                req.httpBody = bodyData
                if let (data, resp) = try? await session.data(for: req),
                   let http = resp as? HTTPURLResponse, http.statusCode == 200,
                   let decoded = try? JSONDecoder().decode(GeminiResp.self, from: data),
                   let rawText = decoded.candidates?.first?.content?.parts?.first?.text {
                    let clean = rawText
                        .replacingOccurrences(of: "**", with: "")
                        .replacingOccurrences(of: "*", with: "")
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                    if !clean.isEmpty {
                        return AssistantAnswer(
                            question: q,
                            headline: matchedItems.isEmpty ? "Scoop AI Studio Answer" : "Live Intelligence on \"\(q)\"",
                            spokenScript: clean,
                            mode: "gemini",
                            related: contextItems.prefix(4).map { AssistantRelatedItem(title: $0.title, source: $0.sourceName, url: $0.url) }
                        )
                    }
                }
            }
        }

        // Instant zero-key conversational anchor response
        let topPicks = Array(contextItems.prefix(3))
        if topPicks.isEmpty {
            return AssistantAnswer(
                question: q,
                headline: "Waiting for Live Wires",
                spokenScript: "Your live wires are still syncing. Hit refresh and ask me again in a moment.",
                mode: "smart",
                related: []
            )
        }

        let intro = matchedItems.isEmpty
            ? "Here are the top highlights across your live AI filmmaking feed right now."
            : "I found \(matchedItems.count) live drops matching your question."
        let parts = topPicks.enumerated().map { idx, item -> String in
            let lead = idx == 0 ? "First" : (idx == 1 ? "Next" : "And finally")
            let sum = String(item.summary.prefix(135)).trimmingCharacters(in: .whitespacesAndNewlines)
            return "\(lead), from \(item.sourceName): \(item.title). \(sum)"
        }
        return AssistantAnswer(
            question: q,
            headline: matchedItems.isEmpty ? "Top Live Highlights" : "\(matchedItems.count) Live Matches",
            spokenScript: ([intro] + parts).joined(separator: " "),
            mode: "smart",
            related: topPicks.map { AssistantRelatedItem(title: $0.title, source: $0.sourceName, url: $0.url) }
        )
    }
}

// MARK: - 3. Studio Multi-Engine Realistic Human Voice Assistant Player

struct VoiceOption: Codable, Sendable {
    let id: String
    let name: String
    let provider: String // "apple", "gemini", "elevenlabs"
    let subtitle: String
    let qualityTier: Int // 3=Studio/Premium, 2=Neural/Enhanced, 1=Standard
}

struct SpeechSegment: Codable, Sendable {
    let title: String
    let text: String
    let url: String?
}

struct SpeechStatusPayload: Codable, Sendable {
    let state: String // "idle", "loading", "playing", "paused"
    let provider: String
    let voiceName: String
    let segmentIndex: Int
    let totalSegments: Int
    let currentTitle: String
    let currentText: String
    let currentURL: String?
}

private final class ProcessRegistry: @unchecked Sendable {
    private let lock = NSLock()
    private var procs: [Process] = []

    func add(_ proc: Process) {
        lock.lock()
        procs.append(proc)
        lock.unlock()
    }

    func remove(_ proc: Process) {
        lock.lock()
        procs.removeAll { $0 === proc }
        lock.unlock()
    }

    func terminateAll() {
        lock.lock()
        let toKill = procs
        procs.removeAll()
        lock.unlock()
        for proc in toKill where proc.isRunning {
            proc.terminate()
        }
    }
}

@MainActor
final class SpeechReader: NSObject, AVSpeechSynthesizerDelegate, AVAudioPlayerDelegate {
    private let synth = AVSpeechSynthesizer()
    private var audioPlayer: AVAudioPlayer?
    private let ttsSession: URLSession

    private var queue: [SpeechSegment] = []
    private var currentIndex: Int = 0
    private var activeProvider: String = "kokoro"
    private var activeVoiceID: String = "female"
    private var activeVoiceName: String = "Maya · Built-in Neural"
    private var activeRate: Double = 1.0
    private var activeElevenKey: String = ""
    private var activeGeminiKey: String = ""
    private var playbackToken: Int = 0
    private var isPausedState: Bool = false
    private var isLoadingAudio: Bool = false

    var onStateChange: ((Bool) -> Void)?
    var onStatusChange: ((SpeechStatusPayload) -> Void)?

    private static let excludedNoveltyNames: Set<String> = [
        "albert", "bad news", "bahh", "bells", "boing", "bubbles", "cellos",
        "good news", "jester", "junior", "organ", "superstar", "trinoids",
        "whisper", "wobble", "zarvox", "fred", "ralph", "kathy", "grandma", "grandpa"
    ]

    static let elevenLabsVoices: [VoiceOption] = [
        VoiceOption(id: "9BWtsMINqrJLrRacOk9x", name: "Aria (Studio Host)", provider: "elevenlabs", subtitle: "ElevenLabs · Expressive Cinema Anchor", qualityTier: 3),
        VoiceOption(id: "CwhRBWXzGAHq8TQ4Fs17", name: "Roger (Executive)", provider: "elevenlabs", subtitle: "ElevenLabs · Warm Confident Male", qualityTier: 3),
        VoiceOption(id: "EXAVITQu4vr4xnSDxMaL", name: "Sarah (Natural)", provider: "elevenlabs", subtitle: "ElevenLabs · Crisp Studio Female", qualityTier: 3),
        VoiceOption(id: "JBFqnCBsd6RMkjVDRZzb", name: "George (British)", provider: "elevenlabs", subtitle: "ElevenLabs · Documentary Narrator", qualityTier: 3),
        VoiceOption(id: "IKne3meq5aSn9XLyUdCD", name: "Charlie (Director)", provider: "elevenlabs", subtitle: "ElevenLabs · Conversational Creative", qualityTier: 3),
        VoiceOption(id: "nPczCjzI2devNBz1zQrb", name: "Brian (Deep Cinema)", provider: "elevenlabs", subtitle: "ElevenLabs · Rich Broadcast Baritone", qualityTier: 3)
    ]

    static let geminiVoices: [VoiceOption] = [
        VoiceOption(id: "Kore", name: "Kore (Gemini Neural)", provider: "gemini", subtitle: "Gemini 2.5 TTS · Firm Studio Anchor", qualityTier: 3),
        VoiceOption(id: "Aoede", name: "Aoede (Gemini Neural)", provider: "gemini", subtitle: "Gemini 2.5 TTS · Breezy Natural Host", qualityTier: 3),
        VoiceOption(id: "Charon", name: "Charon (Gemini Neural)", provider: "gemini", subtitle: "Gemini 2.5 TTS · Informative Deep Male", qualityTier: 3),
        VoiceOption(id: "Fenrir", name: "Fenrir (Gemini Neural)", provider: "gemini", subtitle: "Gemini 2.5 TTS · Energetic Director", qualityTier: 3),
        VoiceOption(id: "Puck", name: "Puck (Gemini Neural)", provider: "gemini", subtitle: "Gemini 2.5 TTS · Upbeat Creative", qualityTier: 3),
        VoiceOption(id: "Zephyr", name: "Zephyr (Gemini Neural)", provider: "gemini", subtitle: "Gemini 2.5 TTS · Bright Clear Narrator", qualityTier: 3)
    ]

    static let kokoroVoices: [VoiceOption] = [
        VoiceOption(id: "female", name: "Maya · Female", provider: "kokoro", subtitle: "Built-in Neural Human Voice · Warm Studio Producer", qualityTier: 3),
        VoiceOption(id: "male", name: "Dev · Male", provider: "kokoro", subtitle: "Built-in Neural Human Voice · Crisp Cinema Anchor", qualityTier: 3)
    ]

    private let procRegistry = ProcessRegistry()
    private var prefetchCache: [Int: URL] = [:]
    private var prefetchInFlight: Set<Int> = []

    override init() {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 24
        cfg.timeoutIntervalForResource = 45
        self.ttsSession = URLSession(configuration: cfg)
        super.init()
        synth.delegate = self
    }

    var isSpeaking: Bool {
        isLoadingAudio || synth.isSpeaking || (audioPlayer?.isPlaying == true)
    }

    private func bundledKokoroPaths() -> (bin: URL, lib: URL, model: URL, voices: URL, tokens: URL, dataDir: URL)? {
        guard let res = Bundle.main.resourceURL else { return nil }
        let tts = res.appendingPathComponent("tts", isDirectory: true)
        let bin = tts.appendingPathComponent("bin/sherpa-onnx-offline-tts")
        let lib = tts.appendingPathComponent("lib", isDirectory: true)
        let kDir = tts.appendingPathComponent("kokoro-int8-en-v0_19", isDirectory: true)
        let model = kDir.appendingPathComponent("model.int8.onnx")
        let voices = kDir.appendingPathComponent("voices.bin")
        let tokens = kDir.appendingPathComponent("tokens.txt")
        let dataDir = kDir.appendingPathComponent("espeak-ng-data", isDirectory: true)
        let fm = FileManager.default
        guard fm.isExecutableFile(atPath: bin.path), fm.fileExists(atPath: model.path) else { return nil }
        return (bin, lib, model, voices, tokens, dataDir)
    }

    // Enumerate built-in Kokoro-82M Female & Male voices first (zero API keys, 100% local)
    func availableVoices() -> [VoiceOption] {
        var result: [VoiceOption] = Self.kokoroVoices

        let appleRaw = AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language.hasPrefix("en") }
            .filter { !Self.excludedNoveltyNames.contains($0.name.lowercased()) }
            .filter { !$0.identifier.contains(".eloquence.") && !$0.identifier.contains("speech.synthesis.voice") }

        var seenIds = Set<String>()
        let sortedApple = appleRaw.sorted { a, b in
            let sa = appleVoiceScore(a)
            let sb = appleVoiceScore(b)
            if sa != sb { return sa > sb }
            return a.name < b.name
        }

        for v in sortedApple {
            guard !seenIds.contains(v.identifier) else { continue }
            seenIds.insert(v.identifier)
            let isSiri = v.identifier.lowercased().contains("siri")
            let isPrem = v.quality == .premium
            let isEnh = v.quality == .enhanced
            let labelName: String
            if isSiri {
                let tail = v.identifier.components(separatedBy: ".").last ?? v.name
                labelName = "Siri Neural · \(tail)"
            } else if isPrem {
                labelName = "\(v.name) (Premium Neural)"
            } else if isEnh {
                labelName = "\(v.name) (Enhanced)"
            } else {
                labelName = "\(v.name) (\(v.language))"
            }
            let tier = (isPrem || isSiri) ? 3 : (isEnh ? 2 : 1)
            let sub = isSiri ? "Built-in Apple Siri Neural · Free" : (isPrem ? "Apple Premium Neural · Free" : "Apple Human Voice · \(v.language)")
            result.append(VoiceOption(id: v.identifier, name: labelName, provider: "apple", subtitle: sub, qualityTier: tier))
        }

        result.append(contentsOf: Self.geminiVoices)
        result.append(contentsOf: Self.elevenLabsVoices)
        return result
    }

    private func appleVoiceScore(_ v: AVSpeechSynthesisVoice) -> Int {
        var score = v.quality.rawValue * 100
        let id = v.identifier.lowercased()
        if id.contains("siri.natural") { score += 260 }
        else if id.contains("siri") { score += 220 }
        if v.quality == .premium { score += 300 }
        if v.language == "en-US" { score += 30 }
        else if v.language == "en-GB" { score += 22 }
        else if v.language == "en-IN" { score += 18 }
        if id.contains("super-compact") { score -= 40 }
        return score
    }

    private func bestAppleVoice(preferredId: String?) -> AVSpeechSynthesisVoice? {
        if let pid = preferredId, !pid.isEmpty, pid != "auto",
           let exact = AVSpeechSynthesisVoice(identifier: pid) {
            return exact
        }
        let candidates = AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language.hasPrefix("en") }
            .filter { !Self.excludedNoveltyNames.contains($0.name.lowercased()) }
            .filter { !$0.identifier.contains(".eloquence.") && !$0.identifier.contains("speech.synthesis.voice") }
            .sorted { appleVoiceScore($0) > appleVoiceScore($1) }
        return candidates.first ?? AVSpeechSynthesisVoice(language: "en-US")
    }

    // Convenience single-text entry (used by Story Inspector & Browser Listen)
    func speak(text: String, title: String = "Scoop.AI Reader", provider: String = "auto", voiceId: String = "auto", rate: Double = 1.0, elevenLabsKey: String = "", geminiKey: String = "") {
        let seg = SpeechSegment(title: title, text: text, url: nil)
        speakQueue(segments: [seg], provider: provider, voiceId: voiceId, rate: rate, elevenLabsKey: elevenLabsKey, geminiKey: geminiKey)
    }

    func speakQueue(segments: [SpeechSegment], provider: String, voiceId: String, rate: Double, elevenLabsKey: String, geminiKey: String) {
        let valid = segments.filter { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
        guard !valid.isEmpty else { return }

        stopInternal(emitIdle: false)
        playbackToken += 1
        queue = valid
        currentIndex = 0
        isPausedState = false
        activeRate = min(max(rate, 0.8), 1.4)
        activeElevenKey = elevenLabsKey.trimmingCharacters(in: .whitespacesAndNewlines)
        activeGeminiKey = geminiKey.trimmingCharacters(in: .whitespacesAndNewlines)

        // Resolve provider cleanly — Built-in On-Device Kokoro-82M Neural is primary default!
        if provider == "elevenlabs" && !activeElevenKey.isEmpty {
            activeProvider = "elevenlabs"
        } else if provider == "gemini" && !activeGeminiKey.isEmpty {
            activeProvider = "gemini"
        } else if provider == "apple" {
            activeProvider = "apple"
        } else if bundledKokoroPaths() != nil {
            activeProvider = "kokoro"
        } else if !activeElevenKey.isEmpty {
            activeProvider = "elevenlabs"
        } else if !activeGeminiKey.isEmpty {
            activeProvider = "gemini"
        } else {
            activeProvider = "apple"
        }
        activeVoiceID = (voiceId == "male" || voiceId == "female" || activeProvider != "kokoro") ? voiceId : "female"

        playCurrentSegment()
    }

    func togglePauseResume() {
        guard !queue.isEmpty else { return }
        if let player = audioPlayer {
            if player.isPlaying {
                player.pause()
                isPausedState = true
                emitStatus("paused")
            } else if isPausedState {
                player.play()
                isPausedState = false
                emitStatus("playing")
            }
            return
        }
        if synth.isSpeaking {
            if synth.isPaused {
                synth.continueSpeaking()
                isPausedState = false
                emitStatus("playing")
            } else {
                synth.pauseSpeaking(at: .word)
                isPausedState = true
                emitStatus("paused")
            }
        }
    }

    func skipNext() {
        guard !queue.isEmpty else { return }
        if currentIndex + 1 < queue.count {
            playbackToken += 1
            stopEnginesOnly()
            currentIndex += 1
            isPausedState = false
            playCurrentSegment()
        } else {
            stop()
        }
    }

    func skipPrev() {
        guard !queue.isEmpty else { return }
        playbackToken += 1
        stopEnginesOnly()
        currentIndex = max(0, currentIndex - 1)
        isPausedState = false
        playCurrentSegment()
    }

    func stop() {
        stopInternal(emitIdle: true)
    }

    private func stopEnginesOnly() {
        isLoadingAudio = false
        procRegistry.terminateAll()
        if synth.isSpeaking || synth.isPaused {
            synth.stopSpeaking(at: .immediate)
        }
        if let player = audioPlayer {
            player.delegate = nil
            player.stop()
            audioPlayer = nil
        }
    }

    private func cleanupTempWAVs() {
        for (_, url) in prefetchCache {
            try? FileManager.default.removeItem(at: url)
        }
        prefetchCache.removeAll()
        prefetchInFlight.removeAll()
    }

    private func stopInternal(emitIdle: Bool) {
        playbackToken += 1
        stopEnginesOnly()
        cleanupTempWAVs()
        queue = []
        currentIndex = 0
        isPausedState = false
        if emitIdle {
            onStateChange?(false)
            emitStatus("idle")
        }
    }

    private func sanitizeForSpeech(_ raw: String) -> String {
        var s = raw
        if let rxURL = try? NSRegularExpression(pattern: #"https?://\S+"#) {
            s = rxURL.stringByReplacingMatches(in: s, range: NSRange(s.startIndex..., in: s), withTemplate: "")
        }
        // Remove bracketed meta tags like [NEW], [2026], (Updated)
        if let rxBrackets = try? NSRegularExpression(pattern: #"\[[^\]]{1,28}\]"#) {
            s = rxBrackets.stringByReplacingMatches(in: s, range: NSRange(s.startIndex..., in: s), withTemplate: "")
        }
        // Turn GitHub owner/repo into natural speech ("repo by owner")
        if let rxRepo = try? NSRegularExpression(pattern: #"\b([A-Za-z0-9_-]{2,28})/([A-Za-z0-9_.-]{2,36})\b"#) {
            s = rxRepo.stringByReplacingMatches(in: s, range: NSRange(s.startIndex..., in: s), withTemplate: "$2 by $1")
        }
        // Soften robotic punctuation chains (?!, ..., :, ;, quotes, slashes) into smooth human breath pauses
        s = s.replacingOccurrences(of: "…", with: ", ")
            .replacingOccurrences(of: "...", with: ", ")
            .replacingOccurrences(of: "?!", with: ".")
            .replacingOccurrences(of: "!?", with: ".")
            .replacingOccurrences(of: "?", with: ".")
            .replacingOccurrences(of: "!", with: ".")
            .replacingOccurrences(of: ":", with: ", ")
            .replacingOccurrences(of: ";", with: ", ")
            .replacingOccurrences(of: "★", with: " ")
            .replacingOccurrences(of: "✦", with: " ")
            .replacingOccurrences(of: "•", with: ", ")
            .replacingOccurrences(of: "·", with: ", ")
            .replacingOccurrences(of: "—", with: ", ")
            .replacingOccurrences(of: "–", with: ", ")
            .replacingOccurrences(of: "|", with: ", ")
            .replacingOccurrences(of: "\"", with: "")
            .replacingOccurrences(of: "“", with: "")
            .replacingOccurrences(of: "”", with: "")
            .replacingOccurrences(of: "‘", with: "'")
            .replacingOccurrences(of: "’", with: "'")
            .replacingOccurrences(of: "#", with: "")
            .replacingOccurrences(of: "*", with: "")
            .replacingOccurrences(of: "_", with: " ")
            .replacingOccurrences(of: "Scoop.AI", with: "Scoop A I")
            .replacingOccurrences(of: "Scoop.ai", with: "Scoop A I")
            .replacingOccurrences(of: "NeoMyth.AI", with: "NeoMyth")
            .replacingOccurrences(of: "NeoMyth.ai", with: "NeoMyth")
            .replacingOccurrences(of: "ComfyUI", with: "Comfy U I")
            .replacingOccurrences(of: "GitHub", with: "Git Hub")
            .replacingOccurrences(of: "MCP", with: "M C P")
            .replacingOccurrences(of: "VFX", with: "V F X")
            .replacingOccurrences(of: "SFX", with: "sound effects")
            .replacingOccurrences(of: "I2V", with: "image to video")
            .replacingOccurrences(of: "T2V", with: "text to video")
            .replacingOccurrences(of: "LoRA", with: "Lora")
            .replacingOccurrences(of: "FPS", with: "frames per second")
            .replacingOccurrences(of: "fps", with: "frames per second")
        if let rxMultiPunct = try? NSRegularExpression(pattern: #"([,\.])\s*[,\.]+"#) {
            s = rxMultiPunct.stringByReplacingMatches(in: s, range: NSRange(s.startIndex..., in: s), withTemplate: "$1")
        }
        while s.contains("  ") { s = s.replacingOccurrences(of: "  ", with: " ") }
        return String(s.trimmingCharacters(in: .whitespacesAndNewlines).prefix(2600))
    }

    private func kokoroSpeakerID(for voiceId: String) -> (sid: Int, label: String) {
        if voiceId.lowercased() == "male" {
            return (6, "Dev · Built-in Neural")
        }
        return (1, "Maya · Built-in Neural")
    }

    private func synthesizeKokoroWAV(text: String, sid: Int, speed: Double, threads: Int, outURL: URL, paths: (bin: URL, lib: URL, model: URL, voices: URL, tokens: URL, dataDir: URL)) async -> Bool {
        let registry = procRegistry
        return await Task.detached(priority: threads >= 4 ? .userInitiated : .utility) {
            let proc = Process()
            proc.executableURL = paths.bin
            var env = ProcessInfo.processInfo.environment
            env["DYLD_LIBRARY_PATH"] = paths.lib.path
            proc.environment = env
            let clampedSpeed = min(max(speed, 0.80), 1.35)
            // sherpa-onnx Kokoro uses --kokoro-length-scale (larger = slower, smaller = faster)
            let lengthScale = String(format: "%.2f", 1.0 / clampedSpeed)
            proc.arguments = [
                "--kokoro-model=\(paths.model.path)",
                "--kokoro-voices=\(paths.voices.path)",
                "--kokoro-tokens=\(paths.tokens.path)",
                "--kokoro-data-dir=\(paths.dataDir.path)",
                "--sid=\(sid)",
                "--kokoro-length-scale=\(lengthScale)",
                "--num-threads=\(threads)",
                "--output-filename=\(outURL.path)",
                text
            ]
            proc.standardOutput = FileHandle.nullDevice
            proc.standardError = FileHandle.nullDevice
            do {
                registry.add(proc)
                try proc.run()
                proc.waitUntilExit()
                registry.remove(proc)
                return proc.terminationStatus == 0 && FileManager.default.fileExists(atPath: outURL.path)
            } catch {
                registry.remove(proc)
                return false
            }
        }.value
    }

    private func prefetchNextKokoroSegment(index: Int, token: Int, sid: Int, speed: Double, paths: (bin: URL, lib: URL, model: URL, voices: URL, tokens: URL, dataDir: URL)) {
        guard index < queue.count, prefetchCache[index] == nil, !prefetchInFlight.contains(index) else { return }
        let nextText = sanitizeForSpeech(queue[index].text)
        guard !nextText.isEmpty else { return }
        prefetchInFlight.insert(index)
        let outURL = URL(fileURLWithPath: "/tmp/scoop_kokoro_\(token)_\(index).wav")
        Task { [weak self] in
            guard let self else { return }
            let ok = await self.synthesizeKokoroWAV(text: nextText, sid: sid, speed: speed, threads: 2, outURL: outURL, paths: paths)
            self.prefetchInFlight.remove(index)
            guard self.playbackToken == token else {
                try? FileManager.default.removeItem(at: outURL)
                return
            }
            if ok {
                self.prefetchCache[index] = outURL
            }
        }
    }

    private func playCurrentSegment() {
        guard currentIndex < queue.count else {
            stop()
            return
        }
        let seg = queue[currentIndex]
        let speechText = sanitizeForSpeech(seg.text)
        guard !speechText.isEmpty else {
            advanceOrFinish()
            return
        }

        let token = playbackToken
        onStateChange?(true)

        // PRIMARY ENGINE: Built-in On-Device Kokoro-82M Realistic Human Voice (Male / Female, Zero APIs!)
        if activeProvider == "kokoro", let paths = bundledKokoroPaths() {
            let speaker = kokoroSpeakerID(for: activeVoiceID)
            activeVoiceName = speaker.label
            let idx = currentIndex
            let rate = activeRate

            if let readyURL = prefetchCache.removeValue(forKey: idx),
               let wavData = try? Data(contentsOf: readyURL),
               playAudioData(wavData, applyPlayerRate: false) {
                try? FileManager.default.removeItem(at: readyURL)
                emitStatus("playing")
                prefetchNextKokoroSegment(index: idx + 1, token: token, sid: speaker.sid, speed: rate, paths: paths)
                return
            }

            isLoadingAudio = true
            emitStatus("loading")
            let outURL = URL(fileURLWithPath: "/tmp/scoop_kokoro_\(token)_\(idx).wav")
            Task { [weak self] in
                guard let self else { return }
                let ok = await self.synthesizeKokoroWAV(text: speechText, sid: speaker.sid, speed: rate, threads: 4, outURL: outURL, paths: paths)
                guard self.playbackToken == token else {
                    try? FileManager.default.removeItem(at: outURL)
                    return
                }
                self.isLoadingAudio = false
                if ok, let wavData = try? Data(contentsOf: outURL), self.playAudioData(wavData, applyPlayerRate: false) {
                    try? FileManager.default.removeItem(at: outURL)
                    self.emitStatus("playing")
                    self.prefetchNextKokoroSegment(index: idx + 1, token: token, sid: speaker.sid, speed: rate, paths: paths)
                } else {
                    try? FileManager.default.removeItem(at: outURL)
                    self.speakViaAppleNeural(text: speechText)
                }
            }
            return
        }

        if activeProvider == "elevenlabs", !activeElevenKey.isEmpty {
            let voice = Self.elevenLabsVoices.first(where: { $0.id == activeVoiceID }) ?? Self.elevenLabsVoices[0]
            activeVoiceName = voice.name
            isLoadingAudio = true
            emitStatus("loading")
            let key = activeElevenKey
            let session = ttsSession
            Task { [weak self] in
                let mp3 = await Self.fetchElevenLabsAudio(text: speechText, voiceId: voice.id, apiKey: key, session: session)
                guard let self, self.playbackToken == token else { return }
                self.isLoadingAudio = false
                if let mp3, self.playAudioData(mp3) {
                    self.emitStatus("playing")
                } else {
                    // Seamless fallback to Apple Neural Siri voice
                    self.speakViaAppleNeural(text: speechText)
                }
            }
            return
        }

        if activeProvider == "gemini", !activeGeminiKey.isEmpty {
            let voice = Self.geminiVoices.first(where: { $0.id == activeVoiceID }) ?? Self.geminiVoices[0]
            activeVoiceName = voice.name
            isLoadingAudio = true
            emitStatus("loading")
            let key = activeGeminiKey
            let session = ttsSession
            Task { [weak self] in
                let wav = await Self.fetchGeminiTTSAudio(text: speechText, voiceName: voice.id, apiKey: key, session: session)
                guard let self, self.playbackToken == token else { return }
                self.isLoadingAudio = false
                if let wav, self.playAudioData(wav) {
                    self.emitStatus("playing")
                } else {
                    self.speakViaAppleNeural(text: speechText)
                }
            }
            return
        }

        speakViaAppleNeural(text: speechText)
    }

    private func speakViaAppleNeural(text: String) {
        let appleId = activeProvider == "apple" ? activeVoiceID : "auto"
        let voice = bestAppleVoice(preferredId: appleId)
        if let v = voice {
            if v.identifier.lowercased().contains("siri") {
                let tail = v.identifier.components(separatedBy: ".").last ?? v.name
                activeVoiceName = "Siri Neural · \(tail)"
            } else {
                activeVoiceName = v.name
            }
        } else {
            activeVoiceName = "Apple Voice"
        }

        let utt = AVSpeechUtterance(string: text)
        utt.voice = voice
        // Natural conversational cadence tuned around AVSpeechUtteranceDefaultSpeechRate (0.50)
        let scaled = Float(Double(AVSpeechUtteranceDefaultSpeechRate) * (0.96 + (activeRate - 1.0) * 0.45))
        utt.rate = min(max(scaled, AVSpeechUtteranceMinimumSpeechRate), AVSpeechUtteranceMaximumSpeechRate)
        utt.pitchMultiplier = 1.0
        utt.preUtteranceDelay = 0.08
        utt.postUtteranceDelay = 0.30
        synth.speak(utt)
        emitStatus("playing")
    }

    private func playAudioData(_ data: Data, applyPlayerRate: Bool = true) -> Bool {
        do {
            let player = try AVAudioPlayer(data: data)
            player.delegate = self
            if applyPlayerRate {
                player.enableRate = true
                player.rate = Float(activeRate)
            }
            player.prepareToPlay()
            if player.play() {
                audioPlayer = player
                return true
            }
        } catch {}
        return false
    }

    private func advanceOrFinish() {
        guard !queue.isEmpty else {
            onStateChange?(false)
            emitStatus("idle")
            return
        }
        if currentIndex + 1 < queue.count {
            currentIndex += 1
            playCurrentSegment()
        } else {
            stop()
        }
    }

    private func emitStatus(_ stateStr: String) {
        let seg = (currentIndex < queue.count) ? queue[currentIndex] : nil
        let payload = SpeechStatusPayload(
            state: stateStr,
            provider: activeProvider,
            voiceName: activeVoiceName,
            segmentIndex: seg == nil ? 0 : currentIndex + 1,
            totalSegments: queue.count,
            currentTitle: seg?.title ?? "",
            currentText: seg?.text ?? "",
            currentURL: seg?.url
        )
        onStatusChange?(payload)
    }

    // MARK: - Cloud Neural TTS Fetchers (ElevenLabs Flash v2.5 & Gemini 2.5 Flash TTS)

    private static func fetchElevenLabsAudio(text: String, voiceId: String, apiKey: String, session: URLSession) async -> Data? {
        guard let url = URL(string: "https://api.elevenlabs.io/v1/text-to-speech/\(voiceId)") else { return nil }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue(apiKey, forHTTPHeaderField: "xi-api-key")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("audio/mpeg", forHTTPHeaderField: "Accept")
        let body: [String: Any] = [
            "text": text,
            "model_id": "eleven_flash_v2_5",
            "voice_settings": ["stability": 0.45, "similarity_boost": 0.78, "style": 0.25]
        ]
        guard let dataBody = try? JSONSerialization.data(withJSONObject: body) else { return nil }
        req.httpBody = dataBody
        guard let (data, resp) = try? await session.data(for: req),
              let http = resp as? HTTPURLResponse, http.statusCode == 200,
              data.count > 1024 else { return nil }
        return data
    }

    private struct GeminiAudioResp: Decodable {
        struct Candidate: Decodable {
            struct Content: Decodable {
                struct InlineData: Decodable { let mimeType: String?; let data: String? }
                struct Part: Decodable { let inlineData: InlineData? }
                let parts: [Part]?
            }
            let content: Content?
        }
        let candidates: [Candidate]?
    }

    private static func fetchGeminiTTSAudio(text: String, voiceName: String, apiKey: String, session: URLSession) async -> Data? {
        guard let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash-preview-tts:generateContent?key=\(apiKey)") else {
            return nil
        }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body: [String: Any] = [
            "contents": [["parts": [["text": "Read this warmly and naturally like a top AI cinema podcast host: \(text)"]]]],
            "generationConfig": [
                "responseModalities": ["AUDIO"],
                "speechConfig": [
                    "voiceConfig": [
                        "prebuiltVoiceConfig": ["voiceName": voiceName]
                    ]
                ]
            ]
        ]
        guard let dataBody = try? JSONSerialization.data(withJSONObject: body) else { return nil }
        req.httpBody = dataBody
        guard let (data, resp) = try? await session.data(for: req),
              let http = resp as? HTTPURLResponse, http.statusCode == 200,
              let decoded = try? JSONDecoder().decode(GeminiAudioResp.self, from: data),
              let inline = decoded.candidates?.first?.content?.parts?.first?.inlineData,
              let b64 = inline.data,
              let rawAudio = Data(base64Encoded: b64),
              rawAudio.count > 512 else { return nil }

        // If Gemini returned raw PCM L16 (24kHz mono), wrap in standard WAV header for AVAudioPlayer
        let mime = (inline.mimeType ?? "").lowercased()
        if mime.contains("wav") || mime.contains("mpeg") || mime.contains("mp3") {
            return rawAudio
        }
        return wrapPCM16AsWAV(pcm: rawAudio, sampleRate: 24000, channels: 1)
    }

    private static func wrapPCM16AsWAV(pcm: Data, sampleRate: UInt32, channels: UInt16) -> Data {
        let bitsPerSample: UInt16 = 16
        let byteRate = sampleRate * UInt32(channels) * UInt32(bitsPerSample / 8)
        let blockAlign = channels * (bitsPerSample / 8)
        let dataSize = UInt32(pcm.count)
        let chunkSize = 36 + dataSize

        var wav = Data()
        wav.append(contentsOf: "RIFF".utf8)
        wav.append(withUnsafeBytes(of: chunkSize.littleEndian) { Data($0) })
        wav.append(contentsOf: "WAVE".utf8)
        wav.append(contentsOf: "fmt ".utf8)
        wav.append(withUnsafeBytes(of: UInt32(16).littleEndian) { Data($0) })
        wav.append(withUnsafeBytes(of: UInt16(1).littleEndian) { Data($0) })
        wav.append(withUnsafeBytes(of: channels.littleEndian) { Data($0) })
        wav.append(withUnsafeBytes(of: sampleRate.littleEndian) { Data($0) })
        wav.append(withUnsafeBytes(of: byteRate.littleEndian) { Data($0) })
        wav.append(withUnsafeBytes(of: blockAlign.littleEndian) { Data($0) })
        wav.append(withUnsafeBytes(of: bitsPerSample.littleEndian) { Data($0) })
        wav.append(contentsOf: "data".utf8)
        wav.append(withUnsafeBytes(of: dataSize.littleEndian) { Data($0) })
        wav.append(pcm)
        return wav
    }

    // MARK: - Delegates

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor [weak self] in
            guard let self, self.audioPlayer === player else { return }
            self.audioPlayer = nil
            self.advanceOrFinish()
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor [weak self] in
            guard let self, !self.queue.isEmpty else { return }
            self.advanceOrFinish()
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        // Handled explicitly by stopInternal / skipNext / skipPrev
    }
}

// MARK: - 4. Native macOS Watchlist Desktop Notifications

enum WatchlistNotifier {
    static func requestPermissionIfPossible() {
        guard Bundle.main.bundleIdentifier != nil else { return }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    static func notify(title: String, body: String) {
        guard Bundle.main.bundleIdentifier != nil else { return }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let req = UNNotificationRequest(identifier: "scoop.radar.\(UUID().uuidString)", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(req) { _ in }
    }
}
