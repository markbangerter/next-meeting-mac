import AppKit
import EventKit
import MeetingCore

@MainActor final class Widget: NSObject, NSApplicationDelegate {
    private let store = EKEventStore()
    private let status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private var timer: Timer?
    private var current: Meeting?
    private var firstRead = false
    private var calendarIDs: [String]? {
        UserDefaults.standard.stringArray(forKey: "CalendarIDs")
    }
    private var hasCalendarAccess: Bool {
        EKEventStore.authorizationStatus(for: .event) == .fullAccess
    }
    func applicationDidFinishLaunching(_ notification: Notification) {
        let button = status.button!
        button.target = self
        button.action = #selector(clicked(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        button.image = NSImage(systemSymbolName: "calendar", accessibilityDescription: "Next meeting")
        button.imagePosition = .imageLeft
        NotificationCenter.default.addObserver(self, selector: #selector(calendarChanged(_:)),
            name: .EKEventStoreChanged, object: store)
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(calendarChanged(_:)),
            name: NSWorkspace.didWakeNotification, object: nil)
        timer = Timer.scheduledTimer(timeInterval: 30, target: self,
            selector: #selector(tick), userInfo: nil, repeats: true)
        refresh()
        if EKEventStore.authorizationStatus(for: .event) == .notDetermined { requestCalendarAccess() }
    }
    @objc nonisolated private func calendarChanged(_ notification: Notification) {
        Task { @MainActor [weak self] in self?.refresh() }
    }
    @objc private func tick() { refresh() }

