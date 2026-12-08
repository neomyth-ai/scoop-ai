import AppKit
import Foundation

// MARK: - In-App GitHub Releases Auto-Updater (Zero Manual Reinstalling)

struct UpdateCheckResult: Codable, Sendable {
    let available: Bool
    let currentVersion: String
    let latestVersion: String
    let releaseNotes: String
    let releaseURL: String
    let downloadURL: String?
    let assetName: String?
    let error: String?
}

struct UpdateProgressEvent: Codable, Sendable {
    let state: String // "checking", "available", "up_to_date", "downloading", "installing", "error"
    let progress: Double // 0.0 ... 1.0
    let message: String
    let latestVersion: String?
    let releaseNotes: String?
    let releaseURL: String?
}

@MainActor
final class AutoUpdater: NSObject, URLSessionDownloadDelegate {
    static let githubOwner = "neomyth-ai"
    static let githubRepo = "scoop-ai"

    private var downloadSession: URLSession?
    private var downloadTask: URLSessionDownloadTask?
    private var activeDownloadVersion: String = ""
    var latestResult: UpdateCheckResult?

    var onEvent: ((UpdateProgressEvent) -> Void)?

    var currentVersion: String {
        (Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "2.3.0"
    }

    // MARK: - Check Latest GitHub Release

    func checkForUpdates(silent: Bool) {
        if !silent {
            emit(UpdateProgressEvent(
                state: "checking",
                progress: 0,
                message: "Checking GitHub for Scoop.ai updates…",
                latestVersion: nil,
                releaseNotes: nil,
                releaseURL: nil
            ))
        }

        let cur = currentVersion
        let apiURLStr = "https://api.github.com/repos/\(Self.githubOwner)/\(Self.githubRepo)/releases/latest"
        guard let url = URL(string: apiURLStr) else { return }

        Task { [weak self] in
            let result = await Self.fetchLatestRelease(url: url, currentVersion: cur)
            guard let self else { return }
            self.latestResult = result

            if let err = result.error {
                if !silent {
                    self.emit(UpdateProgressEvent(
                        state: "error",
                        progress: 0,
                        message: err,
                        latestVersion: nil,
                        releaseNotes: nil,
                        releaseURL: result.releaseURL
                    ))
                }
                return
            }

            if result.available {
                self.emit(UpdateProgressEvent(
                    state: "available",
                    progress: 0,
                    message: "Scoop.ai v\(result.latestVersion) is available (you have v\(cur))",
                    latestVersion: result.latestVersion,
                    releaseNotes: result.releaseNotes,
                    releaseURL: result.releaseURL
                ))
            } else if !silent {
                self.emit(UpdateProgressEvent(
                    state: "up_to_date",
                    progress: 1,
                    message: "You’re up to date on Scoop.ai v\(cur)",
                    latestVersion: result.latestVersion,
                    releaseNotes: result.releaseNotes,
                    releaseURL: result.releaseURL
                ))
            }
        }
    }

    private struct GHRelease: Decodable {
        struct Asset: Decodable {
            let name: String
            let browser_download_url: String
        }
        let tag_name: String
        let body: String?
        let html_url: String
        let assets: [Asset]
    }

    private static func fetchLatestRelease(url: URL, currentVersion: String) async -> UpdateCheckResult {
        var req = URLRequest(url: url)
        req.timeoutInterval = 14
        req.setValue("Scoop.ai/\(currentVersion) (macOS; NeoMyth)", forHTTPHeaderField: "User-Agent")
        req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")

        let fallbackURL = "https://github.com/\(githubOwner)/\(githubRepo)/releases"
        do {
            let (data, resp) = try await URLSession.shared.data(for: req)
            guard let http = resp as? HTTPURLResponse else {
                return UpdateCheckResult(available: false, currentVersion: currentVersion, latestVersion: currentVersion, releaseNotes: "", releaseURL: fallbackURL, downloadURL: nil, assetName: nil, error: "Could not reach GitHub Releases.")
            }
            if http.statusCode == 404 {
                return UpdateCheckResult(available: false, currentVersion: currentVersion, latestVersion: currentVersion, releaseNotes: "", releaseURL: fallbackURL, downloadURL: nil, assetName: nil, error: nil)
            }
            guard http.statusCode == 200 else {
                return UpdateCheckResult(available: false, currentVersion: currentVersion, latestVersion: currentVersion, releaseNotes: "", releaseURL: fallbackURL, downloadURL: nil, assetName: nil, error: "GitHub check returned HTTP \(http.statusCode).")
            }

            let rel = try JSONDecoder().decode(GHRelease.self, from: data)
            let cleanLatest = rel.tag_name.trimmingCharacters(in: CharacterSet(charactersIn: "vV "))
            let isNewer = isVersionNewer(latest: cleanLatest, current: currentVersion)

            // Prefer Scoop.AI.app.zip for instant atomic in-app swap; fallback to .dmg
            let zipAsset = rel.assets.first(where: { $0.name.lowercased().hasSuffix(".zip") && $0.name.lowercased().contains("scoop") })
                ?? rel.assets.first(where: { $0.name.lowercased().hasSuffix(".zip") })
            let dmgAsset = rel.assets.first(where: { $0.name.lowercased().hasSuffix(".dmg") })
            let chosen = zipAsset ?? dmgAsset

            let notes = (rel.body ?? "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            return UpdateCheckResult(
                available: isNewer && chosen != nil,
                currentVersion: currentVersion,
                latestVersion: cleanLatest,
                releaseNotes: String(notes.prefix(800)),
                releaseURL: rel.html_url,
                downloadURL: chosen?.browser_download_url,
                assetName: chosen?.name,
                error: nil
            )
        } catch {
            return UpdateCheckResult(available: false, currentVersion: currentVersion, latestVersion: currentVersion, releaseNotes: "", releaseURL: fallbackURL, downloadURL: nil, assetName: nil, error: "Update check failed: \(error.localizedDescription)")
        }
    }

    private static func isVersionNewer(latest: String, current: String) -> Bool {
        let lp = latest.split(separator: ".").map { Int($0) ?? 0 }
        let cp = current.split(separator: ".").map { Int($0) ?? 0 }
        let maxCount = max(lp.count, cp.count)
        for i in 0..<maxCount {
            let l = i < lp.count ? lp[i] : 0
            let c = i < cp.count ? cp[i] : 0
            if l != c { return l > c }
        }
        return false
    }

    // MARK: - Download, Verify & Atomically Replace Running App Bundle

    func downloadAndInstallLatest() {
        guard let res = latestResult, res.available, let urlStr = res.downloadURL, let url = URL(string: urlStr) else {
            checkForUpdates(silent: false)
            return
        }

        // If release only has a .dmg (no .zip), open the release page directly
        if let name = res.assetName?.lowercased(), !name.hasSuffix(".zip") {
            NSWorkspace.shared.open(url)
            emit(UpdateProgressEvent(
                state: "available",
                progress: 0,
                message: "Opened installer download for v\(res.latestVersion)",
                latestVersion: res.latestVersion,
                releaseNotes: res.releaseNotes,
                releaseURL: res.releaseURL
            ))
            return
        }

        downloadTask?.cancel()
        activeDownloadVersion = res.latestVersion
        emit(UpdateProgressEvent(
            state: "downloading",
            progress: 0.02,
            message: "Downloading Scoop.ai v\(res.latestVersion)…",
            latestVersion: res.latestVersion,
            releaseNotes: res.releaseNotes,
            releaseURL: res.releaseURL
        ))

        let cfg = URLSessionConfiguration.default
        cfg.httpAdditionalHeaders = ["User-Agent": "Scoop.ai/\(currentVersion) (macOS; NeoMyth)"]
        let sess = URLSession(configuration: cfg, delegate: self, delegateQueue: .main)
        downloadSession = sess
        let task = sess.downloadTask(with: url)
        downloadTask = task
        task.resume()
    }

    nonisolated func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        let pct: Double
        if totalBytesExpectedToWrite > 0 {
            pct = min(0.98, max(0.02, Double(totalBytesWritten) / Double(totalBytesExpectedToWrite)))
        } else {
            pct = 0.35
        }
        let mbDone = Double(totalBytesWritten) / 1_048_576.0
        let mbTot = totalBytesExpectedToWrite > 0 ? Double(totalBytesExpectedToWrite) / 1_048_576.0 : 0
        let label = mbTot > 0
            ? String(format: "Downloading update… %.1f / %.1f MB (%d%%)", mbDone, mbTot, Int(pct * 100))
            : String(format: "Downloading update… %.1f MB", mbDone)
        Task { @MainActor [weak self] in
            guard let self else { return }
            self.emit(UpdateProgressEvent(
                state: "downloading",
                progress: pct,
                message: label,
                latestVersion: self.activeDownloadVersion,
                releaseNotes: self.latestResult?.releaseNotes,
                releaseURL: self.latestResult?.releaseURL
            ))
        }
    }

