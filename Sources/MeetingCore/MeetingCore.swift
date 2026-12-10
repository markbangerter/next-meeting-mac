import Foundation

public struct Meeting: Equatable {
    public let id: String
    public let title: String
    public let start: Date
    public let end: Date
    public let allDay: Bool
    public let declinedOrCanceled: Bool
    public init(id: String, title: String, start: Date, end: Date, allDay: Bool, declinedOrCanceled: Bool) {
        self.id = id; self.title = title; self.start = start; self.end = end
        self.allDay = allDay; self.declinedOrCanceled = declinedOrCanceled
    }
}
public func nextMeeting(_ meetings: [Meeting], after now: Date) -> Meeting? {
    meetings.filter { !$0.allDay && !$0.declinedOrCanceled && $0.start >= now && $0.end > $0.start }
        .min { ($0.start, $0.id) < ($1.start, $1.id) }
}
public func countdown(to start: Date, from now: Date) -> String {
    let mins = max(0, Int(ceil(start.timeIntervalSince(now) / 60)))
    if mins == 0 { return "Now" }
    if mins < 60 { return "in \(mins)m" }
    if mins < 1440 { return "in \(mins / 60)h \(mins % 60)m" }
    return "in \(mins / 1440)d"
}
public func chatGPTDestination(_ raw: String) -> URL? {
    let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    guard let c = URLComponents(string: text), c.user == nil, c.password == nil,
          c.port == nil, let scheme = c.scheme?.lowercased() else { return nil }
    if scheme == "https", c.host?.lowercased() == "chatgpt.com" { return c.url }
    return nil
}
