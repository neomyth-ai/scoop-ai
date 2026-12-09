import AppKit
import CryptoKit
import Foundation
import Network
import Security

// MARK: - Option B: Supabase Free Tier + Public 1-Click Google SSO & Postgres Cloud Sync

enum SupabaseSyncError: LocalizedError {
    case missingConfig
    case cancelled
    case authFailed(String)
    case syncFailed(String)
    case notSignedIn

    var errorDescription: String? {
        switch self {
        case .missingConfig:
            return "Add your Supabase Project URL and Public Anon Key in Profile → Cloud Sync (or embed them in the build for instant public SSO)."
        case .cancelled:
            return "Sign-in timed out or was cancelled."
        case .authFailed(let m):
            return "Supabase Google SSO failed: \(m)"
        case .syncFailed(let m):
            return "Cloud Sync failed: \(m)"
        case .notSignedIn:
            return "Not signed in to Scoop.ai Cloud."
        }
    }
}

struct SupabaseTokens: Codable, Sendable {
    let accessToken: String
    let refreshToken: String?
    let expiresAt: Double
    let userID: String
    let email: String?
    let displayName: String?
    let avatarURL: String?
}

// MARK: - Zero-Popup AES-256-GCM Encrypted Session Vault (Survives Ad-Hoc Auto-Updates Without Keychain Prompts!)

enum ScoopEncryptedVault {
    private static var vaultDir: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        let dir = base.appendingPathComponent("Scoop.AI", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        return dir
    }

    private static func deriveKey(purpose: String) -> SymmetricKey {
        let saltURL = vaultDir.appendingPathComponent(".vault_salt")
        var saltData: Data
        if let existing = try? Data(contentsOf: saltURL), existing.count >= 32 {
            saltData = existing
        } else {
            var bytes = [UInt8](repeating: 0, count: 32)
            _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
            saltData = Data(bytes)
            try? saltData.write(to: saltURL, options: .atomic)
            try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: saltURL.path)
        }
        let ikmString = "ai.neomyth.scoop.vault.v2|\(NSUserName())|\(getuid())|\(FileManager.default.homeDirectoryForCurrentUser.path)"
        let ikm = SymmetricKey(data: Data(ikmString.utf8))
        return HKDF<SHA256>.deriveKey(
            inputKeyMaterial: ikm,
            salt: saltData,
            info: Data(purpose.utf8),
            outputByteCount: 32
        )
    }

    static func save<T: Encodable>(_ value: T, name: String) {
        guard let plain = try? JSONEncoder().encode(value) else { return }
        let key = deriveKey(purpose: name)
        guard let sealed = try? AES.GCM.seal(plain, using: key),
              let combined = sealed.combined else { return }
        let fileURL = vaultDir.appendingPathComponent(".vault_\(name).enc")
        try? combined.write(to: fileURL, options: .atomic)
        try? FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: fileURL.path)
    }

    static func load<T: Decodable>(_ type: T.Type, name: String) -> T? {
        let fileURL = vaultDir.appendingPathComponent(".vault_\(name).enc")
        guard let combined = try? Data(contentsOf: fileURL),
              let box = try? AES.GCM.SealedBox(combined: combined) else { return nil }
        let key = deriveKey(purpose: name)
        guard let plain = try? AES.GCM.open(box, using: key) else { return nil }
        return try? JSONDecoder().decode(type, from: plain)
    }

    static func clear(name: String) {
        let fileURL = vaultDir.appendingPathComponent(".vault_\(name).enc")
        try? FileManager.default.removeItem(at: fileURL)
    }
}

final class SupabaseCloudSync: @unchecked Sendable {
    // Embedded public Supabase Project URL & Public Anon Key for zero-config 1-click Google SSO for all Scoop.ai users
    // (Protected by Postgres Row Level Security: auth.uid() = user_id)
    static let embeddedProjectURL: String = "https://kzesypyxwlnhcspvqimh.supabase.co"
    static let embeddedAnonKey: String = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imt6ZXN5cHl4d2xuaGNzcHZxaW1oIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTY3NDkyMDgsImV4cCI6MjExMjMyNTIwOH0.6lo6rPeOucWr_FQVTaSaGS0h1Xwc8KA_zBhpo2uAZuo"

    private let keychainService = "ai.neomyth.scoop.supabase.sso"
    private let keychainAccount = "session_v1"
    private let session: URLSession

    init() {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 20
        cfg.timeoutIntervalForResource = 35
        self.session = URLSession(configuration: cfg)
    }

