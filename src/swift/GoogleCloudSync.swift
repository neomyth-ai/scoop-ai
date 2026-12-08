import AppKit
import CryptoKit
import Foundation
import Network
import Security

struct GoogleOAuthTokens: Codable, Sendable {
    var accessToken: String
    var refreshToken: String?
    var expiresAt: Double
    var idToken: String?
}

struct GoogleUserInfo: Codable, Sendable {
    let sub: String?
    let name: String?
    let email: String?
    let picture: String?
}

enum GoogleSyncError: LocalizedError {
    case missingClientID
    case listenerFailed(String)
    case authCancelled
    case authStateMismatch
    case tokenExchangeFailed(String)
    case notSignedIn
    case driveFailed(String)

    var errorDescription: String? {
        switch self {
        case .missingClientID:
            return "Add your free Google Cloud OAuth Desktop Client ID first to sign in."
        case .listenerFailed(let msg):
            return "Could not start local sign-in callback: \(msg)"
        case .authCancelled:
            return "Google sign-in was cancelled or timed out."
        case .authStateMismatch:
            return "Security state check failed. Please try signing in again."
        case .tokenExchangeFailed(let msg):
            return "Google token exchange failed: \(msg)"
        case .notSignedIn:
            return "Not signed in to Google."
        case .driveFailed(let msg):
            return "Google Drive Cloud Sync failed: \(msg)"
        }
    }
}

final class GoogleCloudSync: @unchecked Sendable {
    private let keychainService = "ai.neomyth.scoop.google.oauth"
    private let keychainAccount = "primary"
    private let cloudFileName = "scoop_profile_sync.json"
    private let session: URLSession

    init() {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 18
        cfg.timeoutIntervalForResource = 25
        self.session = URLSession(configuration: cfg)
    }

    // MARK: - Client ID Resolution (Info.plist default or user-entered in Profile Settings)

    func resolveClientID(from settings: AppSettings) -> String? {
        if let custom = settings.googleClientID?.trimmingCharacters(in: .whitespacesAndNewlines), !custom.isEmpty {
            return custom
        }
        if let plistVal = Bundle.main.object(forInfoDictionaryKey: "ScoopGoogleClientID") as? String {
            let trimmed = plistVal.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty { return trimmed }
        }
        return nil
    }

    func resolveClientSecret(from settings: AppSettings) -> String? {
        if let custom = settings.googleClientSecret?.trimmingCharacters(in: .whitespacesAndNewlines), !custom.isEmpty {
            return custom
        }
        if let plistVal = Bundle.main.object(forInfoDictionaryKey: "ScoopGoogleClientSecret") as? String {
            let trimmed = plistVal.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty { return trimmed }
        }
        return nil
    }

    // MARK: - Keychain Token Storage

