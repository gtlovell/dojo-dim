import Foundation

enum AppMode: String, CaseIterable, Codable {
    case off
    case cursorSpotlight
    case frontmostApp
    case present

    var title: String {
        switch self {
        case .off:
            "Off"
        case .cursorSpotlight:
            "Cursor Spotlight"
        case .frontmostApp:
            "Frontmost App"
        case .present:
            "Present"
        }
    }

    var usesCursorSpotlight: Bool {
        self == .cursorSpotlight || self == .present
    }
}