    func resolveConfig(settings: AppSettings) -> (url: String, anonKey: String)? {
        let rawURL = (settings.supabaseURL ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let rawKey = (settings.supabaseAnonKey ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let url = rawURL.isEmpty ? Self.embeddedProjectURL : rawURL
        let key = rawKey.isEmpty ? Self.embeddedAnonKey : rawKey
        guard !url.isEmpty, !key.isEmpty else { return nil }
        let cleanURL = url.hasSuffix("/") ? String(url.dropLast()) : url
        return (cleanURL, key)
    }

    // MARK: - Keychain Persistence

    func loadTokens() -> SupabaseTokens? {
        ScoopEncryptedVault.load(SupabaseTokens.self, name: "supabase_sso")
    }

    func saveTokens(_ tokens: SupabaseTokens) {
        ScoopEncryptedVault.save(tokens, name: "supabase_sso")
    }

    func clearTokens() {
        ScoopEncryptedVault.clear(name: "supabase_sso")
    }

    // MARK: - 1-Click Public Google SSO via Supabase Auth (OAuth 2.0 PKCE + 127.0.0.1 Loopback)

    func signInWithGoogle(settings: AppSettings) async throws -> UserProfile {
        guard let cfg = resolveConfig(settings: settings) else {
            throw SupabaseSyncError.missingConfig
        }

        let verifier = generateCodeVerifier()
        let challenge = generateCodeChallenge(from: verifier)

        let loopback = SupabaseLoopbackServer()
        let port = try await loopback.start()
        defer { loopback.stop() }

        let redirectURI = "http://127.0.0.1:\(port)/callback"
        var comps = URLComponents(string: "\(cfg.url)/auth/v1/authorize")!
        comps.queryItems = [
            URLQueryItem(name: "provider", value: "google"),
            URLQueryItem(name: "redirect_to", value: redirectURI),
            URLQueryItem(name: "code_challenge", value: challenge),
            URLQueryItem(name: "code_challenge_method", value: "s256"),
            URLQueryItem(name: "access_type", value: "offline"),
            URLQueryItem(name: "prompt", value: "select_account")
        ]
        guard let authURL = comps.url else {
            throw SupabaseSyncError.authFailed("Invalid Supabase project URL.")
        }

        _ = await MainActor.run {
            NSWorkspace.shared.open(authURL)
        }

        let callbackQuery = try await loopback.waitForCallback(timeoutSeconds: 180)
        if let err = callbackQuery["error_description"] ?? callbackQuery["error"] {
            throw SupabaseSyncError.authFailed(err)
        }
        guard let code = callbackQuery["code"], !code.isEmpty else {
            throw SupabaseSyncError.cancelled
        }

        let tokens = try await exchangePKCECode(code: code, verifier: verifier, cfg: cfg)
        saveTokens(tokens)

        return UserProfile(
            googleSub: tokens.userID,
            email: tokens.email,
            displayName: tokens.displayName ?? tokens.email?.components(separatedBy: "@").first ?? "Creator",
            roleTitle: settings.profile?.roleTitle ?? "AI Filmmaker · Scoop.ai",
            bio: settings.profile?.bio ?? "Tracking AI cinema models, open-source video repos, skills & post-production craft.",
            avatarURL: tokens.avatarURL,
            signedIn: true,
            lastSyncedAt: Date().timeIntervalSince1970
        )
    }

    private struct SupabaseAuthResp: Decodable {
        struct User: Decodable {
            let id: String
            let email: String?
            let user_metadata: [String: AnyCodableString]?
        }
        let access_token: String
        let refresh_token: String?
        let expires_in: Double?
        let user: User?
    }

    private struct AnyCodableString: Decodable {
        let stringValue: String?
        init(from decoder: Decoder) throws {
            let c = try decoder.singleValueContainer()
            if let s = try? c.decode(String.self) { stringValue = s }
            else { stringValue = nil }
        }
    }

    private func exchangePKCECode(code: String, verifier: String, cfg: (url: String, anonKey: String)) async throws -> SupabaseTokens {
        guard let url = URL(string: "\(cfg.url)/auth/v1/token?grant_type=pkce") else {
            throw SupabaseSyncError.authFailed("Invalid token URL.")
        }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(cfg.anonKey, forHTTPHeaderField: "apikey")
        let body: [String: String] = ["auth_code": code, "code_verifier": verifier]
        req.httpBody = try JSONEncoder().encode(body)

        let (data, resp) = try await session.data(for: req)
        guard let http = resp as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            let msg = String(data: data, encoding: .utf8) ?? "HTTP error"
            throw SupabaseSyncError.authFailed(String(msg.prefix(240)))
        }
        let decoded = try JSONDecoder().decode(SupabaseAuthResp.self, from: data)
        let meta = decoded.user?.user_metadata
        let fullName = meta?["full_name"]?.stringValue ?? meta?["name"]?.stringValue
        let avatar = meta?["avatar_url"]?.stringValue ?? meta?["picture"]?.stringValue
        return SupabaseTokens(
            accessToken: decoded.access_token,
            refreshToken: decoded.refresh_token,
            expiresAt: Date().timeIntervalSince1970 + (decoded.expires_in ?? 3600) - 60,
            userID: decoded.user?.id ?? UUID().uuidString,
            email: decoded.user?.email,
            displayName: fullName,
            avatarURL: avatar
        )
    }

    private func validTokens(cfg: (url: String, anonKey: String)) async throws -> SupabaseTokens {
        guard let cur = loadTokens() else { throw SupabaseSyncError.notSignedIn }
        if Date().timeIntervalSince1970 < cur.expiresAt { return cur }
        guard let refresh = cur.refreshToken, !refresh.isEmpty else {
            throw SupabaseSyncError.authFailed("Session expired — please sign in again.")
        }
        guard let url = URL(string: "\(cfg.url)/auth/v1/token?grant_type=refresh_token") else {
            throw SupabaseSyncError.authFailed("Invalid refresh URL.")
        }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(cfg.anonKey, forHTTPHeaderField: "apikey")
        req.httpBody = try JSONEncoder().encode(["refresh_token": refresh])

        let (data, resp) = try await session.data(for: req)
        guard let http = resp as? HTTPURLResponse, (200...299).contains(http.statusCode),
              let decoded = try? JSONDecoder().decode(SupabaseAuthResp.self, from: data) else {
            throw SupabaseSyncError.authFailed("Could not refresh session — please sign in again.")
        }
        let fresh = SupabaseTokens(
            accessToken: decoded.access_token,
            refreshToken: decoded.refresh_token ?? refresh,
            expiresAt: Date().timeIntervalSince1970 + (decoded.expires_in ?? 3600) - 60,
            userID: decoded.user?.id ?? cur.userID,
            email: decoded.user?.email ?? cur.email,
            displayName: cur.displayName,
            avatarURL: cur.avatarURL
        )
        saveTokens(fresh)
        return fresh
    }

    // MARK: - 2-Way Postgres Cloud Sync (Table: scoop_user_state, RLS auth.uid() = user_id)

    private struct RemoteRow: Codable {
        let user_id: String
        let updated_at: Double
        let state_json: CloudSyncState
    }

    func syncSettings(local: AppSettings) async throws -> AppSettings {
        guard let cfg = resolveConfig(settings: local) else {
            throw SupabaseSyncError.missingConfig
        }
        let tokens = try await validTokens(cfg: cfg)

        // 1. Pull remote state row if it exists
        var remoteState: CloudSyncState?
        if let getURL = URL(string: "\(cfg.url)/rest/v1/scoop_user_state?user_id=eq.\(tokens.userID)&select=user_id,updated_at,state_json") {
            var getReq = URLRequest(url: getURL)
            getReq.setValue(cfg.anonKey, forHTTPHeaderField: "apikey")
            getReq.setValue("Bearer \(tokens.accessToken)", forHTTPHeaderField: "Authorization")
            if let (data, resp) = try? await session.data(for: getReq),
               let http = resp as? HTTPURLResponse, http.statusCode == 200,
               let rows = try? JSONDecoder().decode([RemoteRow].self, from: data) {
                remoteState = rows.first?.state_json
            }
        }

        // 2. Merge local + remote cleanly (reuse union merge logic)
        let merged = mergeStates(local: local, remote: remoteState, tokens: tokens)

        // 3. Upsert merged snapshot to Supabase Postgres
        guard let upsertURL = URL(string: "\(cfg.url)/rest/v1/scoop_user_state?on_conflict=user_id") else {
            throw SupabaseSyncError.syncFailed("Invalid Supabase REST URL.")
        }
        let payloadRow = RemoteRow(
            user_id: tokens.userID,
            updated_at: merged.updatedAt ?? Date().timeIntervalSince1970,
            state_json: buildCloudState(from: merged)
        )
        var postReq = URLRequest(url: upsertURL)
        postReq.httpMethod = "POST"
        postReq.setValue("application/json", forHTTPHeaderField: "Content-Type")
        postReq.setValue(cfg.anonKey, forHTTPHeaderField: "apikey")
        postReq.setValue("Bearer \(tokens.accessToken)", forHTTPHeaderField: "Authorization")
        postReq.setValue("resolution=merge-duplicates,return=minimal", forHTTPHeaderField: "Prefer")
        postReq.httpBody = try JSONEncoder().encode(payloadRow)

        let (respData, resp) = try await session.data(for: postReq)
        guard let http = resp as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            let msg = String(data: respData, encoding: .utf8) ?? "Upsert error"
            throw SupabaseSyncError.syncFailed(String(msg.prefix(220)))
        }

        return merged
    }

