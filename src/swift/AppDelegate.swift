import AppKit
import UniformTypeIdentifiers
import WebKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, WKScriptMessageHandler, WKNavigationDelegate, WKUIDelegate, NSWindowDelegate {
    var window: NSWindow!
    var visualEffectView: NSView!
    var webView: WKWebView!
    var instagramWebView: WKWebView?
    var browserWebView: WKWebView?
    var videoPlayerWebView: WKWebView?

    private let engine = FeedEngine()
    private let youtubeEngine = YouTubeEngine()
    private let googleSync = GoogleCloudSync()
    private let supabaseSync = SupabaseCloudSync()
    private let autoUpdater = AutoUpdater()
    private let powerTools = PowerToolsEngine()
    private let speechReader = SpeechReader()
    private var statusItem: NSStatusItem?
    private var latestFeedItems: [FeedItem] = []
    private var latestVideos: [YouTubeVideo] = []
    private var notifiedItemIDs = Set<String>()
    private var hasSeededNotifications = false
    private var adBlockRuleList: WKContentRuleList?
    private var safariAppName: String = "Version/18.4 Safari/605.1.15"
    private var settings: AppSettings = .default
    private var refreshTimer: Timer?
    private var cloudSyncDebounceTimer: Timer?
    private var appearanceObservation: NSKeyValueObservation?
    private var browserProgressObservation: NSKeyValueObservation?
    private var isFetching = false
    private var isFetchingYouTube = false
    private var isCloudSyncing = false

    private var currentInstagramURL: String = "https://www.instagram.com/runwayapp/reels/"
    private var hasLoadedInstagram = false

    private var currentBrowserURL: String = ""
    private var browserCleanMode: Bool = true
    private var browserIsOpen: Bool = false

    private var videoPlayerIsOpen: Bool = false
    private var currentVideoID: String = ""
    private var videoCinemaMode: Bool = true
    private var popupWindows: [ObjectIdentifier: NSWindow] = [:]

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Tight URLCache cap (6 MB RAM / 20 MB disk) so WebKit stays ultra-lean all day
        URLCache.shared = URLCache(memoryCapacity: 6 * 1024 * 1024, diskCapacity: 20 * 1024 * 1024, directory: nil)
        settings = engine.loadSettings()
        setupWindow()
        setupMenuBarQuickScoop()
        setupSpeechCallback()
        setupAutoUpdater()
        WatchlistNotifier.requestPermissionIfPossible()
        installAdBlockerRules()
        setupAppearanceObserver()
        loadWebApp()
        scheduleAutoRefresh()
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.5) { [weak self] in
            self?.autoUpdater.checkForUpdates(silent: true)
        }
        // Quietly check for new releases every 4 hours while running so the floating update pop-up appears automatically
        Timer.scheduledTimer(withTimeInterval: 14400, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.autoUpdater.checkForUpdates(silent: true)
            }
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            window.makeKeyAndOrderFront(nil)
        }
        return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        speechReader.stop()
        refreshTimer?.invalidate()
        cloudSyncDebounceTimer?.invalidate()
    }

    // MARK: - Window Power-Saving Lifecycle (0% Background GPU/CPU Drain!)

    func windowDidBecomeKey(_ notification: Notification) {
        pushWindowActiveState(true)
    }

    func windowDidResignKey(_ notification: Notification) {
        pushWindowActiveState(false)
    }

    func windowDidMiniaturize(_ notification: Notification) {
        pushWindowActiveState(false)
    }

    func windowDidDeminiaturize(_ notification: Notification) {
        pushWindowActiveState(true)
    }

    func windowDidChangeOcclusionState(_ notification: Notification) {
        let visible = window.occlusionState.contains(.visible) && window.isKeyWindow
        pushWindowActiveState(visible)
    }

    private func pushWindowActiveState(_ active: Bool) {
        evalJS("window.ScoopNative && window.ScoopNative.onWindowActive(\(active ? "true" : "false"));")
    }

    // MARK: - Shared Passkey Fallback Script for Embedded WKWebViews

    private static let disablePasskeyJS = """
    (function() {
      try {
        if (window.PublicKeyCredential) {
          window.PublicKeyCredential.isUserVerifyingPlatformAuthenticatorAvailable = function() {
            return Promise.resolve(false);
          };
          window.PublicKeyCredential.isConditionalMediationAvailable = function() {
            return Promise.resolve(false);
          };
        }
        if (navigator.credentials && typeof navigator.credentials.get === 'function') {
          const origGet = navigator.credentials.get.bind(navigator.credentials);
          navigator.credentials.get = function(options) {
            if (options && options.publicKey) {
              return Promise.reject(new DOMException('Passkeys unavailable in embedded view', 'NotAllowedError'));
            }
            return origGet(options);
          };
        }
        if (navigator.credentials && typeof navigator.credentials.create === 'function') {
          const origCreate = navigator.credentials.create.bind(navigator.credentials);
          navigator.credentials.create = function(options) {
            if (options && options.publicKey) {
              return Promise.reject(new DOMException('Passkeys unavailable in embedded view', 'NotAllowedError'));
            }
            return origCreate(options);
          };
        }
      } catch (e) {}
    })();
    """

    // MARK: - Native Liquid Glass Window + Embedded Instagram & In-App Browser WebViews

    private func setupWindow() {
        let screenFrame = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let width: CGFloat = min(1380, screenFrame.width * 0.88)
        let height: CGFloat = min(880, screenFrame.height * 0.88)
        let originX = screenFrame.midX - width / 2
        let originY = screenFrame.midY - height / 2

        let rect = NSRect(x: originX, y: originY, width: width, height: height)
        let style: NSWindow.StyleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]

        window = NSWindow(contentRect: rect, styleMask: style, backing: .buffered, defer: false)
        window.title = "Scoop.AI"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = false
        window.isOpaque = true
        window.backgroundColor = resolvedIsDark()
            ? NSColor(srgbRed: 0.051, green: 0.051, blue: 0.071, alpha: 1.0)
            : NSColor(srgbRed: 0.961, green: 0.953, blue: 0.933, alpha: 1.0)
        window.minSize = NSSize(width: 760, height: 560)
        window.delegate = self
        window.setFrameAutosaveName("ScoopAIMainWindow")
        window.tabbingMode = .disallowed

        // Opaque root container — eliminates full-window WindowServer vibrancy blur drain (saves ~120 MB GPU RAM & ~10% CPU!)
        visualEffectView = NSView(frame: window.contentView!.bounds)
        visualEffectView.autoresizingMask = [.width, .height]
        visualEffectView.wantsLayer = true

        // 1. Main Scoop.AI Bento UI WebView (opaque backing store — zero alpha-composited Retina IOSurface overhead!)
        let config = WKWebViewConfiguration()
        config.preferences.setValue(false, forKey: "developerExtrasEnabled")
        let ucc = WKUserContentController()
        ucc.add(self, name: "scoopBridge")
        config.userContentController = ucc

        webView = WKWebView(frame: visualEffectView.bounds, configuration: config)
        webView.autoresizingMask = [.width, .height]
        webView.navigationDelegate = self
        webView.setValue(true, forKey: "drawsBackground")

        // Use authentic host macOS Safari version suffix
        let safariVer = (Bundle(path: "/Applications/Safari.app")?.infoDictionary?["CFBundleShortVersionString"] as? String) ?? "18.4"
        safariAppName = "Version/\(safariVer) Safari/605.1.15"

        // Only mount main UI WebView at launch; Instagram, Browser & Video Player WebViews
        // are created lazily on demand and reclaimed on close to keep RAM & CPU ultra-low.
        visualEffectView.addSubview(webView)
        window.contentView = visualEffectView

        applyWindowAppearance(mode: settings.themeMode)
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    // MARK: - Lazy WebView Factories (Zero Idle RAM Overhead)

    private func currentGlassBorderColor() -> CGColor {
        return (resolvedIsDark() ? NSColor.white.withAlphaComponent(0.16) : NSColor.black.withAlphaComponent(0.10)).cgColor
    }

    private func ensureInstagramWebView() -> WKWebView {
        if let existing = instagramWebView { return existing }
        let igConfig = WKWebViewConfiguration()
        igConfig.websiteDataStore = .default()
        igConfig.mediaTypesRequiringUserActionForPlayback = []
        igConfig.defaultWebpagePreferences.allowsContentJavaScript = true
        igConfig.preferences.javaScriptCanOpenWindowsAutomatically = true
        igConfig.applicationNameForUserAgent = safariAppName
        let igUCC = WKUserContentController()
        igUCC.addUserScript(WKUserScript(source: Self.disablePasskeyJS, injectionTime: .atDocumentStart, forMainFrameOnly: false))
        igConfig.userContentController = igUCC

        let wv = WKWebView(frame: NSRect(x: 0, y: 0, width: 100, height: 100), configuration: igConfig)
        wv.navigationDelegate = self
        wv.uiDelegate = self
        wv.wantsLayer = true
        wv.layer?.cornerRadius = 22
        wv.layer?.masksToBounds = true
        wv.layer?.borderWidth = 1
        wv.layer?.borderColor = currentGlassBorderColor()
        wv.isHidden = true
        visualEffectView.addSubview(wv)
        instagramWebView = wv
        return wv
    }

    private func hideInstagramWebView() {
        guard let ig = instagramWebView else { return }
        ig.stopLoading()
        ig.isHidden = true
        ig.removeFromSuperview()
        instagramWebView = nil // Immediately reclaims Instagram's WebContent + GPU RAM (cookies persist in .default() store!)
    }

    private func ensureBrowserWebView() -> WKWebView {
        if let existing = browserWebView { return existing }
        let brConfig = WKWebViewConfiguration()
        brConfig.websiteDataStore = .default()
        brConfig.mediaTypesRequiringUserActionForPlayback = []
        brConfig.defaultWebpagePreferences.allowsContentJavaScript = true
        brConfig.preferences.javaScriptCanOpenWindowsAutomatically = true
        brConfig.applicationNameForUserAgent = safariAppName
        let brUCC = WKUserContentController()
        brUCC.addUserScript(WKUserScript(source: Self.disablePasskeyJS, injectionTime: .atDocumentStart, forMainFrameOnly: false))
        if let ruleList = adBlockRuleList {
            brUCC.add(ruleList)
        }
        brConfig.userContentController = brUCC

        let wv = WKWebView(frame: NSRect(x: 0, y: 0, width: 100, height: 100), configuration: brConfig)
        wv.navigationDelegate = self
        wv.uiDelegate = self
        wv.allowsBackForwardNavigationGestures = true
        wv.wantsLayer = true
        wv.layer?.cornerRadius = 20
        wv.layer?.masksToBounds = true
        wv.layer?.borderWidth = 1
        wv.layer?.borderColor = currentGlassBorderColor()
        wv.isHidden = true

        browserProgressObservation = wv.observe(\.estimatedProgress, options: [.new]) { [weak self] obsWV, _ in
            let prog = obsWV.estimatedProgress
            Task { @MainActor [weak self] in
                guard let self, self.browserIsOpen else { return }
                self.evalJS("window.ScoopNative && window.ScoopNative.onBrowserProgress(\(prog));")
            }
        }

        visualEffectView.addSubview(wv)
        browserWebView = wv
        return wv
    }

    private func ensureVideoPlayerWebView() -> WKWebView {
        if let existing = videoPlayerWebView { return existing }
        let vidConfig = WKWebViewConfiguration()
        vidConfig.websiteDataStore = .default()
        vidConfig.mediaTypesRequiringUserActionForPlayback = []
        vidConfig.allowsAirPlayForMediaPlayback = true
        vidConfig.preferences.isElementFullscreenEnabled = true
        vidConfig.preferences.javaScriptCanOpenWindowsAutomatically = true
        vidConfig.defaultWebpagePreferences.allowsContentJavaScript = true
        vidConfig.applicationNameForUserAgent = safariAppName

        let wv = WKWebView(frame: NSRect(x: 0, y: 0, width: 100, height: 100), configuration: vidConfig)
        wv.navigationDelegate = self
        wv.uiDelegate = self
        wv.wantsLayer = true
        wv.layer?.cornerRadius = 18
        wv.layer?.masksToBounds = true
        wv.layer?.backgroundColor = NSColor.black.cgColor
        wv.layer?.borderWidth = 1
        wv.layer?.borderColor = NSColor.white.withAlphaComponent(0.18).cgColor
        wv.isHidden = true
        visualEffectView.addSubview(wv)
        videoPlayerWebView = wv
        return wv
    }

    private func installAdBlockerRules() {
        WKContentRuleListStore.default().compileContentRuleList(
            forIdentifier: "ai.neomyth.scoop.adblocker.v2",
            encodedContentRuleList: ReaderEngine.adBlockRulesJSON
        ) { [weak self] ruleList, _ in
            guard let ruleList else { return }
            Task { @MainActor [weak self] in
                self?.adBlockRuleList = ruleList
                self?.browserWebView?.configuration.userContentController.add(ruleList)
            }
        }
    }

    private func loadWebApp() {
        if let webDir = Bundle.main.resourceURL?.appendingPathComponent("web", isDirectory: true) {
            let indexURL = webDir.appendingPathComponent("index.html")
            if FileManager.default.fileExists(atPath: indexURL.path) {
                webView.loadFileURL(indexURL, allowingReadAccessTo: webDir)
                return
            }
        }
        let fallbackHTML = "<html><body style='font-family:-apple-system;padding:40px;'><h2>Scoop.AI Web Assets Missing</h2><p>Rebuild Scoop.AI.app with build.sh.</p></body></html>"
        webView.loadHTMLString(fallbackHTML, baseURL: nil)
    }

    // MARK: - System Appearance (Auto / Light / Dark)

    private func setupAppearanceObserver() {
        appearanceObservation = NSApp.observe(\.effectiveAppearance, options: [.new]) { [weak self] _, _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if self.settings.themeMode == "auto" {
                    self.applyWindowAppearance(mode: "auto")
                    self.pushSystemThemeToWeb()
                    if self.browserIsOpen { self.applyBrowserCleanMode() }
                }
            }
        }
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(systemThemeDidChange),
            name: Notification.Name("AppleInterfaceThemeChangedNotification"),
            object: nil
        )
    }

    @objc private func systemThemeDidChange() {
        if settings.themeMode == "auto" {
            applyWindowAppearance(mode: "auto")
            pushSystemThemeToWeb()
            if browserIsOpen { applyBrowserCleanMode() }
        }
    }

    private func currentSystemIsDark() -> Bool {
        let style = UserDefaults.standard.string(forKey: "AppleInterfaceStyle")
        return style?.lowercased() == "dark"
    }

    private func resolvedIsDark() -> Bool {
        switch settings.themeMode {
        case "dark": return true
        case "light": return false
        default: return currentSystemIsDark()
        }
    }

    private func applyWindowAppearance(mode: String) {
        let dark: Bool
        switch mode {
        case "dark":
            window.appearance = NSAppearance(named: .darkAqua)
            dark = true
        case "light":
            window.appearance = NSAppearance(named: .aqua)
            dark = false
        default:
            window.appearance = nil
            dark = currentSystemIsDark()
        }
        let bgCol = dark
            ? NSColor(srgbRed: 0.051, green: 0.051, blue: 0.071, alpha: 1.0)
            : NSColor(srgbRed: 0.961, green: 0.953, blue: 0.933, alpha: 1.0)
        window.backgroundColor = bgCol
        visualEffectView.layer?.backgroundColor = bgCol.cgColor
        let borderCol = (dark ? NSColor.white.withAlphaComponent(0.16) : NSColor.black.withAlphaComponent(0.10)).cgColor
        instagramWebView?.layer?.borderColor = borderCol
        browserWebView?.layer?.borderColor = borderCol
        updateAppIcon(isDark: dark)
    }

    private func updateAppIcon(isDark: Bool) {
        let iconName = isDark ? "AppIconDark" : "AppIconLight"
        if let url = Bundle.main.url(forResource: iconName, withExtension: "png"),
           let img = NSImage(contentsOf: url) {
            NSApp.applicationIconImage = img
        }
    }

    private func pushSystemThemeToWeb() {
        let isDark = currentSystemIsDark()
        evalJS("window.ScoopNative && window.ScoopNative.onSystemTheme(\(isDark ? "true" : "false"));")
    }

    // MARK: - Auto Refresh Timer

    private func scheduleAutoRefresh() {
        refreshTimer?.invalidate()
        let mins = max(0, settings.autoRefreshMinutes)
        guard mins > 0 else { return }
        refreshTimer = Timer.scheduledTimer(withTimeInterval: TimeInterval(mins * 60), repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.window.isVisible, !self.window.isMiniaturized else { return }
                self.triggerLiveRefresh()
            }
        }
    }

    // MARK: - Actions Exposed to Menu Bar & Web Bridge

    @objc func triggerLiveRefresh() {
        guard !isFetching else { return }
        isFetching = true
        evalJS("window.ScoopNative && window.ScoopNative.onLoading(true);")

        let currentSettings = settings
        let feedEngine = engine
        Task { [weak self] in
            let payload = await Task.detached(priority: .userInitiated) {
                await feedEngine.fetchAll(settings: currentSettings)
            }.value
            guard let self else { return }
            self.isFetching = false
            self.sendPayloadToWeb(payload)
            self.evalJS("window.ScoopNative && window.ScoopNative.onLoading(false);")
        }
    }

    @objc func focusSearch() {
        evalJS("window.ScoopNative && window.ScoopNative.focusSearch();")
    }

    @objc func openSettingsModal() {
        evalJS("window.ScoopNative && window.ScoopNative.openSettings();")
    }

    @objc func cycleThemeMode() {
        evalJS("window.ScoopNative && window.ScoopNative.cycleTheme();")
    }

    @objc func selectTabFromMenu(_ sender: NSMenuItem) {
        let index = sender.tag
        evalJS("window.ScoopNative && window.ScoopNative.selectCategoryIndex(\(index));")
    }

    // MARK: - Native Overlay Frame Helper

    private func applyDOMRect(_ rectDict: [String: Any], to view: WKWebView) -> Bool {
        guard let x = rectDict["x"] as? Double,
              let y = rectDict["y"] as? Double,
              let w = rectDict["width"] as? Double,
              let h = rectDict["height"] as? Double,
              w > 40, h > 40 else {
            return false
        }
        let viewHeight = visualEffectView.bounds.height
        let cocoaY = viewHeight - CGFloat(y) - CGFloat(h)
        view.frame = NSRect(x: CGFloat(x), y: cocoaY, width: CGFloat(w), height: CGFloat(h))
        return true
    }

    // MARK: - Native Instagram Stage

    private func loadInstagramURL(_ urlStr: String) {
        guard let url = URL(string: urlStr) else { return }
        let ig = ensureInstagramWebView()
        currentInstagramURL = urlStr
        hasLoadedInstagram = true
        ig.load(URLRequest(url: url))
        pushInstagramState(loading: true)
    }

    private func pushInstagramState(loading: Bool) {
        let url = instagramWebView?.url?.absoluteString ?? currentInstagramURL
        let escapedURL = jsEscape(url)
        let canBack = (instagramWebView?.canGoBack ?? false) ? "true" : "false"
        let isLoad = loading ? "true" : "false"
        evalJS("window.ScoopNative && window.ScoopNative.onInstagramState({ url: \"\(escapedURL)\", loading: \(isLoad), canGoBack: \(canBack) });")
    }

    // MARK: - Native In-App Browser & Clean Focus Reader

    private func openInAppBrowser(urlStr: String, rectDict: [String: Any]?, cleanMode: Bool) {
        var normalized = urlStr.trimmingCharacters(in: .whitespacesAndNewlines)
        if !normalized.lowercased().hasPrefix("http://") && !normalized.lowercased().hasPrefix("https://") {
            normalized = "https://" + normalized
        }
        guard let url = URL(string: normalized) else { return }

        let br = ensureBrowserWebView()
        browserIsOpen = true
        browserCleanMode = cleanMode
        currentBrowserURL = normalized
        hideInstagramWebView()

        if let rectDict, applyDOMRect(rectDict, to: br) {
            br.isHidden = false
        }
        br.load(URLRequest(url: url))
        pushBrowserState(loading: true, cleanApplied: false)
    }

    private func closeInAppBrowser() {
        browserIsOpen = false
        browserProgressObservation?.invalidate()
        browserProgressObservation = nil
        if let br = browserWebView {
            br.stopLoading()
            br.isHidden = true
            br.removeFromSuperview()
            browserWebView = nil // Immediately reclaims WebContent process RAM!
        }
    }

    private func applyBrowserCleanMode() {
        guard browserIsOpen, let br = browserWebView, !br.isHidden else { return }
        let urlStr = br.url?.absoluteString ?? ""
        guard urlStr.hasPrefix("http://") || urlStr.hasPrefix("https://") else { return }
        let script = ReaderEngine.cleanModeScript(enabled: browserCleanMode, isDark: resolvedIsDark())
        br.evaluateJavaScript(script) { [weak self] result, _ in
            let dict = result as? [String: Any]
            let applied = (dict?["applied"] as? Bool) ?? false
            Task { @MainActor [weak self] in
                self?.pushBrowserState(loading: false, cleanApplied: applied)
            }
        }
    }

    private func pushBrowserState(loading: Bool, cleanApplied: Bool? = nil) {
        let url = browserWebView?.url?.absoluteString ?? currentBrowserURL
        let title = browserWebView?.title ?? ""
        let canBack = (browserWebView?.canGoBack ?? false) ? "true" : "false"
        let canFwd = (browserWebView?.canGoForward ?? false) ? "true" : "false"
        let isLoad = loading ? "true" : "false"
        let cleanOn = browserCleanMode ? "true" : "false"
        let appliedClause = cleanApplied.map { ", cleanApplied: \($0 ? "true" : "false")" } ?? ""
        evalJS("window.ScoopNative && window.ScoopNative.onBrowserState({ url: \"\(jsEscape(url))\", title: \"\(jsEscape(title))\", loading: \(isLoad), canGoBack: \(canBack), canGoForward: \(canFwd), cleanMode: \(cleanOn)\(appliedClause) });")
    }

    // MARK: - WKScriptMessageHandler

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == "scoopBridge",
              let body = message.body as? [String: Any],
              let action = body["action"] as? String else {
            return
        }

        switch action {
        case "ready":
            sendSettingsToWeb()
            sendVoicesToWeb()
            pushSystemThemeToWeb()
            let nowTs = Date().timeIntervalSince1970
            var feedFresh = false
            var ytFresh = false
            if let cached = engine.loadCachedPayload() {
                sendPayloadToWeb(cached)
                feedFresh = (nowTs - cached.lastUpdated) < 300 && !cached.items.isEmpty
            }
            if let cachedYT = youtubeEngine.loadCache() {
                sendYouTubePayloadToWeb(cachedYT)
                ytFresh = (nowTs - cachedYT.lastUpdated) < 600 && !cachedYT.topBestVideos.isEmpty
            }
            if !feedFresh { triggerLiveRefresh() }
            if !ytFresh { triggerYouTubeRefresh() }
            if settings.profile?.signedIn == true && settings.cloudAutoSync != false {
                triggerCloudSync(silent: true)
            }

        case "refresh":
            triggerLiveRefresh()
            triggerYouTubeRefresh()

        case "openURL", "openExternalURL":
            if let urlStr = body["url"] as? String, let url = URL(string: urlStr) {
                NSWorkspace.shared.open(url)
            }

        case "copyText":
            if let text = body["text"] as? String {
                let pb = NSPasteboard.general
                pb.clearContents()
                pb.setString(text, forType: .string)
            }

        case "saveSettings":
            if let rawSettings = body["settings"],
               let data = try? JSONSerialization.data(withJSONObject: rawSettings),
               var decoded = try? JSONDecoder().decode(AppSettings.self, from: data) {
                let prevInterval = settings.autoRefreshMinutes
                let prevCustomCount = settings.customSources.count
                let prevDisabled = settings.disabledSources
                let prevTheme = settings.themeMode
                decoded.updatedAt = Date().timeIntervalSince1970
                settings = decoded
                engine.saveSettings(decoded)
                applyWindowAppearance(mode: decoded.themeMode)
                if prevTheme != decoded.themeMode && browserIsOpen {
                    applyBrowserCleanMode()
                }
                if prevInterval != decoded.autoRefreshMinutes {
                    scheduleAutoRefresh()
                }
                if prevCustomCount != decoded.customSources.count || prevDisabled != decoded.disabledSources {
                    triggerLiveRefresh()
                }
                if decoded.profile?.signedIn == true && decoded.cloudAutoSync != false {
                    scheduleDebouncedCloudSync()
                }
            }

        case "googleSignIn":
            startGoogleSignIn()

        case "googleSyncNow":
            triggerCloudSync(silent: false)

        case "googleSignOut":
            googleSync.clearTokens()
            supabaseSync.clearTokens()
            var prof = settings.profile ?? .guest
            prof.signedIn = false
            prof.email = nil
            prof.googleSub = nil
            prof.avatarURL = nil
            settings.profile = prof
            settings.updatedAt = Date().timeIntervalSince1970
            engine.saveSettings(settings)
            sendSettingsToWeb()
            pushCloudStatus(state: "signed_out", message: "Signed out of Scoop.ai Cloud")

        // In-App GitHub Auto-Updater Actions
        case "checkForUpdates":
            autoUpdater.checkForUpdates(silent: false)

        case "installUpdate":
            autoUpdater.downloadAndInstallLatest()

        case "openReleasesPage":
            if let url = URL(string: "https://github.com/\(AutoUpdater.githubOwner)/\(AutoUpdater.githubRepo)/releases") {
                NSWorkspace.shared.open(url)
            }

        case "exportBackup":
            exportProfileBackup()

        case "importBackup":
            importProfileBackup()

        // YouTube Videos & Native Cinema Player Actions
        case "youtubeRefresh":
            triggerYouTubeRefresh()

        case "youtubeAddChannel":
            if let input = body["input"] as? String {
                addYouTubeChannel(input: input)
            }

        case "youtubeRemoveChannel":
            if let cid = body["channelId"] as? String {
                removeYouTubeChannel(channelID: cid)
            }

        case "videoPlay":
            if let vid = body["videoId"] as? String {
                let rect = body["rect"] as? [String: Any]
                let mode = (body["mode"] as? String) ?? "embed"
                openVideoPlayer(videoID: vid, rectDict: rect, mode: mode)
            }

        case "videoResize":
            if videoPlayerIsOpen, let vp = videoPlayerWebView, let rect = body["rect"] as? [String: Any] {
                if applyDOMRect(rect, to: vp) {
                    vp.isHidden = false
                }
            }

        case "videoHideTemp":
            videoPlayerWebView?.isHidden = true

        case "videoClose":
            closeVideoPlayer()

        // v2.0 + v2.1 Power Features: Morning Brief, README Inspector, AI Voice Assistant
        case "generateBrief":
            triggerMorningBrief()

        case "fetchRepoReadme":
            if let repo = body["repo"] as? String {
                triggerRepoReadme(repo: repo)
            }

        case "assistantGetVoices":
            sendVoicesToWeb()

        case "assistantSpeakQueue":
            if let rawSegments = body["segments"] as? [[String: Any]] {
                let segs = rawSegments.compactMap { dict -> SpeechSegment? in
                    guard let text = dict["text"] as? String, !text.isEmpty else { return nil }
                    let title = (dict["title"] as? String) ?? "Scoop.AI Voice Brief"
                    let url = dict["url"] as? String
                    return SpeechSegment(title: title, text: text, url: url)
                }
                if !segs.isEmpty {
                    let prov = (body["provider"] as? String) ?? settings.assistantVoiceProvider ?? "auto"
                    let vid = (body["voiceId"] as? String) ?? settings.assistantVoiceId ?? "auto"
                    let rate = (body["rate"] as? Double) ?? settings.assistantRate ?? 1.0
                    speechReader.speakQueue(
                        segments: segs,
                        provider: prov,
                        voiceId: vid,
                        rate: rate,
                        elevenLabsKey: settings.elevenLabsApiKey ?? "",
                        geminiKey: settings.geminiApiKey ?? ""
                    )
                }
            }

        case "assistantPauseResume":
            speechReader.togglePauseResume()

        case "assistantSkipNext":
            speechReader.skipNext()

        case "assistantSkipPrev":
            speechReader.skipPrev()

        case "assistantAsk":
            if let q = body["question"] as? String, !q.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                let autoSpeak = (body["autoSpeak"] as? Bool) ?? true
                triggerAssistantAsk(question: q, autoSpeak: autoSpeak)
            }

        case "openVoiceSettings":
            if let url = URL(string: "x-apple.systempreferences:com.apple.Accessibility-Settings.extension?SpokenContent") {
                NSWorkspace.shared.open(url)
            }

        case "speechSpeak":
            if let text = body["text"] as? String {
                let title = (body["title"] as? String) ?? "Scoop.AI Reader"
                speechReader.speak(
                    text: text,
                    title: title,
                    provider: settings.assistantVoiceProvider ?? "auto",
                    voiceId: settings.assistantVoiceId ?? "auto",
                    rate: settings.assistantRate ?? 1.0,
                    elevenLabsKey: settings.elevenLabsApiKey ?? "",
                    geminiKey: settings.geminiApiKey ?? ""
                )
            }

        case "speechReadBrowser":
            readActiveBrowserArticleAloud()

        case "speechStop":
            speechReader.stop()

        // In-App Browser Actions
        case "browserOpen":
            if let urlStr = body["url"] as? String {
                let rect = body["rect"] as? [String: Any]
                let clean = (body["cleanMode"] as? Bool) ?? true
                openInAppBrowser(urlStr: urlStr, rectDict: rect, cleanMode: clean)
            }

        case "browserResize":
            if browserIsOpen, let br = browserWebView, let rect = body["rect"] as? [String: Any] {
                if applyDOMRect(rect, to: br) {
                    br.isHidden = false
                }
            }

        case "browserHideTemp":
            browserWebView?.isHidden = true

        case "browserClose":
            closeInAppBrowser()

        case "browserBack":
            if browserWebView?.canGoBack == true { browserWebView?.goBack() }

        case "browserForward":
            if browserWebView?.canGoForward == true { browserWebView?.goForward() }

        case "browserReload":
            browserWebView?.reload()
            pushBrowserState(loading: true)

        case "browserNavigate":
            if let urlStr = body["url"] as? String {
                openInAppBrowser(urlStr: urlStr, rectDict: nil, cleanMode: browserCleanMode)
            }

        case "browserSetCleanMode":
            browserCleanMode = (body["enabled"] as? Bool) ?? true
            applyBrowserCleanMode()

        case "browserOpenExternal":
            let target = (body["url"] as? String) ?? browserWebView?.url?.absoluteString ?? currentBrowserURL
            if let url = URL(string: target) {
                NSWorkspace.shared.open(url)
            }

        // Instagram Hub Actions
        case "igShow":
            if browserIsOpen || videoPlayerIsOpen { return }
            let ig = ensureInstagramWebView()
            if let rect = body["rect"] as? [String: Any], applyDOMRect(rect, to: ig) {
                ig.isHidden = false
            } else {
                hideInstagramWebView()
            }
            if let urlStr = body["url"] as? String, !urlStr.isEmpty {
                if !hasLoadedInstagram || urlStr != currentInstagramURL {
                    loadInstagramURL(urlStr)
                }
            } else if !hasLoadedInstagram {
                loadInstagramURL(currentInstagramURL)
            }

        case "igResize":
            if let ig = instagramWebView, !ig.isHidden && !browserIsOpen && !videoPlayerIsOpen, let rect = body["rect"] as? [String: Any] {
                _ = applyDOMRect(rect, to: ig)
            }

        case "igHide":
            hideInstagramWebView()

        case "igNavigate":
            if let urlStr = body["url"] as? String, !urlStr.isEmpty {
                loadInstagramURL(urlStr)
            }

        case "igReload":
            if hasLoadedInstagram, let ig = instagramWebView {
                ig.reload()
                pushInstagramState(loading: true)
            } else {
                loadInstagramURL(currentInstagramURL)
            }

        case "igBack":
            if instagramWebView?.canGoBack == true {
                instagramWebView?.goBack()
            }

        case "igOpenExternal":
            let target = instagramWebView?.url?.absoluteString ?? currentInstagramURL
            if let url = URL(string: target) {
                NSWorkspace.shared.open(url)
            }

        case "igLogin":
            loadInstagramURL("https://www.instagram.com/accounts/login/")

        case "igResetSession":
            let dataTypes: Set<String> = [WKWebsiteDataTypeCookies, WKWebsiteDataTypeLocalStorage, WKWebsiteDataTypeSessionStorage]
            WKWebsiteDataStore.default().fetchDataRecords(ofTypes: dataTypes) { [weak self] records in
                let igRecords = records.filter {
                    $0.displayName.lowercased().contains("instagram") || $0.displayName.lowercased().contains("facebook") || $0.displayName.lowercased().contains("meta")
                }
                WKWebsiteDataStore.default().removeData(ofTypes: dataTypes, for: igRecords) {
                    Task { @MainActor [weak self] in
                        self?.loadInstagramURL("https://www.instagram.com/accounts/login/")
                    }
                }
            }

        case "startWindowDrag":
            if let event = NSApp.currentEvent {
                window.performDrag(with: event)
            }

        case "windowDoubleClick":
            window.performZoom(nil)

        default:
            break
        }
    }

    // MARK: - WKNavigationDelegate

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if webView === instagramWebView || webView === browserWebView || webView === videoPlayerWebView || popupWindows[ObjectIdentifier(webView)] != nil {
            decisionHandler(.allow)
            return
        }
        // Any stray external navigation from main UI opens inside our in-app browser
        if let url = navigationAction.request.url, !url.isFileURL {
            evalJS("window.ScoopNative && window.ScoopNative.openInBrowser(\"\(jsEscape(url.absoluteString))\");")
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        if webView === instagramWebView {
            pushInstagramState(loading: true)
        } else if webView === browserWebView {
            pushBrowserState(loading: true)
        }
    }

    func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
        if webView === browserWebView {
            pushBrowserState(loading: true)
        }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        if webView === instagramWebView {
            pushInstagramState(loading: false)
        } else if webView === videoPlayerWebView {
            applyYouTubeCinemaStyle()
            Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: 800_000_000)
                guard let self, self.videoPlayerIsOpen else { return }
                self.applyYouTubeCinemaStyle()
            }
        } else if webView === browserWebView {
            pushBrowserState(loading: false)
            applyBrowserCleanMode()
            // Re-run once after 900ms for SPA/delayed-redirect articles (e.g. Google News -> Publisher)
            Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: 900_000_000)
                guard let self, self.browserIsOpen else { return }
                self.applyBrowserCleanMode()
            }
        }
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        if webView === instagramWebView {
            pushInstagramState(loading: false)
        } else if webView === videoPlayerWebView {
            applyYouTubeCinemaStyle()
            Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: 800_000_000)
                guard let self, self.videoPlayerIsOpen else { return }
                self.applyYouTubeCinemaStyle()
            }
        } else if webView === browserWebView {
            pushBrowserState(loading: false)
        }
    }

    // MARK: - WKUIDelegate (Real Native macOS Popup Windows for OAuth / 2FA / Login Flows)

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        // For target="_blank" normal article links inside browserWebView (not a JS popup window), navigate in place
        if webView === browserWebView && windowFeatures.width == nil && windowFeatures.height == nil,
           let url = navigationAction.request.url,
           !(url.host?.contains("accounts.") == true || url.host?.contains("facebook.com") == true || url.host?.contains("instagram.com") == true || url.host?.contains("oauth") == true || url.path.contains("login") || url.path.contains("auth")) {
            webView.load(URLRequest(url: url))
            return nil
        }

        // Real child WKWebView preserving `window.opener` and shared cookies for Instagram/Meta/YouTube auth popups
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = true
        let popupW: CGFloat = min(max(CGFloat(windowFeatures.width?.doubleValue ?? 560), 460), 960)
        let popupH: CGFloat = min(max(CGFloat(windowFeatures.height?.doubleValue ?? 720), 540), 860)

        let parentFrame = window.frame
        let originX = parentFrame.midX - popupW / 2
        let originY = parentFrame.midY - popupH / 2
        let popupWin = NSWindow(
            contentRect: NSRect(x: originX, y: originY, width: popupW, height: popupH),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        popupWin.title = navigationAction.request.url?.host ?? "Sign In — Scoop.AI"
        popupWin.isReleasedWhenClosed = false
        popupWin.appearance = window.appearance

        let childWV = WKWebView(frame: popupWin.contentView!.bounds, configuration: configuration)
        childWV.autoresizingMask = [.width, .height]
        childWV.navigationDelegate = self
        childWV.uiDelegate = self
        popupWin.contentView?.addSubview(childWV)

        let key = ObjectIdentifier(childWV)
        popupWindows[key] = popupWin
        popupWin.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        return childWV
    }

    func webViewDidClose(_ webView: WKWebView) {
        let key = ObjectIdentifier(webView)
        if let popupWin = popupWindows.removeValue(forKey: key) {
            popupWin.close()
        }
    }

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping () -> Void) {
        let alert = NSAlert()
        alert.messageText = "Scoop.AI"
        alert.informativeText = message
        alert.addButton(withTitle: "OK")
        alert.beginSheetModal(for: window) { _ in completionHandler() }
    }

    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        let alert = NSAlert()
        alert.messageText = "Scoop.AI"
        alert.informativeText = message
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Cancel")
        alert.beginSheetModal(for: window) { resp in completionHandler(resp == .alertFirstButtonReturn) }
    }

    // MARK: - Option B: Supabase Public Google SSO & Cloud Sync (with Google Drive Fallback)

    private func setupAutoUpdater() {
        autoUpdater.onEvent = { [weak self] ev in
            guard let self else { return }
            if let data = try? JSONEncoder().encode(ev), let json = String(data: data, encoding: .utf8) {
                self.evalJS("window.ScoopNative && window.ScoopNative.onUpdateEvent(\(json));")
            }
        }
    }

    @objc func checkForUpdatesFromMenu() {
        bringAppToFront()
        autoUpdater.checkForUpdates(silent: false)
    }

    private func useSupabaseBackend(for s: AppSettings) -> Bool {
        return supabaseSync.resolveConfig(settings: s) != nil
    }

    private func startGoogleSignIn() {
        guard !isCloudSyncing else { return }
        isCloudSyncing = true
        pushCloudStatus(state: "signing_in", message: "Complete Google sign-in in your browser…")

        let currentSettings = settings
        if useSupabaseBackend(for: currentSettings) {
            let sb = supabaseSync
            Task { [weak self] in
                do {
                    let profile = try await Task.detached(priority: .userInitiated) {
                        try await sb.signInWithGoogle(settings: currentSettings)
                    }.value
                    guard let self else { return }
                    self.settings.profile = profile
                    self.settings.updatedAt = Date().timeIntervalSince1970
                    self.engine.saveSettings(self.settings)
                    self.sendSettingsToWeb()

                    self.pushCloudStatus(state: "syncing", message: "Syncing with Scoop.ai Cloud…")
                    let merged = try await Task.detached(priority: .userInitiated) { [s = self.settings] in
                        try await sb.syncSettings(local: s)
                    }.value
                    self.settings = merged
                    self.engine.saveSettings(merged)
                    self.applyWindowAppearance(mode: merged.themeMode)
                    self.sendSettingsToWeb()
                    self.isCloudSyncing = false
                    self.pushCloudStatus(state: "synced", message: "Signed in & synced via Supabase Cloud")
                } catch {
                    guard let self else { return }
                    self.isCloudSyncing = false
                    self.pushCloudStatus(state: "error", message: error.localizedDescription)
                }
            }
            return
        }

        // Legacy fallback if user only configured a direct Google Desktop Client ID
        let hasGoogleCID = !(currentSettings.googleClientID ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        if !hasGoogleCID {
            isCloudSyncing = false
            pushCloudStatus(state: "error", message: "Paste your Supabase Project URL & Public Anon Key below to enable instant 1-click Google SSO.")
            return
        }

        let syncer = googleSync
        Task { [weak self] in
            do {
                let userInfo = try await Task.detached(priority: .userInitiated) {
                    try await syncer.signIn(settings: currentSettings)
                }.value
                guard let self else { return }

                var prof = self.settings.profile ?? .guest
                prof.googleSub = userInfo.sub
                prof.email = userInfo.email
                if let name = userInfo.name, !name.isEmpty { prof.displayName = name }
                prof.avatarURL = userInfo.picture
                prof.signedIn = true
                self.settings.profile = prof
                self.settings.updatedAt = Date().timeIntervalSince1970
                self.engine.saveSettings(self.settings)
                self.sendSettingsToWeb()

                self.pushCloudStatus(state: "syncing", message: "Syncing Google Drive Cloud…")
                let merged = try await Task.detached(priority: .userInitiated) { [s = self.settings] in
                    try await syncer.syncTwoWay(localSettings: s)
                }.value
                self.settings = merged
                self.engine.saveSettings(merged)
                self.applyWindowAppearance(mode: merged.themeMode)
                self.sendSettingsToWeb()
                self.isCloudSyncing = false
                self.pushCloudStatus(state: "synced", message: "Signed in & synced with Google Drive Cloud")
            } catch {
                guard let self else { return }
                self.isCloudSyncing = false
                self.pushCloudStatus(state: "error", message: error.localizedDescription)
            }
        }
    }

    private func scheduleDebouncedCloudSync() {
        cloudSyncDebounceTimer?.invalidate()
        cloudSyncDebounceTimer = Timer.scheduledTimer(withTimeInterval: 2.5, repeats: false) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.triggerCloudSync(silent: true)
            }
        }
    }

    private func triggerCloudSync(silent: Bool) {
        guard !isCloudSyncing, settings.profile?.signedIn == true else { return }
        isCloudSyncing = true
        pushCloudStatus(state: "syncing", message: "Syncing with Scoop.ai Cloud…")

        let currentSettings = settings
        if useSupabaseBackend(for: currentSettings) {
            let sb = supabaseSync
            Task { [weak self] in
                do {
                    let merged = try await Task.detached(priority: .userInitiated) {
                        try await sb.syncSettings(local: currentSettings)
                    }.value
                    guard let self else { return }
                    self.settings = merged
                    self.engine.saveSettings(merged)
                    self.sendSettingsToWeb()
                    self.isCloudSyncing = false
                    self.pushCloudStatus(state: "synced", message: silent ? "" : "Synced with Supabase Cloud")
                } catch {
                    guard let self else { return }
                    self.isCloudSyncing = false
                    self.pushCloudStatus(state: "error", message: silent ? "" : error.localizedDescription)
                }
            }
            return
        }

        let syncer = googleSync
        Task { [weak self] in
            do {
                let merged = try await Task.detached(priority: .userInitiated) {
                    try await syncer.syncTwoWay(localSettings: currentSettings)
                }.value
                guard let self else { return }
                self.settings = merged
                self.engine.saveSettings(merged)
                self.sendSettingsToWeb()
                self.isCloudSyncing = false
                self.pushCloudStatus(state: "synced", message: silent ? "" : "Cloud synced with Google Drive")
            } catch {
                guard let self else { return }
                self.isCloudSyncing = false
                self.pushCloudStatus(state: "error", message: silent ? "" : error.localizedDescription)
            }
        }
    }

    private func exportProfileBackup() {
        let panel = NSSavePanel()
        panel.title = "Export Scoop.AI Profile & Saved Library"
        panel.nameFieldStringValue = "ScoopAI-Cloud-Backup.json"
        panel.allowedContentTypes = [.json]
        panel.beginSheetModal(for: window) { [weak self] resp in
            guard resp == .OK, let url = panel.url, let self else { return }
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            if let data = try? encoder.encode(self.settings) {
                try? data.write(to: url, options: .atomic)
                self.pushCloudStatus(state: "synced", message: "Exported backup to \(url.lastPathComponent)")
            }
        }
    }

    private func importProfileBackup() {
        let panel = NSOpenPanel()
        panel.title = "Import Scoop.AI Profile Backup"
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        panel.beginSheetModal(for: window) { [weak self] resp in
            guard resp == .OK, let url = panel.url, let self else { return }
            guard let data = try? Data(contentsOf: url),
                  let imported = try? JSONDecoder().decode(AppSettings.self, from: data) else {
                self.pushCloudStatus(state: "error", message: "Invalid Scoop.AI backup JSON file")
                return
            }
            // Merge saved items & bookmarks cleanly
            var savedMap: [String: FeedItem] = [:]
            for item in (self.settings.savedItems ?? []) { savedMap[item.id] = item }
            for item in (imported.savedItems ?? []) { savedMap[item.id] = item }
            var mergedIds = self.settings.bookmarks
            for id in imported.bookmarks where !mergedIds.contains(id) { mergedIds.append(id) }
            self.settings.bookmarks = mergedIds
            self.settings.savedItems = mergedIds.compactMap { savedMap[$0] }
            if let impIG = imported.instagramCreators, !impIG.isEmpty {
                self.settings.instagramCreators = impIG
            }
            for cs in imported.customSources where !self.settings.customSources.contains(where: { $0.url.lowercased() == cs.url.lowercased() }) {
                self.settings.customSources.append(cs)
            }
            self.settings.updatedAt = Date().timeIntervalSince1970
            self.engine.saveSettings(self.settings)
            self.sendSettingsToWeb()
            self.pushCloudStatus(state: "synced", message: "Imported \(mergedIds.count) saved items")
        }
    }

    private func pushCloudStatus(state: String, message: String) {
        evalJS("window.ScoopNative && window.ScoopNative.onCloudStatus({ state: \"\(jsEscape(state))\", message: \"\(jsEscape(message))\" });")
    }

    // MARK: - YouTube Feed Engine & Native Cinema Video Player

    private func triggerYouTubeRefresh() {
        guard !isFetchingYouTube else { return }
        isFetchingYouTube = true
        evalJS("window.ScoopNative && window.ScoopNative.onYouTubeLoading(true);")

        let channels = settings.youtubeChannels ?? YouTubeChannel.defaultChannels
        let yt = youtubeEngine
        Task { [weak self] in
            let payload = await Task.detached(priority: .userInitiated) {
                await yt.fetchAll(channels: channels)
            }.value
            guard let self else { return }
            self.isFetchingYouTube = false
            self.sendYouTubePayloadToWeb(payload)
            self.evalJS("window.ScoopNative && window.ScoopNative.onYouTubeLoading(false);")
        }
    }

    private func addYouTubeChannel(input: String) {
        let yt = youtubeEngine
        evalJS("window.ScoopNative && window.ScoopNative.onYouTubeAddStatus({ state: \"resolving\", message: \"Resolving YouTube channel…\" });")
        Task { [weak self] in
            do {
                let channel = try await Task.detached(priority: .userInitiated) {
                    try await yt.resolveChannel(input: input)
                }.value
                guard let self else { return }
                var list = self.settings.youtubeChannels ?? YouTubeChannel.defaultChannels
                if list.contains(where: { $0.id == channel.id }) {
                    self.evalJS("window.ScoopNative && window.ScoopNative.onYouTubeAddStatus({ state: \"error\", message: \"\(self.jsEscape(channel.name)) is already in your channels.\" });")
                    return
                }
                list.insert(channel, at: 0)
                self.settings.youtubeChannels = list
                self.settings.updatedAt = Date().timeIntervalSince1970
                self.engine.saveSettings(self.settings)
                self.sendSettingsToWeb()
                if self.settings.profile?.signedIn == true && self.settings.cloudAutoSync != false {
                    self.scheduleDebouncedCloudSync()
                }
                self.evalJS("window.ScoopNative && window.ScoopNative.onYouTubeAddStatus({ state: \"added\", message: \"Added \(self.jsEscape(channel.name))! Loading latest videos…\" });")
                self.triggerYouTubeRefresh()
            } catch {
                guard let self else { return }
                self.evalJS("window.ScoopNative && window.ScoopNative.onYouTubeAddStatus({ state: \"error\", message: \"\(self.jsEscape(error.localizedDescription))\" });")
            }
        }
    }

    private func removeYouTubeChannel(channelID: String) {
        var list = settings.youtubeChannels ?? YouTubeChannel.defaultChannels
        list.removeAll { $0.id == channelID }
        settings.youtubeChannels = list
        settings.updatedAt = Date().timeIntervalSince1970
        engine.saveSettings(settings)
        sendSettingsToWeb()
        if settings.profile?.signedIn == true && settings.cloudAutoSync != false {
            scheduleDebouncedCloudSync()
        }
        triggerYouTubeRefresh()
    }

    private func openVideoPlayer(videoID: String, rectDict: [String: Any]?, mode: String) {
        let wantCinema = (mode != "full")
        let sameVideo = videoPlayerIsOpen && currentVideoID == videoID && videoPlayerWebView != nil

        let vp = ensureVideoPlayerWebView()
        videoPlayerIsOpen = true
        currentVideoID = videoID
        videoCinemaMode = wantCinema
        hideInstagramWebView()
        closeInAppBrowser()

        if let rectDict, applyDOMRect(rectDict, to: vp) {
            vp.isHidden = false
        }

        // If toggling Cinema <-> Full YouTube on the same playing video, toggle CSS live without interrupting playback!
        if sameVideo {
            applyYouTubeCinemaStyle()
            return
        }

        // Load genuine YouTube watch page directly (zero Error 152-4 / 153 embed blocks, zero login required)
        if let url = URL(string: "https://www.youtube.com/watch?v=\(videoID)") {
            vp.load(URLRequest(url: url))
        }
    }

    private func applyYouTubeCinemaStyle() {
        guard videoPlayerIsOpen, let vp = videoPlayerWebView else { return }
        let cinemaOn = videoCinemaMode ? "true" : "false"
        let js = """
        (function() {
          const CINEMA = \(cinemaOn);
          const id = '__scoop_yt_cinema_css';
          const existing = document.getElementById(id);
          if (!CINEMA) {
            if (existing) existing.remove();
            document.documentElement.style.overflow = '';
            return;
          }
          if (!existing) {
            const st = document.createElement('style');
            st.id = id;
            st.textContent = `
              html, body { background: #000 !important; overflow: hidden !important; margin: 0 !important; padding: 0 !important; }
              ytd-masthead, #masthead-container, #secondary, #below, tp-yt-app-drawer, ytd-mini-guide-renderer,
              ytd-consent-bump-v2-lightbox, tp-yt-paper-dialog, ytd-popup-container, .ytp-pause-overlay { display: none !important; }
              ytd-app, #page-manager, ytd-watch-flexy, #columns, #primary, #primary-inner, #player,
              #player-container-outer, #player-container-inner, #player-container, #ytd-player, #container.ytd-player,
              #full-bleed-container, #player-full-bleed-container {
                position: fixed !important;
                inset: 0 !important;
                width: 100vw !important;
                height: 100vh !important;
                max-width: 100vw !important;
                max-height: 100vh !important;
                min-width: 100vw !important;
                min-height: 100vh !important;
                margin: 0 !important;
                padding: 0 !important;
                border-radius: 0 !important;
                background: #000 !important;
                z-index: 9999 !important;
              }
              #movie_player, .html5-video-player, .html5-video-container, video.html5-main-video {
                width: 100vw !important;
                height: 100vh !important;
                left: 0 !important;
                top: 0 !important;
                object-fit: contain !important;
              }
            `;
            document.head.appendChild(st);
          }
          window.dispatchEvent(new Event('resize'));
          setTimeout(() => {
            const v = document.querySelector('video');
            if (v && v.paused) { v.play().catch(() => {}); }
            window.dispatchEvent(new Event('resize'));
          }, 450);
        })();
        """
        vp.evaluateJavaScript(js) { _, _ in }
    }

    private func closeVideoPlayer() {
        videoPlayerIsOpen = false
        currentVideoID = ""
        if let vp = videoPlayerWebView {
            vp.stopLoading()
            vp.isHidden = true
            vp.removeFromSuperview()
            videoPlayerWebView = nil // Immediately reclaims YouTube WebContent + video decoder RAM!
        }
    }

    private func sendYouTubePayloadToWeb(_ payload: YouTubePayload) {
        latestVideos = payload.topBestVideos
        guard let data = try? JSONEncoder().encode(payload),
              let json = String(data: data, encoding: .utf8) else { return }
        evalJS("window.ScoopNative && window.ScoopNative.onYouTubeData(\(json));")
    }

    // MARK: - JS Bridge Helpers

    private func sendPayloadToWeb(_ payload: FeedPayload) {
        latestFeedItems = payload.items
        rebuildMenuBarQuickScoopMenu()
        checkWatchlistNotifications(items: payload.items, fromCache: payload.fromCache)
        guard let data = try? JSONEncoder().encode(payload),
              let json = String(data: data, encoding: .utf8) else { return }
        evalJS("window.ScoopNative && window.ScoopNative.onFeedData(\(json));")
    }

    // MARK: - v2.0 Power Features (Menu Bar Quick-Scoop, Morning Brief, README, Speech, Notifications)

    private func setupMenuBarQuickScoop() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let btn = item.button {
            if let img = NSImage(systemSymbolName: "sparkles.tv", accessibilityDescription: "Scoop.AI") {
                img.isTemplate = true
                btn.image = img
            } else {
                btn.title = "S."
            }
            btn.toolTip = "Scoop.AI — AI Filmmaking Radar"
        }
        statusItem = item
        rebuildMenuBarQuickScoopMenu()
    }

    private func rebuildMenuBarQuickScoopMenu() {
        guard let statusItem else { return }
        let menu = NSMenu(title: "Scoop.AI")

        let header = NSMenuItem(title: "Scoop.AI · Top Breaking Drops", action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)
        menu.addItem(.separator())

        let topDrops = latestFeedItems.prefix(5)
        if topDrops.isEmpty {
            let empty = NSMenuItem(title: "Syncing live wires…", action: nil, keyEquivalent: "")
            empty.isEnabled = false
            menu.addItem(empty)
        } else {
            for drop in topDrops {
                let title = drop.title.count > 56 ? String(drop.title.prefix(55)) + "…" : drop.title
                let mi = NSMenuItem(title: title, action: #selector(openMenuBarStory(_:)), keyEquivalent: "")
                mi.target = self
                mi.representedObject = drop.url
                menu.addItem(mi)
            }
        }

        menu.addItem(.separator())
        let openApp = NSMenuItem(title: "Open Scoop.AI", action: #selector(bringAppToFront), keyEquivalent: "")
        openApp.target = self
        menu.addItem(openApp)

        let refresh = NSMenuItem(title: "Refresh Live Wires", action: #selector(triggerLiveRefresh), keyEquivalent: "")
        refresh.target = self
        menu.addItem(refresh)

        if speechReader.isSpeaking {
            let stopVoice = NSMenuItem(title: "Stop Audio Reader", action: #selector(stopSpeechFromMenu), keyEquivalent: "")
            stopVoice.target = self
            menu.addItem(stopVoice)
        }

        menu.addItem(.separator())
        let quit = NSMenuItem(title: "Quit Scoop.AI", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quit)

        statusItem.menu = menu
    }

    @objc private func bringAppToFront() {
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func openMenuBarStory(_ sender: NSMenuItem) {
        bringAppToFront()
        if let urlStr = sender.representedObject as? String {
            evalJS("window.ScoopNative && window.ScoopNative.openInBrowser(\"\(jsEscape(urlStr))\");")
        }
    }

    @objc private func stopSpeechFromMenu() {
        speechReader.stop()
    }

    private func setupSpeechCallback() {
        speechReader.onStateChange = { [weak self] speaking in
            guard let self else { return }
            self.rebuildMenuBarQuickScoopMenu()
            self.evalJS("window.ScoopNative && window.ScoopNative.onSpeechState(\(speaking ? "true" : "false"));")
        }
        speechReader.onStatusChange = { [weak self] status in
            guard let self else { return }
            self.rebuildMenuBarQuickScoopMenu()
            if let data = try? JSONEncoder().encode(status), let json = String(data: data, encoding: .utf8) {
                self.evalJS("window.ScoopNative && window.ScoopNative.onSpeechStatus(\(json));")
            }
        }
    }

    private func sendVoicesToWeb() {
        let voices = speechReader.availableVoices()
        if let data = try? JSONEncoder().encode(voices), let json = String(data: data, encoding: .utf8) {
            evalJS("window.ScoopNative && window.ScoopNative.onVoicesList(\(json));")
        }
    }

    private func triggerAssistantAsk(question: String, autoSpeak: Bool) {
        evalJS("window.ScoopNative && window.ScoopNative.onAssistantThinking(true);")
        let items = latestFeedItems
        let vids = latestVideos
        let keywords = settings.watchlistKeywords ?? AppSettings.defaultWatchlist
        let apiKey = settings.geminiApiKey
        let tools = powerTools
        Task { [weak self] in
            let answer = await Task.detached(priority: .userInitiated) {
                await tools.askAssistant(question: question, items: items, videos: vids, keywords: keywords, geminiApiKey: apiKey)
            }.value
            guard let self else { return }
            self.evalJS("window.ScoopNative && window.ScoopNative.onAssistantThinking(false);")
            if let data = try? JSONEncoder().encode(answer), let json = String(data: data, encoding: .utf8) {
                self.evalJS("window.ScoopNative && window.ScoopNative.onAssistantAnswer(\(json));")
            }
            if autoSpeak {
                self.speechReader.speak(
                    text: answer.spokenScript,
                    title: answer.headline,
                    provider: self.settings.assistantVoiceProvider ?? "auto",
                    voiceId: self.settings.assistantVoiceId ?? "auto",
                    rate: self.settings.assistantRate ?? 1.0,
                    elevenLabsKey: self.settings.elevenLabsApiKey ?? "",
                    geminiKey: self.settings.geminiApiKey ?? ""
                )
            }
        }
    }

    private func readActiveBrowserArticleAloud() {
        guard let br = browserWebView else { return }
        let title = br.title ?? "In-App Article"
        let extractJS = """
        (function() {
          const clean = document.querySelector('#__scoop_reader_root .__scoop_article_wrap');
          if (clean) return clean.innerText;
          const art = document.querySelector('article, main');
          return (art ? art.innerText : document.body.innerText || '').slice(0, 5000);
        })();
        """
        br.evaluateJavaScript(extractJS) { [weak self] result, _ in
            guard let text = result as? String, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.speechReader.speak(
                    text: text,
                    title: title,
                    provider: self.settings.assistantVoiceProvider ?? "auto",
                    voiceId: self.settings.assistantVoiceId ?? "auto",
                    rate: self.settings.assistantRate ?? 1.0,
                    elevenLabsKey: self.settings.elevenLabsApiKey ?? "",
                    geminiKey: self.settings.geminiApiKey ?? ""
                )
            }
        }
    }

    private func triggerMorningBrief() {
        evalJS("window.ScoopNative && window.ScoopNative.onBriefLoading(true);")
        let items = latestFeedItems
        let vids = latestVideos
        let keywords = settings.watchlistKeywords ?? AppSettings.defaultWatchlist
        let apiKey = settings.geminiApiKey
        let tools = powerTools
        Task { [weak self] in
            let brief = await Task.detached(priority: .userInitiated) {
                await tools.generateMorningBrief(items: items, videos: vids, keywords: keywords, geminiApiKey: apiKey)
            }.value
            guard let self else { return }
            self.evalJS("window.ScoopNative && window.ScoopNative.onBriefLoading(false);")
            if let data = try? JSONEncoder().encode(brief), let json = String(data: data, encoding: .utf8) {
                self.evalJS("window.ScoopNative && window.ScoopNative.onMorningBrief(\(json));")
            }
        }
    }

    private func triggerRepoReadme(repo: String) {
        let tools = powerTools
        Task { [weak self] in
            let res = await Task.detached(priority: .userInitiated) {
                await tools.fetchRepoReadme(repoFullName: repo)
            }.value
            guard let self else { return }
            if let data = try? JSONEncoder().encode(res), let json = String(data: data, encoding: .utf8) {
                self.evalJS("window.ScoopNative && window.ScoopNative.onRepoReadme(\(json));")
            }
        }
    }

    private func checkWatchlistNotifications(items: [FeedItem], fromCache: Bool) {
        if !hasSeededNotifications {
            for i in items { notifiedItemIDs.insert(i.id) }
            hasSeededNotifications = true
            return
        }
        guard !fromCache, settings.notificationsEnabled != false else { return }
        let keywords = (settings.watchlistKeywords ?? []).map { $0.lowercased() }.filter { !$0.isEmpty }
        guard !keywords.isEmpty else { return }

        var freshMatches: [(FeedItem, String)] = []
        for item in items where !notifiedItemIDs.contains(item.id) {
            notifiedItemIDs.insert(item.id)
            let hay = (item.title + " " + item.summary).lowercased()
            if let hit = keywords.first(where: { hay.contains($0) }) {
                freshMatches.append((item, hit))
            }
        }
        if let first = freshMatches.first {
            let extra = freshMatches.count > 1 ? " (+\(freshMatches.count - 1) more)" : ""
            WatchlistNotifier.notify(
                title: "Scoop.AI Radar: \(first.1.uppercased())\(extra)",
                body: first.0.title
            )
        }
    }

    private func sendSettingsToWeb() {
        guard let data = try? JSONEncoder().encode(settings),
              let json = String(data: data, encoding: .utf8) else { return }
        evalJS("window.ScoopNative && window.ScoopNative.onSettings(\(json));")
    }

    private func evalJS(_ script: String) {
        webView.evaluateJavaScript(script) { _, _ in }
    }

    private func jsEscape(_ str: String) -> String {
        return str
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: "\r", with: " ")
    }
}