    func loadTokens() -> GoogleOAuthTokens? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data else { return nil }
        return try? JSONDecoder().decode(GoogleOAuthTokens.self, from: data)
    }

    func saveTokens(_ tokens: GoogleOAuthTokens) {
        guard let data = try? JSONEncoder().encode(tokens) else { return }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount
        ]
        SecItemDelete(query as CFDictionary)
        var addQuery = query
        addQuery[kSecValueData as String] = data
        addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(addQuery as CFDictionary, nil)
    }

    func clearTokens() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount
        ]
        SecItemDelete(query as CFDictionary)
    }

    // MARK: - Interactive Google Sign-In (OAuth 2.0 + PKCE + Loopback 127.0.0.1)

    func signIn(settings: AppSettings) async throws -> GoogleUserInfo {
        guard let clientID = resolveClientID(from: settings) else {
            throw GoogleSyncError.missingClientID
        }
        let clientSecret = resolveClientSecret(from: settings)

        let codeVerifier = randomBase64URL(byteCount: 48)
        let codeChallenge = sha256Base64URL(codeVerifier)
        let stateNonce = randomBase64URL(byteCount: 24)

        let loopback = LoopbackOAuthServer()
        let port = try await loopback.start()
        let redirectURI = "http://127.0.0.1:\(port)/callback"

        var comps = URLComponents(string: "https://accounts.google.com/o/oauth2/v2/auth")!
        comps.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: "openid email profile https://www.googleapis.com/auth/drive.appdata"),
            URLQueryItem(name: "code_challenge", value: codeChallenge),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "state", value: stateNonce),
            URLQueryItem(name: "access_type", value: "offline"),
            URLQueryItem(name: "prompt", value: "consent select_account")
        ]

        guard let authURL = comps.url else {
            loopback.stop()
            throw GoogleSyncError.listenerFailed("Invalid authorization URL")
        }

        await MainActor.run {
            NSWorkspace.shared.open(authURL)
        }

        let callbackQuery = try await loopback.waitForCallback(timeoutSeconds: 180)
        loopback.stop()

        await MainActor.run {
            NSApp.activate(ignoringOtherApps: true)
        }

        if let err = callbackQuery["error"], !err.isEmpty {
            throw GoogleSyncError.authCancelled
        }
        guard callbackQuery["state"] == stateNonce else {
            throw GoogleSyncError.authStateMismatch
        }
        guard let code = callbackQuery["code"], !code.isEmpty else {
            throw GoogleSyncError.authCancelled
        }

        let tokens = try await exchangeCodeForTokens(
            code: code,
            clientID: clientID,
            clientSecret: clientSecret,
            codeVerifier: codeVerifier,
            redirectURI: redirectURI
        )
        saveTokens(tokens)
        return try await fetchUserInfo(accessToken: tokens.accessToken)
    }

    // MARK: - Token Exchange & Silent Refresh

    private struct TokenResponse: Decodable {
        let access_token: String?
        let refresh_token: String?
        let expires_in: Double?
        let id_token: String?
        let error: String?
        let error_description: String?
    }

    private func exchangeCodeForTokens(code: String, clientID: String, clientSecret: String?, codeVerifier: String, redirectURI: String) async throws -> GoogleOAuthTokens {
        var req = URLRequest(url: URL(string: "https://oauth2.googleapis.com/token")!)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        var params: [(String, String)] = [
            ("code", code),
            ("client_id", clientID),
            ("code_verifier", codeVerifier),
            ("redirect_uri", redirectURI),
            ("grant_type", "authorization_code")
        ]
        if let secret = clientSecret, !secret.isEmpty {
            params.append(("client_secret", secret))
        }
        req.httpBody = formEncode(params).data(using: .utf8)

        let (data, _) = try await session.data(for: req)
        let resp = try JSONDecoder().decode(TokenResponse.self, from: data)
        if let err = resp.error {
            throw GoogleSyncError.tokenExchangeFailed(resp.error_description ?? err)
        }
        guard let access = resp.access_token else {
            throw GoogleSyncError.tokenExchangeFailed("No access token returned")
        }
        return GoogleOAuthTokens(
            accessToken: access,
            refreshToken: resp.refresh_token,
            expiresAt: Date().timeIntervalSince1970 + (resp.expires_in ?? 3500) - 60,
            idToken: resp.id_token
        )
    }

    func validAccessToken(settings: AppSettings) async throws -> String {
        guard var tokens = loadTokens() else { throw GoogleSyncError.notSignedIn }
        if Date().timeIntervalSince1970 < tokens.expiresAt {
            return tokens.accessToken
        }
        guard let refresh = tokens.refreshToken,
              let clientID = resolveClientID(from: settings) else {
            throw GoogleSyncError.notSignedIn
        }
        var req = URLRequest(url: URL(string: "https://oauth2.googleapis.com/token")!)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        var params: [(String, String)] = [
            ("refresh_token", refresh),
            ("client_id", clientID),
            ("grant_type", "refresh_token")
        ]
        if let secret = resolveClientSecret(from: settings), !secret.isEmpty {
            params.append(("client_secret", secret))
        }
        req.httpBody = formEncode(params).data(using: .utf8)

        let (data, _) = try await session.data(for: req)
        let resp = try JSONDecoder().decode(TokenResponse.self, from: data)
        guard let access = resp.access_token else {
            throw GoogleSyncError.tokenExchangeFailed(resp.error_description ?? "Refresh failed")
        }
        tokens.accessToken = access
        tokens.expiresAt = Date().timeIntervalSince1970 + (resp.expires_in ?? 3500) - 60
        if let newRefresh = resp.refresh_token { tokens.refreshToken = newRefresh }
        saveTokens(tokens)
        return access
    }

    private func fetchUserInfo(accessToken: String) async throws -> GoogleUserInfo {
        var req = URLRequest(url: URL(string: "https://www.googleapis.com/oauth2/v3/userinfo")!)
        req.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        let (data, _) = try await session.data(for: req)
        return try JSONDecoder().decode(GoogleUserInfo.self, from: data)
    }

    // MARK: - Google Drive AppData Cloud Sync (2-Way Merge)

    private struct DriveFileListResponse: Decodable {
        struct DriveFile: Decodable {
            let id: String
            let name: String?
        }
        let files: [DriveFile]?
    }

    func syncTwoWay(localSettings: AppSettings) async throws -> AppSettings {
        let token = try await validAccessToken(settings: localSettings)
        let existingFileID = try await findCloudFileID(accessToken: token)

        var merged = localSettings
        if let fileID = existingFileID,
           let cloudState = try await downloadCloudState(fileID: fileID, accessToken: token) {
            merged = merge(local: localSettings, cloud: cloudState)
        }

        let now = Date().timeIntervalSince1970
        var prof = merged.profile ?? .guest
        prof.lastSyncedAt = now
        merged.profile = prof
        merged.updatedAt = now

        let uploadPayload = CloudSyncState(
            schemaVersion: 1,
            updatedAt: now,
            profile: prof,
            themeMode: merged.themeMode,
            autoRefreshMinutes: merged.autoRefreshMinutes,
            bookmarks: merged.bookmarks,
            savedItems: merged.savedItems ?? [],
            customSources: merged.customSources,
            disabledSources: merged.disabledSources,
            instagramCreators: merged.instagramCreators ?? InstagramCreator.defaultCreators,
            youtubeChannels: merged.youtubeChannels ?? YouTubeChannel.defaultChannels,
            collections: merged.collections ?? ProjectCollection.defaultCollections,
            itemCollections: merged.itemCollections ?? [:],
            itemNotes: merged.itemNotes ?? [:],
            promptVault: merged.promptVault ?? VaultPrompt.starterPrompts,
            watchlistKeywords: merged.watchlistKeywords ?? AppSettings.defaultWatchlist
        )

        try await uploadCloudState(uploadPayload, existingFileID: existingFileID, accessToken: token)
        return merged
    }

    private func merge(local: AppSettings, cloud: CloudSyncState) -> AppSettings {
        var out = local
        let cloudNewer = cloud.updatedAt > (local.updatedAt ?? 0)

        // Union saved items by ID (never lose a bookmark saved on another Mac)
        var savedByID: [String: FeedItem] = [:]
        for item in cloud.savedItems { savedByID[item.id] = item }
        for item in (local.savedItems ?? []) { savedByID[item.id] = item }

        // Union bookmark IDs preserving order
        var bookmarkSet = Set<String>()
        var mergedBookmarks: [String] = []
        for id in (local.bookmarks + cloud.bookmarks) {
            if bookmarkSet.insert(id).inserted {
                mergedBookmarks.append(id)
            }
        }
        out.bookmarks = mergedBookmarks
        out.savedItems = mergedBookmarks.compactMap { savedByID[$0] } + savedByID.values.filter { !bookmarkSet.contains($0.id) }

        // Union custom RSS sources by URL
        var seenRSS = Set<String>()
        var mergedCustom: [CustomSource] = []
        for src in (local.customSources + cloud.customSources) {
            let key = src.url.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
            if seenRSS.insert(key).inserted {
                mergedCustom.append(src)
            }
        }
        out.customSources = mergedCustom

        // Union Instagram creators by handle
        var seenIG = Set<String>()
        var mergedIG: [InstagramCreator] = []
        let localIG = local.instagramCreators ?? InstagramCreator.defaultCreators
        for c in (localIG + cloud.instagramCreators) {
            let key = c.handle.lowercased()
            if seenIG.insert(key).inserted {
                mergedIG.append(c)
            }
        }
        out.instagramCreators = mergedIG

        // Union YouTube channels by channel ID
        var seenYT = Set<String>()
        var mergedYT: [YouTubeChannel] = []
        let localYT = local.youtubeChannels ?? YouTubeChannel.defaultChannels
        let cloudYT = cloud.youtubeChannels ?? []
        for ch in (localYT + cloudYT) {
            if seenYT.insert(ch.id).inserted {
                mergedYT.append(ch)
            }
        }
        out.youtubeChannels = mergedYT.isEmpty ? YouTubeChannel.defaultChannels : mergedYT

        // Union Project Collections
        var seenCol = Set<String>()
        var mergedCols: [ProjectCollection] = []
        for col in ((local.collections ?? ProjectCollection.defaultCollections) + (cloud.collections ?? [])) {
            if seenCol.insert(col.id).inserted { mergedCols.append(col) }
        }
        out.collections = mergedCols

        // Merge itemCollections & Director Notes
        var mergedItemCols = cloud.itemCollections ?? [:]
        for (k, v) in (local.itemCollections ?? [:]) { mergedItemCols[k] = v }
        out.itemCollections = mergedItemCols

        var mergedNotes = cloud.itemNotes ?? [:]
        for (k, v) in (local.itemNotes ?? [:]) { if !v.isEmpty { mergedNotes[k] = v } }
        out.itemNotes = mergedNotes

        // Union Prompt Vault by ID
        var seenPV = Set<String>()
        var mergedPV: [VaultPrompt] = []
        for p in ((local.promptVault ?? VaultPrompt.starterPrompts) + (cloud.promptVault ?? [])) {
            if seenPV.insert(p.id).inserted { mergedPV.append(p) }
        }
        out.promptVault = mergedPV

        // Union Watchlist Keywords
        var seenKW = Set<String>()
        var mergedKW: [String] = []
        for kw in ((local.watchlistKeywords ?? AppSettings.defaultWatchlist) + (cloud.watchlistKeywords ?? [])) {
            if seenKW.insert(kw.lowercased()).inserted { mergedKW.append(kw) }
        }
        out.watchlistKeywords = mergedKW

        // Profile & scalar prefs: newer side wins, always preserving Google identity fields
        var prof = cloudNewer ? cloud.profile : (local.profile ?? cloud.profile)
        if prof.email == nil { prof.email = cloud.profile.email ?? local.profile?.email }
        if prof.avatarURL == nil { prof.avatarURL = cloud.profile.avatarURL ?? local.profile?.avatarURL }
        if prof.googleSub == nil { prof.googleSub = cloud.profile.googleSub ?? local.profile?.googleSub }
        prof.signedIn = true
        out.profile = prof

        if cloudNewer {
            out.themeMode = cloud.themeMode
            out.autoRefreshMinutes = cloud.autoRefreshMinutes
            out.disabledSources = cloud.disabledSources
        }
        return out
    }

    private func findCloudFileID(accessToken: String) async throws -> String? {
        var comps = URLComponents(string: "https://www.googleapis.com/drive/v3/files")!
        comps.queryItems = [
            URLQueryItem(name: "spaces", value: "appDataFolder"),
            URLQueryItem(name: "q", value: "name='\(cloudFileName)' and trashed=false"),
            URLQueryItem(name: "fields", value: "files(id,name)"),
            URLQueryItem(name: "pageSize", value: "1")
        ]
        var req = URLRequest(url: comps.url!)
        req.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        let (data, resp) = try await session.data(for: req)
        if let http = resp as? HTTPURLResponse, http.statusCode >= 400 {
            let msg = String(data: data, encoding: .utf8) ?? "HTTP \(http.statusCode)"
            throw GoogleSyncError.driveFailed("Enable Google Drive API in your Google Cloud project (\(http.statusCode)): \(msg.prefix(120))")
        }
        let list = try JSONDecoder().decode(DriveFileListResponse.self, from: data)
        return list.files?.first?.id
    }

    private func downloadCloudState(fileID: String, accessToken: String) async throws -> CloudSyncState? {
        guard let url = URL(string: "https://www.googleapis.com/drive/v3/files/\(fileID)?alt=media") else { return nil }
        var req = URLRequest(url: url)
        req.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        let (data, resp) = try await session.data(for: req)
        if let http = resp as? HTTPURLResponse, http.statusCode >= 400 { return nil }
        return try? JSONDecoder().decode(CloudSyncState.self, from: data)
    }

    private func uploadCloudState(_ state: CloudSyncState, existingFileID: String?, accessToken: String) async throws {
        let jsonData = try JSONEncoder().encode(state)

        if let fileID = existingFileID {
            var req = URLRequest(url: URL(string: "https://www.googleapis.com/upload/drive/v3/files/\(fileID)?uploadType=media")!)
            req.httpMethod = "PATCH"
            req.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
            req.setValue("application/json; charset=UTF-8", forHTTPHeaderField: "Content-Type")
            req.httpBody = jsonData
            let (data, resp) = try await session.data(for: req)
            if let http = resp as? HTTPURLResponse, http.statusCode >= 400 {
                throw GoogleSyncError.driveFailed("Upload HTTP \(http.statusCode): \(String(data: data, encoding: .utf8)?.prefix(120) ?? "")")
            }
        } else {
            let boundary = "ScoopBoundary\(UUID().uuidString.replacingOccurrences(of: "-", with: ""))"
            var req = URLRequest(url: URL(string: "https://www.googleapis.com/upload/drive/v3/files?uploadType=multipart")!)
            req.httpMethod = "POST"
            req.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
            req.setValue("multipart/related; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

            let metaJSON = "{\"name\":\"\(cloudFileName)\",\"parents\":[\"appDataFolder\"]}"
            var body = Data()
            body.append("--\(boundary)\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n".data(using: .utf8)!)
            body.append(metaJSON.data(using: .utf8)!)
            body.append("\r\n--\(boundary)\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n".data(using: .utf8)!)
            body.append(jsonData)
            body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)
            req.httpBody = body

            let (data, resp) = try await session.data(for: req)
            if let http = resp as? HTTPURLResponse, http.statusCode >= 400 {
                throw GoogleSyncError.driveFailed("Create HTTP \(http.statusCode): \(String(data: data, encoding: .utf8)?.prefix(120) ?? "")")
            }
        }
    }

    // MARK: - Crypto & Form Helpers

    private func randomBase64URL(byteCount: Int) -> String {
        var bytes = [UInt8](repeating: 0, count: byteCount)
        _ = SecRandomCopyBytes(kSecRandomDefault, byteCount, &bytes)
        return base64URL(Data(bytes))
    }

    private func sha256Base64URL(_ input: String) -> String {
        let digest = SHA256.hash(data: Data(input.utf8))
        return base64URL(Data(digest))
    }

    private func base64URL(_ data: Data) -> String {
        return data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    private func formEncode(_ pairs: [(String, String)]) -> String {
        var allowed = CharacterSet.urlQueryAllowed
        allowed.remove(charactersIn: "+&=")
        return pairs.map { k, v in
            let ek = k.addingPercentEncoding(withAllowedCharacters: allowed) ?? k
            let ev = v.addingPercentEncoding(withAllowedCharacters: allowed) ?? v
            return "\(ek)=\(ev)"
        }.joined(separator: "&")
    }
}