    private func buildCloudState(from s: AppSettings) -> CloudSyncState {
        return CloudSyncState(
            schemaVersion: 2,
            updatedAt: s.updatedAt ?? Date().timeIntervalSince1970,
            profile: s.profile ?? .guest,
            themeMode: s.themeMode,
            autoRefreshMinutes: s.autoRefreshMinutes,
            bookmarks: s.bookmarks,
            savedItems: s.savedItems ?? [],
            customSources: s.customSources,
            disabledSources: s.disabledSources,
            instagramCreators: s.instagramCreators ?? InstagramCreator.defaultCreators,
            youtubeChannels: s.youtubeChannels ?? YouTubeChannel.defaultChannels,
            collections: s.collections ?? ProjectCollection.defaultCollections,
            itemCollections: s.itemCollections ?? [:],
            itemNotes: s.itemNotes ?? [:],
            promptVault: s.promptVault ?? VaultPrompt.starterPrompts,
            watchlistKeywords: s.watchlistKeywords ?? AppSettings.defaultWatchlist
        )
    }

    private func mergeStates(local: AppSettings, remote: CloudSyncState?, tokens: SupabaseTokens) -> AppSettings {
        var out = local
        let now = Date().timeIntervalSince1970
        guard let remote else {
            var p = out.profile ?? .guest
            p.signedIn = true
            p.googleSub = tokens.userID
            p.email = tokens.email ?? p.email
            p.lastSyncedAt = now
            out.profile = p
            out.updatedAt = now
            return out
        }

        let localTime = local.updatedAt ?? 0
        let remoteIsNewer = remote.updatedAt > localTime

        // Union saved items & bookmarks
        var savedMap: [String: FeedItem] = [:]
        for item in remote.savedItems { savedMap[item.id] = item }
        for item in (local.savedItems ?? []) { savedMap[item.id] = item }

        var mergedBookmarks: [String] = []
        var seenBM = Set<String>()
        for id in (remoteIsNewer ? remote.bookmarks + local.bookmarks : local.bookmarks + remote.bookmarks) {
            if seenBM.insert(id).inserted { mergedBookmarks.append(id) }
        }
        out.bookmarks = mergedBookmarks
        out.savedItems = mergedBookmarks.compactMap { savedMap[$0] }

        // Union custom sources
        var seenSrc = Set<String>()
        var mergedSources: [CustomSource] = []
        for s in (local.customSources + remote.customSources) {
            if seenSrc.insert(s.url.lowercased()).inserted { mergedSources.append(s) }
        }
        out.customSources = mergedSources

        // Union collections, notes, prompts, watchlist
        var seenCol = Set<String>()
        var mergedCols: [ProjectCollection] = []
        for c in ((local.collections ?? []) + (remote.collections ?? [])) {
            if seenCol.insert(c.id).inserted { mergedCols.append(c) }
        }
        if !mergedCols.isEmpty { out.collections = mergedCols }

        var mergedItemCols = remote.itemCollections ?? [:]
        for (k, v) in (local.itemCollections ?? [:]) { mergedItemCols[k] = v }
        out.itemCollections = mergedItemCols

        var mergedNotes = remote.itemNotes ?? [:]
        for (k, v) in (local.itemNotes ?? [:]) { mergedNotes[k] = v }
        out.itemNotes = mergedNotes

        var seenVP = Set<String>()
        var mergedVP: [VaultPrompt] = []
        for p in ((local.promptVault ?? []) + (remote.promptVault ?? [])) {
            if seenVP.insert(p.id).inserted { mergedVP.append(p) }
        }
        if !mergedVP.isEmpty { out.promptVault = mergedVP }

        var seenKW = Set<String>()
        var mergedKW: [String] = []
        for kw in ((local.watchlistKeywords ?? []) + (remote.watchlistKeywords ?? [])) {
            if seenKW.insert(kw.lowercased()).inserted { mergedKW.append(kw) }
        }
        if !mergedKW.isEmpty { out.watchlistKeywords = mergedKW }

        var p = remoteIsNewer ? remote.profile : (local.profile ?? remote.profile)
        p.signedIn = true
        p.googleSub = tokens.userID
        p.email = tokens.email ?? p.email
        p.avatarURL = tokens.avatarURL ?? p.avatarURL
        p.lastSyncedAt = now
        out.profile = p
        out.updatedAt = now
        return out
    }

