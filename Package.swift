// swift-tools-version: 5.9
import PackageDescription
let package = Package(
    name: "NextMeeting",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "NextMeeting", targets: ["NextMeeting"])],
    targets: [
        .target(name: "MeetingCore"),
        .executableTarget(name: "NextMeeting", dependencies: ["MeetingCore"]),
        .testTarget(name: "MeetingCoreTests", dependencies: ["MeetingCore"])
    ]
)
