import Foundation

struct OverlaySettings: Codable, Equatable {
    var dimOpacity: Double = 0.62
    var spotlightRadius: Double = 180
    var feather: Double = 80
    var rippleRed: Double = 0.1
    var rippleGreen: Double = 0.72
    var rippleBlue: Double = 1.0
    var rippleAlpha: Double = 0.95
    var rippleDuration: Double = 0.55
    var allDisplays: Bool = true
    var launchAtLogin: Bool = false
    var dimHotKey: HotKey = .defaultDim
    var presentHotKey: HotKey = .defaultPresent
}
