import Cocoa

@MainActor enum DisplayTarget {
    static var preference: String {
        get { UserDefaults.standard.string(forKey: "snowDisplayUUID") ?? "" }
        set { UserDefaults.standard.set(newValue, forKey: "snowDisplayUUID") }
    }

    static func id(_ screen: NSScreen) -> CGDirectDisplayID {
        (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? CGMainDisplayID()
    }

    static func key(_ screen: NSScreen) -> String {
        guard let uuid = CGDisplayCreateUUIDFromDisplayID(id(screen))?.takeRetainedValue() else {
            return "display-\(id(screen))"
        }
        return CFUUIDCreateString(nil, uuid) as String
    }

    static var selected: NSScreen? {
        let screens = NSScreen.screens
        let saved = preference
        return saved.isEmpty ? screens.first : (screens.first { key($0) == saved } ?? screens.first)
    }

    static var bounds: CGRect { CGDisplayBounds(selected.map(id) ?? CGMainDisplayID()) }
}

extension SnowScene {
    var localMouse: CGPoint {
        view?.window?.mouseLocationOutsideOfEventStream ?? .zero
    }
}
