import AppKit

@MainActor
func buildMainMenu(delegate: AppDelegate) -> NSMenu {
    let mainMenu = NSMenu()

    // App Menu
    let appMenuItem = NSMenuItem()
    let appMenu = NSMenu(title: "Scoop.AI")
    appMenu.addItem(withTitle: "About Scoop.ai", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
    let updateItem = NSMenuItem(title: "Check for Updates…", action: #selector(AppDelegate.checkForUpdatesFromMenu), keyEquivalent: "")
    updateItem.target = delegate
    appMenu.addItem(updateItem)
    appMenu.addItem(.separator())
    let settingsItem = NSMenuItem(title: "Settings & Sources…", action: #selector(AppDelegate.openSettingsModal), keyEquivalent: ",")
    settingsItem.target = delegate
    appMenu.addItem(settingsItem)
    appMenu.addItem(.separator())
    appMenu.addItem(withTitle: "Hide Scoop.AI", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
    let hideOthers = NSMenuItem(title: "Hide Others", action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
    hideOthers.keyEquivalentModifierMask = [.command, .option]
    appMenu.addItem(hideOthers)
    appMenu.addItem(withTitle: "Show All", action: #selector(NSApplication.unhideAllApplications(_:)), keyEquivalent: "")
    appMenu.addItem(.separator())
    appMenu.addItem(withTitle: "Quit Scoop.AI", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    appMenuItem.submenu = appMenu
    mainMenu.addItem(appMenuItem)

    // Edit Menu (enables ⌘C, ⌘V, ⌘X, ⌘A in WebView inputs)
    let editMenuItem = NSMenuItem()
    let editMenu = NSMenu(title: "Edit")
    editMenu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
    editMenu.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
    editMenu.addItem(.separator())
    editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
    editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
    editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
    editMenu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
    editMenuItem.submenu = editMenu
    mainMenu.addItem(editMenuItem)

    // Feed Menu
    let feedMenuItem = NSMenuItem()
    let feedMenu = NSMenu(title: "Feed")
    let refreshItem = NSMenuItem(title: "Refresh Live Feed", action: #selector(AppDelegate.triggerLiveRefresh), keyEquivalent: "r")
    refreshItem.target = delegate
    feedMenu.addItem(refreshItem)

    let searchItem = NSMenuItem(title: "Search Feed…", action: #selector(AppDelegate.focusSearch), keyEquivalent: "k")
    searchItem.target = delegate
    feedMenu.addItem(searchItem)
    feedMenu.addItem(.separator())

    let categories = ["Home Briefing", "All Live Feed", "AI Filmmaking", "GitHub Repos", "Skills & MCP", "Editing Tools", "Models & Papers", "YouTube Videos", "Instagram Reels", "Saved Library"]
    for (idx, title) in categories.enumerated() {
        let key = idx < 9 ? "\(idx + 1)" : "0"
        let item = NSMenuItem(title: title, action: #selector(AppDelegate.selectTabFromMenu(_:)), keyEquivalent: key)
        item.tag = idx
        item.target = delegate
        feedMenu.addItem(item)
    }
    feedMenuItem.submenu = feedMenu
    mainMenu.addItem(feedMenuItem)

    // View Menu
    let viewMenuItem = NSMenuItem()
    let viewMenu = NSMenu(title: "View")
    let themeItem = NSMenuItem(title: "Cycle Theme (Auto / Light / Dark)", action: #selector(AppDelegate.cycleThemeMode), keyEquivalent: "d")
    themeItem.keyEquivalentModifierMask = [.command, .shift]
    themeItem.target = delegate
    viewMenu.addItem(themeItem)
    viewMenu.addItem(.separator())
    viewMenu.addItem(withTitle: "Enter Full Screen", action: #selector(NSWindow.toggleFullScreen(_:)), keyEquivalent: "f")
    viewMenuItem.submenu = viewMenu
    mainMenu.addItem(viewMenuItem)

    // Window Menu
    let windowMenuItem = NSMenuItem()
    let windowMenu = NSMenu(title: "Window")
    windowMenu.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
    windowMenu.addItem(withTitle: "Zoom", action: #selector(NSWindow.performZoom(_:)), keyEquivalent: "")
    windowMenuItem.submenu = windowMenu
    mainMenu.addItem(windowMenuItem)

    return mainMenu
}

MainActor.assumeIsolated {
    let app = NSApplication.shared
    app.setActivationPolicy(.regular)
    let delegate = AppDelegate()
    app.delegate = delegate
    app.mainMenu = buildMainMenu(delegate: delegate)
    app.run()
}