    // MARK: - PKCE Helpers

    private func generateCodeVerifier() -> String {
        var bytes = [UInt8](repeating: 0, count: 48)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return Data(bytes).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    private func generateCodeChallenge(from verifier: String) -> String {
        let digest = SHA256.hash(data: Data(verifier.utf8))
        return Data(digest).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}

// MARK: - Lightweight Local 127.0.0.1 Loopback Server for Supabase PKCE Redirect

private final class SupabaseLoopbackServer: @unchecked Sendable {
    private var listener: NWListener?
    private let queue = DispatchQueue(label: "ai.neomyth.scoop.supabase.loopback")
    private var callbackContinuation: CheckedContinuation<[String: String], Error>?
    private var delivered = false
    private let lock = NSLock()

    func start() async throws -> UInt16 {
        let params = NWParameters.tcp
        params.requiredLocalEndpoint = NWEndpoint.hostPort(host: .ipv4(.loopback), port: .any)
        let listener = try NWListener(using: params)
        self.listener = listener

        return try await withCheckedThrowingContinuation { cont in
            let stateLock = NSLock()
            var finished = false
            listener.stateUpdateHandler = { state in
                stateLock.lock()
                defer { stateLock.unlock() }
                guard !finished else { return }
                switch state {
                case .ready:
                    finished = true
                    if let port = listener.port?.rawValue {
                        cont.resume(returning: port)
                    } else {
                        cont.resume(throwing: SupabaseSyncError.authFailed("Loopback port unavailable."))
                    }
                case .failed(let err):
                    finished = true
                    cont.resume(throwing: SupabaseSyncError.authFailed(err.localizedDescription))
                default:
                    break
                }
            }
            listener.newConnectionHandler = { [weak self] conn in
                self?.handle(conn)
            }
            listener.start(queue: queue)
        }
    }

    func waitForCallback(timeoutSeconds: Double) async throws -> [String: String] {
        return try await withCheckedThrowingContinuation { cont in
            lock.lock()
            self.callbackContinuation = cont
            lock.unlock()

            queue.asyncAfter(deadline: .now() + timeoutSeconds) { [weak self] in
                self?.finish(with: .failure(SupabaseSyncError.cancelled))
            }
        }
    }

    func stop() {
        listener?.cancel()
        listener = nil
    }

    private func handle(_ conn: NWConnection) {
        conn.start(queue: queue)
        conn.receive(minimumIncompleteLength: 1, maximumLength: 8192) { [weak self] data, _, _, _ in
            guard let self, let data, let raw = String(data: data, encoding: .utf8) else {
                conn.cancel()
                return
            }
            let firstLine = raw.components(separatedBy: "\r\n").first ?? ""
            let parts = firstLine.components(separatedBy: " ")
            let path = parts.count >= 2 ? parts[1] : "/"
            var queryMap: [String: String] = [:]
            if let comps = URLComponents(string: "http://127.0.0.1\(path)"),
               let items = comps.queryItems {
                for item in items {
                    queryMap[item.name] = item.value ?? ""
                }
            }

            let html = """
            <!doctype html><html><head><meta charset="utf-8"><title>Scoop.ai Signed In</title>
            <style>body{font-family:-apple-system,system-ui,sans-serif;background:#0D0D12;color:#F7F7FA;display:grid;place-items:center;height:100vh;margin:0}
            .card{padding:32px 40px;border-radius:24px;background:rgba(28,28,38,.85);border:1px solid rgba(255,255,255,.12);text-align:center;max-width:400px}
            h2{margin:0 0 8px;color:#FA681E}p{margin:0;color:#C6C6D4;font-size:14px}</style></head>
            <body><div class="card"><h2>Signed in to Scoop.ai</h2><p>Your NeoMyth Cloud Sync is active. You can close this tab and return to Scoop.ai.</p></div></body></html>
            """
            let resp = "HTTP/1.1 200 OK\r\nContent-Type: text/html; charset=utf-8\r\nContent-Length: \(html.utf8.count)\r\nConnection: close\r\n\r\n\(html)"
            conn.send(content: Data(resp.utf8), completion: .contentProcessed { _ in conn.cancel() })

            if !queryMap.isEmpty {
                self.finish(with: .success(queryMap))
            }
        }
    }

    private func finish(with result: Result<[String: String], Error>) {
        lock.lock()
        guard !delivered else {
            lock.unlock()
            return
        }
        delivered = true
        let cont = callbackContinuation
        callbackContinuation = nil
        lock.unlock()
        cont?.resume(with: result)
    }
}
