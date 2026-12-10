import AppKit

@MainActor final class CalendarChecklist: NSObject {
    private let alert = NSAlert()
    private let entries: [(String, String)]
    private let boxes: [NSButton]

    init(entries: [(String, String)], enabled: Set<String>) {
        self.entries = entries
        boxes = entries.map { id, label in
            let box = NSButton(checkboxWithTitle: label, target: nil, action: nil)
            box.state = enabled.contains(id) ? .on : .off
            return box
        }
        super.init()

        let width: CGFloat = 360
        let rowHeight: CGFloat = 25
        let listHeight = min(CGFloat(entries.count) * rowHeight + 8, 320)
        let contents = NSView(frame: .init(x: 0, y: 0, width: width, height: listHeight + 36))
        let scroll = NSScrollView(frame: .init(x: 0, y: 36, width: width, height: listHeight))
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.borderType = .bezelBorder
        let document = NSView(frame: .init(x: 0, y: 0, width: width - 20,
                                           height: max(listHeight - 4, CGFloat(entries.count) * rowHeight + 8)))
        for (index, box) in boxes.enumerated() {
            box.frame = .init(x: 7, y: document.frame.height - CGFloat(index + 1) * rowHeight - 2,
                              width: width - 32, height: rowHeight)
            box.lineBreakMode = .byTruncatingTail
            box.toolTip = box.title
            document.addSubview(box)
        }
        scroll.documentView = document
        scroll.contentView.scroll(to: .init(x: 0, y: max(0, document.frame.height - scroll.contentSize.height)))
        scroll.reflectScrolledClipView(scroll.contentView)
        contents.addSubview(scroll)

        let all = NSButton(title: "Select All", target: self, action: #selector(selectAll))
        let none = NSButton(title: "Deselect All", target: self, action: #selector(deselectAll))
        all.frame = .init(x: 0, y: 1, width: 90, height: 27)
        none.frame = .init(x: 94, y: 1, width: 110, height: 27)
        contents.addSubview(all)
        contents.addSubview(none)

        alert.messageText = "Choose Calendars"
        alert.informativeText = "Select the calendars to include in your next meeting countdown."
        alert.accessoryView = contents
        alert.addButton(withTitle: "Apply")
        let cancel = alert.addButton(withTitle: "Cancel")
        cancel.keyEquivalent = "\u{1B}"
    }

    func choose() -> Set<String>? { result(for: alert.runModal()) }

    private func result(for response: NSApplication.ModalResponse) -> Set<String>? {
        guard response == .alertFirstButtonReturn else { return nil }
        return Set(zip(entries, boxes).compactMap { entry, box in
            box.state == .on ? entry.0 : nil
        })
    }

    @objc private func selectAll() { boxes.forEach { $0.state = .on } }
    @objc private func deselectAll() { boxes.forEach { $0.state = .off } }

    static func runSmokeTest() {
        let picker = CalendarChecklist(entries: [("a", "Work"), ("b", "Personal"), ("c", "Team")], enabled: ["a"])
        precondition(picker.result(for: .alertFirstButtonReturn) == ["a"])
        picker.boxes[1].performClick(nil)
        picker.boxes[2].performClick(nil)
        precondition(picker.result(for: .alertFirstButtonReturn) == ["a", "b", "c"])
        precondition(picker.result(for: .alertSecondButtonReturn) == nil)
        picker.deselectAll()
        precondition(picker.result(for: .alertFirstButtonReturn) == [])
        picker.selectAll()
        precondition(picker.result(for: .alertFirstButtonReturn) == ["a", "b", "c"])
        print("AppKit checklist smoke test passed: multiple changes, cancel, deselect all, select all.")
    }
}