    private func refresh() {
        guard let button = status.button else { return }
        guard hasCalendarAccess else {
            current = nil
            button.title = " Calendar access"
            button.toolTip = "Click for Calendar access and settings."
            return
        }
        let all = store.calendars(for: .event)
        let enabled = calendarIDs.map { ids in all.filter { ids.contains($0.calendarIdentifier) } } ?? all
        let now = Date()
        let end = Calendar.current.date(byAdding: .day, value: 14, to: now) ?? now.addingTimeInterval(1_209_600)
        let candidates: [EKEvent] = enabled.isEmpty ? [] :
            store.events(matching: store.predicateForEvents(withStart: now, end: end, calendars: enabled))
        current = nextMeeting(candidates.map { event in
            Meeting(id: event.eventIdentifier ?? event.calendarItemIdentifier,
                title: event.title ?? "Meeting", start: event.startDate, end: event.endDate,
                allDay: event.isAllDay,
                declinedOrCanceled: event.status == .canceled ||
                    (event.attendees ?? []).contains { $0.isCurrentUser && $0.participantStatus == .declined })
        }, after: now)
        guard let current else {
            button.title = " No upcoming meeting"
            button.toolTip = "No timed events in the next 14 days on selected calendars."
            return
        }
        let title = current.title.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        let showTitle = !UserDefaults.standard.bool(forKey: "HideTitle")
        let label = title.count > 24 ? String(title.prefix(23)) + "…" : title
        let count = countdown(to: current.start, from: now)
        button.title = showTitle ? " \(label) · \(count)" : " \(count)"
        button.toolTip = showTitle
            ? "\(title) • \(current.start.formatted(date: .abbreviated, time: .shortened))"
            : "Meeting starts \(count)"
    }
    @objc private func requestCalendarAccess() {
        Task { @MainActor in
            guard !firstRead else { return }
            firstRead = true
            defer { firstRead = false }
            if (try? await store.requestFullAccessToEvents()) == true { store.reset() }
            refresh()
        }
    }
    @objc private func clicked(_ sender: NSStatusBarButton) {
        let event = NSApp.currentEvent
        if event?.type == .leftMouseUp && event?.modifierFlags.contains(.command) == true {
            openMeetings()
            return
        }
        let menu = settingsMenu()
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: sender.bounds.minY - 4), in: sender)
    }
    @objc private func configureCalendarAccess() {
        if EKEventStore.authorizationStatus(for: .event) == .denied {
            let alert = NSAlert()
            alert.messageText = "Allow Calendar access"
            alert.informativeText = "Open System Settings → Privacy & Security → Calendars and enable Next Meeting."
            NSApp.activate(ignoringOtherApps: true)
            alert.runModal()
        } else {
            requestCalendarAccess()
        }
    }
    private func settingsMenu() -> NSMenu {
        let menu = NSMenu()
        func add(_ title: String, _ action: Selector) -> NSMenuItem {
            let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
            item.target = self; menu.addItem(item); return item
        }
        _ = add("Open ChatGPT", #selector(openMeetings))
        _ = add("Set ChatGPT link…", #selector(setDestination))
        if hasCalendarAccess {
            _ = add("Choose Calendars…", #selector(chooseCalendars))
        } else {
            _ = add("Calendar Access…", #selector(configureCalendarAccess))
        }
        let privacy = add("Hide meeting title", #selector(toggleTitle))
        privacy.state = UserDefaults.standard.bool(forKey: "HideTitle") ? .on : .off
        menu.addItem(.separator())
        _ = add("Quit Next Meeting", #selector(quit))
        return menu
    }
    @objc private func toggleTitle() {
        let preferences = UserDefaults.standard
        preferences.set(!preferences.bool(forKey: "HideTitle"), forKey: "HideTitle")
        refresh()
    }
    @objc private func chooseCalendars() {
        let calendars = store.calendars(for: .event).sorted {
            ($0.source.title, $0.title, $0.calendarIdentifier) <
                ($1.source.title, $1.title, $1.calendarIdentifier)
        }
        guard !calendars.isEmpty else {
            let alert = NSAlert()
            alert.messageText = "No calendars found"
            alert.informativeText = "Enable Calendars for an account in System Settings → Internet Accounts."
            NSApp.activate(ignoringOtherApps: true)
            alert.runModal()
            return
        }
        let entries = calendars.map { ($0.calendarIdentifier, "\($0.title) (\($0.source.title))") }
        let enabled = Set(calendarIDs ?? entries.map { $0.0 })
        let picker = CalendarChecklist(entries: entries, enabled: enabled)
        NSApp.activate(ignoringOtherApps: true)
        if let selected = picker.choose() {
            UserDefaults.standard.set(selected.sorted(), forKey: "CalendarIDs")
            refresh()
        }
    }
    @objc private func setDestination() {
        let alert = NSAlert()
        alert.messageText = "ChatGPT link"
        alert.informativeText = "Paste a chatgpt.com link you can open, or leave blank to launch ChatGPT and select Meetings in the sidebar."
        let input = NSTextField(frame: NSRect(x: 0, y: 0, width: 340, height: 24))
        input.stringValue = UserDefaults.standard.string(forKey: "Destination") ?? ""
        alert.accessoryView = input
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")
        NSApp.activate(ignoringOtherApps: true)
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        let raw = input.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard raw.isEmpty || chatGPTDestination(raw) != nil else {
            let warning = NSAlert()
            warning.messageText = "Use an HTTPS link on chatgpt.com"
            warning.runModal()
            return
        }
        UserDefaults.standard.set(raw, forKey: "Destination")
    }
    @objc private func openMeetings() {
        let workspace = NSWorkspace.shared
        if let destination = chatGPTDestination(UserDefaults.standard.string(forKey: "Destination") ?? "") {
            workspace.open(destination)
            return
        }
        for id in ["com.openai.chat", "com.openai.codex"] {
            if let app = workspace.urlForApplication(withBundleIdentifier: id),
               Bundle(url: app)?.object(forInfoDictionaryKey: "CFBundleName") as? String == "ChatGPT"
                || (id == "com.openai.chat") {
                workspace.openApplication(at: app, configuration: .init(), completionHandler: nil)
                return
            }
        }
        let installed = URL(fileURLWithPath: "/Applications/ChatGPT.app", isDirectory: true)
        if Bundle(url: installed) != nil {
            workspace.openApplication(at: installed, configuration: .init(), completionHandler: nil)
        } else if let url = URL(string: "https://chatgpt.com/") { workspace.open(url) }
    }
    @objc private func quit() { NSApp.terminate(nil) }
}
@main struct NextMeetingApp {
    @MainActor static func main() {
        let app = NSApplication.shared
        if CommandLine.arguments.contains("--check-calendar-picker") {
            CalendarChecklist.runSmokeTest()
            return
        }
        let delegate = Widget()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        withExtendedLifetime(delegate) { app.run() }
    }
}