// MARK: - Ephemeral 127.0.0.1 OAuth Loopback Server (Apple Network.framework)

private final class LoopbackOAuthServer: @unchecked Sendable {
    private var listener: NWListener?
    private let queue = DispatchQueue(label: "ai.neomyth.scoop.oauth.loopback")
    private let lock = NSLock()
    private var callbackContinuation: CheckedContinuation<[String: String], Error>?
    private var capturedResult: [String: String]?

    func start() async throws -> UInt16 {
        let params = NWParameters.tcp
        params.requiredLocalEndpoint = NWEndpoint.hostPort(host: .ipv4(.loopback), port: .any)
        let listener = try NWListener(using: params)
        self.listener = listener

        return try await withCheckedThrowingContinuation { cont in
            var resumed = false
            listener.stateUpdateHandler = { state in
                guard !resumed else { return }
                switch state {
                case .ready:
                    resumed = true
                    if let port = listener.port?.rawValue {
                        cont.resume(returning: port)
                    } else {
                        cont.resume(throwing: GoogleSyncError.listenerFailed("Port unavailable"))
                    }
                case .failed(let err):
                    resumed = true
                    cont.resume(throwing: GoogleSyncError.listenerFailed(err.localizedDescription))
                default:
                    break
                }
            }

            listener.newConnectionHandler = { [weak self] conn in
                self?.handle(connection: conn)
            }
            listener.start(queue: queue)
        }
    }