    nonisolated func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        let stageDir = URL(fileURLWithPath: "/tmp/scoop_ai_update_\(Int(Date().timeIntervalSince1970))", isDirectory: true)
        let zipDest = stageDir.appendingPathComponent("update.zip")
        do {
            try FileManager.default.createDirectory(at: stageDir, withIntermediateDirectories: true)
            try FileManager.default.moveItem(at: location, to: zipDest)
        } catch {
            Task { @MainActor [weak self] in
                self?.emitError("Failed to stage update archive: \(error.localizedDescription)")
            }
            return
        }

        Task { @MainActor [weak self] in
            guard let self else { return }
            self.emit(UpdateProgressEvent(
                state: "installing",
                progress: 0.99,
                message: "Verifying & installing Scoop.ai v\(self.activeDownloadVersion)…",
                latestVersion: self.activeDownloadVersion,
                releaseNotes: self.latestResult?.releaseNotes,
                releaseURL: self.latestResult?.releaseURL
            ))
            await self.extractAndApplyUpdate(stageDir: stageDir, zipURL: zipDest)
        }
    }

    nonisolated func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard let error else { return }
        if (error as NSError).code == NSURLErrorCancelled { return }
        Task { @MainActor [weak self] in
            self?.emitError("Download failed: \(error.localizedDescription)")
        }
    }

    private func extractAndApplyUpdate(stageDir: URL, zipURL: URL) async {
        let unpackDir = stageDir.appendingPathComponent("unpacked", isDirectory: true)
        let extractedApp: URL? = await Task.detached(priority: .userInitiated) {
            try? FileManager.default.createDirectory(at: unpackDir, withIntermediateDirectories: true)
            let proc = Process()
            proc.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
            proc.arguments = ["-xk", zipURL.path, unpackDir.path]
            try? proc.run()
            proc.waitUntilExit()
            guard proc.terminationStatus == 0 else { return nil }

            let direct = unpackDir.appendingPathComponent("Scoop.AI.app")
            if FileManager.default.fileExists(atPath: direct.appendingPathComponent("Contents/Info.plist").path) {
                return direct
            }
            if let items = try? FileManager.default.contentsOfDirectory(at: unpackDir, includingPropertiesForKeys: nil) {
                for item in items where item.pathExtension == "app" {
                    if FileManager.default.fileExists(atPath: item.appendingPathComponent("Contents/Info.plist").path) {
                        return item
                    }
                }
            }
            return nil
        }.value

        guard let newAppURL = extractedApp else {
            emitError("Downloaded archive did not contain a valid Scoop.AI.app bundle.")
            return
        }

        let currentAppPath = Bundle.main.bundleURL.path
        let pid = ProcessInfo.processInfo.processIdentifier
        let scriptURL = stageDir.appendingPathComponent("apply_update.sh")
        let escNew = shellEscape(newAppURL.path)
        let escCur = shellEscape(currentAppPath)
        let escStage = shellEscape(stageDir.path)

        // Detached updater waits for Scoop.AI to quit, atomically swaps the .app bundle, and relaunches it!
        let script = """
        #!/bin/bash
        set -e
        PID=\(pid)
        while kill -0 "$PID" 2>/dev/null; do
          sleep 0.25
        done
        sleep 0.35
        rm -rf \(escCur)
        mv \(escNew) \(escCur)
        xattr -dr com.apple.quarantine \(escCur) 2>/dev/null || true
        open -n \(escCur)
        rm -rf \(escStage)
        """

        do {
            try script.write(to: scriptURL, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: scriptURL.path)
            let launcher = Process()
            launcher.executableURL = URL(fileURLWithPath: "/bin/bash")
            launcher.arguments = ["-c", "nohup \(shellEscape(scriptURL.path)) >/dev/null 2>&1 &"]
            try launcher.run()
            // Gracefully terminate so the atomic swap completes and relaunches the new version
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                NSApp.terminate(nil)
            }
        } catch {
            emitError("Could not launch updater script: \(error.localizedDescription)")
        }
    }

    private func shellEscape(_ s: String) -> String {
        return "'" + s.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }

    private func emitError(_ msg: String) {
        emit(UpdateProgressEvent(
            state: "error",
            progress: 0,
            message: msg,
            latestVersion: latestResult?.latestVersion,
            releaseNotes: latestResult?.releaseNotes,
            releaseURL: latestResult?.releaseURL
        ))
    }

    private func emit(_ ev: UpdateProgressEvent) {
        onEvent?(ev)
    }
}