    func waitForCallback(timeoutSeconds: Double) async throws -> [String: String] {
        return try await withCheckedThrowingContinuation { cont in
            lock.lock()
            if let existing = capturedResult {
                lock.unlock()
                cont.resume(returning: existing)
                return
            }
            callbackContinuation = cont
            lock.unlock()

            queue.asyncAfter(deadline: .now() + timeoutSeconds) { [weak self] in
                guard let self else { return }
                self.lock.lock()
                let pending = self.callbackContinuation
                self.callbackContinuation = nil
                self.lock.unlock()
                pending?.resume(throwing: GoogleSyncError.authCancelled)
            }
        }
    }

    func stop() {
        listener?.cancel()
        listener = nil
    }

    private func handle(connection: NWConnection) {
        connection.start(queue: queue)
        connection.receive(minimumIncompleteLength: 1, maximumLength: 8192) { [weak self] data, _, _, _ in
            guard let self, let data, let reqStr = String(data: data, encoding: .utf8) else {
                connection.cancel()
                return
            }
            // Parse "GET /callback?code=...&state=... HTTP/1.1"
            let firstLine = reqStr.split(separator: "\r\n").first.map(String.init) ?? ""
            let parts = firstLine.split(separator: " ")
            let path = parts.count >= 2 ? String(parts[1]) : "/"
            var queryDict: [String: String] = [:]
            if let comps = URLComponents(string: "http://127.0.0.1" + path), let items = comps.queryItems {
                for item in items {
                    queryDict[item.name] = item.value ?? ""
                }
            }

            let ok = queryDict["code"] != nil
            let html = """
            <!doctype html><html><head><meta charset="utf-8"><title>Scoop.AI Sign-In</title>
            <style>body{margin:0;min-height:100vh;display:grid;place-items:center;font-family:-apple-system,BlinkMacSystemFont,sans-serif;background:#F5F5F2;color:#111;}
            .card{background:#fff;padding:38px 44px;border-radius:26px;box-shadow:0 20px 50px rgba(0,0,0,.09);text-align:center;max-width:420px;}
            .dot{width:54px;height:54px;border-radius:50%;background:\(ok ? "#FA681E" : "#EF4444");color:#fff;display:grid;place-items:center;font-size:26px;margin:0 auto 18px;}
            h1{font-size:22px;margin:0 0 8px;letter-spacing:-.03em;}p{color:#555;font-size:14px;line-height:1.5;margin:0;}</style></head>
            <body><div class="card"><div class="dot">\(ok ? "✓" : "!")</div>
            <h1>\(ok ? "Signed in to Scoop.AI" : "Sign-in Cancelled")</h1>
            <p>\(ok ? "Your Google profile and Drive Cloud Sync are now connected. You can close this tab and return to Scoop.AI." : "You can close this tab and try again inside Scoop.AI.")</p>
            </div></body></html>
            """
            let response = "HTTP/1.1 200 OK\r\nContent-Type: text/html; charset=utf-8\r\nContent-Length: \(html.utf8.count)\r\nConnection: close\r\n\r\n\(html)"
            connection.send(content: response.data(using: .utf8), completion: .contentProcessed { _ in
                connection.cancel()
            })

            if path.hasPrefix("/callback") {
                self.lock.lock()
                self.capturedResult = queryDict
                let pending = self.callbackContinuation
                self.callbackContinuation = nil
                self.lock.unlock()
                pending?.resume(returning: queryDict)
            }
        }
    }
}
